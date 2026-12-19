# M0 编辑画布空白 & 标题区错位：测试报告

- 结论：**能做**。两项缺陷均已修复并通过自动化验证；手工真机复核中「画布输入」一步受 GUI 自动化授权弹窗阻塞，已用等价 WKWebView 探针覆盖，建议人工点按复核一次。
- 测试模式：只读验证（未修改任何源码）。
- 日期：2026-12-19
- 被验证提交：`5684f01984bcf729c83a45dbc644e97476ba20bb`（`feat/m0-macos-editor-spike`）；测试模式复核时工作区对已跟踪文件无改动。

## 1. 缺陷与根因

| 编号 | 现象 | 根因 |
| --- | --- | --- |
| D1 | 画布空白、无法输入、字数恒 0 | Vite 产物为 `<script type="module" crossorigin>`；App 通过 `loadFileURL` 以 `file://` 加载，WebKit 对 file 源不执行 module script，CSS 仍生效故只见底色。改为 IIFE 经典脚本后，脚本位于 `<head>` 且无 `defer`，执行早于 `#editor-root`，仍会空白；最终产物为「经典脚本 + defer」。 |
| D2 | 原生文档标题区被排到画布垂直中部 | `documentHeading` 用 `Color.clear.frame(width: 56)` 作左侧 56pt 占位，该 `Color` 在纵向可无限伸展，与下方编辑画布平分剩余高度；标题块被拉到 515pt 高，文字在其中垂直居中，视觉上落在画布中部。改为 `padding(.leading, 56)` + `fixedSize(vertical:)`，标题块恢复内容高度。 |

## 2. 修复内容

- `Packages/MarkwiseEditor/vite.config.ts`
  - 生产构建输出 `format: "iife"`、`inlineDynamicImports: true`、`modulePreload: false`；
  - 构建期插件把 Vite 注入的 `<script type="module" crossorigin>` 改写为 `<script defer>`。
- `Packages/MarkwiseEditor/Editor/tests/dist-bundle.test.mjs`：产物静态断言（module/crossorigin/defer/相对路径/样式）。
- `Packages/MarkwiseEditor/Editor/tests/render-probe.swift`：真实 `WKWebView` + `file://` 渲染与输入探针。
- `MarkwiseApp/.../WorkbenchEditorPane.swift`
  - 标题区改为 `VStack` + `padding(.leading, 56)`，并加 `fixedSize(horizontal: false, vertical: true)`；
  - 面板外层补 `.frame(..., alignment: .top)`，防止子视图尺寸塌陷时内容居中。
- `Packages/MarkwiseEditor/package.json`：新增 `test:dist`、`test:render`，`test` 串行执行 bridge + dist。
- `.gitignore`：忽略 `editor-dist` 生成物（保留 `.gitkeep`）。

## 3. 执行结果

| 用例 | 结果 | 证据 |
| --- | --- | --- |
| TC-AUTO-01 产物无 module / 含 defer | 通过 | `npm run test:dist` 3/3 |
| TC-AUTO-02 相对 bundle 完整 | 通过 | 同上；`index-*.js` 536,838 B，含 `cm-editor` |
| TC-AUTO-03 样式随页交付 | 通过 | 同上（IIFE 内 `<style>` 注入） |
| TC-AUTO-04 file:// 渲染正文 | 通过 | `codeMirror=true lines=11 height=800`，文本「# 欢迎使用 Markwise…」 |
| TC-AUTO-05 file:// 接受输入 | 通过 | `focused=true chars 153 -> 157` |
| TC-AUTO-06 JSBridge | 通过 | 32/32 |
| TC-AUTO-07 Swift 单测 | 通过 | Core 37/37；Editor 19/19 |
| TC-AUTO-08 macOS / iOS 构建 | 通过 | 两次 `BUILD SUCCEEDED` |
| TC-MAN-01 标题贴顶 | 通过（带调试几何的等价构建） | 修复前 heading 高 515pt、画布起点 y=595；修复后 heading 高 129pt、画布起点 y=209（工具栏底边 80），截图确认标题位于顶部 |
| TC-MAN-02 画布可读可写 | 部分通过 | 截图确认正文渲染；输入由 TC-AUTO-05 覆盖；App 内 GUI 点按因系统授权弹窗未执行 |
| TC-MAN-03 空态居中 | 通过 | 截图：空态文案在画布中垂直居中 |
| TC-MAN-04 布局稳定性 | 未执行 | 需人工拖拽窗口/切换面板 |
| TC-MAN-05 长标题 | 未执行 | 需人工选用长标题文稿 |
| TC-MAN-06 暗色外观 | 未执行 | 需人工切换系统外观 |

## 4. 残余风险

1. IIFE 产物把 CSS 注入合并进 JS：首帧在 JS 执行前无样式（毫秒级白闪）。当前编辑器由原生底色承托，可接受；若后续要求零闪烁，再评估独立 CSS 提取方案。
2. 未引入 `WKURLSchemeHandler`：若未来需要多文件懒加载或 `import()`，需改用自定义 scheme，本修复不覆盖。
3. 大 bundle（>500 KB）仍触发 Vite 体积警告，属既有状态，不影响本次缺陷。

## 5. 复核建议

在真机（macOS 与 iOS 模拟器）各执行一次 TC-MAN-02/04/05/06，重点确认：点击画布即可输入、字数实时更新、窗口缩放后标题不漂移。
