# M0 工程创建状态

## 已建立

- 正式 Xcode 工程：`Markwise.xcodeproj`
- 共享构建 Scheme：`MarkwiseMac`
- macOS App target：`MarkwiseMac`，最低部署版本 macOS 14
- SwiftUI App 入口与 WKWebView 编辑器宿主
- H5 编辑器工程：Vite + TypeScript + CodeMirror 6
- Xcode 资源阶段将 `MarkwiseMac/Resources/editor-dist` 打包进应用 Bundle

## 尚未完成 / 未验证

- 本次提交尚未在本地 Xcode 环境构建。
- GitHub Actions 的 xcodebuild 结果待运行。
- 当前只有 macOS target；iPadOS/iOS target 将在跨端工程阶段创建，不能把当前工程描述为三端工程已完成。
- CodeMirror 当前仍是基础 Markdown 编辑器脚手架，不是最终 WYSIWYG Live Preview。
- T0.3–T0.10 尚未完成。

## 构建命令

```sh
npm install
npm run build
xcodebuild -project Markwise.xcodeproj -scheme MarkwiseMac -configuration Debug -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
```

## 工程与 Package 的职责边界

- `Markwise.xcodeproj` 是应用工程，负责 App Target、构建配置、资源和平台集成。
- `Packages/MarkwiseCore/Package.swift` 是独立本地 Swift Package，由 Xcode 工程通过本地 Package 引用接入。
- H5 编辑器保留独立的 `package.json`，与 Swift Package 无关。
- 不再把 Swift Package 当成 Xcode App 工程的替代品。
