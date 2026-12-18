# ADR-016：一个 Xcode 工程，两个 App Target，共享核心 Package

- 状态：Accepted
- 日期：2026-12-18
- 决策范围：仓库组织、Xcode 工程、平台 Target 与共享代码边界

## 背景

Markwise 面向 macOS、iPadOS 与 iOS。产品需要共享文稿模型、业务规则、Markdown 编辑内核和 Bridge 契约，同时保留桌面与移动平台不同的原生交互体验。拆成两个独立 Xcode 工程会增加工程配置、依赖版本、共享代码和 CI 维护成本；将三个平台放进单一 App Target 又会混淆平台生命周期、系统 API、签名能力和 UI 适配边界。

## 决策

采用一个 Git 仓库、一个 Markwise.xcodeproj、两个独立 App Target 和一个共享 Swift Package：

1. MarkwiseMac：macOS App Target。
2. MarkwiseiOS：iOS App Target，同时支持 iPhone 与 iPad，不单独创建 iPad Target。
3. Packages/MarkwiseCore：跨平台领域模型、业务规则、用例、仓储协议和平台无关协调逻辑。
4. Editor/：共享 H5 编辑器内核与公共协议；WKWebView 宿主和平台集成按 Target 分别适配。

## 边界规则

- Core 不依赖 App Target，不包含平台专属 UI、应用入口或平台文件访问实现。
- 平台专属文件访问、窗口/场景生命周期、菜单、快捷键、触控和键盘适配留在对应 Target。
- 共享业务逻辑与数据契约，不强求 macOS/iOS 共用相同应用壳或页面布局。
- iPhone 与 iPad 共用 iOS Target，通过自适应布局、窗口尺寸与输入方式适配。
- 不创建第二个独立 Xcode 工程，除非未来出现明确的组织或交付隔离需求并经项目负责人重新决策。

## 当前落地状态

当前仓库已有 Markwise.xcodeproj、MarkwiseMac Target 和支持 macOS/iOS 的 MarkwiseCore Package；MarkwiseiOS Target 尚未创建。此 ADR 确认目标架构，不将未完成的 iOS 工程配置标记为已实现。

## 后续步骤

1. 审计 macOS Target 的平台专属依赖。
2. 将平台无关业务逐步收敛至 MarkwiseCore。
3. 确认 iPhone/iPad UI 设计覆盖。
4. 在现有 Xcode 工程中新增 iOS Target。
5. 建立 macOS、iOS 与共享 Core 的独立 CI 验证。
6. 在真实 iPhone/iPad 设备或模拟器完成交互验收。
