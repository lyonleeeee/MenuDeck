import Cocoa
import CoreGraphics

// 打印所有 on-screen 窗口,看 layer 分布,定位菜单栏图标窗口
let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
guard let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { exit(1) }
print("总窗口数: \(list.count)")
// layer 计数
var byLayer: [Int:[String]] = [:]
for w in list {
    let layer = (w[kCGWindowLayer as String] as? Int) ?? -1
    let owner = w[kCGWindowOwnerName as String] as? String ?? "?"
    byLayer[layer, default: []].append(owner)
}
for layer in byLayer.keys.sorted() {
    let owners = Set(byLayer[layer]!)
    print("layer=\(layer): \(owners.count) 不同owner \(owners.prefix(12))")
}
