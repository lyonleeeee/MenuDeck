import Cocoa

// MARK: - 面板（可成为 key，ESC 关闭）

final class KeyPanel: NSPanel {
    var onCancel: (() -> Void)?
    var onKeyDown: ((NSEvent) -> Bool)?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { onCancel?() }
    override func keyDown(with event: NSEvent) {
        if let handler = onKeyDown, handler(event) { return }
        if event.keyCode == 53 { onCancel?(); return }
        super.keyDown(with: event)
    }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

// MARK: - 单个格子

final class AppItemView: NSView {
    private let iconView = NSImageView()
    private let nameLabel = NSTextField(wrappingLabelWithString: "")
    private let winBadge = NSTextField(labelWithString: "")
    private let scrBadge = NSTextField(labelWithString: "")

    var entry: AppEntry?
    var onClick: ((AppEntry) -> Void)?
    private var hovered = false { didSet { needsDisplay = true } }
    var keyboardSelected = false { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        iconView.imageScaling = .scaleProportionallyUpOrDown
        for f in [winBadge, scrBadge] {
            f.isBezeled = false
            f.isEditable = false
            f.isSelectable = false
            f.drawsBackground = false
            f.alignment = .center
        }
        nameLabel.alignment = .center
        nameLabel.textColor = .labelColor
        nameLabel.isBezeled = false
        nameLabel.isEditable = false
        nameLabel.drawsBackground = false
        winBadge.font = .monospacedDigitSystemFont(ofSize: 9, weight: .medium)
        winBadge.textColor = .secondaryLabelColor
        winBadge.wantsLayer = true
        winBadge.layer?.cornerRadius = 4
        winBadge.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.10).cgColor
        scrBadge.font = .monospacedDigitSystemFont(ofSize: 8.5, weight: .regular)
        scrBadge.textColor = .tertiaryLabelColor
        addSubview(iconView)
        addSubview(nameLabel)
        addSubview(winBadge)
        addSubview(scrBadge)

        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(entry: AppEntry, size: CGSize, iconSize: CGFloat, large: Bool) {
        self.entry = entry
        let s = Settings.shared
        iconView.image = entry.icon
        iconView.alphaValue = (s.fadeOffDesktop && entry.offDesktop) ? 0.5 : 1.0
        nameLabel.stringValue = entry.name
        nameLabel.textColor = (s.fadeOffDesktop && entry.offDesktop) ? .tertiaryLabelColor : .labelColor
        let nameSize: CGFloat = large ? 12.5 : max(10, min(12, iconSize * 0.28))
        nameLabel.font = .systemFont(ofSize: nameSize, weight: entry.isFrontmost ? .semibold : .regular)
        nameLabel.maximumNumberOfLines = large ? 2 : 1
        nameLabel.cell?.wraps = large
        nameLabel.cell?.isScrollable = false

        let iconY: CGFloat = 6
        iconView.frame = NSRect(x: (size.width - iconSize) / 2, y: iconY, width: iconSize, height: iconSize)
        let labelH: CGFloat = large ? nameSize * 2.6 : nameSize + 4
        nameLabel.frame = NSRect(x: 2, y: iconY + iconSize + 6, width: size.width - 4, height: labelH)

        let style = s.style
        let showWin = s.showWindowCount && entry.windowCount > 1
        let showScr = s.showScreenNumber && entry.offDesktop && entry.screenIndex != nil

        winBadge.isHidden = true
        scrBadge.isHidden = true
        winBadge.stringValue = ""
        scrBadge.stringValue = ""

        if showWin {
            winBadge.stringValue = "\(entry.windowCount)"
            winBadge.sizeToFit()
            winBadge.frame.size = NSSize(width: max(winBadge.frame.width + 4, 12), height: 12)
            winBadge.isHidden = false
        }
        if showScr, let scr = entry.screenIndex {
            scrBadge.stringValue = "\(scr + 1)"
            scrBadge.sizeToFit()
            scrBadge.frame.size.height = 10
            scrBadge.isHidden = false
        }

        switch style {
        case .singleBadge:
            if showWin {
                winBadge.frame.origin = NSPoint(x: size.width - winBadge.frame.width - 3, y: 2)
                scrBadge.isHidden = true
            } else if showScr {
                winBadge.stringValue = scrBadge.stringValue
                winBadge.sizeToFit()
                winBadge.frame.size = NSSize(width: max(winBadge.frame.width + 4, 12), height: 12)
                winBadge.frame.origin = NSPoint(x: size.width - winBadge.frame.width - 3, y: 2)
                winBadge.isHidden = false
                scrBadge.isHidden = true
            }
        case .dualBadge:
            winBadge.frame.origin = NSPoint(x: size.width - winBadge.frame.width - 3, y: 2)
            scrBadge.frame.origin = NSPoint(x: size.width - scrBadge.frame.width - 4, y: size.height - 12)
        case .grouped:
            winBadge.isHidden = true
            scrBadge.isHidden = true
        }
        // VoiceOver：读出名字、窗口数、位置状态
        var parts: [String] = [entry.name]
        if entry.windowCount > 1 { parts.append("\(entry.windowCount) 个窗口") }
        if entry.isFrontmost { parts.append("当前前台") }
        if entry.offDesktop { parts.append("不在当前桌面") }
        if entry.isHidden { parts.append("已隐藏") }
        setAccessibilityLabel(parts.joined(separator: "，"))
        setAccessibilityHelp("按下切换到该 App")
        needsDisplay = true
    }

    override func accessibilityPerformPress() -> Bool {
        guard let e = entry else { return false }
        onClick?(e)
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        let isFront = entry?.isFrontmost ?? false
        if isFront || hovered {
            let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 14, yRadius: 14)
            NSColor.labelColor.withAlphaComponent(hovered ? 0.13 : 0.07).setFill()
            path.fill()
        }
        if keyboardSelected {
            let ring = NSBezierPath(roundedRect: bounds.insetBy(dx: 1.5, dy: 1.5), xRadius: 14, yRadius: 14)
            NSColor.controlAccentColor.setStroke()
            ring.lineWidth = 2.5
            ring.stroke()
        }
        super.draw(dirtyRect)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds,
                                       options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) { hovered = true }
    override func mouseExited(with event: NSEvent) { hovered = false }
    override func mouseUp(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if bounds.contains(point), let e = entry { onClick?(e) }
    }
    override func rightMouseDown(with event: NSEvent) {
        if let m = menu { NSMenu.popUpContextMenu(m, with: event, for: self) }
    }
}

// MARK: - 面板控制器

final class PanelController {
    let panel: KeyPanel
    private let effect = NSVisualEffectView()
    private let scroll = NSScrollView()
    private let container = FlippedView()
    private let closeButton = NSButton()
    private var itemViews: [AppItemView] = []
    private var outsideMonitor: Any?
    private var keyMonitor: Any?
    private var entries: [AppEntry] = []
    private var largeMode = false
    private var openedByHotKey = false
    private var selectedIndex = -1

    var statusButton: (() -> NSStatusBarButton?)?

    private struct Geometry {
        var iconSize: CGFloat
        var itemW: CGFloat
        var itemH: CGFloat
        var pad: CGFloat
        var gap: CGFloat
        var cols: Int
        var width: CGFloat
        var maxRows: Int
        var topArea: CGFloat
        var height: CGFloat
    }
    private var geo = Geometry(iconSize: 36, itemW: 64, itemH: 66, pad: 12, gap: 8,
                               cols: 4, width: 304, maxRows: 5, topArea: 28, height: 200)

    init() {
        panel = KeyPanel(contentRect: NSRect(x: 0, y: 0, width: 320, height: 200),
                         styleMask: [.borderless, .fullSizeContentView],
                         backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.level = .popUpMenu
        panel.hasShadow = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.becomesKeyOnlyIfNeeded = false
        panel.onCancel = { [weak self] in self?.hide() }

        effect.material = .popover
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 14
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 1
        effect.layer?.borderColor = NSColor.labelColor.withAlphaComponent(0.12).cgColor
        panel.contentView = effect

        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.documentView = container
        scroll.frame = effect.bounds
        effect.addSubview(scroll)

        closeButton.title = "✕"
        closeButton.bezelStyle = .inline
        closeButton.isBordered = false
        closeButton.font = .systemFont(ofSize: 11, weight: .semibold)
        closeButton.contentTintColor = .tertiaryLabelColor
        closeButton.target = self
        closeButton.action = #selector(closeTapped)
        closeButton.toolTip = "关闭（ESC）"
        closeButton.wantsLayer = true
        closeButton.layer?.cornerRadius = 9
        closeButton.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.07).cgColor
        closeButton.autoresizingMask = [.minYMargin]
        effect.addSubview(closeButton)

    }

    @objc private func closeTapped() { hide() }

    var isVisible: Bool { panel.isVisible }

    func toggle(fromHotKey: Bool) {
        if panel.isVisible { hide() } else { show(fromHotKey: fromHotKey) }
    }

    func show(fromHotKey: Bool) {
        openedByHotKey = fromHotKey
        largeMode = fromHotKey && Settings.shared.hotKeyLargePanel
        effect.material = largeMode ? .hudWindow : .popover
        effect.layer?.cornerRadius = largeMode ? 22 : 14
        reload()
        layoutPanel(center: fromHotKey)
        if #available(macOS 14.0, *) { NSApp.activate() } else { NSApp.activate(ignoringOtherApps: true) }
        panel.makeKeyAndOrderFront(nil)
        panel.onKeyDown = { [weak self] ev in self?.handleKey(ev) ?? false }
        installMonitors()
    }

    func refreshIfVisible() {
        guard panel.isVisible else { return }
        reload()
        layoutPanel(center: openedByHotKey)   // 保持原来的打开方式，避免位置跳变
    }

    func hide() {
        panel.orderOut(nil)
        removeMonitors()
    }

    // MARK: 几何

    private func computeGeometry() -> Geometry {
        let s = Settings.shared
        let screen = NSScreen.screens.first { NSRectToCGRect($0.frame).contains(NSEvent.mouseLocation) } ?? NSScreen.main!
        let vf = screen.visibleFrame
        if largeMode {
            let width = vf.width * 0.57
            let height = vf.height * 0.62
            let pad: CGFloat = 30
            let iconSize = max(48, min(72, vf.width * 0.042))
            let itemW = iconSize + 49
            let itemH = iconSize + 46
            let gap: CGFloat = 20
            let cols = max(4, Int((width - 2 * pad) / itemW))
            let topArea = pad + 22
            return Geometry(iconSize: iconSize, itemW: itemW, itemH: itemH, pad: pad, gap: gap,
                            cols: cols, width: width, maxRows: 99, topArea: topArea, height: height)
        }
        let iconSize = s.iconSize
        let itemW = iconSize + 28
        let itemH = iconSize + 32
        let pad: CGFloat = 12
        let gap: CGFloat = 8
        let cols = s.columns
        let width = 2 * pad + CGFloat(cols) * itemW + CGFloat(cols - 1) * gap
        let topArea: CGFloat = pad + 14
        let maxH = topArea + CGFloat(s.maxRows) * itemH + CGFloat(max(0, s.maxRows - 1)) * gap + pad
        return Geometry(iconSize: iconSize, itemW: itemW, itemH: itemH, pad: pad, gap: gap,
                        cols: cols, width: width, maxRows: s.maxRows, topArea: topArea, height: maxH)
    }

    // MARK: 数据与布局

    func reload() {
        entries = AppCatalog.shared.snapshot()
        geo = computeGeometry()
        rebuildItems()
    }

    private func rebuildItems() {
        container.subviews.forEach { $0.removeFromSuperview() }
        itemViews.removeAll()

        let s = Settings.shared
        let g = geo
        let avail = g.width - 2 * g.pad

        var groups: [(String?, [AppEntry])] = []
        let screenSet = Set(entries.compactMap { $0.screenIndex })
        if s.style == .grouped && screenSet.count > 1 {
            for idx in screenSet.sorted() {
                groups.append(("屏幕 \(idx + 1)", entries.filter { $0.screenIndex == idx }))
            }
            let rest = entries.filter { $0.screenIndex == nil }
            if !rest.isEmpty { groups.append(("其它", rest)) }
        } else {
            groups.append((nil, entries))
        }

        var y: CGFloat = 6
        let headerH: CGFloat = largeMode ? 20 : 15

        for (title, groupEntries) in groups {
            if let t = title {
                let lbl = NSTextField(labelWithString: t)
                lbl.font = .systemFont(ofSize: largeMode ? 11 : 9.5, weight: .medium)
                lbl.textColor = .secondaryLabelColor
                lbl.frame = NSRect(x: g.pad + 2, y: y, width: avail, height: headerH)
                container.addSubview(lbl)
                y += headerH
            }
            var row: [AppEntry] = []
            for e in groupEntries {
                row.append(e)
                if row.count == g.cols {
                    y = placeRow(row, y: y, g: g, avail: avail)
                    row = []
                }
            }
            if !row.isEmpty { y = placeRow(row, y: y, g: g, avail: avail) }
        }

        selectedIndex = -1

        if entries.isEmpty {
            let lbl = NSTextField(labelWithString: "没有正在运行的 App")
            lbl.font = .systemFont(ofSize: 12)
            lbl.textColor = .secondaryLabelColor
            lbl.alignment = .center
            lbl.frame = NSRect(x: g.pad, y: y + 24, width: avail, height: 20)
            container.addSubview(lbl)
            y += 60
        }

        let contentH = max(y + g.pad - g.gap, g.pad * 2 + g.itemH)
        container.frame = NSRect(x: 0, y: 0, width: g.width, height: contentH)

        let panelH = largeMode ? g.height : min(contentH + g.topArea, g.height)
        panel.setContentSize(NSSize(width: g.width, height: panelH))
        layoutChrome(panelH: panelH, g: g)

        let scrollH = largeMode ? panelH - g.topArea : panelH
        scroll.frame = NSRect(x: 0, y: 0, width: g.width, height: max(0, scrollH))
        container.setFrameSize(NSSize(width: g.width, height: max(contentH, scrollH)))
    }

    private func layoutChrome(panelH: CGFloat, g: Geometry) {
        closeButton.frame = NSRect(x: largeMode ? g.pad : 12,
                                   y: panelH - (largeMode ? g.pad : 26),
                                   width: 18, height: 18)
    }

    private func placeRow(_ row: [AppEntry], y: CGFloat, g: Geometry, avail: CGFloat) -> CGFloat {
        let rowW = CGFloat(row.count) * g.itemW + CGFloat(max(0, row.count - 1)) * g.gap
        var x = g.pad
        if largeMode { x = g.pad + max(0, (avail - rowW) / 2) }
        for e in row {
            let v = AppItemView(frame: NSRect(x: x, y: y, width: g.itemW, height: g.itemH))
            v.configure(entry: e, size: CGSize(width: g.itemW, height: g.itemH), iconSize: g.iconSize, large: largeMode)
            v.onClick = { [weak self] entry in self?.activate(entry) }
            v.menu = contextMenu(for: e)
            container.addSubview(v)
            itemViews.append(v)
            x += g.itemW + g.gap
        }
        return y + g.itemH + g.gap
    }

    // MARK: 键盘导航（方向键 / Enter / 数字键 / Tab）

    private func handleKey(_ ev: NSEvent) -> Bool {
        let mods = ev.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if mods.isEmpty, let chars = ev.charactersIgnoringModifiers, let n = Int(chars), n >= 1, n <= 9 {
            let idx = n - 1
            if idx < itemViews.count { activateView(itemViews[idx]); return true }
            return false
        }
        let cols = max(1, geo.cols)
        switch ev.keyCode {
        case 123: moveSelection(-1); return true       // ←
        case 124: moveSelection(1); return true        // →
        case 125: moveSelection(cols); return true     // ↓
        case 126: moveSelection(-cols); return true    // ↑
        case 36, 76:                                   // Enter / 小键盘 Enter
            if selectedIndex >= 0 && selectedIndex < itemViews.count {
                activateView(itemViews[selectedIndex])
            }
            return true
        case 48:                                       // Tab / Shift-Tab
            moveSelection(mods.contains(.shift) ? -1 : 1)
            return true
        default:
            return false
        }
    }

    private func moveSelection(_ delta: Int) {
        guard !itemViews.isEmpty else { return }
        var idx = selectedIndex
        if idx < 0 { idx = delta > 0 ? -1 : itemViews.count }
        idx = max(0, min(itemViews.count - 1, idx + delta))
        selectedIndex = idx
        for (i, v) in itemViews.enumerated() { v.keyboardSelected = (i == idx) }
    }

    private func activateView(_ v: AppItemView) {
        guard let e = v.entry else { return }
        activate(e)
    }

    private func layoutPanel(center: Bool) {
        let size = panel.frame.size
        let mouseScreen = NSScreen.screens.first { NSRectToCGRect($0.frame).contains(NSEvent.mouseLocation) } ?? NSScreen.main!
        var origin: NSPoint
        if center {
            let vf = mouseScreen.visibleFrame
            origin = NSPoint(x: vf.midX - size.width / 2, y: vf.midY - size.height / 2)
        } else if let btn = statusButton?(), let win = btn.window {
            let rect = win.convertToScreen(btn.convert(btn.bounds, to: nil))
            let screen = win.screen ?? NSScreen.main!
            let vf = screen.visibleFrame
            var x = rect.midX - size.width / 2
            var y = rect.minY - size.height - 5
            if x < vf.minX + 6 { x = vf.minX + 6 }
            if x + size.width > vf.maxX - 6 { x = vf.maxX - size.width - 6 }
            if y < vf.minY + 6 { y = rect.maxY + 5 }
            origin = NSPoint(x: x, y: y)
        } else {
            let vf = mouseScreen.visibleFrame
            origin = NSPoint(x: vf.midX - size.width / 2, y: vf.midY - size.height / 2)
        }
        panel.setFrameOrigin(origin)
    }

    // MARK: 动作

    private func activate(_ entry: AppEntry) {
        if entry.pid > 0, let app = NSRunningApplication(processIdentifier: entry.pid) {
            if app.isHidden { app.unhide() }
            if #available(macOS 14.0, *) { app.activate() } else { app.activate(options: [.activateIgnoringOtherApps, .activateAllWindows]) }
        } else if let running = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == entry.bundleID }) {
            if #available(macOS 14.0, *) { running.activate() } else { running.activate(options: [.activateIgnoringOtherApps, .activateAllWindows]) }
        } else if let url = entry.bundleURL {
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, _ in }
        }
        hide()
    }

    private func contextMenu(for entry: AppEntry) -> NSMenu {
        let menu = NSMenu()
        let show = NSMenuItem(title: "显示所有窗口", action: #selector(menuShowAll(_:)), keyEquivalent: "")
        show.target = self
        show.representedObject = entry
        menu.addItem(show)

        let hideItem = NSMenuItem(title: "隐藏", action: #selector(menuHide(_:)), keyEquivalent: "")
        hideItem.target = self
        hideItem.representedObject = entry
        menu.addItem(hideItem)

        menu.addItem(.separator())

        let reveal = NSMenuItem(title: "在访达中显示", action: #selector(menuReveal(_:)), keyEquivalent: "")
        reveal.target = self
        reveal.representedObject = entry
        menu.addItem(reveal)
        return menu
    }

    @objc private func menuShowAll(_ sender: NSMenuItem) {
        guard let e = sender.representedObject as? AppEntry else { return }
        activate(e)
    }

    @objc private func menuHide(_ sender: NSMenuItem) {
        guard let e = sender.representedObject as? AppEntry else { return }
        if let app = NSRunningApplication(processIdentifier: e.pid) { app.hide() }
        else if let running = NSWorkspace.shared.runningApplications.first(where: { $0.bundleIdentifier == e.bundleID }) { running.hide() }
        hide()
    }

    @objc private func menuReveal(_ sender: NSMenuItem) {
        guard let e = sender.representedObject as? AppEntry, let url = e.bundleURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
        hide()
    }

    // MARK: 监听

    private func installMonitors() {
        removeMonitors()
        // 大面板：点外面一律关闭（启动台行为）；紧凑面板：按设置
        if largeMode || Settings.shared.closeOnOutsideClick {
            outsideMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
                self?.hide()
            }
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] ev in
            if ev.keyCode == 53 { self?.hide(); return nil }
            return ev
        }
    }

    private func removeMonitors() {
        if let m = outsideMonitor { NSEvent.removeMonitor(m); outsideMonitor = nil }
        if let k = keyMonitor { NSEvent.removeMonitor(k); keyMonitor = nil }
    }
}
