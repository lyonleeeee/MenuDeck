//  probe_menubar3.swift — 用私有 CoreGraphics API (CGS...) 枚举"真实"菜单栏图标窗口
import AppKit
//  自用验证用。不需要 Xcode, swiftc 直编译。需要辅助功能权限(已授权)。
import CoreGraphics
import Foundation

typealias CGSConnectionID = Int32

@_silgen_name("CGSMainConnectionID")
func CGSMainConnectionID() -> CGSConnectionID

@_silgen_name("CGSGetWindowCount")
func CGSGetWindowCount(_ cid: CGSConnectionID, _ target: CGSConnectionID, _ out: inout Int32) -> Int32

@_silgen_name("CGSGetWindowList")
func CGSGetWindowList(_ cid: CGSConnectionID, _ target: CGSConnectionID, _ n: Int32, _ list: UnsafeMutablePointer<CGWindowID>, _ out: inout Int32) -> Int32

@_silgen_name("CGSGetProcessMenuBarWindowList")
func CGSGetProcessMenuBarWindowList(_ cid: CGSConnectionID, _ target: CGSConnectionID, _ n: Int32, _ list: UnsafeMutablePointer<CGWindowID>, _ out: inout Int32) -> Int32

@_silgen_name("CGSGetOnScreenWindowCount")
func CGSGetOnScreenWindowCount(_ cid: CGSConnectionID, _ target: CGSConnectionID, _ out: inout Int32) -> Int32

let cid = CGSMainConnectionID()

func menuBarWindowIDs() -> [CGWindowID] {
    var count: Int32 = 0
    let _ = CGSGetWindowCount(cid, 0, &count)
    guard count > 0 else { return [] }
    var ids = [CGWindowID](repeating: 0, count: Int(count))
    var out: Int32 = 0
    ids.withUnsafeMutableBufferPointer { buf in
        let _ = CGSGetWindowList(cid, 0, count, buf.baseAddress!, &out)
    }
    // 对每个 window，问它是否属于某个进程的菜单栏 —— CGSGetProcessMenuBarWindowList 需要 target pid。
    // 简化：用所有运行 app 的 pid 逐个枚举其菜单栏窗口
    return ids
}

// 更直接：遍历运行中的 app，用 CGSGetProcessMenuBarWindowList(targetPID) 拿它的菜单栏窗口
func menuBarWindows(forPID pid: pid_t) -> [CGWindowID] {
    for _ in 0..<3 { // 重试
        var count: Int32 = 0
        let r = CGSGetWindowCount(cid, CGSConnectionID(pid), &count)
        if r == 0 && count > 0 {
            var ids = [CGWindowID](repeating: 0, count: Int(count))
            var out: Int32 = 0
            ids.withUnsafeMutableBufferPointer { buf in
                let _ = CGSGetProcessMenuBarWindowList(cid, CGSConnectionID(pid), count, buf.baseAddress!, &out)
            }
            return ids
        }
    }
    return []
}

let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
print("运行中的常规 app: \(apps.count)")
for app in apps.prefix(20) {
    let ids = menuBarWindows(forPID: app.processIdentifier)
    if !ids.isEmpty {
        print("  [\(app.localizedName ?? "?")] 菜单栏窗口 \(ids.count) 个: \(ids)")
    }
}