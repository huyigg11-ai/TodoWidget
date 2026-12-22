# 待办（TodoWidget）

一个原生 macOS 待办小组件：

- **桌面小组件**（WidgetKit）：小 / 中 / 大三种尺寸，贴在桌面上，可点击圆圈勾选完成；不运行时也不占用 App 进程
- **主 App**：一个简洁的深色面板，用来添加、删除、清空待办

全部本机存储，无网络、无第三方依赖（除了构建时生成元数据的 Python 脚本）。

## 使用

1. 打开 `/Applications/TodoWidget.app`，在底部输入待办后回车。
2. 回到桌面，**右键桌面空白处 → 编辑小组件 → 搜索「待办」**，选择一个小/中/大尺寸的小组件拖到桌面。
3. 桌面小组件上：
   - 点圆圈：直接勾选/取消完成（通过 App Intents，无需打开 App）
   - 点右上角 `＋`：打开主 App 并聚焦输入框
   - 点其他空白区域：打开主 App
4. 数据变化后主 App 与小组件自动同步。

> WidgetKit 的小组件本身不能输入文字，这是系统限制。所以「新增/编辑待办」在主 App 里做，桌面小组件负责展示和勾选。

## 构建与安装

需要 macOS 14+、命令行工具（`xcode-select --install`）和一个可用的 `python3`（系统自带即可），不需要 Xcode。

```bash
cd TodoWidget
./install.sh        # 编译、复制到 /Applications 并启动
```

只编译不安装：

```bash
./build.sh
open build/TodoWidget.app
```

## 数据位置

`~/Library/Containers/local.todowidget.widget/Data/todos.json`

说明：小组件扩展被 macOS 强制沙盒化；本机 ad-hoc 签名下 App Group 不可用，所以主 App（不沙盒）直接读写小组件扩展的沙盒容器文件，小组件扩展在沙盒内通过 `NSHomeDirectory()` 读取同一文件。这是本地临时签名的常用做法，仅适合本机自用；如果以后用开发者证书签名分发，可以改成 App Group。

旧版悬浮窗（`~/Library/Application Support/TodoWidget/todos.json`）里的数据会在首次启动时自动迁移过来。

## 工程结构

```
Sources/
  Shared/     Models、TodoStore（数据与跨进程同步）、TodoIntent（App Intents）
  Host/       主 App（AppKit 窗口 + SwiftUI 界面）
  Widget/     WidgetKit 扩展（TimelineProvider、三种尺寸视图、按钮）
Resources/    Info.plist、WidgetInfo.plist、entitlements、AppIcon.icns
tools/        App Intents 元数据生成脚本（构建时使用）
```

构建时会额外生成 `Metadata.appintents/`（App Intents 元数据）放进主 App 和小组件扩展，否则小组件里的勾选按钮在点击时无法找到 `ToggleTodoIntent`。生成器来自 MIT 许可的 xtool-on-linux 项目（`tools/appintents-gen.py`），声明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

小组件扩展的三个必要条件（缺一不可，已在 `build.sh` 里配好）：

- `main.swift` 调用 `TodoWidgetBundle.main()`（等价于 Xcode 的 `@main`）
- 链接时指定扩展入口 `-Xlinker -e -Xlinker _NSExtensionMain`
- 编译时加 `-application-extension`

只做第 1 条而没指定 `_NSExtensionMain` 时，扩展进程会被 `chronod` 拉起后立即退出，小组件列表里看不到它；只做第 2 条而不引用 WidgetBundle 时，扩展虽然注册成功但没有任何可供展示的小组件。

## 调试

```bash
# 查看小组件扩展是否已被系统注册
pluginkit -m -v -i local.todowidget.widget

# 查看小组件相关日志
log stream --predicate 'process == "chronod" OR process == "TodoWidgetExtension"' --style compact
```

- 修改代码后重新执行 `./install.sh`。如果桌面上的旧小组件没有刷新，先移除它再重新添加一次。
- 修改 App 图标：`python3 tools/make_icon.py Resources && iconutil -c icns Resources/AppIcon.iconset -o Resources/AppIcon.icns`（需要 Pillow）。
- 版本号（`CFBundleVersion`）在主 App 与小组件扩展的 Info.plist 里必须保持一致。

## 已知限制

- 小组件内不能输入文字，只能用主 App 输入。
- 适配 macOS 14 及以上（App Intents 交互式小组件要求）。
- 无 iCloud 同步、无提醒/通知；数据只在本机。

## 许可

本项目采用 MIT License，见 [LICENSE](LICENSE)。

第三方组件 `tools/appintents-gen.py` 与 `tools/appintents-protocols.json` 来自 [cyberneel/xtool-on-linux](https://github.com/cyberneel/xtool-on-linux)（MIT License，Copyright (c) 2026 cyberneel），完整声明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
