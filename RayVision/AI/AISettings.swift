import Foundation

// MARK: - Provider presets

struct AIProviderPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let baseURL: String
    let model: String
    let note: String
}

enum AIProviderPresets {
    static let all: [AIProviderPreset] = [
        AIProviderPreset(
            id: "doubao-ark",
            name: "豆包 · 火山方舟（推荐）",
            baseURL: "https://ark.cn-beijing.volces.com/api/v3",
            model: "doubao-seed-2-1-lite-260915",
            note: "支持图片理解。模型名可填 Model ID，也可填你创建的 ep- 开头接入点 ID。API Key 在火山方舟控制台创建。"
        ),
        AIProviderPreset(
            id: "hunyuan-hy4",
            name: "腾讯混元 Hy4（TokenHub）",
            baseURL: "https://tokenhub.tencentmaas.com/v1",
            model: "hy4",
            note: "腾讯混元旗舰模型，支持视觉理解。需在腾讯云 TokenHub 开通服务并创建 API Key。"
        ),
        AIProviderPreset(
            id: "hunyuan-vision",
            name: "腾讯混元视觉（旧接口）",
            baseURL: "https://api.hunyuan.cloud.tencent.com/v1",
            model: "hunyuan-vision",
            note: "旧版混元视觉接口，已开通的账号可继续使用。"
        ),
        AIProviderPreset(
            id: "qwen-vl",
            name: "阿里通义千问 VL",
            baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1",
            model: "qwen-vl-max-latest",
            note: "阿里云百炼 OpenAI 兼容模式，视觉理解能力强。"
        ),
        AIProviderPreset(
            id: "glm-4v",
            name: "智谱 GLM-4V",
            baseURL: "https://open.bigmodel.cn/api/paas/v4",
            model: "glm-4v-plus",
            note: "智谱开放平台视觉模型。"
        ),
        AIProviderPreset(
            id: "kimi-vision",
            name: "月之暗面 Kimi 视觉",
            baseURL: "https://api.moonshot.cn/v1",
            model: "moonshot-v1-8k-vision-preview",
            note: "Moonshot OpenAI 兼容接口。"
        ),
        AIProviderPreset(
            id: "workbuddy-relay",
            name: "WorkBuddy 桥接（自建转发）",
            baseURL: "http://localhost:8000/v1",
            model: "workbuddy",
            note: "WorkBuddy 桌面端没有公开 API。如果你有自建的 OpenAI 兼容转发服务，在这里填写地址与模型名。"
        ),
        AIProviderPreset(
            id: "custom",
            name: "自定义 OpenAI 兼容端点",
            baseURL: "",
            model: "",
            note: "任何实现了 /chat/completions 的服务，支持 image_url 多模态输入即可。"
        )
    ]

    static func preset(with id: String) -> AIProviderPreset? {
        all.first { $0.id == id }
    }
}

// MARK: - Settings model

struct AISettings: Codable {
    var presetID: String = "doubao-ark"
    var baseURL: String = AIProviderPresets.all[0].baseURL
    var model: String = AIProviderPresets.all[0].model
    var apiKey: String = ""
    var prompt: String = "你是一个随身视觉助手。请用简洁的中文描述图片内容并回答用户的问题。如果用户没有提问，就给出一两句话的自然描述。不要使用 Markdown 格式。"
    var speakResult: Bool = true
    var maxTokens: Int = 800
    var temperature: Double = 0.2
    var captureButtonTrigger: Bool = true

    mutating func applyPreset(_ preset: AIProviderPreset) {
        presetID = preset.id
        baseURL = preset.baseURL
        model = preset.model
    }

    init() {}

    private enum CodingKeys: String, CodingKey {
        case presetID, baseURL, model, apiKey, prompt, speakResult
        case maxTokens, temperature, captureButtonTrigger
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        presetID = try c.decodeIfPresent(String.self, forKey: .presetID) ?? "doubao-ark"
        baseURL = try c.decodeIfPresent(String.self, forKey: .baseURL) ?? AIProviderPresets.all[0].baseURL
        model = try c.decodeIfPresent(String.self, forKey: .model) ?? AIProviderPresets.all[0].model
        apiKey = try c.decodeIfPresent(String.self, forKey: .apiKey) ?? ""
        prompt = try c.decodeIfPresent(String.self, forKey: .prompt) ?? "你是一个随身视觉助手。请用简洁的中文描述图片内容并回答用户的问题。如果用户没有提问，就给出一两句话的自然描述。不要使用 Markdown 格式。"
        speakResult = try c.decodeIfPresent(Bool.self, forKey: .speakResult) ?? true
        maxTokens = try c.decodeIfPresent(Int.self, forKey: .maxTokens) ?? 800
        temperature = try c.decodeIfPresent(Double.self, forKey: .temperature) ?? 0.2
        captureButtonTrigger = try c.decodeIfPresent(Bool.self, forKey: .captureButtonTrigger) ?? true
    }
}

// MARK: - Keychain (API key never goes into UserDefaults)

enum KeychainStore {
    private static let service = "com.rayvision.app"
    private static let account = "ai-api-key"

    static func read() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else { return "" }
        return value
    }

    static func save(_ value: String) {
        let data = Data(value.utf8)
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        if value.isEmpty {
            SecItemDelete(base as CFDictionary)
            return
        }
        let add = base.merging([kSecValueData as String: data]) { _, new in new }
        if SecItemAdd(add as CFDictionary, nil) == errSecDuplicateItem {
            SecItemUpdate(base as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        }
    }
}

// MARK: - Settings persistence

enum SettingsStore {
    private static let key = "rayvision.settings.v1"

    static func load() -> AISettings {
        guard let data = UserDefaults.standard.data(forKey: key),
              var decoded = try? JSONDecoder().decode(AISettings.self, from: data) else {
            return AISettings()
        }
        decoded.apiKey = KeychainStore.read()
        return decoded
    }

    static func save(_ settings: AISettings) {
        var copy = settings
        copy.apiKey = ""
        if let data = try? JSONEncoder().encode(copy) {
            UserDefaults.standard.set(data, forKey: key)
        }
        KeychainStore.save(settings.apiKey)
    }
}
