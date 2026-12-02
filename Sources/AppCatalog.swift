import Cocoa

// MARK: - 数据模型

struct AppEntry {
    let bundleID: String
    let name: String
    let icon: NSImage
    let pid: pid_t
    let bundleURL: URL?
    let windowCount: Int        // layer0 窗口总数
    let onScreenCount: Int      // layer0 且当前可见
    let screenIndex: Int?       // 可见窗口所在屏（第一块）
    let isHidden: Bool
    let isFrontmost: Bool

    /// 有窗口，但一个都不在当前桌面/屏幕可见（最小化也会命中，已知近似）
    var offDesktop: Bool { windowCount > 0 && onScreenCount == 0 }
}

enum SortMode: Int {
    case alphabetical = 0, recent = 1, frontFirst = 2
    var title: String {
        switch self {
        case .alphabetical: return "字母"
        case .recent: return "最近使用"
        case .frontFirst: return "前台固定"
        }
    }
}

// MARK: - 目录（枚举 / 过滤 / 窗口统计 / 排序）

final class AppCatalog {
    static let shared = AppCatalog()

    private var recency: [String] = []
    private let mruKey = "mruOrder"

    init() {
        recency = UserDefaults.standard.stringArray(forKey: mruKey) ?? []
    }

    func noteActivation(_ app: NSRunningApplication) {
        guard let bid = app.bundleIdentifier, !bid.isEmpty else { return }
        // 不记录自己：面板弹出时本体会被激活，会污染排序
        if bid == (Bundle.main.bundleIdentifier ?? "com.lyonlee.menudeck") { return }
        recency.removeAll { $0 == bid }
        recency.insert(bid, at: 0)
        if recency.count > 30 { recency = Array(recency.prefix(30)) }
        UserDefaults.standard.set(recency, forKey: mruKey)
    }

    func snapshot() -> [AppEntry] {
        let selfBID = Bundle.main.bundleIdentifier ?? "com.lyonlee.menudeck"
        let includeAccessory = Settings.shared.includeAccessory

        let wins = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
        var byPid: [pid_t: [[String: Any]]] = [:]
        for w in wins {
            if let p = w[kCGWindowOwnerPID as String] as? pid_t { byPid[p, default: []].append(w) }
        }

        let front = NSWorkspace.shared.frontmostApplication
        var result: [AppEntry] = []
        var seen = Set<String>()

        for app in NSWorkspace.shared.runningApplications {
            guard let bid = app.bundleIdentifier, !bid.isEmpty else { continue }
            if bid == selfBID { continue }
            if app.activationPolicy == .prohibited { continue }
            if !includeAccessory && app.activationPolicy != .regular { continue }
            if includeAccessory && bid.hasPrefix("com.apple.") { continue }
            guard let url = app.bundleURL else { continue }
            let path = url.path
            if path.isEmpty || path.hasPrefix("/System/") || path.hasPrefix("/usr/") { continue }
            if includeAccessory && AppCatalog.isHelperPath(path) { continue }
            if seen.contains(bid) { continue }
            seen.insert(bid)

            let layer0 = (byPid[app.processIdentifier] ?? []).filter { ($0[kCGWindowLayer as String] as? Int) == 0 }
            let onScreen = layer0.filter { ($0[kCGWindowIsOnscreen as String] as? Bool) == true }
            let meaningful = onScreen.filter { w in
                guard let r = AppCatalog.nsRect(from: w) else { return false }
                return r.width > 40 && r.height > 30
            }
            let votes = meaningful.compactMap { w -> Int? in
                guard let r = AppCatalog.nsRect(from: w) else { return nil }
                return AppCatalog.screenIndex(forRect: r)
            }
            var tally: [Int: Int] = [:]
            for v in votes { tally[v, default: 0] += 1 }
            let scr = tally.max { $0.value < $1.value }?.key

            let icon = app.icon ?? NSImage(systemSymbolName: "app", accessibilityDescription: nil) ?? NSImage()
            result.append(AppEntry(bundleID: bid,
                                   name: app.localizedName ?? bid,
                                   icon: icon,
                                   pid: app.processIdentifier,
                                   bundleURL: url,
                                   windowCount: layer0.count,
                                   onScreenCount: onScreen.count,
                                   screenIndex: scr,
                                   isHidden: app.isHidden,
                                   isFrontmost: app.processIdentifier == front?.processIdentifier))
        }
        return sorted(result)
    }

    static func isHelperPath(_ p: String) -> Bool {
        let bad = ["/Contents/Frameworks/", "/Contents/PlugIns/", "/Contents/XPCServices/", "/Contents/Library/", "/Contents/MacOS/"]
        if bad.contains(where: { p.contains($0) }) { return true }
        return p.hasSuffix(".appex") || p.hasSuffix(".xpc")
    }

    /// 取出 CG 窗口矩形，并换算成 NSScreen 坐标系（原点左下、y 向上）
    static func nsRect(from windowInfo: [String: Any]) -> CGRect? {
        guard let b = windowInfo[kCGWindowBounds as String] as? [String: Any],
              let x = b["X"] as? Double, let y = b["Y"] as? Double,
              let w = b["Width"] as? Double, let h = b["Height"] as? Double else { return nil }
        guard let primary = NSScreen.screens.first else { return nil }
        return CGRect(x: x, y: primary.frame.height - (y + h), width: w, height: h)
    }

    /// 与哪块屏幕重叠面积最大就属于哪块；完全不重叠返回 nil
    static func screenIndex(forRect rect: CGRect) -> Int? {
        var bestIndex: Int?
        var bestArea: CGFloat = 0
        for (i, screen) in NSScreen.screens.enumerated() {
            let inter = NSRectToCGRect(screen.frame).intersection(rect)
            guard !inter.isNull else { continue }
            let area = inter.width * inter.height
            if area > bestArea { bestArea = area; bestIndex = i }
        }
        if let idx = bestIndex { return idx }
        // 兜底：窗口完全落在所有屏幕之外时，取离它最近的屏幕
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var nearest: (Int, CGFloat)?
        for (i, screen) in NSScreen.screens.enumerated() {
            let f = NSRectToCGRect(screen.frame)
            let dx = max(f.minX - center.x, 0, center.x - f.maxX)
            let dy = max(f.minY - center.y, 0, center.y - f.maxY)
            let d = dx * dx + dy * dy
            if nearest == nil || d < nearest!.1 { nearest = (i, d) }
        }
        return nearest?.0
    }

    private func sorted(_ items: [AppEntry]) -> [AppEntry] {
        let mode = Settings.shared.sortMode
        func alpha(_ a: AppEntry, _ b: AppEntry) -> Bool {
            a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
        func rank(_ e: AppEntry) -> Int { recency.firstIndex(of: e.bundleID) ?? Int.max }
        var arr = items
        switch mode {
        case .alphabetical:
            arr.sort { alpha($0, $1) }
        case .recent:
            arr.sort { a, b in
                let ra = rank(a), rb = rank(b)
                if ra != rb { return ra < rb }
                return alpha(a, b)
            }
        case .frontFirst:
            arr.sort { a, b in
                if a.isFrontmost != b.isFrontmost { return a.isFrontmost }
                let ra = rank(a), rb = rank(b)
                if ra != rb { return ra < rb }
                return alpha(a, b)
            }
        }
        return arr
    }
}
