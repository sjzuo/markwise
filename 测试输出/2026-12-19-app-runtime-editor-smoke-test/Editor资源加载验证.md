# Editor 资源加载验证（第二十九轮）

验证对象：`Packages/MarkwiseEditor` 的编辑器 H5 资源在两平台 `.app` 包内的落位、运行期加载与 JSBridge 初始化。
基线：`feat/editor-reliability-recovery` @ `bd51a288dc5c97479e356239b238cb87a6a70ecd`

---

## 一、资源清单与哈希（仓库源 / 两平台包内一致）

| 资源 | 大小 | SHA-256 |
| --- | --- | --- |
| `editor-dist/index.html` | 414 B | `669ce0429d66ebe4c01b3e8df6a5a0803b4538a193319cc024f5dc694d90ac96` |
| `editor-dist/assets/index-NKTO4hMB.js` | 537,802 B | `c895890ad9f1bb4373ce1d45967136073ab8a36f82aad95e1f5399895e338443` |

无独立 CSS 文件：样式随 Vite 打包进 `index-NKTO4hMB.js`，因此运行期只应出现「入口 HTML + 一个 JS」两类请求，这与实测的 `taskID=12` / `taskID=17` 两条请求完全吻合。

`index.html` 关键内容：

```html
<title>Markwise Editor</title>
<script defer src="./assets/index-NKTO4hMB.js"></script>
<body><main id="editor-root" aria-label="Markdown 文档编辑画布"></main></body>
```

`<title>` 与 `aria-label` 是运行期判定的“指纹”：WKWebView 无障碍树的 `AXWebArea.description` 与 `AXGroup.description` 分别等于这两个值。

## 二、Bundle 定位路径

| 平台 | 包内路径 |
| --- | --- |
| macOS | `Markwise.app/Contents/Resources/MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-dist/`（`index.html` 414 B、`assets/index-NKTO4hMB.js` 537,802 B） |
| iOS Simulator | `Markwise.app/MarkwiseEditor_MarkwiseEditor.bundle/editor-dist/`（`index.html` 存在，SHA-256 与 macOS 一致） |

定位方式（`EditorWebView.swift` 第 65-68 行）：`Bundle.module.url(forResource: "editor-dist", withExtension: nil)`。

## 三、加载通道（`EditorResourceSchemeHandler.swift`）

| 项目 | 值 |
| --- | --- |
| 自定义 scheme | `markwise-editor` |
| host | `editor` |
| 入口 URL | `markwise-editor://editor/index.html` |
| 注册方式 | `WKWebViewConfiguration.setURLSchemeHandler(_:forURLScheme: "markwise-editor")` |
| MIME | 按扩展名映射（`mimeType(for:)`） |
| 路径越界 | `URLError(.noPermissionsToReadFile)` |
| 读文件失败 | `URLError(.fileDoesNotExist)` |
| 资源整体缺失兜底 | 加载内嵌页 `<main …>Editor resources are missing. Run npm run build in Packages/MarkwiseEditor.</main>` |

采用自定义 scheme 而非 `file://`：源码注释说明 `file://` 会让 ES module 脚本失效并导致画布空白，因此改为自定义 scheme 提供同源资源。

## 四、运行期时序证据（macOS，2026-12-19 19:37:53 - 19:37:54）

| 时间 | 事件 |
| --- | --- |
| 19:37:53.844 | `WebProcessPool::createWebPage: delaying WebProcess launch until first load` |
| 19:37:54.118-54.121 | GPUProcess / WebProcess(`[PID=1428]`) / NetworkProcess 启动完成 |
| 19:37:54.191-54.216 | `FrameLoader` 设置 policy/provisional/document loader → `transitionToCommitted` → `didCompletePageTransition` → `setState: main frame load completed` |
| 19:37:54.276 | `DocumentLoader::startLoadingMainResource: Starting load` |
| 19:37:54.276-54.281 | `[taskID=12] WebURLSchemeTaskProxy::startLoading → didReceiveData → didComplete`（index.html） |
| 19:37:54.296 | `[taskID=17] WebURLSchemeTaskProxy::startLoading`（assets JS，537,802 B）；`[resourceID=12] SubResourceLoader::didFinishLoading` |
| 19:37:54.342 | `dispatchDidReachLayoutMilestone: DidFirstMeaningfulPaint` |
| 19:37:54.460-54.466 | `WebPage::runJavaScriptInFrameInScriptWorld` → `Request to run JavaScript succeeded`（注入 `window.__MARKWISE_BOOT__`） |

重启后的新进程复现同一链路：`19:42:55.036 DidFirstMeaningfulPaint`（`WebContent[2698]`）→ `19:42:55.062 runJavaScriptInFrameInScriptWorld` → `19:42:55.086 succeeded`。

## 五、H5 挂载与 JSBridge 判定

**判定依据 1（结构）**：WKWebView 无障碍树

```
AXWebArea   desc=[Markwise Editor]            ← index.html <title>
  AXGroup   desc=[Markdown 文档编辑画布]        ← <main id="editor-root" aria-label>
  AXGroup   desc=[]
  AXGroup   desc=[]
  AXTextArea val=[\n]                        ← CodeMirror 的 contenteditable
  AXGroup   desc=[]
```

`AXTextArea` 的存在说明 React + CodeMirror 6 已挂载（`new Editor({state, parent: document.querySelector("#editor-root")})` 已执行），即 `assets/index-NKTO4hMB.js` 执行成功。

**判定依据 2（内容）**：`main.ts` 第 27 行 `const initialDocument = "# 正在连接文档…";`，编辑器以只读模式呈现该占位内容；只有 `loadDocument(text, …)` 被调用（由 native 下发 `doc.load` 触发）才 `setState` 为真实文稿内容并解除只读。实测 `AXTextArea` 值为 `"\n"`，占位文案已消失 → 可判定 `doc.load` 已被 JS 接收并生效。

**判定依据 3（双向桥）**：
- native → JS：`WKUserScript` 注入 `window.__MARKWISE_BOOT__ = {"docId": …}`，并由 `runJavaScriptInFrameInScriptWorld` 成功执行；
- JS → native：`main.ts` 在启动时向 `editor.ready` 发送 `{protocolVersion:1, engineVersion:"codemirror-6", capabilities:[…], docId}`，并每秒重试直至收到 `doc.load`（`isDocumentLoaded`）。实测编辑器已脱离占位态，说明 native 端已响应 `editor.ready` 并回发 `doc.load`，即消息通道双向可用。
- 其他桥消息：`metrics.change`（字数/字符数/行数/阅读分钟）、`fold.change`（折叠状态）、`commit`（保存）；保存失败时前端会插入 `role="alert"` 的红色横幅。本轮未触发保存失败横幅。

## 六、iOS 侧结论

iOS App 包内资源完整（`index.html` SHA-256 与 macOS 完全一致），但运行期 WKWebView 从未创建（WebKit 日志 0 条），因此 `editor-dist` 从未被读取。该现象与资源打包无关，根因是 iOS 根视图未接入工作台/编辑器（见 `缺陷清单.md` P2-01）。

## 七、加载失败可诊断性（本轮未触发，静态确认）

| 失败场景 | 是否可诊断 | 方式 |
| --- | --- | --- |
| `editor-dist` 整体缺失 | 是 | 内嵌 “Editor resources are missing…” 提示页 |
| 请求路径越界（含 `..`） | 是 | `URLError(.noPermissionsToReadFile)`，WebKit 侧记录 `didFailWithError` |
| 文件不存在 | 是 | `URLError(.fileDoesNotExist)` |
| JS 运行期异常 | 部分 | WebKit 独立 WebContent 进程崩溃日志可查（`~/Library/Logs/DiagnosticReports`）；本轮无此类记录 |
