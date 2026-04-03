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

// MARK: - Compact Theme for menu bar popup

extension MarkdownUI.Theme {
    /// A compact theme suitable for menu bar popover width
    static let compact = Theme()
        .text {
            FontSize(13)
        }
        .code {
            FontSize(12)
            FontFamilyVariant(.monospaced)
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
        .codeBlock { configuration in
            configuration.label
                .markdownTextStyle {
                    FontSize(11)
                    FontFamilyVariant(.monospaced)
                }
                .padding(8)
                .background(Color(nsColor: .textBackgroundColor).opacity(0.5))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .markdownMargin(top: 4, bottom: 4)
        }
        .blockquote { configuration in
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.secondary.opacity(0.4))
                    .frame(width: 3)
                configuration.label
                    .markdownTextStyle {
                        FontSize(12)
                        ForegroundColor(.secondary)
                    }
                    .padding(.leading, 8)
            }
            .markdownMargin(top: 4, bottom: 4)
        }
        .listItem { configuration in
            configuration.label
                .markdownMargin(top: 2, bottom: 2)
        }
}
