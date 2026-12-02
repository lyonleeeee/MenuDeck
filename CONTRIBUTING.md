# 参与贡献

## 环境

- macOS 13+，Xcode 命令行工具（`xcode-select --install`）
- 无第三方依赖，纯 AppKit + 系统框架

## 构建与自测

```bash
./scripts/build.sh
./build/MenuDeck.app/Contents/MacOS/MenuDeck --selftest   # 枚举耗时 + 当前可见 App
./build/MenuDeck.app/Contents/MacOS/MenuDeck --stress 40  # 开关耗时 + 内存
```

## 提交前自查

1. `--selftest` 与 `--stress` 都能跑通，数字没有明显退化
2. 面板能正常打开/关闭，键盘（方向键 / Enter / 数字键 / ESC）仍可用
3. 没有引入第三方依赖；新增设置项必须在 `Settings.swift` 的 defaults 里给默认值
4. 提交信息用一句话说清改了什么（中文或英文都可以）

## 代码结构

| 文件 | 职责 |
|---|---|
| `AppCatalog.swift` | 枚举运行中 App、过滤、窗口统计、排序（纯逻辑，改这里务必跑 selftest） |
| `Panel.swift` | 面板、网格布局、三种显示样式、键盘导航 |
| `SettingsWindow.swift` | 设置页（左列表 + 右详情） |
| `Settings.swift` | UserDefaults 封装与默认值 |
| `HotKey.swift` | Carbon 全局热键与录制控件 |
| `LaunchAtLogin.swift` | SMAppService 开机自启 |
| `AppInfo.swift` | 版本号与仓库地址 |
