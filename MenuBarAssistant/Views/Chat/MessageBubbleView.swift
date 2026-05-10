import SwiftUI
import MarkdownUI

struct MessageBubbleView: View {
    let message: ChatMessage

    @State private var showReasoning = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if message.role == .user {
                Spacer(minLength: 40)
            }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                // 思考过程（可折叠）
                if message.hasReasoning {
                    Button(action: { withAnimation(.easeInOut(duration: 0.15)) { showReasoning.toggle() } }) {
                        HStack(spacing: 4) {
                            Image(systemName: showReasoning ? "chevron.down" : "chevron.right")
                                .font(.system(size: 8))
                            Text("思考过程")
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)

                    if showReasoning {
                        Markdown(message.reasoningContent ?? "")
                            .markdownTheme(.compact)
                            .textSelection(.enabled)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color.secondary.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }

                // 图片预览（用户发的图片）
                if let images = message.imageBase64List {
                    HStack(spacing: 4) {
                        ForEach(images.indices, id: \.self) { i in
                            if let data = Data(base64Encoded: images[i]),
                               let nsImage = NSImage(data: data) {
                                Image(nsImage: nsImage)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(maxWidth: 120, maxHeight: 90)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                }

                // 正文
                if message.role == .assistant {
                    Markdown(message.content)
                        .markdownTheme(.compact)
                        .textSelection(.enabled)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(bubbleColor)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    Text(message.content)
                        .textSelection(.enabled)
                        .font(.system(size: 13))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(bubbleColor)
                        .foregroundColor(message.role == .user ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Text(timeString)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
            }

            if message.role != .user {
                Spacer(minLength: 40)
            }
        }
        .padding(.horizontal, 8)
    }

    private var bubbleColor: Color {
        switch message.role {
        case .user:
            return .accentColor
        case .assistant:
            return Color(nsColor: .controlBackgroundColor)
        case .system:
            return Color(nsColor: .controlBackgroundColor).opacity(0.5)
        }
    }

    private var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: message.timestamp)
    }
}

// MARK: - Copy Button

private struct CopyButton: View {
    let text: String
    @State private var copied = false

    var body: some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            withAnimation { copied = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                withAnimation { copied = false }
            }
        } label: {
            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                .font(.system(size: 10))
                .foregroundColor(copied ? .green : .secondary)
        }
        .buttonStyle(.plain)
        .help("复制代码")
    }
}

// MARK: - Compact Theme for menu bar popup

extension MarkdownUI.Theme {
    static let compact = Theme()
        .text {
            FontSize(13)
        }
        // Inline code: monospaced + subtle background
        .code {
            FontFamilyVariant(.monospaced)
            FontSize(.em(0.875))
            BackgroundColor(Color(nsColor: .controlColor).opacity(0.6))
        }
        .paragraph { configuration in
            configuration.label
                .relativeLineSpacing(.em(0.15))
                .markdownMargin(top: 0, bottom: 6)
        }
        .heading1 { configuration in
            configuration.label
                .markdownMargin(top: 12, bottom: 6)
                .markdownTextStyle {
                    FontSize(18)
                    FontWeight(.bold)
                }
        }
        .heading2 { configuration in
            configuration.label
                .markdownMargin(top: 10, bottom: 4)
                .markdownTextStyle {
                    FontSize(16)
                    FontWeight(.semibold)
                }
        }
        .heading3 { configuration in
            configuration.label
                .markdownMargin(top: 8, bottom: 4)
                .markdownTextStyle {
                    FontSize(14)
                    FontWeight(.semibold)
                }
        }
        // Code block: language label + copy button + horizontal scroll
        .codeBlock { configuration in
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    if let lang = configuration.language, !lang.isEmpty {
                        Text(lang.lowercased())
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.secondary)
                    } else {
                        Text("code")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary.opacity(0.5))
                    }
                    Spacer()
                    CopyButton(text: configuration.content)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color(nsColor: .controlBackgroundColor))

                Divider().opacity(0.4)

                ScrollView(.horizontal, showsIndicators: false) {
                    configuration.label
                        .relativeLineSpacing(.em(0.1))
                        .markdownTextStyle {
                            FontSize(11)
                            FontFamilyVariant(.monospaced)
                        }
                        .padding(10)
                        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                }
            }
            .background(Color(nsColor: .textBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 0.5)
            )
            .markdownMargin(top: 4, bottom: 8)
        }
        .blockquote { configuration in
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color.accentColor.opacity(0.5))
                    .frame(width: 3)
                configuration.label
                    .markdownTextStyle {
                        FontSize(12)
                        ForegroundColor(.secondary)
                    }
                    .padding(.leading, 8)
                    .padding(.vertical, 2)
            }
            .markdownMargin(top: 4, bottom: 4)
        }
        .listItem { configuration in
            configuration.label
                .markdownMargin(top: 2, bottom: 2)
        }
        // Table: wrap in horizontal scroll for narrow menu bar width
        .table { (configuration: BlockConfiguration) in
            ScrollView(.horizontal, showsIndicators: false) {
                configuration.label
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 0.5)
            )
            .markdownMargin(top: 4, bottom: 8)
        }
        .tableCell { configuration in
            configuration.label
                .padding(.vertical, 5)
                .padding(.horizontal, 8)
        }
}
