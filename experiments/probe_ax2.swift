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
func title(_ e: AXUIElement) -> String { attr(e, kAXTitleAttribute) as? String ?? "" }

let apps = NSWorkspace.shared.runningApplications.filter {
    $0.localizedName != "menubox" && $0.activationPolicy == .regular
}

print("=== 每个常规 app 的菜单栏子树下有多少 AXMenuBarItem ===")
for app in apps {
    let axApp = AXUIElementCreateApplication(app.processIdentifier)
    let barElements = children(axApp).filter { role($0) == "AXMenuBar" }
    var count = 0
    for bar in barElements {
        let items = children(bar).filter { role($0) == "AXMenuBarItem" }
        count += items.count
    }
    print("  [\(app.localizedName ?? "?")] 菜单栏项数: \(count)")
}
