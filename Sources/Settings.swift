import Cocoa

extension Notification.Name {
    static let menuBoxSettingsChanged = Notification.Name("MenuDeckSettingsChanged")
}

enum DisplayStyle: Int {
    case singleBadge = 0   // A 透明度 + 单角标
    case dualBadge = 1     // B 双角标
    case grouped = 2       // C 分组即信息（默认）
    var title: String {
        switch self {
        case .singleBadge: return "A 单角标"
        case .dualBadge: return "B 双角标"
        case .grouped: return "C 分组"
        }
    }
}

final class Settings {
    static let shared = Settings()
    private let d = UserDefaults.standard

    private static let defaults: [String: Any] = [
        "style": DisplayStyle.grouped.rawValue,
        "iconSize": 36,
        "columns": 4,
        "sortMode": SortMode.recent.rawValue,
        "theme": 0,                 // 0 跟随系统 1 浅色 2 深色
        "showWindowCount": true,
        "fadeOffDesktop": true,
        "showScreenNumber": true,
        "maxRows": 5,
        "closeOnOutsideClick": false,
        "hotKeyCode": 46,           // M
        "hotKeyMods": 2304,         // cmdKey | optionKey
        "launchAtLogin": false,
        "includeAccessory": false,
        "hotKeyLargePanel": true
    ]

    init() { d.register(defaults: Settings.defaults) }

    private func put(_ key: String, _ value: Any) {
        d.set(value, forKey: key)
        NotificationCenter.default.post(name: .menuBoxSettingsChanged, object: nil)
    }

    var style: DisplayStyle {
        get { DisplayStyle(rawValue: d.integer(forKey: "style")) ?? .grouped }
        set { put("style", newValue.rawValue) }
    }
    var iconSize: CGFloat {
        get { CGFloat(d.double(forKey: "iconSize")) }
        set { put("iconSize", Double(newValue)) }
    }
    var columns: Int {
        get { max(3, min(8, d.integer(forKey: "columns"))) }
        set { put("columns", max(3, min(8, newValue))) }
    }
    var sortMode: SortMode {
        get { SortMode(rawValue: d.integer(forKey: "sortMode")) ?? .recent }
        set { put("sortMode", newValue.rawValue) }
    }
    var theme: Int {
        get { d.integer(forKey: "theme") }
        set { put("theme", newValue) }
    }
    var showWindowCount: Bool {
        get { d.bool(forKey: "showWindowCount") }
        set { put("showWindowCount", newValue) }
    }
    var fadeOffDesktop: Bool {
        get { d.bool(forKey: "fadeOffDesktop") }
        set { put("fadeOffDesktop", newValue) }
    }
    var showScreenNumber: Bool {
        get { d.bool(forKey: "showScreenNumber") }
        set { put("showScreenNumber", newValue) }
    }
    var maxRows: Int {
        get { max(2, min(12, d.integer(forKey: "maxRows"))) }
        set { put("maxRows", max(2, min(12, newValue))) }
    }
    var closeOnOutsideClick: Bool {
        get { d.bool(forKey: "closeOnOutsideClick") }
        set { put("closeOnOutsideClick", newValue) }
    }
    var hotKeyCode: UInt32 {
        get { UInt32(d.integer(forKey: "hotKeyCode")) }
        set { put("hotKeyCode", Int(newValue)) }
    }
    var hotKeyMods: UInt32 {
        get { UInt32(d.integer(forKey: "hotKeyMods")) }
        set { put("hotKeyMods", Int(newValue)) }
    }
    var hotKeyLargePanel: Bool {
        get { d.bool(forKey: "hotKeyLargePanel") }
        set { put("hotKeyLargePanel", newValue) }
    }
    var includeAccessory: Bool {
        get { d.bool(forKey: "includeAccessory") }
        set { put("includeAccessory", newValue) }
    }

    var launchAtLogin: Bool {
        get { LaunchAtLogin.isEnabled }
        set { LaunchAtLogin.set(newValue) }
    }

    func resetAll() {
        for key in Settings.defaults.keys { d.removeObject(forKey: key) }
        d.register(defaults: Settings.defaults)
        NotificationCenter.default.post(name: .menuBoxSettingsChanged, object: nil)
    }

    func applyTheme() {
        switch theme {
        case 1: NSApp.appearance = NSAppearance(named: .aqua)
        case 2: NSApp.appearance = NSAppearance(named: .darkAqua)
        default: NSApp.appearance = nil
        }
    }
}
