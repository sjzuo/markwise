# Bundle 资源校验（第二十四轮）

基准 SHA `a6e7748`。所有 Bundle 均来自 `/tmp/r24/dd-*`，未使用默认 DerivedData。

## 1. 资源文件基准

| 文件 | 大小 | SHA256 |
|---|---|---|
| `editor-dist/index.html`（源码） | 414 B | `669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96` |
| `editor-dist/assets/index-NKTO4hMB.js` | 537,802 B | `c895890ad9f1bb4373ce1d45967136073ab8a36f82aad95e1f5399895e338443` |
| marker（历史） | — | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`（本轮 0 命中） |

## 2. 正常构建后的 Bundle

### macOS（`/tmp/r24/dd-mac/Build/Products/Debug/Markwise.app`）

```
Contents/Resources/MarkwiseEditor_MarkwiseEditor.bundle/
├── Contents/Info.plist
└── Contents/Resources/editor-dist/
    ├── index.html                    414 B  669ce042…d90ac96
    ├── .gitkeep
    └── assets/index-NKTO4hMB.js      537,802 B  c895890a…5e338443
```

### iOS Simulator（`/tmp/r24/dd-ios/Build/Products/Debug-iphonesimulator/Markwise.app`）

```
Markwise.app/MarkwiseEditor_MarkwiseEditor.bundle/
├── Info.plist
└── editor-dist/
    ├── index.html                    414 B  669ce042…d90ac96
    └── assets/index-NKTO4hMB.js      537,802 B  c895890a…5e338443
```

- marker 搜索：`find dd-mac dd-ios -name editor-resources-valid` → 空。
- Package bundle（`dd-*/Build/Products/*/MarkwiseEditor_MarkwiseEditor.bundle`）：内容与上一致，无 marker。

## 3. 负向场景下的 Bundle（构建未失败）

| 场景 | 构建退出码 | Bundle 内 index.html |
|---|---|---|
| macOS 增量 + 移走源码 | 0（BUILD SUCCEEDED） | 不存在 |
| macOS 增量 + 源码清空 | 0（BUILD SUCCEEDED） | 存在，0 B，`e3b0c442…b855` |
| iOS 增量 + 移走源码 | 0（BUILD SUCCEEDED） | 不存在 |
| macOS 全新 DD + 缺资源 | 65（BUILD FAILED） | 无产物 |
| macOS 全新 DD + 空资源 | 65（BUILD FAILED） | 无产物 |
| iOS 全新 DD + 缺资源 | 65（BUILD FAILED） | 无产物 |

**关键判读**：本轮的坏产物不是“旧 Bundle 残留”，而是“构建报成功但资源被删/清空”。不能用“Bundle 里存在 index.html”作为构建成功的判据，也不能用“Bundle 里不存在”推断构建失败——两种情况的退出码都是 0。

## 4. 恢复验证

恢复源码后增量重建（macOS、iOS 各一次）：

| 平台 | 退出码 | Bundle index.html |
|---|---|---|
| macOS | 0 | 414 B，`669ce042…d90ac96` |
| iOS | 0 | 414 B，`669ce042…d90ac96` |

源码 `git status --porcelain` 对该文件无输出，确认仓库内已完全还原。

## 5. 结论

- P3-05：**通过**，marker 已彻底从 Package、macOS App、iOS App Bundle 消失。
- Bundle 完整性：正常构建**通过**；负向场景**失败**，构建成功但产物缺失（P1-01）。
