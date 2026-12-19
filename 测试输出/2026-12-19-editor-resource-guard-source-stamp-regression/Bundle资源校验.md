# Bundle 资源校验（第二十六轮）

基准 SHA `c8f9815`。DerivedData：`/tmp/r26/dd-mac`、`/tmp/r26/dd-ios`；SwiftPM scratch：`/tmp/r26/scratch2`。

## 1. 源资源基准

| 文件 | 大小 | SHA256 |
|---|---|---|
| `Sources/MarkwiseEditor/Resources/editor-dist/index.html` | 414 B | `669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96` |
| `.../editor-dist/assets/index-NKTO4hMB.js` | 537,802 B | `c895890ad9f1bb4373ce1d45967136073ab8a36f82aad95e1f5399895e338443` |

## 2. 三类 Bundle 内容

### macOS `Markwise.app`

```
Contents/Resources/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/
└── editor-dist/
    ├── index.html                 414 B       669ce042…d90ac96  ✅
    └── assets/index-NKTO4hMB.js   537,802 B   c895890a…5e338443 ✅
```

无 `editor-resources-valid`，无 `EditorResourcesValidation.swift`。

### iOS Simulator `Markwise.app`

```
MarkwiseEditor_MarkwiseEditor.bundle/
├── Info.plist
└── editor-dist/
    ├── index.html                 414 B       669ce042…d90ac96  ✅
    └── assets/index-NKTO4hMB.js   537,802 B   c895890a…5e338443 ✅
```

无标记文件，无生成源码。

### SwiftPM Package bundle

```
Contents/Resources/
└── editor-dist/
    ├── index.html                 （副本因测试追加注释为 479 B，终版重建后与源码一致）
    └── assets/index-NKTO4hMB.js   537,802 B   c895890a…5e338443 ✅
```

无标记文件，无生成源码。

## 3. 校验产物落点

| 位置 | 类型 | 是否符合预期 |
|---|---|---|
| `scratch2/plugins/outputs/markwiseeditor/MarkwiseEditor/destination/ValidateEditorResourcesPlugin/EditorResourcesValidation.swift` | SwiftPM 插件输出（源码） | ✅ |
| `scratch2/out/Intermediates.noindex/.../EditorResourcesValidation.o` | 编译产物 | ✅ |
| `dd-mac/Build/Intermediates.noindex/BuildToolPluginIntermediates/markwiseeditor.output/MarkwiseEditor/ValidateEditorResourcesPlugin/EditorResourcesValidation.swift` | Xcode 插件中间产物 | ✅ |
| `dd-mac/Build/Intermediates.noindex/MarkwiseEditor.build/.../Objects-normal/arm64/EditorResourcesValidation.o` | 编译产物 | ✅ |
| `dd-ios/Build/Intermediates.noindex/.../Objects-normal/{arm64,x86_64}/EditorResourcesValidation.o` | 编译产物 | ✅ |
| 任一 `Build/Products` 资源目录 | — | ✅ 不存在 |

搜索命令与结果：

```bash
find /tmp/r26/dd-mac/Build/Products /tmp/r26/dd-ios/Build/Products /tmp/r26/scratch2/out/Products \
  \( -name 'editor-resources-valid' -o -name 'EditorResourcesValidation.swift' \)
# 输出为空
```

## 4. 增量复制行为

| 步骤 | macOS Bundle `index.html` | iOS Bundle `index.html` |
|---|---|---|
| 首次构建（源码 414 B） | 414 B，`669ce042…` | 414 B，`669ce042…` |
| 修改源码（追加注释 → 439 B） | 439 B（同步更新） | 439 B（同步更新） |
| 恢复源码并重建 | 414 B，`669ce042…` | 414 B，`669ce042…` |

说明 Xcode 增量复制链路正常，改动会同步进 Bundle。

## 5. 失败构建后的产物状态（P2-03）

| 平台 | 失败前 | 失败后 |
|---|---|---|
| macOS | ino 9503516，mtime 19:06:26，`669ce042…` | 完全未变 |
| iOS | ino 9503630，mtime 19:06:28，`669ce042…` | 完全未变 |

判定：旧产物残留（FAIL）。构建退出码 65 已明确失败。

## 6. 结论

| 检查项 | 结果 |
|---|---|
| `index.html` 存在 | PASS |
| JS 资源完整 | PASS |
| SHA256 与源码一致 | PASS |
| 无 `editor-resources-valid` | **PASS（P3-05 关闭）** |
| 无 `EditorResourcesValidation.swift` 资源 | **PASS** |
| 生成源码作为编译源码 | PASS |
| 插件工作目录位置正确 | PASS |
| 失败后旧产物处理 | FAIL（P2-03 遗留） |
