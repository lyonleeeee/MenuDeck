import AppKit
import CoreGraphics

// 用 .optionAll 列出所有窗口 layer, 找状态栏图标窗口 (它们 owner=各app, 名字=白, 在右上角)
let info = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
print("全部窗口: \(info.count)")
// 状态项窗口通常 ownerName 是 app, 名字为空, 最小x坐标在菜单栏区域右上角 (y 很小, 但那是屏幕坐标系)
// 直接列出 layer>=25 的, 看是哪 inst 个
let statusish = info.filter { w in
    let layer = (w[kCGWindowLayer as String] as? Int) ?? -1
    return layer >= 24
}
print("layer>=24 窗口: \(statusish.count)")
for w in statusish.prefix(40) {
    let layer = w[kCGWindowLayer as String] ?? "?"
    let owner = w[kCGWindowOwnerName as String] ?? "?"
    let name = w[kCGWindowName as String] as? String ?? ""
    let b = w[kCGWindowBounds as String] ?? ""
    print("  layer=\(layer) [\(owner)] '\(name)' \(b)")
}
