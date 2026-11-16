//  probe_menubar4.swift — 用 CGSGetProcessMenuBarWindowList(target=0) 枚举全部菜单栏图标窗口
import AppKit
import CoreGraphics
import Foundation

typealias CGSConnectionID = Int32

@_silgen_name("CGSMainConnectionID")
func CGSMainConnectionID() -> CGSConnectionID

@_silgen_name("CGSGetWindowCount")
func CGSGetWindowCount(_ cid: CGSConnectionID, _ t: CGSConnectionID, _ out: inout Int32) -> Int32

@_silgen_name("CGSGetProcessMenuBarWindowList")
func CGSGetProcessMenuBarWindowList(_ cid: CGSConnectionID, _ t: CGSConnectionID, _ n: Int32, _ list: UnsafeMutablePointer<CGWindowID>, _ out: inout Int32) -> Int32

let cid = CGSMainConnectionID()
var wcount: Int32 = 0
let _ = CGSGetWindowCount(cid, 0, &wcount)
print("全局窗口数: \(wcount)")

var ids = [CGWindowID](repeating: 0, count: Int(wcount))
var real: Int32 = 0
let rc = CGSGetProcessMenuBarWindowList(cid, 0, Int32(wcount), &ids, &real)
let menuIDs = [CGWindowID](ids[..<Int(real)])
print("CGSGetProcessMenuBarWindowList 返回 \(real) 个菜单栏窗口 (code=\(rc))")

// 用 CGWindowListCopyWindowInfo 反查 owner/名称/图标
let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
var byID: [CGWindowID: [String: Any]] = [:]
for w in info {
    if let wid = w[kCGWindowNumber as String] as? CGWindowID {
        byID[wid] = w
    }
}
for wid in menuIDs {
    guard let w = byID[wid] else { continue }
    let owner = w[kCGWindowOwnerName as String] as? String ?? "?"
    let name = w[kCGWindowName as String] as? String ?? ""
    let bounds = w[kCGWindowBounds as String] as? [String: CGFloat] ?? [:]
    let x = bounds["X"] ?? -1, y = bounds["Y"] ?? -1
    print("  [\(owner)] \"\(name)\" @(\(Int(x)),\(Int(y)))")
}