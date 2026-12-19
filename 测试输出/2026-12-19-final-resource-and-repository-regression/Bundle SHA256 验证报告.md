# Bundle 资源 SHA256 验证报告

基线：`65ce06100f90a336512cb5c2f6bb55e6f89dd6bd`
取样时机：B3（macOS 恢复重建）与 B6（iOS 恢复重建）均 `** BUILD SUCCEEDED **` 后立即取样。
原始日志：`/tmp/r21/logs/G-bundle.log`。

## 1. 五处 Bundle + 源码一致性（PASS）

| 位置 | `index.html` SHA256 | JS SHA256 |
|---|---|---|
| 源码 `Packages/MarkwiseEditor/Sources/MarkwiseEditor/Resources/editor-dist/` | `669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96` | `c895890ad9f1bb4373ce1d45967136073ab8a36f82aad95e1f5399895e338443` |
| Package bundle（`Packages/MarkwiseEditor/.build/out/Products/Debug/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-dist/`） | 同上 | 同上 |
| macOS DerivedData Package bundle（`/tmp/r21/dd-mac/Build/Products/Debug/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-dist/`） | 同上 | 同上 |
| macOS App bundle（`/tmp/r21/dd-mac/Build/Products/Debug/Markwise.app/Contents/Resources/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-dist/`） | 同上 | 同上 |
| iOS Simulator Package bundle（`/tmp/r21/dd-ios/Build/Products/Debug-iphonesimulator/MarkwiseEditor_MarkwiseEditor.bundle/editor-dist/`） | 同上 | 同上 |
| iOS Simulator App bundle（`/tmp/r21/dd-ios/Build/Products/Debug-iphonesimulator/Markwise.app/MarkwiseEditor_MarkwiseEditor.bundle/editor-dist/`） | 同上 | 同上 |

- `index.html`：414 B
- `assets/index-NKTO4hMB.js`：537,802 B
- 六份 `index.html`、六份 JS 全部一致；`npm run build` 重跑后产物 SHA256 仍相同（构建确定性）。

## 2. 失败构建后的残留检查（PASS 方法 / P2-03 风险）

复现步骤（macOS，`/tmp/r21/dd-mac`）：

1. 先完成一次成功构建（App 与 Package bundle 均为有效 `index.html`）。
2. 删除 `Packages/MarkwiseEditor/Sources/MarkwiseEditor/Resources/editor-dist/index.html`。
3. 执行 `xcodebuild … -derivedDataPath /tmp/r21/dd-mac build`。
4. 检查两处 bundle。

实测：

```
G_FAIL_BUILD_EXIT=65
packageBundle_exists=YES
appBundle_exists=YES
```

结论：

- 构建确实失败（退出 65），守卫生效。
- 但 **Package bundle 与 App bundle 都保留上一次成功构建的旧 `index.html`**，失败构建没有清除它们。
- 因此“只看 App bundle 里有没有 `index.html`”在失败构建后仍会返回 YES，**不能作为资源校验通过的证据**。本轮结论一律以“退出码 + Package bundle + 构建日志”联合判定。
- 该残留与第十九轮 P2-09 的表现不同（当时 Package bundle 被清空）；`prebuildCommand` 改为在打包前失败后，旧产物不再被清掉，残留更隐蔽，记 P2-03。

## 3. 恢复后重建

```
G_RESTORE_BUILD_EXIT=0
packageBundle_exists=YES
appBundle_exists=YES
669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96  …/dd-mac/…/MarkwiseEditor_MarkwiseEditor.bundle/…/index.html
669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96  …/dd-mac/…/Markwise.app/…/index.html
```

恢复资源后重建成功，两处 SHA256 与源码一致。

## 4. 结论

G1 五处 Bundle 内容一致性 **PASS**；G2/G3 的验收方法 **PASS**，但暴露 P2-03：失败构建会留下旧产物，后续任何“Bundle 存在即通过”的验收口径都不可靠。
