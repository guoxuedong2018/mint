import Foundation

enum MessageRole: String, Codable {
    case system
    case user
    case assistant
}

struct ChatMessage: Codable, Identifiable, Hashable {
    var id: UUID
    var role: MessageRole
    var content: String
    var reasoningContent: String?
    var imageBase64List: [String]?   // 多张图片
    var timestamp: Date

    init(
        id: UUID = UUID(),
        role: MessageRole,
        content: String,
        reasoningContent: String? = nil,
        imageBase64List: [String]? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.reasoningContent = reasoningContent
        self.imageBase64List = imageBase64List
        self.timestamp = timestamp
    }

    var hasReasoning: Bool {
        guard let r = reasoningContent else { return false }
        return !r.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var hasImages: Bool {
        guard let list = imageBase64List else { return false }
        return !list.isEmpty
    }
}
