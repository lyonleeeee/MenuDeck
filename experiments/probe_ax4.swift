import Cocoa
import ApplicationServices
func attr(_ e: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?; let r = AXUIElementCopyAttributeValue(e, name as CFString, &v)
    return r == .success ? v : nil
}
func children(_ e: AXUIElement) -> [AXUIElement] { (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] }
func role(_ e: AXUIElement) -> String { attr(e, kAXRoleAttribute) as? String ?? "" }
func desc(_ e: AXUIElement) -> String { attr(e, kAXDescriptionAttribute) as? String ?? "" }

// 系统状态栏控制: loginwindow / SystemUIServer
let apps = NSWorkspace.shared.runningApplications.filter {
    ["SystemUIServer","ControlCenter","Dock"].contains($0.bundleIdentifier ?? "") || (($0.localizedName ?? "").contains("控制") )
}
print("目标系统进程:")
for app in apps.prefix(5) {
    let ax = AXUIElementCreateApplication(app.processIdentifier)
    let ch = children(ax)
    print("  [\(app.localizedName ?? "?")] pid=\(app.processIdentifier) childrenRoles=\(ch.map { role($0) }.prefix(6))")
}
