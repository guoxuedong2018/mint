import Foundation
import Combine
import AppKit

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var isStreaming = false
    @Published var currentStreamingText = ""
    @Published var currentReasoningText = ""
    @Published var errorMessage: String?

    @Published var extractedTodos: [ExtractedTodo]?
    @Published var isExtracting = false

    /// 待发送的图片列表（支持多张）
    @Published var pendingImages: [PendingImage] = []

    private let apiService = OpenAIService()
    private var streamingTask: Task<Void, Never>?

    // MARK: - Chat

    func sendMessage(_ text: String, settings: AppSettings) {
        guard !isStreaming else { return }
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty || !pendingImages.isEmpty else { return }
        errorMessage = nil

        let images = pendingImages.map { $0.base64 }
        pendingImages.removeAll()

        let content = trimmed.isEmpty ? "[图片]" : trimmed
        let userMsg = ChatMessage(role: .user, content: content, imageBase64List: images.isEmpty ? nil : images)
        messages.append(userMsg)

        isStreaming = true
        currentStreamingText = ""
        currentReasoningText = ""

        let requestMessages = buildRequestMessages()

        streamingTask = Task {
            do {
                let stream = apiService.streamCompletion(messages: requestMessages, settings: settings)
                for try await token in stream {
                    switch token {
                    case .content(let t): currentStreamingText += t
                    case .reasoning(let t): currentReasoningText += t
                    }
                }
                let assistantMsg = ChatMessage(
                    role: .assistant,
                    content: currentStreamingText,
                    reasoningContent: currentReasoningText.isEmpty ? nil : currentReasoningText
                )
                messages.append(assistantMsg)
            } catch {
                if !Task.isCancelled { errorMessage = error.localizedDescription }
            }
            isStreaming = false
            streamingTask = nil
            currentStreamingText = ""
            currentReasoningText = ""
        }
    }

    func cancelStream() {
        streamingTask?.cancel()
        streamingTask = nil
        isStreaming = false
        if !currentStreamingText.isEmpty || !currentReasoningText.isEmpty {
            let partialMsg = ChatMessage(
                role: .assistant,
                content: currentStreamingText + " [已中断]",
                reasoningContent: currentReasoningText.isEmpty ? nil : currentReasoningText
            )
            messages.append(partialMsg)
            currentStreamingText = ""
            currentReasoningText = ""
        }
    }

    func clearChat() {
        messages.removeAll()
        errorMessage = nil
        pendingImages.removeAll()
    }

    // MARK: - 图片管理

    /// 从剪贴板粘贴图片（追加到列表）
    func pasteImageFromClipboard() -> Bool {
        let pasteboard = NSPasteboard.general
        var nsImage: NSImage?

        if let pngData = pasteboard.data(forType: .png) {
            nsImage = NSImage(data: pngData)
        }
        if nsImage == nil, let tiffData = pasteboard.data(forType: .tiff) {
            nsImage = NSImage(data: tiffData)
        }
        if nsImage == nil,
           let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: [
               .urlReadingContentsConformToTypes: ["public.image"]
           ]) as? [URL], let url = urls.first,
           let data = try? Data(contentsOf: url) {
            nsImage = NSImage(data: data)
        }
        if nsImage == nil {
            nsImage = NSImage(pasteboard: pasteboard)
        }

        guard let image = nsImage else { return false }

        guard let resized = resizeImage(image, maxSize: 800),
              let jpegData = resized.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            return false
        }

        let pending = PendingImage(base64: jpegData.base64EncodedString())
        pendingImages.append(pending)
        return true
    }

    /// 删除指定图片
    func removePendingImage(id: UUID) {
        pendingImages.removeAll { $0.id == id }
    }

    /// 清空所有待发送图片
    func removeAllPendingImages() {
        pendingImages.removeAll()
    }

    /// 通过系统文件选择器添加图片
    func pickImagesFromFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.png, .jpeg, .tiff, .bmp, .gif, .heic]
        panel.title = "选择图片"
        panel.level = .floating  // 保持在菜单栏弹窗之上

        guard panel.runModal() == .OK else { return }

        for url in panel.urls {
            guard let image = NSImage(contentsOf: url) else { continue }
            addImage(image)
        }
    }

    /// 通用图片添加方法（压缩 + 转 base64）
    private func addImage(_ image: NSImage) {
        guard let resized = resizeImage(image, maxSize: 800),
              let jpegData = resized.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            return
        }
        let pending = PendingImage(base64: jpegData.base64EncodedString())
        pendingImages.append(pending)
    }

    private func resizeImage(_ image: NSImage, maxSize: CGFloat) -> NSBitmapImageRep? {
        let originalSize = image.size
        guard originalSize.width > 0 && originalSize.height > 0 else { return nil }

        let scale: CGFloat
        if max(originalSize.width, originalSize.height) > maxSize {
            scale = maxSize / max(originalSize.width, originalSize.height)
        } else {
            scale = 1.0
        }

        let newSize = NSSize(
            width: round(originalSize.width * scale),
            height: round(originalSize.height * scale)
        )

        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(newSize.width),
            pixelsHigh: Int(newSize.height),
            bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0
        )
        rep?.size = newSize

        NSGraphicsContext.saveGraphicsState()
        if let context = rep.flatMap({ NSGraphicsContext(bitmapImageRep: $0) }) {
            NSGraphicsContext.current = context
            context.imageInterpolation = .high
            image.draw(in: NSRect(origin: .zero, size: newSize))
        }
        NSGraphicsContext.restoreGraphicsState()

        return rep
    }

    // MARK: - AI 提取待办

    func extractTodos(from text: String, settings: AppSettings) {
        guard !isExtracting else { return }
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty || !pendingImages.isEmpty else { return }
        errorMessage = nil
        isExtracting = true

        // 捕获并清空待发送图片
        let images = pendingImages.map { $0.base64 }
        pendingImages.removeAll()

        let displayContent: String
        if trimmed.isEmpty {
            displayContent = "📋 提取待办：[图片]"
        } else {
            displayContent = "📋 提取待办：\(trimmed)"
        }
        let userMsg = ChatMessage(role: .user, content: displayContent, imageBase64List: images.isEmpty ? nil : images)
        messages.append(userMsg)

        Task {
            do {
                let systemPrompt = """
                你是一个任务提取助手。分析用户提供的文本和图片内容，提取出可执行的待办事项。
                如果用户提供了图片，请仔细分析图片中的文字、列表、日程等信息来提取任务。
                仅返回 JSON 数组，不要包含任何其他文字。格式如下：
                [
                  {
                    "title": "任务标题",
                    "duration_minutes": 30,
                    "subtasks": ["子任务1", "子任务2"]
                  }
                ]
                如果没有可提取的任务，返回空数组 []。
                duration_minutes 为预估所需分钟数，如果无法判断可设为 null。
                subtasks 如果没有可设为 null 或空数组。
                """

                // 构建请求消息（支持多模态）
                let userRequestMsg: RequestMessage
                if !images.isEmpty {
                    var parts: [ContentPart] = []
                    if !trimmed.isEmpty {
                        parts.append(.text(trimmed))
                    } else {
                        parts.append(.text("请分析图片内容，提取出可执行的待办事项。"))
                    }
                    for img in images {
                        parts.append(.imageBase64(img))
                    }
                    userRequestMsg = RequestMessage(role: "user", parts: parts)
                } else {
                    userRequestMsg = RequestMessage(role: "user", content: trimmed)
                }

                let requestMsgs = [
                    RequestMessage(role: "system", content: systemPrompt),
                    userRequestMsg
                ]

                let response = try await apiService.completion(messages: requestMsgs, settings: settings)
                let parsed = parseExtractedTodos(response)

                if parsed.isEmpty {
                    let msg = ChatMessage(role: .assistant, content: "未从内容中提取到可执行的待办事项。")
                    messages.append(msg)
                } else {
                    extractedTodos = parsed
                    let msg = ChatMessage(role: .assistant, content: "已提取 \(parsed.count) 个待办事项，请确认添加。")
                    messages.append(msg)
                }
            } catch {
                errorMessage = error.localizedDescription
                let msg = ChatMessage(role: .assistant, content: "提取失败：\(error.localizedDescription)")
                messages.append(msg)
            }
            isExtracting = false
        }
    }

    func dismissExtractedTodos() { extractedTodos = nil }

    // MARK: - AI 总结对话

    func summarizeChat(settings: AppSettings) {
        guard !isStreaming else { return }
        guard !messages.isEmpty else {
            errorMessage = "没有对话内容可以总结"
            return
        }
        errorMessage = nil

        let userMsg = ChatMessage(role: .user, content: "📝 /总结对话")
        messages.append(userMsg)

        isStreaming = true
        currentStreamingText = ""
        currentReasoningText = ""

        let historyMessages = buildRequestMessages()

        streamingTask = Task {
            do {
                let systemPrompt = """
                请对当前的对话内容进行简洁的总结，包括：
                1. 讨论的主要话题
                2. 关键信息和结论
                3. 如有待办事项或行动项，请列出
                用简洁的中文回答。
                """

                var requestMsgs = [RequestMessage(role: "system", content: systemPrompt)]
                requestMsgs.append(contentsOf: historyMessages)
                requestMsgs.append(RequestMessage(role: "user", content: "请总结以上对话内容。"))

                let stream = apiService.streamCompletion(messages: requestMsgs, settings: settings)
                for try await token in stream {
                    switch token {
                    case .content(let t): currentStreamingText += t
                    case .reasoning(let t): currentReasoningText += t
                    }
                }
                let assistantMsg = ChatMessage(
                    role: .assistant,
                    content: currentStreamingText,
                    reasoningContent: currentReasoningText.isEmpty ? nil : currentReasoningText
                )
                messages.append(assistantMsg)
            } catch {
                if !Task.isCancelled { errorMessage = error.localizedDescription }
            }
            isStreaming = false
            streamingTask = nil
            currentStreamingText = ""
            currentReasoningText = ""
        }
    }

    // MARK: - Private

    private func buildRequestMessages() -> [RequestMessage] {
        let systemMsg = RequestMessage(
            role: "system",
            content: "你是一个简洁高效的 AI 助手，运行在 macOS 菜单栏中。用简短的中文回答用户问题。"
        )

        let historyMessages: [RequestMessage] = messages.suffix(20).map { msg in
            if let images = msg.imageBase64List, !images.isEmpty {
                var parts: [ContentPart] = [.text(msg.content)]
                for img in images {
                    parts.append(.imageBase64(img))
                }
                return RequestMessage(role: msg.role.rawValue, parts: parts)
            } else {
                return RequestMessage(role: msg.role.rawValue, content: msg.content)
            }
        }

        return [systemMsg] + historyMessages
    }

    private func parseExtractedTodos(_ text: String) -> [ExtractedTodo] {
        if let data = text.data(using: .utf8),
           let todos = try? JSONDecoder().decode([ExtractedTodo].self, from: data) {
            return todos
        }

        let patterns = [
            #"```json\s*([\s\S]*?)\s*```"#,
            #"```\s*([\s\S]*?)\s*```"#,
            #"\[[\s\S]*\]"#
        ]

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) {
                let range = match.numberOfRanges > 1 ? match.range(at: 1) : match.range(at: 0)
                if let swiftRange = Range(range, in: text) {
                    let jsonStr = String(text[swiftRange])
                    if let data = jsonStr.data(using: .utf8),
                       let todos = try? JSONDecoder().decode([ExtractedTodo].self, from: data) {
                        return todos
                    }
                }
            }
        }
        return []
    }
}

// MARK: - 待发送图片模型

struct PendingImage: Identifiable {
    let id = UUID()
    let base64: String

    var nsImage: NSImage? {
        guard let data = Data(base64Encoded: base64) else { return nil }
        return NSImage(data: data)
    }
}
