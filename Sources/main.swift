import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let panelController = PanelController()
    private var settingsWC: SettingsWindowController?
    private let statusMenu = NSMenu()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        if CommandLine.arguments.contains("--show") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                self?.panelController.show(fromHotKey: true)
            }
        }
        if let i = CommandLine.arguments.firstIndex(of: "--stress"), i + 1 < CommandLine.arguments.count {
            let n = Int(CommandLine.arguments[i + 1]) ?? 20
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                guard let self = self else { return }
                let t0 = CFAbsoluteTimeGetCurrent()
                for k in 0..<n {
                    self.panelController.show(fromHotKey: k % 2 == 0)
                    self.panelController.hide()
                }
                let ms = (CFAbsoluteTimeGetCurrent() - t0) / Double(n) * 1000
                print(String(format: "开关一次平均 = %.2f ms (n=%d)", ms, n))
                print("footprint = \(Self.memoryMB()) MB")
                exit(0)
            }
        }
        if CommandLine.arguments.contains("--show-compact") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                self?.panelController.show(fromHotKey: false)
            }
        }
        if CommandLine.arguments.contains("--settings-about") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                self?.openSettingsAbout()
            }
        }
        if CommandLine.arguments.contains("--settings") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                self?.openSettings()
            }
        }
        Settings.shared.applyTheme()
        setupStatusItem()
        setupStatusMenu()

        panelController.statusButton = { [weak self] in self?.statusItem.button }
        HotKeyManager.shared.onTrigger = { [weak self] in
            self?.panelController.toggle(fromHotKey: true)
        }
        applyHotKey()

        NSWorkspace.shared.notificationCenter.addObserver(self,
            selector: #selector(appDidActivate(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)

        NotificationCenter.default.addObserver(forName: .menuBoxSettingsChanged, object: nil, queue: .main) { [weak self] _ in
            self?.applyHotKey()
            self?.panelController.refreshIfVisible()
        }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        // 与 App 图标呼应的「叠卡片」模板图标（36px 资源按 18pt 渲染，Retina 清晰）；
        // 资源缺失时退回系统 2×2 网格符号。
        if let url = Bundle.main.url(forResource: "icon_menubar", withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            img.size = NSSize(width: 18, height: 18)
            img.isTemplate = true
            button.image = img
        } else if let symbol = NSImage(systemSymbolName: "square.grid.2x2.fill", accessibilityDescription: "MenuDeck") {
            button.image = symbol
        }
        button.toolTip = "MenuDeck — 所有在跑的 App"
        button.target = self
        button.action = #selector(statusItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func setupStatusMenu() {
        statusMenu.removeAllItems()

        let styleRoot = NSMenuItem(title: "显示样式", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for st in [DisplayStyle.singleBadge, .dualBadge, .grouped] {
            let item = NSMenuItem(title: st.title, action: #selector(pickStyle(_:)), keyEquivalent: "")
            item.target = self
            item.tag = st.rawValue
            item.state = (Settings.shared.style == st) ? .on : .off
            sub.addItem(item)
        }
        styleRoot.submenu = sub
        statusMenu.addItem(styleRoot)

        let settings = NSMenuItem(title: "设置…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        statusMenu.addItem(settings)

        let update = NSMenuItem(title: "检查更新…", action: #selector(checkUpdates), keyEquivalent: "")
        update.target = self
        statusMenu.addItem(update)

        let repo = NSMenuItem(title: "GitHub 仓库", action: #selector(openRepo), keyEquivalent: "")
        repo.target = self
        statusMenu.addItem(repo)
        statusMenu.addItem(.separator())

        let about = NSMenuItem(title: "关于 MenuDeck", action: #selector(openSettings), keyEquivalent: "")
        about.target = self
        statusMenu.addItem(about)

        let quit = NSMenuItem(title: "退出 MenuDeck", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        statusMenu.addItem(quit)
    }

    @objc private func statusItemClicked(_ sender: Any?) {
        if let e = NSApp.currentEvent, e.type == .rightMouseUp || e.modifierFlags.contains(.control) {
            if let button = statusItem.button { NSMenu.popUpContextMenu(statusMenu, with: e, for: button) }
        } else {
            panelController.toggle(fromHotKey: false)
        }
    }

    @objc private func pickStyle(_ sender: NSMenuItem) {
        Settings.shared.style = DisplayStyle(rawValue: sender.tag) ?? .grouped
        setupStatusMenu()
        panelController.refreshIfVisible()
    }

    @objc private func openSettings() {
        if settingsWC == nil { settingsWC = SettingsWindowController() }
        settingsWC?.present()
    }

    func openSettingsAbout() {
        if settingsWC == nil { settingsWC = SettingsWindowController() }
        settingsWC?.presentAbout()
    }

    @objc private func checkUpdates() {
        if let u = AppInfo.releasesURL { NSWorkspace.shared.open(u) }
    }

    @objc private func openRepo() {
        if let u = AppInfo.repoURL { NSWorkspace.shared.open(u) }
    }

    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func appDidActivate(_ note: Notification) {
        if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
            AppCatalog.shared.noteActivation(app)
        }
    }

    static func memoryMB() -> String {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<natural_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return "?" }
        return String(format: "%.1f", Double(info.resident_size) / 1024 / 1024)
    }

    private var lastHotKey: [UInt32]?

    private func applyHotKey() {
        let s = Settings.shared
        let combo = [s.hotKeyCode, s.hotKeyMods]
        if lastHotKey == combo { return }
        lastHotKey = combo
        HotKeyManager.shared.register(code: s.hotKeyCode, mods: s.hotKeyMods)
        updateStatusTooltip()
    }

    private func updateStatusTooltip() {
        let s = Settings.shared
        let combo = HotKeyManager.describe(code: s.hotKeyCode, mods: s.hotKeyMods)
        statusItem.button?.toolTip = HotKeyManager.shared.isRegistered
            ? "MenuDeck — 所有在跑的 App（\(combo)）"
            : "MenuDeck — 热键 \(combo) 被占用，请在设置里换一个"
    }
}

// MARK: - 入口

let arguments = CommandLine.arguments
let application = NSApplication.shared

if arguments.contains("--selftest") {
    Settings.shared.applyTheme()
    // 计时：连续 30 次枚举
    let t0 = CFAbsoluteTimeGetCurrent()
    var last: [AppEntry] = []
    for _ in 0..<30 { last = AppCatalog.shared.snapshot() }
    let ms = (CFAbsoluteTimeGetCurrent() - t0) / 30 * 1000
    print(String(format: "snapshot 单次平均 = %.2f ms", ms))
    let entries = last
    print("count=\(entries.count)")
    for e in entries {
        let scr = e.screenIndex.map { String($0 + 1) } ?? "-"
        print("  \(e.name) | \(e.bundleID) | windows=\(e.windowCount) onscreen=\(e.onScreenCount) screen=\(scr) offDesktop=\(e.offDesktop) front=\(e.isFrontmost)")
    }
    exit(0)
}

let delegate = AppDelegate()
application.delegate = delegate
application.run()
