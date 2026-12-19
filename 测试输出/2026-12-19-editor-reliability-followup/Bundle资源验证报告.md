# Bundle 资源验证报告

基线：`9f936873082a0c76922b1325480418e18c79c14a`
取样时机：macOS A11、iOS A14 均为 `** BUILD SUCCEEDED **` 后立即取样；原始日志见 `Bundle资源SHA256原始日志.txt`、`macOS构建日志.txt`、`iOS构建日志.txt`。

## 1. 五处 Bundle + 源码一致性：PASS

| 位置 | `index.html` SHA256 | JS SHA256 |
|---|---|---|
| 源码 `editor-dist/` | `669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96` | `c895890ad9f1bb4373ce1d45967136073ab8a36f82aad95e1f5399895e338443` |
| SwiftPM Package bundle（`.build/out/Products/Debug/…`） | 同上 | 同上 |
| macOS DerivedData Package bundle | 同上 | 同上 |
| macOS App bundle（`Markwise.app/Contents/Resources/…`） | 同上 | 同上 |
| iOS Simulator Package bundle | 同上 | 同上 |
| iOS Simulator App bundle（`Markwise.app/…`） | 同上 | 同上 |

- `index.html` 414 B，`assets/index-NKTO4hMB.js` 537,802 B。
- 六份 `index.html`、六份 JS 全部一致。

## 2. 构建退出码与日志

| 构建 | 退出码 | 结果 | 关键日志 |
|---|---|---|---|
| macOS 正常（全新 DD） | 0 | BUILD SUCCEEDED | 无 “folder doesn’t exist”，无 failed commands |
| macOS 删资源增量 | 65 | BUILD FAILED | `MarkwiseEditor H5 resources are missing or empty` + 修复命令 |
| macOS 恢复重建 | 0 | BUILD SUCCEEDED | 无 failed commands |
| iOS 正常（全新 DD） | 0 | BUILD SUCCEEDED | 无 failed commands |
| iOS 删资源增量 | 65 | BUILD FAILED | 同上提示 |
| iOS 恢复重建 | 0 | BUILD SUCCEEDED | 无 failed commands |
| E 段失败构建（删资源） | 65 | BUILD FAILED | 同上提示 |

第二十轮 P2-01（正向构建 `The folder “ValidateEditorResources” doesn’t exist.` + 1 failure）**已消失**：本轮 macOS/iOS 全部日志中该字符串出现 0 次，正向构建的 “The following build commands failed” 出现 0 次。

## 3. 失败构建后的残留：P2-03 仍存在

```
E_FAIL_EXIT=65
package_bundle=PRESENT app_bundle=PRESENT
669ce042…ac96  …/dd-mac/…/MarkwiseEditor_MarkwiseEditor.bundle/…/index.html
669ce042…ac96  …/dd-mac/…/Markwise.app/…/MarkwiseEditor_MarkwiseEditor.bundle/…/index.html
```

- 失败构建退出 65，守卫生效；
- 但 Package bundle 与 App bundle 都保留上次成功的旧文件；
- 因此“Bundle 中存在 `index.html`”不能作为构建成功或资源校验通过的证据，必须同时核对退出码与 Package bundle（本轮结论均按此口径）。

## 4. 新增观察：`editor-resources-valid` 被打进 App Bundle（P3-05）

```
…/dd-mac/…/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-resources-valid
…/dd-mac/…/Markwise.app/…/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-resources-valid
…/dd-ios/…/Markwise.app/…/MarkwiseEditor_MarkwiseEditor.bundle/editor-resources-valid
```

- 0 字节标记文件同时出现在 `BuildToolPluginIntermediates` 与 App 内的资源 bundle；
- 不影响构建与运行，但会把内部校验标记作为资源随 App 分发，属于轻微冗余；
- 建议把标记写到不参与资源拷贝的中间目录，或在打包时排除。

## 5. 结论

五处 Bundle 与源码一致，正向/负向构建退出码与日志均符合预期，P2-01 已修复；P2-03（失败残留）仍存在，需继续使用“退出码 + Package bundle + 日志”三条件验收；新增 P3-05（标记文件进入 App 资源）。
