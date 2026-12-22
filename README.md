# MenuDeck

中文 | [English](#english)

[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)](README.md)
[![CI](https://github.com/lyonleeeee/MenuDeck/actions/workflows/ci.yml/badge.svg)](https://github.com/lyonleeeee/MenuDeck/actions/workflows/ci.yml)

菜单栏上的一叠 App 卡片：按一个键，本机所有正在运行的 App 摆成一个网格，点一下就切过去——**包括在别的桌面、别的屏幕上的那些**。

有两个具体的麻烦。第一，Mission Control 只显示当前 Space，你把窗口丢到另一个桌面之后，它就从视野里消失了。第二，程序坞只列有 Dock 图标、且当前没被收起的 App，⌘Tab 则要一直按着键、还不给名字。这三个入口都在回答「我现在能切到哪」，但没有一个回答「我到底开了些什么」。

![按 ⌥⌘M 打开的大面板（真机截图）](https://raw.githubusercontent.com/lyonleeeee/MenuDeck/HEAD/assets/screenshot-1-large-panel.png)

## 快速开始

需要 macOS 13+ 与 Xcode 命令行工具（`xcode-select --install`）。没有第三方依赖，不需要辅助功能、录屏或任何系统权限。

```bash
git clone https://github.com/lyonleeeee/MenuDeck.git
cd MenuDeck
./scripts/build.sh          # 产出 .build/MenuDeck.app（arm64 + x86_64 通用）
open .build/MenuDeck.app
```

拖进 `/Applications` 后可在设置里打开开机自启。

不想自己编译，可以用 npm 一键安装到 `/Applications`（包内自带通用二进制，无需 Xcode）：

```bash
npx menudeck
```

可选参数：`--no-open`（装完不启动）、`--force`（覆盖已有版本）、`--dir <目录>`（装到别处）、`menudeck uninstall`（卸载）。

也可以从 [Releases](https://github.com/lyonleeeee/MenuDeck/releases/latest) 下载 zip。当前构建为 ad-hoc 签名、未公证，首次打开若被 Gatekeeper 拦下：系统设置 → 隐私与安全性 → 仍要打开，或 `xattr -dr com.apple.quarantine /Applications/MenuDeck.app`。

## 两种面板

**大面板**（按热键，默认 ⌥⌘M）：屏幕中央铺开，图标放大、名字最多两行，尺寸按屏幕的 57% × 62% 走——和系统「Apps」的观感对齐，但只列正在运行的 App。可以在设置里关掉，改成一律用紧凑面板。

**紧凑面板**（点菜单栏图标）：贴在图标正下方，图标 36px、四列，适合鼠标本来就在菜单栏上的场景。

![点菜单栏图标弹出的紧凑面板（真机截图）](https://raw.githubusercontent.com/lyonleeeee/MenuDeck/HEAD/assets/screenshot-2-compact-panel.png)

位置这件事刻意分成两套：鼠标在菜单栏上时，眼睛也在那里，所以面板贴着图标；按热键时手在键盘上、眼睛在屏幕中央，所以面板居中。它不会「智能判断」，因为你永远能预测它会出现在哪。

## 面板里能读到什么

- **窗口数角标**：右上角一个数字，只在大于 1 时出现——一个窗口的 App 不值得占一个角标
- **不在当前桌面**：图标淡化到 45%，一眼看出「它开着，但不在眼前」
- **屏号**：多屏时，窗口不在当前屏的 App 标出它在第几块屏
- **前台 App**：当前正在用的那个有底色高亮

三种显示样式可选：A 透明度 + 单角标（信息压到最省）、B 双角标（窗数在右上、屏号在右下）、C 分组即信息（多屏时按屏分组，不画任何角标）。默认 C。

![设置页：左列表 + 右详情（真机截图）](https://raw.githubusercontent.com/lyonleeeee/MenuDeck/HEAD/assets/screenshot-3-settings.png)

## 键盘

| 按键 | 作用 |
|---|---|
| ⌥⌘M | 打开 / 关闭大面板（可在设置里改） |
| ← → ↑ ↓ | 移动选中（有焦点环） |
| Enter | 切换到选中项 |
| 1–9 | 直接切到第 N 个 |
| Tab / ⇧Tab | 循环选中 |
| ESC | 关闭面板 |

整个流程不碰鼠标也能走完。VoiceOver 会读出「微信，3 个窗口，当前前台」这样的标签。

## 右键

状态栏图标右键：显示样式、设置、检查更新、GitHub 仓库、退出。
App 右键：显示所有窗口、隐藏、在访达中显示。

## 刻意不做的事

- **不做菜单栏图标收纳**。那是 Ice / Thaw / Hidden Bar 的赛道，它们的维护成本来自系统级窗口操作，每次 macOS 大版本都要重做一遍。MenuDeck 只读公开 API。
- **不做「全部已安装 App」**。启动台已经在了，盒子里只该有「正在跑的东西」。
- **不做搜索框**。同时开着的 App 通常个位数，搜索是给几十个条目用的。
- **不做后台轮询**。数据在面板打开的那一瞬现算，实测 2 毫秒出头，缓存只会带来「App 退出了还显示」的 bug。
- **不做退出 App 的按钮**。⌘Q 就在手上。

## 已知限制

**「不在当前桌面」是近似值。** 判定依据是「有窗口、但当前一个都不可见」，所以**最小化到程序坞的窗口也会被淡化**。macOS 的公开 API 拿不到窗口属于哪个 Space（`kCGWindowWorkspace` 已在新系统中移除），要精确就得用私有手段，那会在系统升级时碎掉，不值得。

只列常规 App（有 Dock 图标、有窗口的那些）。纯菜单栏 App 默认不显示，设置里可以打开。

## 性能基线

```bash
./.build/MenuDeck.app/Contents/MacOS/MenuDeck --selftest   # 枚举耗时 + 当前可见 App
./.build/MenuDeck.app/Contents/MacOS/MenuDeck --stress 40  # 开关面板耗时 + 常驻内存
```

参考值：枚举 2.2–2.4 ms、开关一次 7–8 ms、常驻 76 MB。改代码后请复测，明显退化就是 bug。

## 隐私

不联网、不采集、不上报、没有账号。只通过 `NSWorkspace` 与 `CGWindowListCopyWindowInfo` 读取「有哪些 App 在跑、各有几个窗口、在屏幕什么位置」，不读窗口标题、不读内容、不截屏。整个 App 不申请任何系统权限。

## 许可证

MIT © 2026 Lyon Lee

---

<a id="english"></a>

# English

中文 | English

A stack of app cards in your menu bar: one key press turns every running app on the machine into a grid, click any of them to switch — **including the ones sitting on another Space or another display**.

Two concrete annoyances. Mission Control only shows the current Space, so a window you parked on another desktop simply disappears. The Dock only lists apps with a Dock icon that are not hidden, and ⌘Tab requires holding a key and shows no names. All three answer "what can I switch to right now" — none answers "what do I actually have open".

![The large panel, opened with ⌥⌘M (real capture)](https://raw.githubusercontent.com/lyonleeeee/MenuDeck/HEAD/assets/screenshot-1-large-panel.png)

## Quick start

Requires macOS 13+ and the Xcode command line tools (`xcode-select --install`). No third-party dependencies, no Accessibility, Screen Recording or any other permission.

```bash
git clone https://github.com/lyonleeeee/MenuDeck.git
cd MenuDeck
./scripts/build.sh
open .build/MenuDeck.app
```

Drag it into `/Applications` if you want launch-at-login.

No Xcode? Install the universal app into `/Applications` from npm:

```bash
npx menudeck
```

Options: `--no-open`, `--force`, `--dir <path>`, and `menudeck uninstall`.

Prebuilt zips are on [Releases](https://github.com/lyonleeeee/MenuDeck/releases/latest); they are ad-hoc signed and not notarized, so Gatekeeper will ask once — open System Settings → Privacy & Security → Open Anyway, or run `xattr -dr com.apple.quarantine /Applications/MenuDeck.app`.

## Two panels

**Large** (hotkey, ⌥⌘M by default): centred on screen, 57% × 62% of the display, bigger icons and two-line names — the same visual weight as the system "Apps" panel, but listing only what is running.

**Compact** (menu bar icon): a 4-column popover directly under the icon, for when your cursor is already up there.

![The compact popover under the menu bar icon (real capture)](https://raw.githubusercontent.com/lyonleeeee/MenuDeck/HEAD/assets/screenshot-2-compact-panel.png)

The two positions are deliberate: cursor on the menu bar means eyes are there too, so the panel attaches to the icon; a hotkey means hands are on the keyboard and eyes are centred. It never "smartly" picks a side — you can always predict where it appears.

## What the panel tells you

- **Window count** in the corner, only when greater than one
- **Not on this desktop**: the icon dims to 45%
- **Display number** when a window lives on another screen
- **Frontmost app** highlighted

Three display styles: A (opacity + single badge), B (dual badges), C (grouping as information — grouped by display, no badges). C is the default.

![Settings: list on the left, details on the right (real capture)](https://raw.githubusercontent.com/lyonleeeee/MenuDeck/HEAD/assets/screenshot-3-settings.png)

## Keyboard

⌥⌘M opens and closes the panel · arrow keys move the selection (with a focus ring) · Enter switches · 1–9 jump straight to the Nth app · Tab cycles · ESC closes. The whole flow works without a mouse, and VoiceOver reads labels like "WeChat, 3 windows, frontmost".

## Deliberately out of scope

Menu bar icon management (Ice / Thaw territory, and their maintenance cost comes from system-level window tricks), an "all installed apps" launcher (that is what Launchpad/Apps is for), a search field (you rarely have more than a handful of apps open), background polling (the list is computed in ~2 ms when you open it), and a quit button (⌘Q exists).

## Known limitation

"Not on this desktop" is an approximation: a window counts as away when it has windows but none are currently on screen, which means **a window minimised to the Dock is also dimmed**. Public APIs cannot tell which Space a window belongs to — `kCGWindowWorkspace` was removed in recent macOS — and private APIs would break on the next system update.

## Performance baseline

`--selftest` reports enumeration cost, `--stress N` reports open/close cost and footprint. Reference values: 2.2–2.4 ms, 7–8 ms, 76 MB. Re-measure after changes; a visible regression is a bug.

## Privacy

No network, no telemetry, no account. It reads only which apps are running, how many windows each has, and where those windows are — never window titles, never contents, never screenshots. The app requests no system permissions at all.

## License

MIT © 2026 Lyon Lee
