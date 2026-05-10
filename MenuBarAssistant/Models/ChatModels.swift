import Foundation

// MARK: - Request Models

struct ChatCompletionRequest: Codable {
    let model: String
    let messages: [RequestMessage]
    let stream: Bool
    let temperature: Double?
    let enable_thinking: Bool?

    init(model: String, messages: [RequestMessage], stream: Bool = true, temperature: Double? = 0.7, enableThinking: Bool = false) {
        self.model = model
        self.messages = messages
        self.stream = stream
        // Qwen QwQ / similar thinking models require temperature=1.0; ignore caller value when thinking is on
        self.temperature = enableThinking ? 1.0 : temperature
        self.enable_thinking = enableThinking ? true : nil
    }
}

/// 支持纯文本和多模态（图文混合）消息
struct RequestMessage: Codable {
    let role: String
    let content: MessageContent

    /// 纯文本消息
    init(role: String, content: String) {
        self.role = role
        self.content = .text(content)
    }

    /// 多模态消息（文本+图片）
    init(role: String, parts: [ContentPart]) {
        self.role = role
        self.content = .parts(parts)
    }
}

enum MessageContent: Codable {
    case text(String)
    case parts([ContentPart])

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .text(let str):
            try container.encode(str)
        case .parts(let parts):
            try container.encode(parts)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let str = try? container.decode(String.self) {
            self = .text(str)
        } else if let parts = try? container.decode([ContentPart].self) {
            self = .parts(parts)
        } else {
            self = .text("")
        }
    }
}

struct ContentPart: Codable {
    let type: String
    let text: String?
    let image_url: ImageURL?

    static func text(_ text: String) -> ContentPart {
        ContentPart(type: "text", text: text, image_url: nil)
    }

    static func imageBase64(_ base64: String, mimeType: String = "image/png") -> ContentPart {
        ContentPart(
            type: "image_url",
            text: nil,
            image_url: ImageURL(url: "data:\(mimeType);base64,\(base64)")
        )
    }
}

struct ImageURL: Codable {
    let url: String
}

// MARK: - Response Models (Non-streaming)

struct ChatCompletionResponse: Codable {
    let id: String?
    let choices: [Choice]

    struct Choice: Codable {
        let message: ResponseMessage
        let finish_reason: String?
    }

    struct ResponseMessage: Codable {
        let role: String
        let content: String?
    }
}

// MARK: - Streaming Response Models (SSE)

struct ChatCompletionChunk: Codable {
    let id: String?
    let choices: [StreamChoice]

    struct StreamChoice: Codable {
        let delta: Delta
        let finish_reason: String?
    }

    struct Delta: Codable {
        let role: String?
        let content: String?
        let reasoning_content: String?  // 思考内容（通义千问/DeepSeek 等模型）
    }
}

// MARK: - Extracted Todo (AI提取的中间模型)

struct ExtractedTodo: Codable, Identifiable {
    let id = UUID()
    let title: String
    let duration_minutes: Int?
    let subtasks: [String]?

    enum CodingKeys: String, CodingKey {
        case title
        case duration_minutes
        case subtasks
    }

    /// 转换为 TodoItem
    func toTodoItem() -> TodoItem {
        let subItems = (subtasks ?? []).map { SubTask(title: $0) }
        let dur: TimeInterval? = duration_minutes.map { TimeInterval($0 * 60) }
        return TodoItem(title: title, duration: dur, subtasks: subItems)
    }
}
