import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var app: AppState

    private var presetBinding: Binding<String> {
        Binding(
            get: { app.settings.presetID },
            set: { newValue in
                app.settings.presetID = newValue
                if let preset = AIProviderPresets.preset(with: newValue) {
                    app.settings.applyPreset(preset)
                }
                app.updateSettings()
            }
        )
    }

    private var apiKeyBinding: Binding<String> {
        Binding(get: { app.settings.apiKey }, set: {
            app.settings.apiKey = $0
            app.updateSettings()
        })
    }

    private var baseURLBinding: Binding<String> {
        Binding(get: { app.settings.baseURL }, set: {
            app.settings.baseURL = $0
            app.updateSettings()
        })
    }

    private var modelBinding: Binding<String> {
        Binding(get: { app.settings.model }, set: {
            app.settings.model = $0
            app.updateSettings()
        })
    }

    private var promptBinding: Binding<String> {
        Binding(get: { app.settings.prompt }, set: {
            app.settings.prompt = $0
            app.updateSettings()
        })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("AI 服务") {
                    Picker("服务商", selection: presetBinding) {
                        ForEach(AIProviderPresets.all) { preset in
                            Text(preset.name).tag(preset.id)
                        }
                    }
                    if let preset = AIProviderPresets.preset(with: app.settings.presetID) {
                        Text(preset.note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    SecureField("API Key", text: apiKeyBinding)
                    TextField("接口地址", text: baseURLBinding)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("模型名", text: modelBinding)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("识别行为") {
                    TextEditor(text: promptBinding)
                        .frame(minHeight: 90)
                    Toggle("朗读识别结果", isOn: Binding(
                        get: { app.settings.speakResult },
                        set: { app.settings.speakResult = $0; app.updateSettings() }
                    ))
                    Toggle("按眼镜拍照键直接识别", isOn: Binding(
                        get: { app.settings.captureButtonTrigger },
                        set: { app.settings.captureButtonTrigger = $0; app.updateSettings() }
                    ))
                    Text("开启后短按镜腿拍照键即调用 AI，无需打开相册。此功能使用 Meta 实验性 Inputs 能力，需在 Wearables Developer Center 为应用启用，且暂不支持公开发布。状态：\(app.glasses.inputStatus)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Stepper("最大回复长度：\(app.settings.maxTokens)", value: Binding(
                        get: { app.settings.maxTokens },
                        set: { app.settings.maxTokens = $0; app.updateSettings() }
                    ), in: 100...4000, step: 100)
                }

                Section("关于") {
                    Text("镜识 AI 通过 Meta 官方 Wearables Device Access Toolkit 读取 Ray-Ban Meta 眼镜画面，再交给国内大模型识别。WorkBuddy 桌面端没有公开 API，可通过自建 OpenAI 兼容转发接入。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
        }
    }
}
