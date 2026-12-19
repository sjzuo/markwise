# Bundle 与标记文件验证

基准 SHA：`27211039fcf5f5cb0d70658829bc345404109bdf`

## 1. 验证方法

- 资源缺失/空文件用例在 `/tmp/r22/pkgroot/MarkwiseEditor`（仓库包副本，`MarkwiseCore` 同级副本）执行，`--scratch-path /tmp/r22/scratch`，仓库内 `index.html` 未移动。
- App bundle 依赖 Xcode 构建，因 P0-01 未产生，标记为 NOT TESTED。
- 判定不只看文件是否存在，同时记录**构建退出码**与**Package bundle 哈希**。

## 2. 源码与 Package bundle

| 位置 | 文件 | 大小 | SHA256 |
|---|---|---|---|
| 源码 | `Sources/MarkwiseEditor/Resources/editor-dist/index.html` | 414 B | `669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96` |
| Package bundle | `Contents/Resources/editor-dist/index.html` | 414 B | 同上 ✅ |
| 源码 | `assets/index-NKTO4hMB.js` | 537,802 B | `c895890ad9f1bb4373ce1d45967136073ab8a36f82aad95e1f5399895e338443` |
| Package bundle | `Contents/Resources/editor-dist/assets/index-NKTO4hMB.js` | 537,802 B | 同上 ✅ |

结论：PASS，资源内容与源码逐字节一致。

## 3. 标记文件

| 位置 | 大小 | SHA256 |
|---|---|---|
| 插件输出 `plugins/outputs/.../ValidateEditorResources/editor-resources-valid` | 0 B | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| Package 资源包 `MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-resources-valid` | 0 B | 同上 |

结论：**FAIL（P3-05）**——标记文件仍被复制进资源包，会随 Package/App 分发。

## 4. App Bundle

| 目标 | 结果 |
|---|---|
| macOS App（`/tmp/r22/dd-mac`） | NOT TESTED：构建退出 65（P0-01），未产出 App |
| iOS Simulator App（`/tmp/r22/dd-ios`） | NOT TESTED：构建退出 65（P0-01），未产出 App |

## 5. 构建退出码汇总

| 场景 | 退出码 |
|---|---|
| 正常构建（全新 scratch） | 0 |
| 重复构建（命中缓存） | 0 |
| 删除 `index.html` | 1 |
| 清空 `index.html` | 1 |
| 恢复资源 | 0 |
| macOS App 构建 | 65 |
| iOS Simulator 构建 | 65 |

## 6. 风险提示

失败构建不会清理上一次成功的 `editor-dist`，因此**不能**用“bundle 里还有 index.html”证明资源校验通过；必须同时看退出码与 Package bundle 内容（本轮 G3/G5 均按此口径判定）。
