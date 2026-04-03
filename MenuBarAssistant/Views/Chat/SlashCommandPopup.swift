import SwiftUI

/// 斜杠命令候选弹出视图 — 显示在输入框上方
struct SlashCommandPopup: View {
    let commands: [SlashCommand]
    let selectedIndex: Int
    let onSelect: (SlashCommand) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 标题
            HStack {
                Image(systemName: "sparkles")
                    .font(.system(size: 10))
                    .foregroundColor(.accentColor)
                Text("技能")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer()
                Text("↑↓ 选择  ↩ 确认  esc 关闭")
                    .font(.system(size: 9))
                    .foregroundColor(.secondary.opacity(0.6))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)

            Divider()

            // 命令列表
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(commands.enumerated()), id: \.element.id) { index, cmd in
                        commandRow(cmd, isSelected: index == selectedIndex)
                            .onTapGesture { onSelect(cmd) }
                    }
                }
            }
            .frame(maxHeight: 160) // 最多约5行
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .shadow(color: .black.opacity(0.15), radius: 8, y: -2)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.secondary.opacity(0.15), lineWidth: 0.5)
        )
    }

    private func commandRow(_ cmd: SlashCommand, isSelected: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: cmd.icon)
                .font(.system(size: 13))
                .foregroundColor(isSelected ? .accentColor : .secondary)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 1) {
                Text("/\(cmd.name)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.primary)
                Text(cmd.description)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        .contentShape(Rectangle())
    }
}
