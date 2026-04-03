import SwiftUI

struct ChatInputView: View {
    @Binding var inputText: String
    let isStreaming: Bool
    let isExtracting: Bool
    let pendingImages: [PendingImage]
    let onSend: () -> Void
    let onSlashCommand: (SlashCommand, String) -> Void
    let onCancel: () -> Void
    let onPasteImage: () -> Void
    let onPickImage: () -> Void       // 文件选择器添加图片
    let onRemoveImage: (UUID) -> Void

    @FocusState private var isFocused: Bool
    @State private var pasteMonitor: Any?

    // 斜杠命令状态
    @State private var showCommandPopup = false
    @State private var filteredCommands: [SlashCommand] = []
    @State private var selectedCommandIndex = 0
    @State private var commandMonitor: Any?

    var body: some View {
        VStack(spacing: 0) {
            // 斜杠命令弹出列表
            if showCommandPopup && !filteredCommands.isEmpty {
                SlashCommandPopup(
                    commands: filteredCommands,
                    selectedIndex: selectedCommandIndex,
                    onSelect: { cmd in fillCommand(cmd) }
                )
                .padding(.horizontal, 4)
                .padding(.bottom, 4)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            // 主输入区域
            VStack(spacing: 6) {
                // 图片缩略图（有图片时自动显示）
                if !pendingImages.isEmpty {
                    imagePreviewBar
                }

                HStack(spacing: 6) {
                    // 添加图片按钮 → 打开系统文件选择器
                    Button(action: onPickImage) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)

                            if !pendingImages.isEmpty {
                                Text("\(pendingImages.count)")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 13, height: 13)
                                    .background(Color.accentColor)
                                    .clipShape(Circle())
                                    .offset(x: 5, y: -5)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .help("选择图片文件")
                    .disabled(isStreaming)

                    TextField("输入消息，/ 调用技能...", text: $inputText, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13))
                        .lineLimit(1...4)
                        .focused($isFocused)
                        .onSubmit {
                            if !NSEvent.modifierFlags.contains(.shift) {
                                handleSend()
                            }
                        }

                    if isStreaming {
                        Button(action: onCancel) {
                            Image(systemName: "stop.circle.fill")
                                .font(.system(size: 16))
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.plain)
                        .help("停止生成")
                    } else {
                        Button(action: handleSend) {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 16))
                                .foregroundColor(canSend ? .accentColor : .secondary)
                        }
                        .buttonStyle(.plain)
                        .disabled(!canSend)
                        .help("发送 (Enter)")
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(nsColor: .controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .onAppear {
            isFocused = true
            installPasteMonitor()   // ⌘V 全局可用
        }
        .onChange(of: inputText) { newValue in
            updateCommandPopup(newValue)
        }
        .onChange(of: showCommandPopup) { isOpen in
            if isOpen { installCommandMonitor() } else { removeCommandMonitor() }
        }
        .onDisappear {
            removePasteMonitor()
            removeCommandMonitor()
        }
    }

    // MARK: - 图片缩略图预览条

    private var imagePreviewBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(pendingImages) { img in
                    imageThumb(img)
                }

                // "+" 按钮也可以继续添加
                Button(action: onPickImage) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                        .frame(width: 44, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                                .foregroundColor(.secondary.opacity(0.4))
                        )
                }
                .buttonStyle(.plain)
                .help("选择更多图片")
            }
            .padding(.horizontal, 2)
        }
        .frame(height: 52)
        .padding(.horizontal, 4)
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    private func imageThumb(_ img: PendingImage) -> some View {
        ZStack(alignment: .topTrailing) {
            if let nsImage = img.nsImage {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.secondary.opacity(0.15))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: "photo")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    )
            }

            Button(action: { onRemoveImage(img.id) }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.6))
            }
            .buttonStyle(.plain)
            .offset(x: 4, y: -4)
        }
        .frame(width: 48, height: 48)
    }

    // MARK: - 发送 / 斜杠命令

    private func handleSend() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmed.hasPrefix("/") {
            let afterSlash = String(trimmed.dropFirst())
            let parts = afterSlash.components(separatedBy: " ")
            let commandName = parts.first ?? ""
            let paramText = parts.dropFirst().joined(separator: " ").trimmingCharacters(in: .whitespaces)

            if let cmd = SlashCommand.allCommands.first(where: { $0.name == commandName }) {
                inputText = ""
                withAnimation { showCommandPopup = false }
                onSlashCommand(cmd, paramText)
                return
            }
        }

        onSend()
    }

    // MARK: - 斜杠命令弹出

    private func updateCommandPopup(_ text: String) {
        if text.hasPrefix("/") && !text.contains("\n") {
            let query = String(text.dropFirst())
            let commandPart = query.components(separatedBy: " ").first ?? query
            let matches = SlashCommand.filter(by: commandPart)
            filteredCommands = matches
            selectedCommandIndex = min(selectedCommandIndex, max(matches.count - 1, 0))
            if !showCommandPopup {
                withAnimation(.easeInOut(duration: 0.1)) { showCommandPopup = true }
            }
        } else {
            if showCommandPopup {
                withAnimation(.easeInOut(duration: 0.1)) { showCommandPopup = false }
            }
        }
    }

    private func fillCommand(_ cmd: SlashCommand) {
        inputText = "/\(cmd.name) "
    }

    private func installCommandMonitor() {
        removeCommandMonitor()
        commandMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [self] event in
            guard showCommandPopup, !filteredCommands.isEmpty else { return event }

            switch Int(event.keyCode) {
            case 126:  // ↑
                DispatchQueue.main.async {
                    if selectedCommandIndex > 0 { selectedCommandIndex -= 1 }
                }
                return nil
            case 125:  // ↓
                DispatchQueue.main.async {
                    if selectedCommandIndex < filteredCommands.count - 1 { selectedCommandIndex += 1 }
                }
                return nil
            case 48:   // Tab
                DispatchQueue.main.async {
                    let idx = min(selectedCommandIndex, filteredCommands.count - 1)
                    fillCommand(filteredCommands[idx])
                }
                return nil
            case 36, 76:  // Return / Enter
                DispatchQueue.main.async {
                    // 如果输入已包含命令名+参数（如 "/待办 xxx"），直接发送
                    let trimmed = inputText.trimmingCharacters(in: .whitespaces)
                    if trimmed.hasPrefix("/"),
                       let spaceIdx = trimmed.dropFirst().firstIndex(of: " "),
                       trimmed[trimmed.index(after: spaceIdx)...].trimmingCharacters(in: .whitespaces).count > 0 {
                        withAnimation(.easeInOut(duration: 0.1)) { showCommandPopup = false }
                        handleSend()
                    } else {
                        let idx = min(selectedCommandIndex, filteredCommands.count - 1)
                        fillCommand(filteredCommands[idx])
                    }
                }
                return nil
            case 53:   // Esc
                DispatchQueue.main.async {
                    inputText = ""
                    withAnimation(.easeInOut(duration: 0.1)) { showCommandPopup = false }
                }
                return nil
            default:
                return event
            }
        }
    }

    private func removeCommandMonitor() {
        if let monitor = commandMonitor {
            NSEvent.removeMonitor(monitor)
            commandMonitor = nil
        }
    }

    // MARK: - ⌘V 全局粘贴图片

    private func installPasteMonitor() {
        removePasteMonitor()
        pasteMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.modifierFlags.contains(.command),
               event.charactersIgnoringModifiers == "v" {
                let pb = NSPasteboard.general
                let imageTypes: [NSPasteboard.PasteboardType] = [.png, .tiff, .fileURL]
                if pb.availableType(from: imageTypes) != nil {
                    onPasteImage()
                    return nil
                }
            }
            return event
        }
    }

    private func removePasteMonitor() {
        if let monitor = pasteMonitor {
            NSEvent.removeMonitor(monitor)
            pasteMonitor = nil
        }
    }

    private var canSend: Bool {
        let hasText = !inputText.trimmingCharacters(in: .whitespaces).isEmpty
        return (hasText || !pendingImages.isEmpty) && !isExtracting
    }
}
