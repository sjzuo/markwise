# Markwise 项目说明

Markwise 是面向技术文档维护者与长时间写作者的多端 Markdown 写作产品，强调专注、克制与高可读的写作体验。

**唯一的编辑呈现方式是所见即所得（WYSIWYG / Live Preview）**：用户在排版后的单一画布上直接写作。Markdown 是底层文档格式，不提供源码/预览分屏、纯源码模式或源码/预览双 Tab。

## 产品原则
- 单一 WYSIWYG 编辑画布。
- 安静、极简、适合长文阅读的写作体验。
- 支持标题、列表、任务列表、表格、引用、链接和代码块。
- 产品覆盖 macOS、iPadOS、iOS；采用一个 Git 仓库、一个 Xcode 工程、macOS 与 iOS 两个 App Target。iPhone 与 iPad 共用 iOS Target。

## 项目入口
- [文档中心](README.md)
- [强制开发规则](../AGENTS.md)
- [文档维护规范](DOCUMENTATION-STANDARDS.md)
- [现行开发基准 v1.1.2](product/Markwise-Development-Spec-v1.1.2.md)
- [开发执行计划](09-delivery/development-execution-plan.md)
- [构建与交付](09-delivery/build-and-release.md)
- [架构决策记录](adr/README.md)
- [UI 设计稿](design/UI%20设计/iMac/主工作区/主工作区代码.html)

## 当前仓库结构

```text
.
├── AGENTS.md
├── MarkwiseApp/
│   └── Markwise/
│       └── Markwise.xcodeproj/       # Xcode 工程与 App Targets
├── Packages/
│   ├── MarkwiseCore/                 # 跨平台共享领域核心
│   └── MarkwiseEditor/               # 自包含编辑器 Package
│       ├── Editor/                   # H5 源码、桥接协议与测试
│       ├── Plugins/                  # SwiftPM 构建期资源校验插件
│       └── Sources/MarkwiseEditor/   # 原生宿主、Bridge、会话与资源
├── UI 设计/                          # 已确认设计稿
├── UI 验收截图/
├── 测试输出/
└── docs/                             # 项目文档、设计稿与历史资料
```

## 当前实现状态

- 当前 Xcode 工程位于 `MarkwiseApp/Markwise/Markwise.xcodeproj`。
- macOS 与 iOS App Target 位于同一 Xcode 工程；iOS Target 当前仍为技术验证阶段，界面实现须等待对应 UI 设计确认。
- `Packages/MarkwiseCore` 承载跨平台共享领域逻辑。
- `Packages/MarkwiseEditor` 封装编辑器公开入口、Swift/WKWebView 宿主、JSBridge、会话层、H5 源码、构建配置和编译资源。App 仅通过 Package 的公开 API 使用编辑器。
- H5 编译资源输出到 `Packages/MarkwiseEditor/Sources/MarkwiseEditor/Resources/editor-dist`。干净克隆后需先执行 Package 内 H5 构建；若资源入口缺失，SwiftPM 构建期校验插件必须使构建失败，不得产生“构建成功但编辑器不可用”的结果。
- 设计文档中的功能只有在代码实现并通过相应验证后，才能标记为已实现或已验证。

## 开发约定

1. 开发前必须检查对应 UI 设计；缺少设计的具体功能暂停，不影响有设计依据的其他功能。
2. 编辑画布由 H5 实现；应用外壳、导航、文件管理、Inspector、工具栏和系统服务由原生实现。
3. 编辑器内部实现统一归属 `Packages/MarkwiseEditor`；禁止重新建立独立的旧平台编辑器源码目录。
4. 保护已经完成并验证通过的行为，改动后执行相应回归测试。
5. 共享业务逻辑，不强求共享所有 UI；平台专属 API 在对应 App Target 或 Package 内部适配。
6. 优先使用免费、开源工具和依赖。
