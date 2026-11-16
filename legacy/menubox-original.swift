//  MenuBox.swift
//  MenuBox — 菜单栏收纳盒 (自用最小版, AppKit)
//
//  形态: 菜单栏一个"收纳盒"图标; 点它弹出多排网格, 列出当前运行中的 app
//        (以及菜单栏可见性的 app), 点击任意 app 图标即激活到前台。
//  自用, 不发布。用 swiftc 编译, 不收真正把别 app 图标"拖进盒"的复杂私有机制,
//      改成"收纳盒=打开一个网格面板, 看到并切换到所有 app"。
//
//  依赖: 若要列出菜单栏图标需辅助功能权限(AXIsProcessTrusted)。
//  编译  : swiftc -O -o menubox menubox.swift  然后做成 .app

import Cocoa
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var panel: NSPanel?
    private var collection: NSCollectionView!
    private var apps: [RunningApp] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)  // 无 Dock 图标, 纯菜单栏

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        // 优先用自定义 PNG 图标(兼容浅色/深色菜单栏)，失败则回退 SF Symbol
        if let p = Bundle.main.path(forResource: "icon_menubar", ofType: "png"), let img = NSImage(contentsOfFile: p) {
            item.button?.image = img
        } else {
            item.button?.image = NSImage(systemSymbolName: "point.3.connected.trianglepath.dotted", accessibilityDescription: "MenuBox 收纳盒")
        }
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        statusItem = item
    }

    @objc private func togglePanel() {
        if panel?.isVisible == true {
            panel?.orderOut(nil)
            return
        }
        buildApps()
        showPanel()
    }

    /// 收集要展示的 app。优先列当前在前台 + 后台运行中有菜单栏的; 简化: 列出所有 running GUI apps。
    private func buildApps() {
        apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }  // 有 GUI 的常规 app
            .map { app in
                let name = app.localizedName ?? (app.bundleIdentifier ?? "?")
                let icon = app.icon ?? NSImage(systemSymbolName: "app", accessibilityDescription: nil)!
                return RunningApp(name: name, icon: icon, pid: app.processIdentifier)
            }
            .sorted { $0.name < $1.name }
    }

    private func showPanel() {
        let layout = NSCollectionViewFlowLayout()
        layout.itemSize = NSSize(width: 64, height: 64)
        layout.minimumInteritemSpacing = 8
        layout.minimumLineSpacing = 8
        layout.sectionInset = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)

        let cv = NSCollectionView()
        cv.collectionViewLayout = layout
        cv.backgroundColors = [NSColor.clear]
        cv.dataSource = self
        cv.delegate = self
        cv.register(AppItemView.self, forItemWithIdentifier: AppItemView.reuseID)

        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 320, height: 220),
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.backgroundColor = NSColor.windowBackgroundColor
        panel.hasShadow = true
        panel.contentView = cv
        panel.isReleasedWhenClosed = false
        panel.becomesKeyOnlyIfNeeded = true

        self.panel = panel
        self.collection = cv

        // 定位在菜单栏图标正下方
        if let button = statusItem.button {
            let screen = NSScreen.screens.first ?? NSScreen.main!
            let btnFrame = button.window?.convertToScreen(button.convert(button.bounds, to: nil)) ?? .zero
            var point = NSPoint(x: btnFrame.midX - panel.frame.width/2,
                                y: btnFrame.minY - panel.frame.height + 4)
            if point.x < 6 { point.x = 6 }
            if point.x + panel.frame.width > screen.frame.maxX { point.x = screen.frame.maxX - panel.frame.width - 6 }
            panel.setFrameOrigin(point)
            // panel.appearance = NSAppearance(named: .darkAqua)
        }
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: false)
    }
}

final class RunningApp {
    let name: String
    let icon: NSImage
    let pid: pid_t
    init(name: String, icon: NSImage, pid: pid_t) {
        self.name = name; self.icon = icon; self.pid = pid
    }
}

extension AppDelegate: NSCollectionViewDataSource, NSCollectionViewDelegate {
    func collectionView(_ cv: NSCollectionView, numberOfItemsInSection section: Int) -> Int { apps.count }

    func collectionView(_ cv: NSCollectionView, itemForRepresentedObjectAt indexPath: IndexPath) -> NSCollectionViewItem {
        let v = cv.makeItem(withIdentifier: AppItemView.reuseID, for: indexPath) as! AppItemView
        let app = apps[indexPath.item]
        v.set(app: app) { [weak self] pid in
            self?.activate(app: pid)
        }
        return v
    }

    private func activate(app pid: pid_t) {
        let apps = NSRunningApplication(processIdentifier: pid)
        apps?.activate(options: [.activateIgnoringOtherApps, .activateAllWindows])
        panel?.orderOut(nil)
    }
}

final class AppItemView: NSCollectionViewItem {
    static let reuseID = NSUserInterfaceItemIdentifier("AppItem")
    private let img = NSImageView()
    private let label = NSTextField(labelWithString: "")
    var onTap: ((pid_t) -> Void)?
    private var pid: pid_t = -1

    override func loadView() {
        let box = NSView()
        view = box
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.wantsLayer = true
        view.layer?.cornerRadius = 10

        img.translatesAutoresizingMaskIntoConstraints = false
        img.imageScaling = .scaleProportionallyUpOrDown
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 10)
        label.alignment = .center
        label.lineBreakMode = .byTruncatingTail

        view.addSubview(img)
        view.addSubview(label)
        NSLayoutConstraint.activate([
            img.topAnchor.constraint(equalTo: view.topAnchor, constant: 6),
            img.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            img.widthAnchor.constraint(equalToConstant: 36),
            img.heightAnchor.constraint(equalToConstant: 36),
            label.topAnchor.constraint(equalTo: img.bottomAnchor, constant: 2),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 2),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -2),
            label.bottomAnchor.constraint(lessThanOrEqualTo: view.bottomAnchor, constant: -4),
        ])

        let rec = NSClickGestureRecognizer(target: self, action: #selector(clicked))
        view.addGestureRecognizer(rec)
    }

    func set(app: RunningApp, onTap: @escaping (pid_t) -> Void) {
        img.image = app.icon
        label.stringValue = app.name
        pid = app.pid
        self.onTap = onTap
    }

    @objc private func clicked() { onTap?(pid) }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()