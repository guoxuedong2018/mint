import Foundation

struct AppSettings {
    var apiBaseURL: String
    var apiKey: String
    var modelName: String
    var enableThinking: Bool

    static let `default` = AppSettings(
        apiBaseURL: "https://api.openai.com",
        apiKey: "",
        modelName: "gpt-4o-mini",
        enableThinking: false
    )

    /// 完整的 API 端点 URL
    /// 智能处理用户输入：兼容填写到 /v1 或不填 /v1 的情况
    var completionsURL: URL? {
        var base = apiBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while base.hasSuffix("/") { base = String(base.dropLast()) }

        // 如果用户已经填到 /v1，直接拼 /chat/completions
        if base.hasSuffix("/v1") {
            return URL(string: "\(base)/chat/completions")
        }
        // 如果用户填了完整路径到 /chat/completions，直接用
        if base.hasSuffix("/chat/completions") {
            return URL(string: base)
        }
        // 否则拼完整路径
        return URL(string: "\(base)/v1/chat/completions")
    }

    /// 是否已配置（至少有 API Key）
    var isConfigured: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
