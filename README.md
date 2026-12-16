# Markwise

<<<<<<< HEAD
Markwise is a Markdown-first writing and editing product designed for a focused, cross-device writing experience.

> **Project status:** Product and technical design documentation is being reorganized. The repository inventory reviewed for this documentation pass contains design documents, but no application source tree or automated test suite was present. Do not interpret a design specification as proof that a feature has shipped.

## Start here

- [Documentation hub](docs/README.md)
- [Documentation structure and ownership](docs/DOCUMENTATION-STANDARDS.md)
- [Product and architecture decision records](docs/adr/README.md)
- [Terminology](docs/GLOSSARY.md)
- [Change history](CHANGELOG.md)
- [Historical design documents](archive/README.md)

## Documentation status

The current design baseline is the **Markwise v1.1.2 development document**. It is the source material for the reorganized documentation, not an implementation-status report. Historical versions are retained for traceability and are not parallel sources of current requirements.

## Repository layout

```text
.
├── README.md
├── CHANGELOG.md
├── docs/
│   ├── 00-overview/
│   ├── 01-product/
│   ├── 02-design/
│   ├── 03-architecture/
│   ├── 04-native/
│   ├── 05-editor/
│   ├── 06-bridge/
│   ├── 07-storage-sync/
│   ├── 08-quality/
│   ├── 09-delivery/
│   ├── 10-user-guide/
│   ├── adr/
│   └── reports/
└── archive/
    └── v1.1.2/
```

## Working with this repository

1. Use the documentation hub to find the authoritative document for a topic.
2. Mark unverified design choices explicitly; do not describe planned behavior as implemented.
3. Record material architecture decisions as ADRs.
4. Add validation evidence and test reports under `docs/reports/`.
5. Keep historical source documents unchanged in the archive.

## Development and contribution

Implementation instructions will be added when the application source and build workflow are available. For documentation changes, follow [the documentation standards](docs/DOCUMENTATION-STANDARDS.md).
=======
A clean, focused, cross-platform Markdown writing and editing app.

Markwise is a Markdown-first writing environment for technical authors and long-form writers. Its only editing presentation is **WYSIWYG / Live Preview**: users edit directly on one typeset document canvas. Markdown syntax is the underlying document format, not a separate source-editor workspace.

## Product principles

- One WYSIWYG editing canvas; no source/preview split view, no source-mode switch, and no source/preview tabs.
- A calm, minimal, highly readable writing experience.
- Strong Markdown support for headings, lists, task lists, tables, quotes, links, and code blocks.
- A consistent experience across macOS, iPadOS, and iOS.

## Documentation

The documentation has been organized under [docs/](docs/README.md).

- **Current product and development baseline:** [v1.1.2 specification](docs/product/Markwise-Development-Spec-v1.1.2.md)
- **For Gemini / Google Stitch UI generation:** [Stitch UI design brief](docs/design/Markwise-Stitch-Design-Brief.md)
- **Historical specifications:** [docs/archive/](docs/README.md)

The v1.1.2 specification is the current source of truth. Archived versions are retained for historical reference only.
>>>>>>> docs/organize-product-docs

## Repository layout

<<<<<<< HEAD
No license file was present in the repository inventory at the time of this documentation review. All rights and licensing terms should be confirmed by the project owner before external reuse.
=======
    .
    ├── README.md
    └── docs
        ├── README.md
        ├── product
        │   └── Markwise-Development-Spec-v1.1.2.md
        ├── design
        │   └── Markwise-Stitch-Design-Brief.md
        └── archive
            ├── Markwise-Development-Spec-v1.0.md
            ├── Markwise-Development-Spec-v1.1.md
            └── Markwise-Development-Spec-v1.1.1.md

## Status

Project under construction. See the current specification for product scope, architecture, milestones, and acceptance criteria.
>>>>>>> docs/organize-product-docs
