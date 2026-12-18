# ADR-016：一个 Xcode 工程与自包含编辑器 Package

- 状态：Accepted
- 日期：2026-12-18
- 决策范围：仓库组织、Xcode 工程、平台构建与共享代码边界

## 背景

Markwise 面向 macOS、iPadOS 与 iOS。应用壳需要保持 Apple 原生体验，而 Markdown 编辑器需要作为可复用、可独立集成的能力交付。编辑器内部包含 H5 源码与构建工具链、编译资源、WKWebView 宿主、JSBridge、会话状态和持久化协调。若这些实现散落在 App 与仓库根目录，外部集成方就必须理解和维护编辑器内部细节。

## 决策

采用一个 Git 仓库、一个跨平台 Xcode App 工程，以及两个职责清晰的 Swift Packages：

1. `MarkwiseApp/Markwise/Markwise.xcodeproj`：正式 Xcode 工程。当前使用一个 `Markwise` App Target，同时构建 macOS 与 iOS/iPadOS。
2. `Packages/MarkwiseCore`：跨平台领域模型、业务规则、用例、仓储协议和共享持久化抽象。
3. `Packages/MarkwiseEditor`：自包含 Markdown 编辑器 Package，提供公开入口 `MarkwiseEditorView`，并拥有编辑器会话模型、WKWebView 平台宿主、JSBridge、H5 源码、测试、Node/Vite 构建配置和编译资源。

依赖方向：

```text
MarkwiseApp ────────┬──> MarkwiseEditor ───> MarkwiseCore
                    └─────────────────────> MarkwiseCore
```

Core 不得依赖 Editor；Editor 可以依赖 Core 的文稿模型与仓储协议。

## 边界规则

- App 负责应用入口、窗口/场景、导航、文件树、Inspector、菜单、工具栏、设置与应用级业务编排。
- Editor Package 负责编辑器能力的完整生命周期。外部 App 只通过公开 API 使用编辑器，不复制或管理内部 WebView、Bridge、Session 或 H5 资源。
- macOS 使用 `NSViewRepresentable`，iOS 使用 `UIViewRepresentable`；平台差异封装在 Editor Package 内部。
- H5 资源通过 SwiftPM resource bundle 打包，并由 Package 内部使用 `Bundle.module` 加载；不得依赖 `Bundle.main` 或 App 的资源目录。
- H5 编译产物输出到 `Packages/MarkwiseEditor/Sources/MarkwiseEditor/Resources/editor-dist`。构建 H5 后再构建 Swift Package / App。
- Core 不包含平台专属 UI、App 生命周期或编辑器实现。
- iPhone 与 iPad 共用 iOS 构建目标；移动端应用壳与布局仍须以确认后的设计为准。

## 当前落地状态

正式工程位于 `MarkwiseApp/Markwise/Markwise.xcodeproj`，通过本地 Package 依赖 `MarkwiseCore` 与 `MarkwiseEditor`。编辑器会话模型、Bridge、WKWebView 宿主和 H5 工程已迁入 `Packages/MarkwiseEditor`。公开入口为：

```swift
import MarkwiseEditor

MarkwiseEditorView(document: document, repository: repository)
```

CI 已调整为先构建 H5 资源，再测试两个 Swift Packages，并构建 macOS 与 iOS App。构建与运行结论以当前 HEAD 对应的 Actions 结果及实际设备验收为准。

## 验证结果与剩余工作

- [x] MarkwiseEditor 的 Swift 测试、H5 构建和 JSBridge 测试通过。
- [x] macOS 与 iOS App 均构建成功，且两端 App 产品都包含 `editor-dist/index.html`。
- [x] 清理旧根目录 Xcode 工程和旧 App 源码；正式工程只保留 `MarkwiseApp/Markwise/Markwise.xcodeproj`。
- [x] 更新工程架构、编辑器架构、构建发布与 M0 状态文档。
- [ ] 按确认后的移动端设计接入 iOS 应用壳；不在没有设计稿时发明移动端 UI。
- [ ] 在真实 Mac / iPhone / iPad 或模拟器完成光标、中文 IME、快捷键、失焦提交和触控等交互验收。

CI 结果：分支 HEAD `dae9cf9052f7becb0714aec66d31c2e83c2b99aa` 的 Actions runs `50297808859` 与 `50297818808` 均成功。CI 通过只证明自动化构建和资源打包检查，不等同真实设备运行验收。
