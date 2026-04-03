import Foundation

/// 斜杠命令定义
struct SlashCommand: Identifiable {
    let id: String          // 命令标识
    let name: String        // 显示名（也是匹配关键词）
    let icon: String        // SF Symbol
    let description: String // 简短说明

    /// 所有内置命令
    static let allCommands: [SlashCommand] = [
        SlashCommand(
            id: "extract_todos",
            name: "待办",
            icon: "checklist",
            description: "从文本或图片中提取待办事项"
        ),
        SlashCommand(
            id: "summarize",
            name: "总结",
            icon: "text.alignleft",
            description: "总结当前对话内容"
        ),
        SlashCommand(
            id: "clear_chat",
            name: "清空",
            icon: "trash",
            description: "清空所有对话记录"
        ),
    ]

    /// 根据输入过滤命令（模糊匹配名称和描述）
    static func filter(by query: String) -> [SlashCommand] {
        let q = query.lowercased().trimmingCharacters(in: .whitespaces)
        if q.isEmpty { return allCommands }
        return allCommands.filter {
            $0.name.lowercased().contains(q) ||
            $0.description.lowercased().contains(q) ||
            $0.id.lowercased().contains(q)
        }
    }
}
