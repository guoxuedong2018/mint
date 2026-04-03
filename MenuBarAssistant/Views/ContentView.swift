import SwiftUI

enum AppTab: String, CaseIterable {
    case chat = "对话"
    case todos = "待办"
}

enum AppPage {
    case main
    case settings
}

struct ContentView: View {
    @StateObject private var chatVM = ChatViewModel()
    @StateObject private var todoVM = TodoViewModel()
    @StateObject private var settingsService = SettingsService()

    @State private var selectedTab: AppTab = .chat
    @State private var currentPage: AppPage = .main

    var body: some View {
        ZStack {
            if currentPage == .main {
                mainView
                    .transition(.move(edge: .leading))
            }

            if currentPage == .settings {
                SettingsView(settingsService: settingsService) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        currentPage = .main
                    }
                }
                .transition(.move(edge: .trailing))
            }
        }
        .frame(minWidth: 320, maxWidth: 600, minHeight: 400, maxHeight: 900)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var mainView: some View {
        VStack(spacing: 0) {
            // 顶部导航栏
            titleBar
            Divider()

            switch selectedTab {
            case .chat:
                ChatView(
                    chatVM: chatVM,
                    todoVM: todoVM,
                    settingsService: settingsService
                )
            case .todos:
                TodoListView(todoVM: todoVM)
            }
        }
    }

    // MARK: - 标题栏

    private var titleBar: some View {
        HStack(spacing: 10) {
            Picker("", selection: $selectedTab) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 140)

            Spacer()

            if selectedTab == .chat && !chatVM.messages.isEmpty {
                Button(action: { chatVM.clearChat() }) {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("清除对话")
            }

            Button(action: {
                withAnimation(.easeInOut(duration: 0.2)) {
                    currentPage = .settings
                }
            }) {
                Image(systemName: "gearshape")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .help("设置")
        }
        .padding(.leading, 4)
        .padding(.trailing, 12)
        .padding(.vertical, 8)
    }
}

#Preview("主界面") {
    ContentView()
        .frame(width: 380, height: 560)
}
