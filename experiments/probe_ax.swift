import Cocoa
import ApplicationServices

// 用 AX 枚举系统菜单栏的状态项
let sys = AXUIElementCreateSystemWide()
func attr(_ e: AXUIElement, _ name: String) -> AnyObject? {
    var v: CFTypeRef?
    let r = AXUIElementCopyAttributeValue(e, name as CFString, &v)
    return r == .success ? (v as AnyObject?) : nil
}
func childrenReq(_ e: AXUIElement) -> [AXUIElement] {
    guard let arr = attr(e, kAXChildrenAttribute) as? [AXUIElement] else { return [] }
    return arr
}
func menuItemsIn(_ menu: AXUIElement) -> [AXUIElement] {
    let ch = childrenReq(menu)
    return ch.filter { (attr($0, kAXRoleAttribute) as? String) == kAXMenuBarItemRole }
}
func title(_ e: AXUIElement) -> String { attr(e, kAXTitleAttribute) as? String ?? "" }

// 尝试 AXApplication(Menubar 进程) 的直接子级
let apps = NSWorkspace.shared.runningApplications

print("--- 方案: 遍历各 app 的 AX element, 找 status item ---")
// Ice 拿菜单栏项的方式: CGS windowID -> CFTypeRef -> 辅助元素。这里简化: 遍历每个常见有菜单栏图标的 app
for app in apps {
    guard let pid = app.processIdentifier > 0 ? app.processIdentifier : nil else { continue }
    // 跳过系统/无 GUI
    if app.localizedName ?? "" == "menubox" || app.bundleIdentifier?.contains("com.apple") == true { continue }
    let axApp = AXUIElementCreateApplication(pid)
    let winChoices = ["AXMenuBar", kAXExtrasMenuBarAttribute, "AXStatusItem"]
    let childNames = try? attr(axApp, kAXChildrenAttribute)
    let children = childNames as? [AXUIElement] ?? []
    let types = children.map { attr($0, kAXRoleAttribute) as? String ?? "?" }
    _ = types
    print("  [\(app.localizedName ?? "?")] childrenRoles=\(children.prefix(6).map { attr($0, kAXRoleAttribute) as? String ?? "?" })")
}
