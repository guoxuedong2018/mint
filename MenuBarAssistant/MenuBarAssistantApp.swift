import SwiftUI

@main
struct MenuBarAssistantApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // 不使用 MenuBarExtra，改由 AppDelegate 管理自定义面板
        Settings {
            EmptyView()
        }
    }
}

// MARK: - 自定义常驻面板

class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: - AppDelegate

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var panel: FloatingPanel!
    private var globalMonitor: Any?
    private var localMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupPanel()
        registerGlobalShortcut()

        // 隐藏 Dock 图标
        NSApp.setActivationPolicy(.accessory)
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let monitor = globalMonitor { NSEvent.removeMonitor(monitor) }
        if let monitor = localMonitor { NSEvent.removeMonitor(monitor) }
    }

    // MARK: - 菜单栏图标

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "brain.head.profile", accessibilityDescription: "AI助手")
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.target = self
        }
    }

    @objc private func statusItemClicked() {
        guard let event = NSApp.currentEvent else { togglePanel(); return }
        if event.type == .rightMouseUp {
            let menu = NSMenu()
            menu.addItem(NSMenuItem(title: "退出应用", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
            statusItem.menu = menu
            statusItem.button?.performClick(nil)
            // 用完立即清除，避免后续左键也弹菜单
            DispatchQueue.main.async { self.statusItem.menu = nil }
        } else {
            togglePanel()
        }
    }

    // MARK: - 常驻面板

    private func setupPanel() {
        let contentView = ContentView()

        panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 520),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = false
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .utilityWindow
        panel.isReleasedWhenClosed = false
        panel.backgroundColor = .windowBackgroundColor

        // 尺寸约束
        panel.minSize = NSSize(width: 320, height: 400)
        panel.maxSize = NSSize(width: 600, height: 900)

        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.standardWindowButton(.closeButton)?.target = self
        panel.standardWindowButton(.closeButton)?.action = #selector(handleCloseButton)
        panel.standardWindowButton(.miniaturizeButton)?.target = self
        panel.standardWindowButton(.miniaturizeButton)?.action = #selector(handleMinimizeButton)

        // 圆角
        panel.contentView?.wantsLayer = true
        panel.contentView?.layer?.cornerRadius = 12
        panel.contentView?.layer?.masksToBounds = true

        let hostingView = NSHostingView(rootView: contentView)
        panel.contentView = hostingView
    }

    @objc private func handleCloseButton() {
        hidePanel()
    }

    @objc private func handleMinimizeButton() {
        hidePanel()
    }

    @objc func togglePanel() {
        if panel.isVisible {
            hidePanel()
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        // 定位到菜单栏图标下方
        guard let button = statusItem.button,
              let buttonWindow = button.window else {
            panel.center()
            panel.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let buttonFrame = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let panelWidth = panel.frame.width
        let panelHeight = panel.frame.height
        let visibleFrame = buttonWindow.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? .zero

        let proposedX = buttonFrame.midX - panelWidth / 2
        let minX = visibleFrame.minX + 8
        let maxX = visibleFrame.maxX - panelWidth - 8
        let x = max(minX, min(proposedX, maxX))

        let proposedY = buttonFrame.minY - panelHeight - 4
        let minY = visibleFrame.minY + 8
        let y = max(minY, proposedY)

        panel.setFrameOrigin(NSPoint(x: x, y: y))
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func hidePanel() {
        panel.orderOut(nil)
    }

    // MARK: - 全局快捷键

    private func registerGlobalShortcut() {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyEvent(event)
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyEvent(event)
            return event
        }
    }

    private func handleKeyEvent(_ event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags == [.command, .shift] && event.keyCode == 49 {
            DispatchQueue.main.async { [weak self] in
                self?.togglePanel()
            }
        }
    }
}
