import SwiftUI

struct HomeView: View {
    @EnvironmentObject var app: AppState

    private var questionBinding: Binding<String> {
        Binding(get: { app.question }, set: { app.question = $0 })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    connectionCard
                    previewCard
                    questionCard
                    if let answer = app.lastResult { resultCard(answer) }
                }
                .padding()
            }
            .navigationTitle("镜识 AI")
        }
    }

    // MARK: Connection

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("眼镜连接").font(.headline)

            HStack(spacing: 16) {
                StatusPill(
                    label: "注册",
                    value: app.registrationState,
                    ok: app.isRegistered
                )
                StatusPill(
                    label: "会话",
                    value: app.glasses.sessionState,
                    ok: app.glasses.isSessionStarted
                )
                StatusPill(
                    label: "取景",
                    value: app.glasses.streamState,
                    ok: app.glasses.streamState == "取景中"
                )
            }

            if !app.isRegistered {
                Button {
                    Task { await app.register() }
                } label: {
                    Label("在 Meta AI 中注册本应用", systemImage: "app.badge.checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Text("首次使用需开启 Meta AI → 设置 → 你的眼镜 → 开发者模式")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if app.settings.captureButtonTrigger {
                Label("眼镜按键：\(app.glasses.inputStatus)", systemImage: "hand.tap")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if app.glasses.needsCameraPermission {
                Button {
                    Task { await app.glasses.requestCameraPermission() }
                } label: {
                    Label("授权眼镜相机权限", systemImage: "camera")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            HStack {
                Button {
                    Task {
                        if app.glasses.sessionState == "未连接" || app.glasses.sessionState == "连接已断开" {
                            await app.glasses.connect()
                        } else {
                            app.glasses.disconnect()
                        }
                    }
                } label: {
                    Label(app.glasses.isSessionStarted ? "断开" : "连接眼镜",
                          systemImage: app.glasses.isSessionStarted ? "link.badge.plus" : "link")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    Task {
                        if app.glasses.streamState == "未开启" {
                            await app.glasses.startPreview()
                        } else {
                            app.glasses.stopPreview()
                        }
                    }
                } label: {
                    Label(app.glasses.streamState == "未开启" ? "开启取景" : "停止取景",
                          systemImage: "video")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(!app.glasses.isSessionStarted)
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: Preview

    private var previewCard: some View {
        ZStack {
            if let image = app.glasses.previewImage {
                Image(uiImage: image)
                    .resizing(fill: true)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "eyeglasses")
                        .font(.system(size: 44))
                        .foregroundStyle(.secondary)
                    Text("开启取景后，这里显示眼镜看到的画面")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(height: 260)
            }
        }
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: Question / capture

    private var questionCard: some View {
        VStack(spacing: 12) {
            TextField("想问什么？（留空则自动描述画面）", text: questionBinding)
                .textFieldStyle(.roundedBorder)

            Button {
                Task { await app.recognise() }
            } label: {
                HStack(spacing: 8) {
                    if app.isRecognising {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "camera.shutter.button")
                    }
                    Text(app.isRecognising ? "识别中…" : "拍照并识别")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(app.isRecognising || app.glasses.streamState != "取景中")
        }
    }

    // MARK: Result

    private func resultCard(_ answer: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("识别结果", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                if app.speech.isSpeaking {
                    Button {
                        app.speech.stop()
                    } label: {
                        Label("停止朗读", systemImage: "speaker.slash")
                    }
                    .buttonStyle(.bordered)
                }
            }

            if let image = app.lastImage {
                Image(uiImage: image)
                    .resizing(fill: false)
                    .frame(maxHeight: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            Text(answer)
                .font(.body)
                .textSelection(.enabled)

            Button {
                if app.speech.isSpeaking { app.speech.stop() }
                else { app.speech.speak(answer) }
            } label: {
                Label(app.speech.isSpeaking ? "停止朗读" : "朗读结果",
                      systemImage: app.speech.isSpeaking ? "speaker.wave.2.fill" : "speaker.wave.2")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

// Small helper that keeps aspect ratio correct for both live frames and captures.
private extension Image {
    func resizing(fill: Bool) -> some View {
        self.resizable(resizingMode: fill ? .stretch : .fit)
            .aspectRatio(contentMode: fill ? .fill : .fit)
            .frame(maxWidth: .infinity, maxHeight: fill ? 260 : nil)
            .clipped()
    }
}
