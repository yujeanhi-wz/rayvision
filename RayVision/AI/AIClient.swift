import Foundation
import UIKit

enum AIClientError: LocalizedError {
    case missingConfiguration
    case missingAPIKey
    case imageCompressionFailed
    case http(status: Int, message: String)
    case invalidResponse
    case noContent

    var errorDescription: String? {
        switch self {
        case .missingConfiguration:
            return "请先在「设置」中填写服务地址和模型名。"
        case .missingAPIKey:
            return "请先在「设置」中填写 API Key。"
        case .imageCompressionFailed:
            return "图片压缩失败，请重试。"
        case .http(let status, let message):
            return "服务返回 \(status)：\(message)"
        case .invalidResponse:
            return "服务返回的数据格式无法解析。"
        case .noContent:
            return "服务没有返回任何文本。"
        }
    }
}

/// Minimal OpenAI-compatible vision client. Works with Hunyuan TokenHub, DashScope,
/// BigModel, Moonshot, and any relay that implements /chat/completions with image_url.
struct AIClient {
    func recognise(image: UIImage, question: String, settings: AISettings) async throws -> String {
        let trimmedBase = settings.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingSuffix("/")
        guard !trimmedBase.isEmpty, !settings.model.isEmpty else {
            throw AIClientError.missingConfiguration
        }
        guard let endpoint = URL(string: "\(trimmedBase)/chat/completions") else {
            throw AIClientError.missingConfiguration
        }
        guard !settings.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIClientError.missingAPIKey
        }
        guard let jpeg = Self.compressedJPEG(image) else {
            throw AIClientError.imageCompressionFailed
        }

        let userText = question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "描述你看到的画面，用一两句话说清楚重点。"
            : question

        let body: [String: Any] = [
            "model": settings.model,
            "messages": [
                ["role": "system", "content": settings.prompt],
                ["role": "user", "content": [
                    ["type": "text", "text": userText],
                    ["type": "image_url", "image_url": [
                        "url": "data:image/jpeg;base64,\(jpeg.base64EncodedString())"
                    ]]
                ]]
            ],
            "temperature": settings.temperature,
            "max_tokens": settings.maxTokens
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(settings.apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
        request.timeoutInterval = 60

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        guard (200..<300).contains(status) else {
            let message = Self.parseError(data) ?? String(data: data, encoding: .utf8)?
                .prefix(300).description ?? "未知错误"
            throw AIClientError.http(status: status, message: message)
        }
        return try Self.parseAnswer(data)
    }

    // MARK: Parsing

    private static func parseError(_ data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let error = json["error"] as? [String: Any] else { return nil }
        return error["message"] as? String
    }

    private static func parseAnswer(_ data: Data) throws -> String {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any],
              let content = message["content"] else {
            throw AIClientError.invalidResponse
        }

        // Most providers return a plain string. Some return an array of content parts.
        if let text = content as? String {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { throw AIClientError.noContent }
            return trimmed
        }
        if let parts = content as? [[String: Any]] {
            let text = parts.compactMap { $0["text"] as? String }
                .joined()
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { throw AIClientError.noContent }
            return text
        }
        throw AIClientError.invalidResponse
    }

    // MARK: Image

    private static func compressedJPEG(_ image: UIImage) -> Data? {
        let maxSide: CGFloat = 1280
        let longest = max(image.size.width, image.size.height)
        let scale = longest > maxSide ? maxSide / longest : 1
        let target = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        UIGraphicsBeginImageContextWithOptions(target, false, 1)
        image.draw(in: CGRect(origin: .zero, size: target))
        let resized = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return resized?.jpegData(compressionQuality: 0.8)
    }
}

private extension String {
    func trimmingSuffix(_ suffix: String) -> String {
        hasSuffix(suffix) ? String(dropLast(suffix.count)) : self
    }
}
