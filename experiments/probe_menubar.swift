import Cocoa
import ApplicationServices

// 实测: 能否拿到"真实"菜单栏窗口(status item 所在的窗口)
// 菜单栏图标窗口在 kCGWindowList 里 layer 为 25 附近, 且要有辅助功能权限才可见其他 app 的
if AXIsProcessTrusted() {
    print("已授权辅助功能")
} else {
    print("未授权辅助功能 → 只能看到本app自己的菜单栏窗口")
}

let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
guard let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else {
    print("无法获取窗口列表"); exit(1)
}
// 菜单栏项窗口 layer 通常 25 (NSStatusBarWindowLayer 介于 dock 与 menu)。也含 16?
let menubarish = list.filter { w in
    let layer = (w[kCGWindowLayer as String] as? Int) ?? -1
    let isOnScreen = (w[kCGWindowIsOnscreen as String] as? Bool) ?? false
    return layer == 25 && isOnScreen
}
print("菜单栏层级窗口数: \(menubarish.count)")
for w in menubarish {
    let owner = w[kCGWindowOwnerName as String] ?? "?"
    let name = w[kCGWindowName as String] ?? ""
    let bounds = w[kCGWindowBounds as String] ?? ""
    print("  [\(owner)] \(name) \(bounds)")
}
