# Markwise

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

## License

No license file was present in the repository inventory at the time of this documentation review. All rights and licensing terms should be confirmed by the project owner before external reuse.
