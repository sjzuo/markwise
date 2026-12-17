# Markwise

Markwise 是面向技术文档维护者与长时间写作者的多端 Markdown 写作产品，强调专注、克制与高可读的写作体验。

**唯一的编辑呈现方式是所见即所得（WYSIWYG / Live Preview）**：用户在一块排好版的画布上直接写作，Markdown 只是底层文档格式，不是另一个“源码工作区”。产品不提供源码/预览左右分屏、不提供纯源码视图切换，也不提供渲染/源码双 Tab。

> **项目状态**：仓库当前只有产品与技术设计文档，没有应用源码树，也没有自动化测试。设计规范不等于功能已经实现，请勿把“已设计”读成“已上线”。

## 产品原则

- 单一 WYSIWYG 编辑画布；不做源码/预览分屏、源码模式切换、源码/预览双 Tab。
- 安静、极简、长文可读的写作体验。
- 扎实的 Markdown 支持：标题、列表、任务列表、表格、引用、链接、代码块。
- macOS、iPadOS、iOS 三端一致的编辑体验。

## 从这里开始

- [文档中心](docs/README.md)
- [强制开发规则](AGENTS.md)：UI 设计优先、H5/原生边界、明确可行性结论、保护已验证功能。
- [文档规范与归属](docs/DOCUMENTATION-STANDARDS.md)
- [架构决策记录（ADR-001–013）](docs/adr/README.md)
- [术语表](docs/GLOSSARY.md)
- [变更记录](CHANGELOG.md)
- [历史版本索引](archive/README.md)

## 文档状态

现行设计与研发基准是 **v1.1.2 开发文档**（[docs/product/Markwise-Development-Spec-v1.1.2.md](docs/product/Markwise-Development-Spec-v1.1.2.md)）。按主题拆分出的文档处于 Draft / Proposed 状态，只有在迁移并评审通过后才对相应主题生效；历史版本仅用于追溯，不是并行的需求来源。

## 仓库结构

```text
.
├── README.md
├── CHANGELOG.md
├── docs/
│   ├── 00-overview/ … 10-user-guide/   # 按主题拆分（Draft）
│   ├── adr/                            # ADR-001–013 + 模板
│   ├── reports/                        # 审计与验证记录
│   ├── product/                        # 现行基准 v1.1.2
│   ├── design/                         # Stitch 设计输入简报
│   ├── archive/                        # v1.0 / v1.1 / v1.1.1 原始快照
│   ├── DOCUMENTATION-STANDARDS.md
│   └── GLOSSARY.md
├── archive/                            # 归档索引与迁移说明
└── UI 设计/                            # iMac 主工作区设计稿
```

## 协作约定

1. 先查文档中心，确认该主题的权威文档，再动手改。
2. 未验证的设计要显式标注，不要把计划中的行为写成已实现。
3. 影响系统边界、数据归属、持久化、同步、接口或安全的决定，落成 ADR。
4. 验证证据与测试记录放在 `docs/reports/`。
5. 历史快照保持字节级不变，修正写进现行文档，不回改归档。

## 开发与贡献

应用源码与构建流程就位后，再补充实现说明。文档改动请遵循[文档规范](docs/DOCUMENTATION-STANDARDS.md)。

## 许可

仓库中未发现 LICENSE 文件。对外复用前，授权与许可条款需由项目所有者确认。
