import Foundation
import SwiftUI
import MWDATCore
import MWDATCamera
import MWDATInputs

/// Owns the DAT device session and the glasses camera capability.
/// Session (connection) and preview (camera stream) are deliberately separate steps:
/// you can keep the glasses connected while stopping and restarting the preview.
@MainActor
final class GlassesController: ObservableObject {
    @Published var sessionState: String = "未连接"
    @Published var streamState: String = "未开启"
    @Published var previewImage: UIImage?
    @Published var errorMessage: String?
    @Published var needsCameraPermission = false
    @Published private(set) var isSessionStarted = false

    private var session: DeviceSession?
    private var camera: Camera?
    private let tokens = ListenerTokenBag()

    private var sessionStateTask: Task<Void, Never>?
    private var startWaiters: [CheckedContinuation<Void, Never>] = []

    private var captureID = 0
    private var pendingCapture: (id: Int, continuation: CheckedContinuation<UIImage?, Never>)?

    /// Called when the physical capture button on the glasses is pressed.
    /// Requires the experimental Inputs capability to be enabled in the
    /// Wearables Developer Center for this app's client ID.
    var onCaptureButtonPressed: (() -> Void)?

    private var inputEventsTask: Task<Void, Never>?
    @Published var captureButtonAvailable = false
    @Published var inputStatus: String = "未启用"

    // MARK: - Connection

    func connect() async {
        guard session == nil else { return }
        errorMessage = nil

        do {
            let selector = AutoDeviceSelector(wearables: Wearables.shared)
            let newSession = try Wearables.shared.createSession(deviceSelector: selector)
            session = newSession

            let states = newSession.stateStream()
            sessionStateTask = Task { @MainActor [weak self] in
                for await state in states {
                    guard let self else { return }
                    self.sessionState = Self.stateText(state)
                    if String(describing: state) == "started" {
                        self.isSessionStarted = true
                        self.flushStartWaiters()
                    }
                }
                self?.markSessionStopped()
            }

            try newSession.start()
            if !isSessionStarted {
                await withCheckedContinuation { continuation in
                    if self.isSessionStarted {
                        continuation.resume()
                    } else {
                        self.startWaiters.append(continuation)
                    }
                }
            }

            attachInputs(to: newSession)

            let status = try await Wearables.shared.checkPermissionStatus(.camera)
            needsCameraPermission = (status != .granted)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func requestCameraPermission() async {
        do {
            let status = try await Wearables.shared.requestPermission(.camera)
            needsCameraPermission = (status != .granted)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Preview

    func startPreview() async {
        if session == nil || !isSessionStarted {
            await connect()
        }
        guard isSessionStarted else {
            errorMessage = "眼镜会话尚未就绪，请确认眼镜已连接。"
            return
        }
        guard !needsCameraPermission else {
            errorMessage = "请先在 Meta AI 中授权相机权限。"
            return
        }
        guard camera == nil else { return }

        errorMessage = nil
        do {
            let config = StreamConfiguration(
                videoCodec: .raw,
                resolution: .medium,
                frameRate: 24
            )
            guard let newCamera = try session?.addCamera(config: config) else {
                errorMessage = "无法启用相机：会话未处于已连接状态。"
                return
            }
            camera = newCamera
            let stream = newCamera.stream

            tokens.clear()
            stream.statePublisher.listen { [weak self] state in
                Task { @MainActor in self?.streamState = Self.stateText(state) }
            }.store(in: tokens)

            stream.videoFramePublisher.listen { [weak self] frame in
                guard let image = frame.makeUIImage() else { return }
                Task { @MainActor in self?.previewImage = image }
            }.store(in: tokens)

            stream.photoDataPublisher.listen { [weak self] photoData in
                let image = UIImage(data: photoData.data)
                Task { @MainActor in
                    guard let self, let pending = self.pendingCapture else { return }
                    self.pendingCapture = nil
                    pending.continuation.resume(returning: image)
                }
            }.store(in: tokens)

            stream.errorPublisher.listen { [weak self] error in
                Task { @MainActor in self?.errorMessage = error.localizedDescription }
            }.store(in: tokens)

            stream.start()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func stopPreview() {
        camera?.stop()   // cascades to the stream and detaches the camera
        camera = nil
        tokens.clear()
        streamState = "未开启"
        previewImage = nil
        if let pending = pendingCapture {
            pendingCapture = nil
            pending.continuation.resume(returning: nil)
        }
    }

    func disconnect() {
        stopPreview()
        detachInputs()
        session?.stop()
        session = nil
        sessionStateTask?.cancel()
        sessionStateTask = nil
        isSessionStarted = false
        sessionState = "未连接"
        flushStartWaiters()
    }

    // MARK: - Glasses capture button

    private func attachInputs(to session: DeviceSession) {
        guard inputEventsTask == nil else { return }
        let configuration = InputsConfiguration(
            sources: [.captureButton, .actionButton],
            consumeBack: false
        )
        do {
            guard let inputs = try session.addInputs(configuration: configuration) else {
                inputStatus = "此设备无按键输入"
                return
            }
            inputStatus = "监听中"
            inputEventsTask = Task { [weak self] in
                for await event in inputs.events {
                    guard let self else { return }
                    guard case let .capture(pressType, source, _) = event,
                          pressType == .shortPress,
                          source == .captureButton else { continue }
                    await MainActor.run {
                        self.onCaptureButtonPressed?()
                    }
                }
                await MainActor.run {
                    self?.inputStatus = "按键监听已结束"
                }
            }
        } catch {
            inputStatus = "未启用：\(error.localizedDescription)"
        }
    }

    private func detachInputs() {
        inputEventsTask?.cancel()
        inputEventsTask = nil
        try? session?.removeInputs()
        inputStatus = "未启用"
    }

    // MARK: - Capture

    func capturePhoto() async -> UIImage? {
        guard let stream = camera?.stream else {
            errorMessage = "请先开启取景。"
            return nil
        }

        captureID += 1
        let id = captureID
        return await withCheckedContinuation { continuation in
            pendingCapture = (id, continuation)
            let started = stream.capturePhoto(format: .jpeg)
            if !started {
                pendingCapture = nil
                continuation.resume(returning: nil)
                return
            }
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                guard let self, let pending = self.pendingCapture, pending.id == id else { return }
                self.pendingCapture = nil
                self.errorMessage = "拍照超时，请重试。"
                pending.continuation.resume(returning: nil)
            }
        }
    }

    // MARK: - Helpers

    private func flushStartWaiters() {
        let waiters = startWaiters
        startWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }

    private func markSessionStopped() {
        isSessionStarted = false
        sessionState = "连接已断开"
        flushStartWaiters()
    }

    /// Maps state case names to Chinese labels without depending on the SDK's
    /// internal enum type names, which have changed across DAT releases.
    private static func stateText(_ value: Any) -> String {
        let raw = String(describing: value)
        let labels: [String: String] = [
            "idle": "未连接",
            "starting": "连接中…",
            "started": "已连接",
            "paused": "已暂停",
            "stopping": "关闭中…",
            "stopped": "未开启",
            "waitingForDevice": "等待眼镜…",
            "streaming": "取景中"
        ]
        return labels[raw] ?? raw
    }
}
