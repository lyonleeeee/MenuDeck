# MenuDeck

[![CI](https://github.com/lyonleeeee/MenuDeck/actions/workflows/ci.yml/badge.svg)](https://github.com/lyonleeeee/MenuDeck/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue.svg)](#安装)

**点一下，看到并切到本机所有在跑的 App —— 包括在别的桌面、别的屏幕上的那些。**

Mission Control 只显示当前桌面，程序坞只列有 Dock 图标的 App，⌘Tab 要一直按着。MenuDeck 给菜单栏加一个盒子：一个键，全部 App 都在一个网格里，点一下就切过去。

<p align="center">
  <img src="docs/screenshot-large.png" width="620" alt="MenuDeck 大面板">
</p>
<p align="center">
  <img src="docs/screenshot-compact.png" width="260" alt="MenuDeck 紧凑面板">
</p>

## 为什么需要它

| 入口 | 跨桌面看全部 | 含无窗口 App | 显示名字 | 操作 |
|---|---|---|---|---|
| Mission Control / App Exposé | 否，只看当前 Space | 否 | 部分 | 上滑手势 |
| 程序坞 | 是 | 否 | 否 | 瞄一眼找 |
| ⌘Tab | 是 | 否 | 否 | 要按住键 |
| **MenuDeck** | **是** | **是** | **是** | **一个键 / 一次点击** |

## 功能

- **两种面板**：点菜单栏图标 → 紧凑网格贴在图标下方；按热键 → 启动台式大面板居中弹出（可在设置里关闭）
- **信息一眼可读**：窗口数角标、不在当前桌面的 App 自动淡化、多屏时显示所在屏号（三种显示样式可切）
- **纯键盘可用**：方向键移动、Enter 切换、数字键 1–9 直选、Tab 循环、ESC 关闭
- **右键菜单**：显示所有窗口 / 隐藏 / 在访达中显示
- **全局热键**：默认 ⌥⌘M，可在设置里自己录一个（冲突会红字提示）
- **开机自启**：设置里一键开关（需把 App 放进「应用程序」文件夹）
- **无后台轮询**：数据只在打开面板那一瞬计算，实测枚举 2–3 ms、开关一次 8 ms 以内

## 安装

### 从源码构建（推荐，无签名问题）

需要 macOS 13+ 与 Xcode 命令行工具（`xcode-select --install`）。

```bash
git clone https://github.com/lyonleeeee/MenuDeck.git
cd MenuDeck
./scripts/build.sh          # 产出 build/MenuDeck.app（arm64 + x86_64 通用）
open build/MenuDeck.app
```

把 `MenuDeck.app` 拖进 `/Applications` 后即可开机自启。

### 使用预编译包

从 [Releases](https://github.com/lyonleeeee/MenuDeck/releases/latest) 下载 zip，解压后拖进「应用程序」。

> 当前构建为 ad-hoc 签名、未公证。首次打开若被 Gatekeeper 拦下：系统设置 → 隐私与安全性 → 仍要打开；或执行 `xattr -dr com.apple.quarantine /Applications/MenuDeck.app`

## 键盘

| 按键 | 作用 |
|---|---|
| ⌥⌘M | 打开/关闭大面板（可改） |
| ← → ↑ ↓ | 移动选中 |
| Enter | 切换到选中项 |
| 1–9 | 直接切换第 N 个 |
| Tab / ⇧Tab | 循环选中 |
| ESC | 关闭面板 |

## 设置

左列表 + 右详情：通用（开机自启 / 热键 / 排序）、外观（显示样式 / 图标大小 / 列数 / 主题）、面板（角标开关 / 最大行数 / 关闭方式）、关于（版本 / 检查更新 / GitHub 仓库）。

## 已知限制

- **「不在当前桌面」是近似**：判定依据是「有窗口但当前不可见」，所以**最小化到程序坞的窗口也会被淡化**。macOS 公开 API 拿不到窗口所属 Space（`kCGWindowWorkspace` 已在新系统中移除）。
- 只列**常规 App**（有 Dock 图标、有窗口的那些）；纯菜单栏 App 默认不显示（设置里可开）。
- 未公证，首次打开有 Gatekeeper 提示。

## 目录

```
Sources/        应用源码（AppCatalog / Panel / Settings / SettingsWindow / HotKey / LaunchAtLogin / AppInfo / main）
scripts/        build.sh 一键构建（双架构 + 打包 + ad-hoc 签名）
docs/           README 截图
experiments/    早期 AX / 菜单栏探测脚本，非产品代码，仅作记录
legacy/         最初 182 行单文件版本，存档用
```

## 性能基线（改代码后请复测）

```bash
./build/MenuDeck.app/Contents/MacOS/MenuDeck --selftest   # 枚举耗时 + 当前可见 App
./build/MenuDeck.app/Contents/MacOS/MenuDeck --stress 40  # 开关面板耗时 + 内存
```

参考值：枚举 ~2.3 ms、开关一次 ~8 ms、常驻 ~76 MB。

## License

[MIT](LICENSE) © 2026 Lyon Lee

应用图标由作者生成，随项目以同一许可提供。

---

## English

MenuDeck puts every running app — across Spaces and displays — into one grid on your menu bar. Click the menu bar icon for a compact popover, or press ⌥⌘M for a Launchpad-style panel in the center of the screen. Arrow keys, Enter and 1–9 all work. No background polling: the list is computed in about 2 ms at the moment you open it.

Build from source with `./scripts/build.sh` (universal binary, macOS 13+). MIT licensed.
