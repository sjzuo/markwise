# M0 工程与编辑器会话状态

## 已建立

- 正式 Xcode 工程：`Markwise.xcodeproj`，macOS App target 最低部署版本 macOS 14。
- 独立本地 Swift Package：`Packages/MarkwiseCore`，由 Xcode App 工程引用。
- SwiftUI App 入口与 WKWebView 编辑器宿主。
- H5 编辑器工程：Vite + TypeScript + CodeMirror 6。
- H5 → Native 与 Native → H5 基础桥接传输、通道路由和协议测试。
- `EditorDocumentSnapshot`、`EditorDocumentLoadPayload` 与平台无关 `EditorSession`。
- `EditorSession` 当前支持文稿身份校验、UTF-16 ChangeSet 补丁应用、版本冲突拒绝和全量 commit；相关 Swift 测试纳入 Package 测试目标。
- GitHub Actions 包含 H5 build、Bridge tests、Swift Package tests、Xcode build 与资源打包验证。

## 当前验证

- 最新分支 HEAD：`17ad978ed1020422935b71e60cbc908f46525328`。
- GitHub Actions Run #195（`50049067706`）：success。
- 上述成功仅证明 CI 构建与自动化测试通过，不等同于真实 Mac 交互验收。

## 尚未完成 / 未验证

- `EditorSession` 尚未注入 `EditorBridge`，Web → Native 的 `content.change` / `content.commit` 尚未接入会话。
- Native → Web 的 `doc.load` / `doc.patch` 尚未端到端接通。
- 尚无真实文稿 Repository / 持久化数据源；H5 目前仍以示例文稿启动。
- v1.1.2 §5.4 定义了 `content.change` 的 `fullTextLength`、`crc32` 字段，但没有给出这两个字段的明确类型约束；不得自行猜测后写入跨端契约。
- 尚未验证连续增量更新、commit、外部变更冲突与三方合并的完整往返流程。
- 尚未在用户真实 Mac 环境进行光标、中文 IME、失焦提交等交互验收。
- 当前只有 macOS target；iPadOS / iOS target 尚未创建。

## 下一阶段

1. 明确并固定内容事件校验字段的类型约束。
2. 在 `MarkwiseMac/Sources/Features/Editor/Session/` 建立平台协调层，负责桥接事件与共享 `EditorSession` 的生命周期；传输层不直接操作持久化模型。
3. 接通 `content.change` / `content.commit`，并增加路由与冲突测试。
4. 建立真实文稿数据源后接通 `doc.load` / `doc.patch`。
5. 完成端到端与真实 Mac 验收。

## 构建命令

```sh
npm install
npm run build
npm run test:bridge
swift test --package-path Packages/MarkwiseCore
xcodebuild -project Markwise.xcodeproj -scheme MarkwiseMac -configuration Debug -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
```

## 工程与 Package 的职责边界

- `Markwise.xcodeproj` 负责 App Target、构建配置、资源和平台集成。
- `Packages/MarkwiseCore/Package.swift` 负责跨平台领域模型与纯逻辑。
- H5 编辑器保留根目录 `package.json` 管理依赖，与 Swift Package 无关。
