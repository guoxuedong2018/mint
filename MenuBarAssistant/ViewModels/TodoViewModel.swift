import Foundation
import Combine

/// 日期分组
enum TodoDateGroup: String, CaseIterable {
    case today = "今天"
    case yesterday = "昨天"
    case thisWeek = "本周"
    case earlier = "更早"
}

/// 分组后的待办数据
struct TodoSection: Identifiable {
    let id: TodoDateGroup
    let title: String
    let items: [TodoItem]
}

@MainActor
class TodoViewModel: ObservableObject {
    @Published var todos: [TodoItem] = []
    @Published var archivedTodos: [TodoItem] = []
    /// 正在播放完成动画的 ID（保留在进行中区域显示绿勾）
    @Published var animatingIds: Set<UUID> = []

    private let storage = TodoStorageService()
    private let archiveDays = 7 // 完成超过 7 天自动归档

    init() {
        let all = storage.load()
        applyArchive(all)
    }

    // MARK: - Archive

    /// 将已完成超过 archiveDays 天的任务移入归档
    private func applyArchive(_ allItems: [TodoItem]) {
        let cutoff = Calendar.current.date(byAdding: .day, value: -archiveDays, to: Date()) ?? Date()
        var active: [TodoItem] = []
        var archived: [TodoItem] = []

        for item in allItems {
            if item.isCompleted, let completedAt = item.completedAt, completedAt < cutoff {
                archived.append(item)
            } else {
                active.append(item)
            }
        }

        self.todos = active
        self.archivedTodos = archived
    }

    // MARK: - 分组查询

    /// 进行中的任务 + 正在动画中的任务
    var activeTodos: [TodoItem] {
        todos.filter { !$0.isCompleted || animatingIds.contains($0.id) }
    }

    /// 已完成的任务按日期分组
    var completedSections: [TodoSection] {
        let completed = todos.filter { $0.isCompleted }
        let calendar = Calendar.current

        var groups: [TodoDateGroup: [TodoItem]] = [:]

        for item in completed {
            let date = item.completedAt ?? item.createdAt
            let group: TodoDateGroup
            if calendar.isDateInToday(date) {
                group = .today
            } else if calendar.isDateInYesterday(date) {
                group = .yesterday
            } else if let weekAgo = calendar.date(byAdding: .day, value: -7, to: Date()),
                      date >= weekAgo {
                group = .thisWeek
            } else {
                group = .earlier
            }
            groups[group, default: []].append(item)
        }

        return TodoDateGroup.allCases.compactMap { g in
            guard let items = groups[g], !items.isEmpty else { return nil }
            let sortedItems = items.sorted {
                ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt)
            }
            return TodoSection(id: g, title: g.rawValue, items: sortedItems)
        }
    }

    /// 归档总数
    var archivedCount: Int { archivedTodos.count }

    // MARK: - Task CRUD

    func addTodo(title: String, duration: TimeInterval? = nil) {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let item = TodoItem(title: title, duration: duration)
        todos.insert(item, at: 0)
        save()
    }

    func addTodos(_ items: [TodoItem]) {
        todos.insert(contentsOf: items, at: 0)
        save()
    }

    func deleteTodo(at offsets: IndexSet) {
        todos.remove(atOffsets: offsets)
        save()
    }

    func deleteTodo(id: UUID) {
        todos.removeAll { $0.id == id }
        archivedTodos.removeAll { $0.id == id }
        save()
    }

    func toggleComplete(id: UUID) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        var item = todos[index]
        let wasCompleted = item.isCompleted
        item.isCompleted.toggle()
        item.completedAt = item.isCompleted ? Date() : nil
        if item.isCompleted {
            for i in item.subtasks.indices {
                item.subtasks[i].isCompleted = true
            }
        }
        todos[index] = item
        save()

        if !wasCompleted {
            // 刚标记完成：先保留在进行中显示绿勾
            animatingIds.insert(id)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                self?.animatingIds.remove(id)
            }
        } else {
            // 恢复未完成：立刻移回
            animatingIds.remove(id)
        }
    }

    func updateTitle(id: UUID, title: String) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].title = title
        save()
    }

    func updateDuration(id: UUID, duration: TimeInterval?) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].duration = duration
        save()
    }

    // MARK: - SubTask CRUD

    func addSubTask(todoId: UUID, title: String) {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        guard let index = todos.firstIndex(where: { $0.id == todoId }) else { return }
        let sub = SubTask(title: title)
        todos[index].subtasks.append(sub)
        save()
    }

    func toggleSubTask(todoId: UUID, subTaskId: UUID) {
        guard let todoIndex = todos.firstIndex(where: { $0.id == todoId }) else { return }
        guard let subIndex = todos[todoIndex].subtasks.firstIndex(where: { $0.id == subTaskId }) else { return }
        var item = todos[todoIndex]
        item.subtasks[subIndex].isCompleted.toggle()
        if item.allSubtasksCompleted && !item.subtasks.isEmpty {
            item.isCompleted = true
            item.completedAt = Date()
        } else {
            item.isCompleted = false
            item.completedAt = nil
        }
        todos[todoIndex] = item
        save()
    }

    func deleteSubTask(todoId: UUID, subTaskId: UUID) {
        guard let todoIndex = todos.firstIndex(where: { $0.id == todoId }) else { return }
        todos[todoIndex].subtasks.removeAll { $0.id == subTaskId }
        if todos[todoIndex].subtasks.isEmpty {
            todos[todoIndex].isCompleted = false
            todos[todoIndex].completedAt = nil
        } else if todos[todoIndex].allSubtasksCompleted {
            todos[todoIndex].isCompleted = true
            todos[todoIndex].completedAt = todos[todoIndex].completedAt ?? Date()
        } else {
            todos[todoIndex].isCompleted = false
            todos[todoIndex].completedAt = nil
        }
        save()
    }

    /// 清空所有归档
    func clearArchive() {
        archivedTodos.removeAll()
        save()
    }

    // MARK: - Legacy Queries

    var incompleteTodos: [TodoItem] {
        todos.filter { !$0.isCompleted }
    }

    var completedTodos: [TodoItem] {
        todos.filter { $0.isCompleted && !animatingIds.contains($0.id) }
    }

    // MARK: - Persistence

    private func save() {
        let all = todos + archivedTodos
        storage.save(all)
    }
}
