# Changelog

All notable changes to the Markwise project documentation and product will be recorded here.

This changelog tracks repository-level changes. It does not replace product release notes.

## Unreleased

### Fixed

- Preserve independently trashed descendants when deleting or restoring a parent folder by using cascade-owned trash timestamps in both persistence backends.
- Restore a child folder as a visible root-level folder when its parent remains trashed; document the behavior and local index metadata migration.
- Restore incremental Editor resource validation: preflight `index.html` during plugin planning, then use a generated comment-only Swift source as the build dependency stamp so it is not copied into resource bundles.

### Documentation

- Establish a structured documentation information architecture.
- Define document ownership, status labels, naming, and decision-record conventions.
- Begin migrating the v1.1.2 design baseline into focused documents.
- Document the Editor resource guard's incremental-build contract and required macOS/iOS regression sequence.

### Notes

- The current design baseline is v1.1.2; implementation status has not been independently verified.
- Second-fifth regression verified that missing/empty H5 resources now block SwiftPM, macOS and iOS Simulator incremental builds (P1-01 closed). That test also exposed marker pollution in Package/App bundles and a missing custom diagnostic on deletion; the latest source/documentation correction is awaiting another full regression. Failed Xcode builds may retain stale products under DerivedData, which must never be packaged after a nonzero exit.

## 2026-12-17

- 收敛新建库存储模式为「本地存储（文件夹）」与「数据库存储」两种。
- 取消独立 iCloud Drive 文件夹模式；数据库库改为每库独立配置 iCloud 同步开关与状态。
- 补充新建库弹窗动态联动、卸载数据影响、 多库同步隔离及库详情展示要求。
- 确认新建库默认预选「本地存储」；数据库存储的 iCloud 同步默认 OFF。
- 修正强制开发规则中的 UI 设计目录，明确当前设计稿位于仓库根目录 `UI 设计/`。
- 标注 SwiftData + CloudKit 多库隔离为实现前必须完成的技术 Spike，避免仅用 UI 状态字段伪造隔离。

## 2026-12-17 · 库与文档树交互规格

- 明确新建库为唯一使用居中模态弹窗的创建流程。
- 顶部 `+` 菜单及文件夹 `…` 菜单中的新建文稿/文件夹/子文件夹统一为零弹窗直建。
- 明确新文稿自动选中并打开 WYSIWYG 画布；新文件夹自动进入行内重命名并全选。
- 更新库、文件夹、文稿三类 `…` 菜单，补充库存储与同步入口及数据安全提示；同时标记当前文库菜单 UI 缺少「存储与同步」入口，须补齐设计后方可实现。
- 明确同一时刻最多展开一个菜单、危险操作使用警示色文字而非实心重色块。
- 明确移动、复制、导出、软删除及本地文件不被回收站物理删除的边界。
- 保留黑白极简视觉与单一连续 WYSIWYG 编辑画布，不引入源码/预览分屏或模式切换。

## Unreleased

### Added
- 建立 Library 领域模型、创建用例与 Repository 抽象。
- 增加 macOS SwiftData 本机文库元数据持久化、全局 iCloud 设置存储及本地文件夹安全授权基础。

### Changed
- iCloud 同步决策调整为应用级全局开关；新建库不再承载单库同步选项。
