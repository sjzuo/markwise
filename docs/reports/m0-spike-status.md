# M0 工程与编辑器会话状态

## 当前工程结构

- 正式 Xcode 工程：`MarkwiseApp/Markwise/Markwise.xcodeproj`，单一 `Markwise` App Target，构建 macOS 与 iOS/iPadOS。
- 共享领域 Package：`Packages/MarkwiseCore`。
- 自包含编辑器 Package：`Packages/MarkwiseEditor`，由 App 通过 `MarkwiseEditorView` 公开入口使用。
- `MarkwiseEditor` 内含 Swift 会话模型、持久化协调、WKWebView 宿主、JSBridge、H5 源码、测试、npm/Vite 配置及编译资源目录。
- 依赖方向为 `MarkwiseEditor → MarkwiseCore`；Core 不依赖 Editor。

## 已迁入 MarkwiseEditor

- `EditorDocumentID`、`EditorDocumentSnapshot`、`EditorFoldRange`、`EditorCursorPosition` 与 `EditorDocumentLoadPayload`。
- `EditorSession`、`EditorContentChange`、`EditorContentCommit`、`EditorMetrics`、`EditorContentIntegrity`。
- `EditorSessionPersistence` 与会话模型测试。
- 原生 `EditorBridge`、`EditorSessionCoordinator`、`EditorWebView` 与公开入口 `MarkwiseEditorView`。
- H5 源码、Bridge 测试、TypeScript 配置、npm 依赖清单与 Vite 配置。

## H5 资源构建与加载

- H5 构建输出：`Packages/MarkwiseEditor/Sources/MarkwiseEditor/Resources/editor-dist`。
- Swift Package 通过 `.copy("Resources/editor-dist")` 将输出复制到资源 Bundle。
- 运行时通过 `Bundle.module` 查找 `editor-dist/index.html`，不再依赖 App 的 `Bundle.main`。
- 干净 checkout 中的 `.gitkeep` 仅用于保留资源目录；运行编辑器前必须在 `Packages/MarkwiseEditor` 执行 `npm install` 与 `npm run build`。
- CI 已更新为先构建 H5，再运行 JSBridge 与两个 Swift Package 测试，最后构建 macOS/iOS App 并检查两端资源是否打包。

## 当前验证状态

- 编辑器已迁入独立 `MarkwiseEditor` Package，App 通过公开 `MarkwiseEditorView` 使用。
- 分支 HEAD：`dae9cf9052f7becb0714aec66d31c2e83c2b99aa`。
- GitHub Actions runs `50297808859` 与 `50297818808` 均成功：Xcode 27.0 / Apple SDK 检查、H5 TypeScript/Vite 构建、JSBridge 测试、两个 Swift Package 测试、Xcode 依赖解析、macOS/iOS App 构建及两端 H5 资源打包检查全部通过。
- 旧根目录 Xcode 工程与旧 App 源码已清理；正式工程为 `MarkwiseApp/Markwise/Markwise.xcodeproj`。
- Package 提供 macOS AppKit 与 iOS UIKit/WebKit 宿主适配；iOS App 壳与移动端 UI 尚未按最终设计接入。
- 尚未完成真实 Mac / iPhone / iPad 的光标、中文 IME、快捷键、失焦提交和触控交互验收。
- H5 生产产物由 Package 内 npm/Vite 构建生成；干净 checkout 需先执行 `npm install` 与 `npm run build`，再构建 Swift Package / App。CI 已验证该顺序。

## 尚未完成 / 未验证

- macOS/iOS 两端从 Package resource bundle 实际加载 H5 的设备运行时验收（CI 已确认资源存在于两个 App 产品中）。
- 连续增量更新、commit、外部变更冲突与三方合并的完整往返流程。
- 用户真实设备上的光标、中文 IME、失焦提交、快捷键与触控验收。
- 编辑器多窗口共享会话及完整恢复流程。

## 构建命令

```sh
cd Packages/MarkwiseEditor
npm install --no-audit --no-fund
npm run build
npm run test:bridge
cd ../..
swift test --package-path Packages/MarkwiseCore
swift test --package-path Packages/MarkwiseEditor
xcodebuild -project MarkwiseApp/Markwise/Markwise.xcodeproj -scheme Markwise -configuration Debug -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project MarkwiseApp/Markwise/Markwise.xcodeproj -scheme Markwise -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## 工程与 Package 的职责边界

- `MarkwiseApp/Markwise/Markwise.xcodeproj` 负责 App Target、构建配置、应用壳与平台业务集成。
- `Packages/MarkwiseCore/Package.swift` 负责跨平台领域模型与共享业务规则。
- `Packages/MarkwiseEditor/Package.swift` 负责完整编辑器能力与 H5 编译资源。
- App 只引用 `MarkwiseEditorView`，不应复制或直接维护编辑器内部实现。

## M2.1 · 新建库领域与本机持久化基础（进行中）

- 新增跨平台 Library / LibraryID / LibraryStorageKind 领域类型与创建请求校验。
- 新增 LibraryRepository 抽象与 CreateLibrary 用例：库名去空白、非法路径字符校验、大小写不敏感重名检查；本地文件夹库必须携带安全书签，数据库库不得携带文件夹授权。
- 新增 macOS SwiftData LibraryRecord 与本机数据库 Repository；当前配置明确使用本地 store（CloudKit disabled），不提前启用同步。
- 新增应用级 CloudSyncSettings 值类型，并将全局开关默认 OFF 持久化到本机 UserDefaults（不放入 CloudKit 数据模型，避免设置控制其自身同步容器的循环依赖）。
- 新增本地文件夹授权服务：校验目录、写权限、安全书签及与已有本地库根目录的重叠；新增 macOS `LibraryCreationService`，组合数据库创建与文件夹授权流程供 UI 调用。
- 新建库 UI 尚未接入；等待用户确认 UI 后再接入，不在本阶段擅自改 UI。
- CI 与 macOS 编译结果以本阶段最新 HEAD 对应的 Actions run 为准；尚未完成人机交互验收。
