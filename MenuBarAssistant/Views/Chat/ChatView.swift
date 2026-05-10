import SwiftUI
import MarkdownUI

struct ChatView: View {
    @ObservedObject var chatVM: ChatViewModel
    @ObservedObject var todoVM: TodoViewModel
    @ObservedObject var settingsService: SettingsService

    @State private var inputText = ""

    var body: some View {
        VStack(spacing: 0) {
            // 消息列表
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        if chatVM.messages.isEmpty {
                            emptyStateView
                        }

                        ForEach(chatVM.messages) { msg in
                            MessageBubbleView(message: msg)
                                .id(msg.id)
                        }

                        // 流式输出中的内容
                        if chatVM.isStreaming && (!chatVM.currentStreamingText.isEmpty || !chatVM.currentReasoningText.isEmpty) {
                            streamingBubble
                                .id("streaming")
                        }

                        // 加载指示器（尚无输出时）
                        if chatVM.isStreaming && chatVM.currentStreamingText.isEmpty && chatVM.currentReasoningText.isEmpty {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.6)
                                Text("思考中...")
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .id("loading")
                        }

                        // 提取中指示器
                        if chatVM.isExtracting {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.6)
                                Text("正在提取待办...")
                                    .font(.system(size: 12))
                                    .foregroundColor(.orange)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .id("extracting")
                        }
                    }
                    .padding(.vertical, 8)
                }
                .onChange(of: chatVM.messages.count) { _ in
                    withAnimation {
                        proxy.scrollTo(chatVM.messages.last?.id, anchor: .bottom)
                    }
                }
                .onChange(of: chatVM.currentStreamingText) { _ in
                    withAnimation {
                        proxy.scrollTo("streaming", anchor: .bottom)
                    }
                }
                .onChange(of: chatVM.currentReasoningText) { _ in
                    withAnimation {
                        proxy.scrollTo("streaming", anchor: .bottom)
                    }
                }
            }

            // 错误提示
            if let error = chatVM.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                        .font(.system(size: 11))
                    Text(error)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                    Spacer()
                    Button("×") {
                        chatVM.errorMessage = nil
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 13, weight: .bold))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.orange.opacity(0.1))
            }

            Divider()

            // 输入区域
            ChatInputView(
                inputText: $inputText,
                isStreaming: chatVM.isStreaming,
                isExtracting: chatVM.isExtracting,
                pendingImages: chatVM.pendingImages,
                onSend: sendMessage,
                onSlashCommand: handleSlashCommand,
                onCancel: { chatVM.cancelStream() },
                onPasteImage: { _ = chatVM.pasteImageFromClipboard() },
                onPickImage: { chatVM.pickImagesFromFile() },
                onRemoveImage: { id in chatVM.removePendingImage(id: id) }
            )
            .padding(8)
        }
        // 确认提取的待办（内嵌覆盖层）
        .overlay {
            if chatVM.extractedTodos != nil {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .onTapGesture { chatVM.dismissExtractedTodos() }
                    .overlay {
                        ExtractedTodosConfirmView(
                            todos: chatVM.extractedTodos ?? [],
                            onConfirm: { selected in
                                let items = selected.map { $0.toTodoItem() }
                                todoVM.addTodos(items)
                                chatVM.extractedTodos = nil
                            },
                            onDismiss: {
                                chatVM.dismissExtractedTodos()
                            }
                        )
                        .background(Color(nsColor: .windowBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .shadow(color: .black.opacity(0.2), radius: 10)
                        .padding(16)
                    }
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: chatVM.extractedTodos != nil)
    }

    // MARK: - Subviews

    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 28))
                .foregroundColor(.secondary.opacity(0.5))
            Text("开始对话")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
            Text("输入消息、粘贴图片或提取待办")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.7))
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    /// 流式输出气泡：同时显示思考过程和正文
    private var streamingBubble: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                // 思考过程（实时流式显示）
                if !chatVM.currentReasoningText.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            ProgressView()
                                .scaleEffect(0.5)
                            Text("思考中...")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.secondary)
                        }

                        Text(chatVM.currentReasoningText)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .textSelection(.enabled)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                // 正文（Markdown 渲染）
                // 修复未闭合代码块防止整段文字变成 code 样式
                if !chatVM.currentStreamingText.isEmpty {
                    Markdown(fixStreamingMarkdown(chatVM.currentStreamingText))
                        .markdownTheme(.compact)
                        .textSelection(.enabled)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            Spacer(minLength: 40)
        }
        .padding(.horizontal, 8)
    }

    /// 补全流式文本中未关闭的代码围栏，避免 Markdown 将后续内容全部渲染为 code
    private func fixStreamingMarkdown(_ text: String) -> String {
        let fenceCount = text.components(separatedBy: "\n").filter {
            $0.trimmingCharacters(in: .whitespaces).hasPrefix("```")
        }.count
        return fenceCount % 2 == 1 ? text + "\n```" : text
    }

    // MARK: - Actions

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty || !chatVM.pendingImages.isEmpty else { return }
        inputText = ""
        chatVM.sendMessage(text, settings: settingsService.settings)
    }

    /// 斜杠命令分发
    private func handleSlashCommand(_ command: SlashCommand, _ paramText: String) {
        switch command.id {
        case "extract_todos":
            chatVM.extractTodos(from: paramText, settings: settingsService.settings)
        case "clear_chat":
            chatVM.clearChat()
        case "summarize":
            chatVM.summarizeChat(settings: settingsService.settings)
        default:
            break
        }
    }
}

// MARK: - 提取待办确认弹窗

struct ExtractedTodosConfirmView: View {
    let todos: [ExtractedTodo]
    let onConfirm: ([ExtractedTodo]) -> Void
    let onDismiss: () -> Void

    @State private var selectedIds: Set<UUID> = []

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("确认添加待办")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Text("\(selectedIds.count)/\(todos.count) 已选")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            .padding(12)

            Divider()

            ScrollView {
                VStack(spacing: 4) {
                    ForEach(todos) { todo in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: selectedIds.contains(todo.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(selectedIds.contains(todo.id) ? .accentColor : .secondary)
                                .font(.system(size: 14))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(todo.title)
                                    .font(.system(size: 13))
                                HStack(spacing: 8) {
                                    if let mins = todo.duration_minutes {
                                        Label("\(mins)min", systemImage: "clock")
                                            .font(.system(size: 10))
                                            .foregroundColor(.secondary)
                                    }
                                    if let subs = todo.subtasks, !subs.isEmpty {
                                        Label("\(subs.count) 子任务", systemImage: "list.bullet")
                                            .font(.system(size: 10))
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selectedIds.contains(todo.id) {
                                selectedIds.remove(todo.id)
                            } else {
                                selectedIds.insert(todo.id)
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .frame(maxHeight: 250)

            Divider()

            HStack {
                Button("取消") { onDismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("全选/取消") {
                    if selectedIds.count == todos.count {
                        selectedIds.removeAll()
                    } else {
                        selectedIds = Set(todos.map { $0.id })
                    }
                }
                Button("添加 (\(selectedIds.count))") {
                    let selected = todos.filter { selectedIds.contains($0.id) }
                    onConfirm(selected)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedIds.isEmpty)
            }
            .padding(12)
        }
        .frame(width: 340)
        .onAppear {
            selectedIds = Set(todos.map { $0.id })
        }
    }
}
