import Cocoa

final class SettingsWindowController: NSWindowController {
    private var sectionButtons: [NSButton] = []
    private let host = NSView()
    private var current = 0
    private var hotKeyRecorder: HotKeyRecorder?
    private var hotKeyWarning: NSTextField?

    convenience init() {
        let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 780, height: 580),
                           styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
                           backing: .buffered, defer: false)
        win.title = "MenuDeck 设置"
        win.titlebarAppearsTransparent = true
        win.isReleasedWhenClosed = false
        win.minSize = NSSize(width: 700, height: 500)
        win.setFrameAutosaveName("MenuDeckSettingsWindow")
        win.center()
        self.init(window: win)
        buildUI()
        show(section: 0)
    }

    private func buildUI() {
        guard let win = window, let content = win.contentView else { return }
        let sidebar = NSView(frame: NSRect(x: 0, y: 0, width: 172, height: content.bounds.height))
        sidebar.autoresizingMask = [.height]
        sidebar.wantsLayer = true
        sidebar.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.04).cgColor
        content.addSubview(sidebar)

        let titles = ["通用", "外观", "面板", "关于"]
        let glyphs = ["⚙", "◐", "▦", "ⓘ"]
        var y = content.bounds.height - 58
        for (i, t) in titles.enumerated() {
            let b = NSButton(title: "\(glyphs[i])  \(t)", target: self, action: #selector(sectionTapped(_:)))
            b.tag = i
            b.bezelStyle = .inline
            b.isBordered = false
            b.alignment = .left
            b.font = .systemFont(ofSize: 12.5)
            b.frame = NSRect(x: 10, y: y, width: 152, height: 26)
            b.autoresizingMask = [.minYMargin]
            sidebar.addSubview(b)
            sectionButtons.append(b)
            y -= 28
        }

        host.frame = NSRect(x: 172, y: 0, width: content.bounds.width - 172, height: content.bounds.height)
        host.autoresizingMask = [.width, .height]
        content.addSubview(host)
    }

    @objc private func sectionTapped(_ sender: NSButton) { show(section: sender.tag) }

    private func show(section: Int) {
        current = section
        for (i, b) in sectionButtons.enumerated() {
            b.contentTintColor = (i == section) ? .controlAccentColor : .secondaryLabelColor
            b.font = .systemFont(ofSize: 12.5, weight: i == section ? .semibold : .regular)
        }
        host.subviews.forEach { $0.removeFromSuperview() }
        hotKeyRecorder = nil
        let view: NSView
        switch section {
        case 0: view = buildGeneral()
        case 1: view = buildAppearance()
        case 2: view = buildPanelSection()
        default: view = buildAbout()
        }
        view.frame = host.bounds.insetBy(dx: 18, dy: 16)
        view.autoresizingMask = [.width, .height]
        host.addSubview(view)
    }

    // MARK: 通用

    private func buildGeneral() -> NSView {
        let s = Settings.shared
        let login = NSSwitch()
        login.state = LaunchAtLogin.isEnabled ? .on : .off
        login.target = self
        login.action = #selector(toggleLogin(_:))

        let recorder = HotKeyRecorder()
        recorder.bezelStyle = .rounded
        recorder.target = nil
        recorder.action = nil
        recorder.refreshTitle()
        recorder.onChange = { [weak self] code, mods in
            Settings.shared.hotKeyCode = code
            Settings.shared.hotKeyMods = mods
            recorder.refreshTitle()
            self?.refreshHotKeyWarning()
        }
        recorder.widthAnchor.constraint(equalToConstant: 120).isActive = true
        hotKeyRecorder = recorder

        let sort = NSSegmentedControl(labels: SortMode.allCasesSorted.map { $0.title },
                                      trackingMode: .selectOne,
                                      target: self, action: #selector(sortChanged(_:)))
        sort.selectedSegment = SortMode.allCasesSorted.firstIndex(of: s.sortMode) ?? 1

        let info = NSTextField(wrappingLabelWithString: "点图标 → 图标下方\n按热键 → 屏幕中央")
        info.font = .systemFont(ofSize: 10.5)
        info.textColor = .secondaryLabelColor

        let warn = NSTextField(wrappingLabelWithString: "")
        warn.font = .systemFont(ofSize: 10.5)
        warn.textColor = .systemRed
        warn.isHidden = true
        hotKeyWarning = warn

        return stack([
            sectionLabel("启动与激活"),
            row("开机自动启动", control: login),
            row("全局热键", control: recorder),
            warn,
            row("排序方式", control: sort),
            row("面板位置", control: info)
        ])
    }

    private func refreshHotKeyWarning() {
        guard let warn = hotKeyWarning else { return }
        let ok = HotKeyManager.shared.isRegistered
        warn.stringValue = ok ? "" : "这个组合键已被其它 App 占用，请换一个。"
        warn.isHidden = ok
    }

    @objc private func toggleLogin(_ sender: NSSwitch) {
        let want = sender.state == .on
        if !LaunchAtLogin.set(want) {
            sender.state = want ? .off : .on
            let alert = NSAlert()
            alert.messageText = "开机自启动设置失败"
            alert.informativeText = "请先把 MenuDeck.app 放进「应用程序」文件夹再试一次。"
            alert.runModal()
        }
    }

    @objc private func sortChanged(_ sender: NSSegmentedControl) {
        let list = SortMode.allCasesSorted
        if sender.selectedSegment >= 0 && sender.selectedSegment < list.count {
            Settings.shared.sortMode = list[sender.selectedSegment]
        }
    }

    // MARK: 外观

    private func buildAppearance() -> NSView {
        let s = Settings.shared
        let style = NSSegmentedControl(labels: [DisplayStyle.singleBadge.title, DisplayStyle.dualBadge.title, DisplayStyle.grouped.title],
                                       trackingMode: .selectOne,
                                       target: self, action: #selector(styleChanged(_:)))
        style.selectedSegment = s.style.rawValue

        let size = NSSlider(value: Double(s.iconSize), minValue: 24, maxValue: 64,
                            target: self, action: #selector(iconSizeChanged(_:)))
        size.widthAnchor.constraint(equalToConstant: 140).isActive = true
        size.isContinuous = true

        let cols = NSStepper()
        cols.minValue = 3
        cols.maxValue = 8
        cols.increment = 1
        cols.integerValue = s.columns
        cols.target = self
        cols.action = #selector(columnsChanged(_:))
        let colsLabel = NSTextField(labelWithString: "\(s.columns)")
        colsLabel.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        colsLabel.widthAnchor.constraint(equalToConstant: 18).isActive = true
        let colsBox = NSStackView(views: [colsLabel, cols])
        colsBox.orientation = .horizontal
        colsBox.spacing = 4

        let theme = NSSegmentedControl(labels: ["跟随系统", "浅色", "深色"], trackingMode: .selectOne,
                                       target: self, action: #selector(themeChanged(_:)))
        theme.selectedSegment = s.theme

        return stack([
            sectionLabel("显示样式"),
            row("角标信息", control: style, sub: "A 单角标 / B 双角标 / C 分组（默认）"),
            sectionLabel("尺寸"),
            row("图标大小", control: size, sub: "24 – 64 px"),
            row("列数", control: colsBox, sub: "3 – 8"),
            sectionLabel("主题"),
            row("外观", control: theme)
        ])
    }

    @objc private func styleChanged(_ sender: NSSegmentedControl) {
        Settings.shared.style = DisplayStyle(rawValue: sender.selectedSegment) ?? .grouped
    }
    @objc private func iconSizeChanged(_ sender: NSSlider) {
        Settings.shared.iconSize = CGFloat(sender.doubleValue)
    }
    @objc private func columnsChanged(_ sender: NSStepper) {
        Settings.shared.columns = sender.integerValue
        show(section: 1)
    }
    @objc private func themeChanged(_ sender: NSSegmentedControl) {
        Settings.shared.theme = sender.selectedSegment
        Settings.shared.applyTheme()
    }

    // MARK: 面板

    private func buildPanelSection() -> NSView {
        let s = Settings.shared
        func sw(_ on: Bool, _ action: Selector) -> NSSwitch {
            let c = NSSwitch()
            c.state = on ? .on : .off
            c.target = self
            c.action = action
            return c
        }
        let rows = NSStepper()
        rows.minValue = 2
        rows.maxValue = 12
        rows.integerValue = s.maxRows
        rows.target = self
        rows.action = #selector(maxRowsChanged(_:))
        let rowsLabel = NSTextField(labelWithString: "\(s.maxRows)")
        rowsLabel.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        rowsLabel.widthAnchor.constraint(equalToConstant: 18).isActive = true
        let rowsBox = NSStackView(views: [rowsLabel, rows])
        rowsBox.orientation = .horizontal
        rowsBox.spacing = 4

        return stack([
            sectionLabel("信息显示"),
            row("显示窗口数角标", control: sw(s.showWindowCount, #selector(toggleWindowCount(_:)))),
            row("淡化「不在当前桌面」", control: sw(s.fadeOffDesktop, #selector(toggleFade(_:)))),
            row("显示屏号（多屏时）", control: sw(s.showScreenNumber, #selector(toggleScreenNumber(_:)))),
            row("显示菜单栏 App", control: sw(s.includeAccessory, #selector(toggleAccessory(_:))), sub: "默认关：只看有窗口的常规 App"),
            sectionLabel("布局与关闭"),
            row("热键打开时用大面板", control: sw(s.hotKeyLargePanel, #selector(toggleLargePanel(_:))), sub: "启动台式铺满，图标更大"),
            row("最多显示行数", control: rowsBox, sub: "紧凑面板超出后滚动"),
            row("点面板外面关闭", control: sw(s.closeOnOutsideClick, #selector(toggleOutside(_:))), sub: "关闭方式：ESC、再按一次热键")
        ])
    }

    @objc private func toggleWindowCount(_ s: NSSwitch) { Settings.shared.showWindowCount = s.state == .on }
    @objc private func toggleFade(_ s: NSSwitch) { Settings.shared.fadeOffDesktop = s.state == .on }
    @objc private func toggleScreenNumber(_ s: NSSwitch) { Settings.shared.showScreenNumber = s.state == .on }
    @objc private func toggleAccessory(_ s: NSSwitch) { Settings.shared.includeAccessory = s.state == .on }
    @objc private func toggleOutside(_ s: NSSwitch) { Settings.shared.closeOnOutsideClick = s.state == .on }
    @objc private func toggleLargePanel(_ s: NSSwitch) { Settings.shared.hotKeyLargePanel = s.state == .on }
    @objc private func maxRowsChanged(_ s: NSStepper) {
        Settings.shared.maxRows = s.integerValue
        show(section: 2)
    }

    // MARK: 关于

    private func buildAbout() -> NSView {
        let reset = NSButton(title: "恢复默认设置", target: self, action: #selector(resetSettings(_:)))
        reset.bezelStyle = .rounded
        let quit = NSButton(title: "退出 MenuDeck", target: self, action: #selector(quitApp(_:)))
        quit.bezelStyle = .rounded
        let check = NSButton(title: "检查更新", target: self, action: #selector(checkUpdates(_:)))
        check.bezelStyle = .rounded
        let repo = NSButton(title: "GitHub 仓库", target: self, action: #selector(openRepo(_:)))
        repo.bezelStyle = .rounded
        let links = NSStackView(views: [check, repo])
        links.orientation = .horizontal
        links.spacing = 8
        let info = NSTextField(wrappingLabelWithString: "点一下看到本机所有在跑的 App（跨 Space、跨屏）。\n有窗口的项点击即切换；右键可显示所有窗口 / 隐藏 / 在访达中显示。")
        info.font = .systemFont(ofSize: 11)
        info.textColor = .secondaryLabelColor
        return stack([
            sectionLabel("MenuDeck"),
            row("版本", control: NSTextField(labelWithString: AppInfo.versionText)),
            row("说明", control: info),
            row("更新与源码", control: links),
            row("重置", control: reset),
            row("退出", control: quit)
        ])
    }

    @objc private func resetSettings(_ sender: Any) {
        Settings.shared.resetAll()
        Settings.shared.applyTheme()
        show(section: current)
    }

    @objc private func quitApp(_ sender: Any) { NSApp.terminate(nil) }

    @objc private func checkUpdates(_ sender: Any) {
        if let u = AppInfo.releasesURL { NSWorkspace.shared.open(u) }
    }

    @objc private func openRepo(_ sender: Any) {
        if let u = AppInfo.repoURL { NSWorkspace.shared.open(u) }
    }

    // MARK: 构建辅助

    private func sectionLabel(_ t: String) -> NSView {
        let l = NSTextField(labelWithString: t)
        l.font = .systemFont(ofSize: 10.5, weight: .semibold)
        l.textColor = .secondaryLabelColor
        let wrap = NSStackView(views: [l])
        wrap.orientation = .horizontal
        wrap.edgeInsets = NSEdgeInsets(top: 8, left: 0, bottom: 2, right: 0)
        return wrap
    }

    private func row(_ title: String, control: NSView, sub: String? = nil) -> NSView {
        let t = NSTextField(labelWithString: title)
        t.font = .systemFont(ofSize: 12)
        let left = NSStackView()
        left.orientation = .vertical
        left.alignment = .leading
        left.spacing = 1
        left.addArrangedSubview(t)
        if let s = sub {
            let l = NSTextField(labelWithString: s)
            l.font = .systemFont(ofSize: 10)
            l.textColor = .tertiaryLabelColor
            left.addArrangedSubview(l)
        }
        let r = NSStackView(views: [left, NSView(), control])
        r.orientation = .horizontal
        r.alignment = .centerY
        r.spacing = 8
        r.edgeInsets = NSEdgeInsets(top: 6, left: 0, bottom: 6, right: 0)
        return r
    }

    private func stack(_ views: [NSView]) -> NSView {
        let s = NSStackView(views: views)
        s.orientation = .vertical
        s.alignment = .leading
        s.spacing = 0
        s.translatesAutoresizingMaskIntoConstraints = false
        let holder = NSView()
        holder.addSubview(s)
        NSLayoutConstraint.activate([
            s.topAnchor.constraint(equalTo: holder.topAnchor),
            s.leadingAnchor.constraint(equalTo: holder.leadingAnchor),
            s.trailingAnchor.constraint(equalTo: holder.trailingAnchor)
        ])
        for v in views where v is NSStackView {
            v.widthAnchor.constraint(equalTo: s.widthAnchor).isActive = true
        }
        return holder
    }

    func presentAbout() {
        present()
        show(section: 3)
    }

    func present() {
        guard let win = window else { return }
        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
        win.orderFrontRegardless()
    }
}

extension SortMode {
    static var allCasesSorted: [SortMode] { [.alphabetical, .recent, .frontFirst] }
}
