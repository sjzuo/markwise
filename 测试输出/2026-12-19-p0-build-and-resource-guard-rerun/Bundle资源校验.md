# Bundle 资源校验

基准 SHA：`6220940a11841e2ec08180fd8cd1d501bcf7143e`
构建：全新 DerivedData（`/tmp/r23/dd-mac`、`/tmp/r23/dd-ios`），均 `** BUILD SUCCEEDED **`，退出 0。

## 1. 源码

| 文件 | 大小 | SHA256 |
|---|---|---|
| `editor-dist/index.html` | 414 B | `669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96` |
| `editor-dist/assets/index-NKTO4hMB.js` | 537,802 B | `c895890ad9f1bb4373ce1d45967136073ab8a36f82aad95e1f5399895e338443` |

## 2. 五处对比

| 位置 | index.html | JS |
|---|---|---|
| 源码 | `669ce042…ac96` | `c895890…e338443` |
| macOS Package bundle（`MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-dist`） | 一致 | 一致 |
| macOS App bundle（`Markwise.app/Contents/Resources/MarkwiseEditor_MarkwiseEditor.bundle/…`） | 一致 | 一致 |
| iOS Package bundle（`Debug-iphonesimulator/MarkwiseEditor_MarkwiseEditor.bundle/editor-dist`） | 一致 | 一致 |
| iOS App bundle（`Markwise.app/MarkwiseEditor_MarkwiseEditor.bundle/editor-dist`） | 一致 | 一致 |

结论：PASS，五处资源逐字节一致。

## 3. marker 文件

| 目标 | 路径 | 大小 | SHA256 |
|---|---|---|---|
| macOS App | `Markwise.app/Contents/Resources/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-resources-valid` | 0 B | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| iOS App | `Markwise.app/MarkwiseEditor_MarkwiseEditor.bundle/editor-resources-valid` | 0 B | 同上 |
| macOS 插件中间目录 | `dd-mac/Build/Intermediates.noindex/BuildToolPluginIntermediates/…/ValidateEditorResources/editor-resources-valid` | 0 B | 同上 |
| iOS 插件中间目录 | `dd-ios/Build/Intermediates.noindex/…/editor-resources-valid` | 0 B | 同上 |

结论：**FAIL（P3-05）**。标记文件除插件目录外，还出现在两平台的 Package bundle 与最终 App Bundle 内。

## 4. 失败构建残留

步骤：正常构建成功 → 移走 `index.html` → 同 DerivedData 再构建。

| 平台 | 退出码 | 关键错误 | App Bundle 内旧 `index.html` |
|---|---|---|---|
| macOS | 65 | `Build input file cannot be found: …/editor-dist/index.html` / `** BUILD FAILED **` | **仍存在**（上次成功产物） |
| iOS Simulator | 65 | 同上 | **仍存在** |

结论：**FAIL（P2-03）**。校验失败不会清理已拷贝资源，bundle 可能携带旧 H5。

## 5. 恢复资源后重建

| 平台 | 退出码 | 结果 |
|---|---|---|
| macOS | 0 | `** BUILD SUCCEEDED **`，资源哈希与源码一致 |
| iOS Simulator | 0 | `** BUILD SUCCEEDED **`，资源哈希与源码一致 |

## 6. 判定口径提醒

本轮判定均以“**构建退出码 + Package bundle 内容 + App bundle 内容 + SHA256**”四者共同结论，不以单一文件是否存在为准。第 4 节即为“只看 bundle 会误判”的实例。
