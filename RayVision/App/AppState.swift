import Foundation
import SwiftUI
import MWDATCore

@MainActor
final class AppState: ObservableObject {
    @Published var registrationState: String = "检查中…"
    @Published var isRegistered = false
    @Published var settings: AISettings
    @Published var errorMessage: String?
    @Published var isRecognising = false
    @Published var lastResult: String?
    @Published var lastImage: UIImage?
    @Published var question: String = ""

    let glasses = GlassesController()
    let speech = SpeechOutput()
    let history = HistoryStore()

    private let settingsStore = SettingsStore()

    init() {
        settings = settingsStore.load()
        glasses.onCaptureButtonPressed = { [weak self] in
            Task { @MainActor in
                guard let self, self.settings.captureButtonTrigger else { return }
                await self.recognise()
            }
        }
        Task { @MainActor [weak self] in
            guard let self else { return }
            for await state in Wearables.shared.registrationStateStream() {
                self.apply(state)
            }
        }
    }

    func updateSettings() {
        settingsStore.save(settings)
    }

    func register() async {
        do {
            try await Wearables.shared.startRegistration()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func recognise() async {
        guard !isRecognising else { return }
        isRecognising = true
        defer { isRecognising = false }
        errorMessage = nil
        speech.stop()

        guard let image = await glasses.capturePhoto() else { return }
        lastImage = image

        do {
            let answer = try await AIClient().recognise(
                image: image,
                question: question,
                settings: settings
            )
            lastResult = answer

            let provider = AIProviderPresets.preset(with: settings.presetID)?.name ?? settings.model
            let record = RecognitionRecord(
                id: UUID(),
                date: Date(),
                question: question,
                answer: answer,
                provider: provider,
                imageData: image.jpegData(compressionQuality: 0.6) ?? Data()
            )
            history.add(record)

            if settings.speakResult { speech.speak(answer) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func apply(_ state: RegistrationState) {
        switch state {
        case .registered:
            isRegistered = true
            registrationState = "已注册"
        case .available:
            isRegistered = false
            registrationState = "可注册"
        case .registering:
            isRegistered = false
            registrationState = "注册中…"
        case .unavailable:
            isRegistered = false
            registrationState = "不可用"
        @unknown default:
            registrationState = "\(state)"
        }
    }
}
