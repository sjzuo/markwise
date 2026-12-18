# Markwise 项目说明

Markwise 是面向技术文档维护者与长时间写作者的多端 Markdown 写作产品，强调专注、克制与高可读的写作体验。

**唯一的编辑呈现方式是所见即所得（WYSIWYG / Live Preview）**：用户在排版后的单一画布上直接写作。Markdown 是底层文档格式，不提供源码/预览分屏、纯源码模式或源码/预览双 Tab。

## 产品原则
- 单一 WYSIWYG 编辑画布。
- 安静、极简、适合长文阅读的写作体验。
- 支持标题、列表、任务列表、表格、引用、链接和代码块。
- 产品目标覆盖 macOS、iPadOS、iOS；采用一个 Git 仓库、一个 Xcode 工程、两个 App Target（macOS 与 iOS）。iPhone 与 iPad 共用 iOS Target。

## 项目入口
- [文档中心](README.md)
- [强制开发规则](../AGENTS.md)
- [文档维护规范](DOCUMENTATION-STANDARDS.md)
- [现行开发基准 v1.1.2](product/Markwise-Development-Spec-v1.1.2.md)
- [开发执行计划](09-delivery/development-execution-plan.md)
- [架构决策记录](adr/README.md)
- [UI 设计稿](design/UI%20设计/iMac/主工作区/主工作区代码.html)

## 当前仓库结构

```text
.
├── AGENTS.md                         # 唯一根目录规则文件
├── Markwise.xcodeproj/               # 正式 Xcode 工程
├── MarkwiseMac/                      # macOS App Target
├── MarkwiseiOS/                       # iOS App Target（待创建；iPhone + iPad）
├── Packages/MarkwiseCore/             # 跨平台共享核心 Package
├── Editor/                           # H5 编辑器（Vite + TypeScript + CodeMirror）
├── package.json / tsconfig.json       # H5 工程配置
└── docs/                             # 全部项目文档、设计稿与历史资料
    ├── README.md                     # 文档中心入口
    ├── PROJECT-OVERVIEW.md
    ├── CHANGELOG.md
    ├── 00-overview/ … 10-user-guide/
    ├── adr/
    ├── archive/
    ├── design/
    │   └── UI 设计/
    ├── product/
    └── reports/
```

## 当前实现状态

- 已建立一个 Xcode 工程，目前只有 MarkwiseMac Target。
- MarkwiseCore Package 已将 macOS/iOS 最低平台版本提升至 27.0；MarkwiseiOS App Target 尚未创建。
- iPhone 与 iPad 将共用 iOS Target，通过自适应布局与交互适配区分体验。
- 工程最低部署基线：macOS 27.0、iOS 27.0；CI 固定使用 Xcode 27.0 与对应 27.0 SDK。
- H5 编辑器与公共协议尽可能共享；平台宿主和系统集成分别实现。
- 上述是目标架构，未创建的 Target 不得标记为已实现。
- 设计文档中的功能只有在代码实现并通过相应验证后，才能标记为已实现或已验证。

## 开发约定
1. 开发前必须检查对应 UI 设计；缺少设计的具体功能暂停，不影响有设计依据的其他功能。
2. 编辑画布由 H5 实现；应用外壳、导航、文件管理、Inspector、工具栏和系统服务由原生实现。
3. 保护已经完成并验证通过的行为，改动后执行相应回归测试。
4. 共享业务逻辑，不强求共享所有 UI；平台专属 API 留在对应 App Target。
5. 优先使用免费、开源工具和依赖。
