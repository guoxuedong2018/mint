import SwiftUI

struct TodoListView: View {
    @ObservedObject var todoVM: TodoViewModel

    @State private var collapsedSections: Set<TodoDateGroup> = []
    @State private var showArchive = false

    var body: some View {
        VStack(spacing: 0) {
            // 顶部统计栏
            HStack {
                Text("\(todoVM.activeTodos.count) 个待办")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)

                Spacer()

                // 归档入口
                if todoVM.archivedCount > 0 {
                    Button(action: { withAnimation { showArchive.toggle() } }) {
                        HStack(spacing: 3) {
                            Image(systemName: "archivebox")
                                .font(.system(size: 10))
                            Text("归档 (\(todoVM.archivedCount))")
                                .font(.system(size: 10))
                        }
                        .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)

            Divider()

            if showArchive {
                archiveView
            } else {
                mainListView
            }

            Divider()

            // 底部新增区域
            if !showArchive {
                AddTodoView { title, duration in
                    todoVM.addTodo(title: title, duration: duration)
                }
            }
        }
    }

    // MARK: - 主列表

    private var mainListView: some View {
        ScrollView {
            LazyVStack(spacing: 1) {
                // 进行中
                let active = todoVM.activeTodos
                if !active.isEmpty {
                    sectionHeader(title: "进行中", count: active.count, group: nil)

                    ForEach(active) { todo in
                        todoRow(todo)
                    }
                }

                // 已完成（单一列表，可折叠）
                let completed = todoVM.completedTodos
                if !completed.isEmpty {
                    let group = TodoDateGroup.today  // 复用一个 key 做折叠
                    let collapsed = collapsedSections.contains(group)

                    sectionHeader(
                        title: "已完成",
                        count: completed.count,
                        group: group
                    )

                    if !collapsed {
                        ForEach(completed) { todo in
                            todoRow(todo)
                        }
                    }
                }

                // 空状态
                if active.isEmpty && completed.isEmpty {
                    VStack(spacing: 6) {
                        Image(systemName: "checklist")
                            .font(.system(size: 24))
                            .foregroundColor(.secondary.opacity(0.4))
                        Text("还没有任务，开始添加吧")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 4)
        }
    }

    // MARK: - 归档视图

    private var archiveView: some View {
        VStack(spacing: 0) {
            // 归档标题栏
            HStack {
                Button(action: { withAnimation { showArchive = false } }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .semibold))
                        Text("返回")
                            .font(.system(size: 13))
                    }
                    .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)

                Spacer()

                Text("归档 (\(todoVM.archivedCount))")
                    .font(.system(size: 13, weight: .medium))

                Spacer()

                if !todoVM.archivedTodos.isEmpty {
                    Button("清空") {
                        todoVM.clearArchive()
                    }
                    .font(.system(size: 12))
                    .foregroundColor(.red)
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider()

            ScrollView {
                LazyVStack(spacing: 1) {
                    if todoVM.archivedTodos.isEmpty {
                        VStack(spacing: 6) {
                            Image(systemName: "archivebox")
                                .font(.system(size: 24))
                                .foregroundColor(.secondary.opacity(0.4))
                            Text("暂无归档任务")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    } else {
                        ForEach(todoVM.archivedTodos) { todo in
                            archivedRow(todo)
                        }
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - 组件

    private func sectionHeader(title: String, count: Int, group: TodoDateGroup?) -> some View {
        HStack {
            if let group = group {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        if collapsedSections.contains(group) {
                            collapsedSections.remove(group)
                        } else {
                            collapsedSections.insert(group)
                        }
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: collapsedSections.contains(group) ? "chevron.right" : "chevron.down")
                            .font(.system(size: 9))
                        Text(title)
                            .font(.system(size: 11, weight: .semibold))
                        Text("(\(count))")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            } else {
                HStack(spacing: 4) {
                    Text(title)
                        .font(.system(size: 11, weight: .semibold))
                    Text("(\(count))")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                .foregroundColor(.primary)
            }

            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.3))
    }

    private func todoRow(_ todo: TodoItem) -> some View {
        TodoRowView(
            todo: todo,
            onToggle: { todoVM.toggleComplete(id: todo.id) },
            onToggleSubTask: { subId in todoVM.toggleSubTask(todoId: todo.id, subTaskId: subId) },
            onAddSubTask: { title in todoVM.addSubTask(todoId: todo.id, title: title) },
            onDeleteSubTask: { subId in todoVM.deleteSubTask(todoId: todo.id, subTaskId: subId) },
            onDelete: { todoVM.deleteTodo(id: todo.id) },
            onUpdateDuration: { dur in todoVM.updateDuration(id: todo.id, duration: dur) }
        )
    }

    private func archivedRow(_ todo: TodoItem) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 14))
                .foregroundColor(.green.opacity(0.5))

            VStack(alignment: .leading, spacing: 1) {
                Text(todo.title)
                    .font(.system(size: 12))
                    .strikethrough()
                    .foregroundColor(.secondary)

                if let completedAt = todo.completedAt {
                    Text(formatDate(completedAt))
                        .font(.system(size: 9))
                        .foregroundColor(.secondary.opacity(0.6))
                }
            }

            Spacer()

            if let dur = todo.formattedDuration {
                Text(dur)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary.opacity(0.5))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd HH:mm"
        return formatter.string(from: date)
    }
}

#Preview("待办列表") {
    TodoListView(todoVM: TodoViewModel())
        .frame(width: 380, height: 500)
}
