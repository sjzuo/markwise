# Bundle 资源校验（第二十五轮）

基准 SHA `9b311ca`。DerivedData：`/tmp/r25/dd-mac`、`/tmp/r25/dd-ios`；SwiftPM scratch：`/tmp/r25/scratch`。

## 1. 源资源基准

| 文件 | 大小 | SHA256 |
|---|---|---|
| `Packages/MarkwiseEditor/Sources/MarkwiseEditor/Resources/editor-dist/index.html` | 414 B | `669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96` |
| `.../editor-dist/assets/index-NKTO4hMB.js` | 537,802 B | `c895890ad9f1bb4373ce1d45967136073ab8a36f82aad95e1f5399895e338443` |
| marker（0 字节空文件） | 0 B | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |

## 2. 正常构建后的 Bundle

### macOS `Markwise.app`

```
Contents/Resources/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/
├── editor-dist/
│   ├── index.html                414 B       669ce042…d90ac96  ✅ 与源码一致
│   └── assets/index-NKTO4hMB.js  537,802 B   c895890a…5e338443 ✅ 与源码一致
└── editor-resources-valid        0 B         ❌ 不应存在
```

### iOS Simulator `Markwise.app`

```
MarkwiseEditor_MarkwiseEditor.bundle/
├── editor-dist/index.html        414 B       669ce042…d90ac96  ✅
├── editor-dist/assets/index-NKTO4hMB.js       c895890a…5e338443 ✅
└── editor-resources-valid        0 B         ❌ 不应存在
```

### Package bundle（两平台 Products）

```
Debug*/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/
├── editor-dist/…                 ✅
└── editor-resources-valid        ❌ 不应存在
```

## 3. marker 落点汇总

| 位置 | 是否应存在 | 实测 |
|---|---|---|
| `Build/Intermediates.noindex/BuildToolPluginIntermediates/…/ValidateEditorResourcesPlugin/editor-resources-valid` | 是 | 存在（1 处） |
| Package bundle `Contents/Resources/editor-resources-valid` | 否 | 存在 |
| macOS App bundle 内 `…/Contents/Resources/editor-resources-valid` | 否 | 存在 |
| iOS App bundle 内 `…/editor-resources-valid` | 否 | 存在 |
| SwiftPM scratch `plugins/outputs/…/editor-resources-valid` | 是 | 存在 |
| 源码目录 `Sources/.../editor-dist/editor-resources-valid` | 否 | 不存在（该点是好的） |

判定：**FAIL（P3-05 回归）**。`outputFiles` 声明在 `pluginWorkDirectory`，但 SwiftPM 把构建命令输出作为目标产物复制进资源 Bundle，导致 marker 再次进包。

## 4. 负向场景下 Bundle 状态

| 场景 | 退出码 | Bundle 内 index.html | 判定 |
|---|---|---|---|
| macOS 删除 → 增量构建 | 65 | 旧文件保留，ino 9456682 / mtime 18:58:01 未变 | 残留（P2-03） |
| macOS 清空 → 增量构建 | 65 | 同上，未被替换为 0 字节 | 残留 |
| macOS 恢复 → 构建 | 0 | `669ce042…`（重写） | 正常 |
| iOS 删除 → 增量构建 | 65 | 旧文件保留，ino 9463465 / mtime 18:58:28 未变 | 残留 |
| iOS 清空 → 增量构建 | 65 | 同上 | 残留 |
| iOS 恢复 → 构建 | 0 | `669ce042…` | 正常 |

说明：本轮已无“构建成功但产物缺 H5”的情况（上一轮 P1-01 已修复）；现在的风险是构建失败后产物目录仍保留上一次成功的资源。构建退出码是 65，不会被 CI 误判为成功，但直接取用 `Build/Products` 会拿到旧文件。

## 5. 结论

| 检查项 | 结果 |
|---|---|
| 正常构建 H5 完整、哈希一致 | PASS |
| marker 不进包 | **FAIL（P3-05 回归）** |
| 失败后旧产物处理 | **FAIL / 观察（P2-03）** |
