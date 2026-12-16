<<<<<<< HEAD
# Markwise Documentation

This is the entry point for product, design, architecture, engineering, quality, delivery, and user documentation.

## Current source of truth

During migration, **v1.1.2 is the current design baseline**. The original file remains source material. A topic becomes authoritative in its new location only after migration and review. Extracted Draft/Proposed documents are provisional.

## Documentation map

| Area | Scope | Status |
|---|---|---|
| [00 · Overview](00-overview/README.md) | Project context, scope, glossary | Draft migrated |
| [01 · Product](01-product/README.md) | Product requirements, MVP, roadmap | Draft migrated |
| [02 · Design](02-design/README.md) | Information architecture, interaction and visual design | Draft migrated |
| [03 · Architecture](03-architecture/README.md) | System boundaries and architecture overview | Draft migrated |
| [04 · Native](04-native/README.md) | SwiftUI, SwiftData, platform integration | Draft migrated |
| [05 · Editor](05-editor/README.md) | CodeMirror 6 and editor behavior | Draft migrated |
| [06 · Bridge](06-bridge/README.md) | Native/web bridge contracts | Draft migrated |
| [07 · Storage & Sync](07-storage-sync/README.md) | Persistence, files, CloudKit, conflict handling | Draft migrated |
| [08 · Quality](08-quality/README.md) | Testing, performance, reliability, privacy | Draft migrated · Not executed |
| [09 · Delivery](09-delivery/README.md) | Build, release, free-first CI/CD | Draft migrated · Not configured |
| [10 · User Guide](10-user-guide/README.md) | Onboarding, editor, library, troubleshooting | Draft migrated · Behavior unverified |
| [ADR](adr/README.md) | 13 normalized architecture decision records | Proposed · Awaiting approval |
| [Reports](reports/README.md) | Audits and validation evidence | Structure created |

## Document status labels

- **Draft** — being written; not yet reviewed.
- **Proposed** — a concrete proposal awaiting a decision.
- **Accepted** — reviewed and approved as the current project decision.
- **Implemented** — implementation evidence exists and is linked.
- **Verified** — validated by a recorded test, experiment, or review.
- **Deprecated** — no longer recommended; replacement is linked.
- **Archived** — retained for historical traceability only.

“Implemented” and “Verified” require evidence. A document may carry multiple applicable statuses, for example “Accepted · Not yet implemented”.

## Migration rules

1. Preserve original meaning and useful detail; do not silently discard requirements.
2. Split by topic, not merely by original chapter length.
3. Add source references to v1.1.2 sections during migration.
4. Resolve contradictions explicitly; record consequential decisions as ADRs.
5. Separate normative requirements, implementation notes, and validation evidence.
6. Keep this index updated as each topic is migrated and reviewed.
7. Prefer free tooling; disclose any optional cost or paid dependency before adoption.

## Historical source

See [the archive index](../archive/README.md) for v1.0–v1.1.2 source documents and their precedence.
=======
# Markwise 文档中心

本目录按“现行规范 / 设计输入 / 历史归档”组织。产品与研发的现行基准为 v1.1.2。

## 现行产品与研发规范

- [Markwise 开发文档 v1.1.2](product/Markwise-Development-Spec-v1.1.2.md)：当前唯一现行基准，包含产品定义、三端信息架构、UI/UX 交互规范、技术架构、接口协议、里程碑与验收标准。

## 设计资料

- [Stitch UI 设计输入简报](design/Markwise-Stitch-Design-Brief.md)：为 Gemini 和 Google Stitch 整理的精简设计输入。优先上传此文件；如需更完整的产品细节，再附上 v1.1.2 开发文档。

## 历史版本

- [v1.1.1](archive/Markwise-Development-Spec-v1.1.1.md)
- [v1.1](archive/Markwise-Development-Spec-v1.1.md)
- [v1.0](archive/Markwise-Development-Spec-v1.0.md)

历史文档仅用于追溯演进，不作为新设计或开发的当前依据。

## 文档维护规则

1. 新的正式产品/研发基准应提升版本号，并明确替代的旧版本。
2. 现行规范放在 product/；面向设计、评审或外部 AI 工具的提炼资料放在 design/。
3. 被替代的版本移动到 archive/，保留原始内容，不覆盖历史记录。
4. 根目录只保留项目入口 README.md，避免多个版本文档散落。
>>>>>>> docs/organize-product-docs
