# Changelog

All notable changes to the Markwise project documentation and product will be recorded here.

This changelog tracks repository-level changes. It does not replace product release notes.

## Unreleased

### Documentation

- Establish a structured documentation information architecture.
- Define document ownership, status labels, naming, and decision-record conventions.
- Begin migrating the v1.1.2 design baseline into focused documents.

### Notes

- The current design baseline is v1.1.2; implementation status has not been independently verified.

## 2026-12-17

- 收敛新建库存储模式为「本地存储（文件夹）」与「数据库存储」两种。
- 取消独立 iCloud Drive 文件夹模式；数据库库改为每库独立配置 iCloud 同步开关与状态。
- 补充新建库弹窗动态联动、卸载数据影响、多库同步隔离及库详情展示要求。
- 标注 SwiftData + CloudKit 多库隔离为实现前必须完成的技术 Spike，避免仅用 UI 状态字段伪造隔离。
