import Foundation

struct SubTask: Codable, Identifiable, Hashable {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var createdAt: Date

    init(id: UUID = UUID(), title: String, isCompleted: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.createdAt = createdAt
    }
}

struct TodoItem: Codable, Identifiable, Hashable {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var duration: TimeInterval? // 预估时长（秒）
    var subtasks: [SubTask]
    var createdAt: Date
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        title: String,
        isCompleted: Bool = false,
        duration: TimeInterval? = nil,
        subtasks: [SubTask] = [],
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.duration = duration
        self.subtasks = subtasks
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    /// 所有子任务是否全部完成
    var allSubtasksCompleted: Bool {
        subtasks.allSatisfy { $0.isCompleted }
    }

    /// 格式化时长显示
    var formattedDuration: String? {
        guard let duration = duration else { return nil }
        let minutes = Int(duration) / 60
        if minutes < 60 {
            return "\(minutes)min"
        } else {
            let hours = minutes / 60
            let remainMinutes = minutes % 60
            if remainMinutes == 0 {
                return "\(hours)h"
            }
            return "\(hours)h\(remainMinutes)m"
        }
    }
}
