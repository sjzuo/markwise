# ADR-017：统一采用 Xcode 27.0 与 Apple 平台 27.0 部署基线

- 状态：Accepted
- 日期：2026-12-18
- 决策范围：Xcode 工具链、macOS/iOS 最低部署版本与持续集成环境

## 背景

Markwise 采用一个 Xcode 工程、macOS 与 iOS 两个 App Target、共享 MarkwiseCore Package。为避免本地与 CI 使用不同 SDK 导致构建结果不一致，需要明确固定工具链与平台部署基线。

## 决策

1. CI 使用 GitHub-hosted `xcode-27` Runner，并明确选择 Xcode 27.0。
2. CI 必须校验 Xcode 版本为 27.0、macOS SDK 为 27.0、iOS SDK 为 27.0。
3. MarkwiseMac 的最低部署版本设为 macOS 27.0。
4. MarkwiseiOS 的目标最低部署版本设为 iOS 27.0；在 iOS App Target 创建前，先在 Xcode Project 级配置中固定该基线。
5. MarkwiseCore Package 的 macOS 与 iOS 平台最低版本均设为 27.0。
6. 不保留旧系统版本兼容目标；产品支持范围以 macOS 27 / iOS 27 及以上为准。

## 影响与约束

- 运行 Markwise 的设备必须安装 macOS 27 或 iOS 27 及以上版本。
- `xcode-27` Runner 为 Apple Silicon arm64 环境；CI 结果不覆盖 Intel Runner。
- 当前仓库尚未创建 MarkwiseiOS App Target。因此现阶段 CI 可以验证 iOS 27 SDK 可用性与共享 Package 的 iOS 平台声明，但不能将其描述为 iOS App 已完成构建。
- 新增 MarkwiseiOS Target 后，必须增加 iOS Simulator build/test job，并使用 iOS 27.0 Simulator runtime。
- CI 构建通过不替代真实 macOS、iPhone 与 iPad 设备上的交互验收。

## 验证要求

- 输出并检查 Xcode 版本。
- 检查 macOS SDK 与 iOS SDK 版本均为 27.0。
- 执行 H5 构建、JSBridge 测试、MarkwiseCore 测试和 macOS App 构建。
- iOS Target 建立后，补充 iOS Simulator 编译与自动化测试。
