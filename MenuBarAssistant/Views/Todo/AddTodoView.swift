import SwiftUI

struct AddTodoView: View {
    let onAdd: (String, TimeInterval?) -> Void

    @State private var title = ""
    @State private var selectedDuration: TimeInterval? = nil
    @FocusState private var isFocused: Bool

    private let durationOptions: [(String, TimeInterval?)] = [
        ("无", nil),
        ("15m", 15 * 60),
        ("30m", 30 * 60),
        ("1h", 60 * 60),
        ("2h", 120 * 60),
    ]

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "plus.circle")
                .font(.system(size: 14))
                .foregroundColor(.secondary)

            TextField("新建任务...", text: $title)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .focused($isFocused)
                .onSubmit(addTask)

            // 快捷时长选择
            Menu {
                ForEach(durationOptions, id: \.0) { option in
                    Button(action: { selectedDuration = option.1 }) {
                        HStack {
                            Text(option.0)
                            if selectedDuration == option.1 {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 2) {
                    Image(systemName: "clock")
                    if let dur = selectedDuration {
                        Text(formatDuration(dur))
                    }
                }
                .font(.system(size: 11))
                .foregroundColor(selectedDuration != nil ? .accentColor : .secondary)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    private func addTask() {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        onAdd(trimmed, selectedDuration)
        title = ""
        selectedDuration = nil
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        if mins < 60 { return "\(mins)m" }
        return "\(mins / 60)h"
    }
}
