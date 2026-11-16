import Cocoa
import ApplicationServices

func attr(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    let r = AXUIElementCopyAttributeValue(e, name as CFString, &v)
    return r == .success ? v : nil
}
func children(_ e: AXUIElement) -> [AXUIElement] {
    (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? []
}
func role(_ e: AXUIElement) -> String { attr(e, kAXRoleAttribute) as? String ?? "" }

// 系统全局菜单栏 extras（右上角状态区）
let sys = AXUIElementCreateSystemWide()
let extras = children(sys)   // system-wide 下可能有 AXMenuBar / AXExtrasMenuBar
print("system-wide children roles:", extras.map { role($0) })
for e in extras {
    let r = role(e)
    if r == "AXMenuBar" || r.contains("MenuBar") {
        let items = children(e).filter { role($0) == "AXMenuBarItem" }
        print("  菜单栏元素(\(r)): \(items.count) 项, 子项roles=\(children(e).map { role($0) }.prefix(8))")
    }
}
