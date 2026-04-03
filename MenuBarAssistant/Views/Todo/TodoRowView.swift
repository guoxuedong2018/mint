import SwiftUI

struct TodoRowView: View {
    let todo: TodoItem
    let onToggle: () -> Void
    let onToggleSubTask: (UUID) -> Void
    let onAddSubTask: (String) -> Void
    let onDeleteSubTask: (UUID) -> Void
    let onDelete: () -> Void
    let onUpdateDuration: (TimeInterval?) -> Void

    @State private var isExpanded = false
    @State private var newSubTaskTitle = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 主任务行
            HStack(spacing: 8) {
                // 完成按钮
                ZStack {
                    Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18))
                        .foregroundColor(todo.isCompleted ? .green : .secondary)
                }
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
                .onTapGesture(perform: onToggle)

                // 标题
                Text(todo.title)
                    .font(.system(size: 13))
                    .strikethrough(todo.isCompleted)
                    .foregroundColor(todo.isCompleted ? .secondary : .primary)
                    .lineLimit(2)

                Spacer()

                // 时长标签
                if let duration = todo.formattedDuration {
                    Text(duration)
                        .font(.system(size: 10, weight: .medium))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.15))
                        .clipShape(Capsule())
                }

                // 子任务数量指示
                if !todo.subtasks.isEmpty {
                    let done = todo.subtasks.filter(\.isCompleted).count
                    Text("\(done)/\(todo.subtasks.count)")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }

                // 展开/折叠箭头
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .frame(width: 20, height: 20)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
                    }
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 10)

            // 展开区域：子任务 + 操作
            if isExpanded {
                VStack(alignment: .leading, spacing: 2) {
                    // 子任务列表
                    ForEach(todo.subtasks) { sub in
                        HStack(spacing: 6) {
                            Button(action: { onToggleSubTask(sub.id) }) {
                                Image(systemName: sub.isCompleted ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 12))
                                    .foregroundColor(sub.isCompleted ? .green : .secondary)
                            }
                            .buttonStyle(.plain)

                            Text(sub.title)
                                .font(.system(size: 12))
                                .strikethrough(sub.isCompleted)
                                .foregroundColor(sub.isCompleted ? .secondary : .primary)

                            Spacer()

                            Button(action: { onDeleteSubTask(sub.id) }) {
                                Image(systemName: "minus.circle")
                                    .font(.system(size: 10))
                                    .foregroundColor(.red.opacity(0.6))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.leading, 32)
                        .padding(.trailing, 8)
                        .padding(.vertical, 2)
                    }

                    // 新增子任务输入
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)

                        TextField("添加子任务", text: $newSubTaskTitle)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12))
                            .onSubmit {
                                if !newSubTaskTitle.trimmingCharacters(in: .whitespaces).isEmpty {
                                    onAddSubTask(newSubTaskTitle)
                                    newSubTaskTitle = ""
                                }
                            }
                    }
                    .padding(.leading, 32)
                    .padding(.trailing, 8)
                    .padding(.vertical, 4)

                    // 操作栏
                    HStack(spacing: 12) {
                        // 时长设置
                        Menu {
                            Button("15 分钟") { onUpdateDuration(15 * 60) }
                            Button("30 分钟") { onUpdateDuration(30 * 60) }
                            Button("1 小时") { onUpdateDuration(60 * 60) }
                            Button("2 小时") { onUpdateDuration(120 * 60) }
                            Button("4 小时") { onUpdateDuration(240 * 60) }
                            Divider()
                            Button("清除时长") { onUpdateDuration(nil) }
                        } label: {
                            Label("时长", systemImage: "clock")
                                .font(.system(size: 11))
                        }

                        Spacer()

                        // 删除按钮
                        Button(action: onDelete) {
                            Label("删除", systemImage: "trash")
                                .font(.system(size: 11))
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.leading, 32)
                    .padding(.trailing, 8)
                    .padding(.vertical, 4)
                }
                .padding(.bottom, 4)
                .background(Color(nsColor: .controlBackgroundColor).opacity(0.3))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(isExpanded ? 0.5 : 0))
        )
    }
}
