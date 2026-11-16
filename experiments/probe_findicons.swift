import AppKit
import CoreGraphics

// 菜单栏区 = 屏顶 0..33 像素。状态图标 = 位于该区的、非系统 Dock/桌面的小窗口
let info = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
// 顶部 33px 内的窗口
let top = info.filter { w in
    let b = w[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]
    let y = b["Y"] ?? 999, h = b["Height"] ?? 0
    return y >= -5 && y <= 34 && h > 0
}
print("菜单栏顶部区域(0-34px)窗口: \(top.count)")
for w in top {
    let owner = w[kCGWindowOwnerName as String] as? String ?? "?"
    let name = w[kCGWindowName as String] as? String ?? ""
    let layer = w[kCGWindowLayer as String] ?? "?"
    let b = w[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]
    let x = Int(b["X"] ?? -1), y = Int(b["Y"] ?? -1), wid = Int(b["Width"] ?? 0), h = Int(b["Height"] ?? 0)
    let onscreen = (w[kCGWindowIsOnscreen as String] as? Bool) ?? false
    print("  layer=\(layer) onscreen=\(onscreen) \(owner) '\(name)' \(wid)x\(h)@(\(x),\(y))")
}
