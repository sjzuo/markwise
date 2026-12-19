# Editor 加载链路日志（本轮重点）

## 结论

**链路在第 2 环断掉：WKWebView 的 WebContent 渲染进程一启动就崩溃，页面从未完成导航，H5 的 JS 从未执行，因此 `editor.ready` 不可能到达 Native，后面 5 环全部未触达。**

这与「文稿内容大小/语法」无关——本轮打开的是 80 字节的 `R7-LOCAL-01.md` 和 0 字节的 DB 文稿，同样白屏。

## 链路逐环核对

| # | 环节 | 结果 | 证据 |
|---|---|---|---|
| 1 | `EditorWebViewFactory` 找到 `Bundle.module` 的 `editor-dist` | **PASS（间接证据）** | `MarkwiseEditor_MarkwiseEditor.bundle/Contents/Resources/editor-dist/` 在 App 包内存在，`index.html` 509 B、`assets/index-Dh2XSDct.js` 532,016 B、`index-BiRwFvq1.css` 6,489 B 齐全；若 `editorRoot == nil`，代码会 `loadHTMLString("Editor resources are missing...")`，界面上会看到该文案，实际未出现 |
| 2 | WKWebView 加载自定义 scheme 页面 | **FAIL（进程崩溃）** | 见下方日志：`WebPageProxy::loadRequest` → `launchProcess` → `WebProcessProxy::didFinishLaunching` → 13 ms 后 `WebProcessProxy::didClose: (web process 8805 crash)`；无 `didCommit`/`didFinishNavigation` |
| 3 | H5 执行 `editor.ready` | **NOT REACHED** | 页面未 commit，JS 未执行；App 日志中无任何 `[MarkwiseEditor]` 输出 |
| 4 | Native 收到并校验 `editor.ready` | **NOT REACHED** | `EditorBridge` 在 `editor.ready` 分支才继续，本分支未进入（无对应日志、无 `doc.load`） |
| 5 | `EditorSessionCoordinator.documentLoadPayload()` | **NOT REACHED** | 仅在上游 ready 校验通过后调用 |
| 6 | `doc.load` 发送并拿到 JS reply | **NOT REACHED** | 同上；`/tmp/r7-run.log`、`/tmp/r7-run2.log` 中均无 `[MarkwiseEditor] doc.load failed`（说明连失败分支都没进） |
| 7 | `applyDocumentLoad` 执行 | **NOT REACHED** | 同上 |
| 8 | `isDocumentLoaded == true` | **NOT REACHED（始终 false）** | 界面上从未出现「正在连接文档…」→ 真实内容的替换过程，也从未出现可输入正文 |

## 关键日志（原始记录见 `附件/webkit-webcontent-crash.log`、`附件/webkit-webcontent-crash-run2.log`）

首次运行（pid 7961，打开 `R7-LOCAL-01`），2026-12-19 07:41:34：

```
07:41:34.452177 [PID=8103] WebProcessProxy::didClose: (web process 8103 crash)
07:41:34.452200 [PID=8103] WebProcessProxy::processDidTerminateOrFailedToLaunch: reason=Crash
07:41:34.452310 [pageProxyID=8, webPageID=9, PID=8103] WebPageProxy::processDidTerminate: (pid 8103), reason=Crash
07:41:34.464034 [PID=8106] WebProcessProxy::didClose: (web process 0 crash)
07:41:34.464139 [pageProxyID=8, webPageID=9, PID=8106] WebPageProxy::processDidTerminate: (pid 8106), reason=Crash
07:41:34.464369 WebPageProxy::tryReloadAfterProcessTermination: process crashed and the client did not handle it,
             not reloading the page because we reached the maximum number of attempts
```

重启后（pid 8753，打开同一文稿），2026-12-19 07:44:16，同样的三段式：

```
07:44:16.257714 [PID=0] WebPageProxy::loadRequest:
07:44:16.257728 [PID=0] WebPageProxy::launchProcess:
07:44:16.297729 [PID=8805] WebProcessProxy::didFinishLaunching:
07:44:16.298537 [PID=8805] WebProcessProxy::didClose: (web process 8805 crash)          ← 启动后 13 ms
07:44:16.310945 [PID=8808] WebProcessProxy::didClose: (web process 8808 crash)          ← 自动重试仍崩溃
07:44:16.311414 WebPageProxy::tryReloadAfterProcessTermination: ... reached the maximum number of attempts
```

同一分钟内 `reason=Crash` 共出现 **9 次**（两次进程重启 + 两次页面加载尝试）。

伴随现象（同一日志）：

```
ProcessAssertion::acquireSync Failed to acquire RBS assertion 'WebProcess Foreground Assertion'
  for process with PID=8106 ... target is not running or doesn't have entitlement
  com.apple.runningboard.assertions.webkit AND originator doesn't have entitlement
NetworkProcessProxy::didClose (Network Process 8105 crash)
GPUProcessProxy::didFinishLaunching 之后 GPU 进程同样消失
```

即 **WebContent、NetworkProcess、GPUProcess 三个 WebKit 子进程都在极短时间内消失**，只有宿主 App 存活。

## 界面侧对应的可观察事实

1. 画布区域纯白，没有任何文字、光标或占位文案；`正在连接文档…` **从未出现**（如果页面加载成功但文档未推入，H5 自己会显示该占位，Safari 直开 `editor-dist` 可复现该占位）。
2. 点击画布 → `typeText('# 测试标题')` 无任何效果，字数保持 0 / 8 不变。
3. Accessibility 树里文档区只有 Inspector 的「文档大纲/文档统计」，**没有任何 web area 或可编辑文本节点**，进一步说明 WKWebView 没有可渲染内容。
4. 文稿标题（`documentHeading`，36 pt）显示在画布中央而不是顶部：因为下方 `MarkwiseEditorView` 高度为 0，`VStack` 把标题垂直居中。这是「编辑器未撑开」的视觉证据，**标题本身是正常设计，不是缺陷**。

## 已排除的方向

| 方向 | 结论 | 依据 |
|---|---|---|
| H5 产物损坏 | 排除 | dist 文件齐全、`npm run build` 成功；Safari 直开同一份 dist 能渲染页面 |
| `Bundle.module` 找不到资源 | 排除（间接） | 未出现 "Editor resources are missing" 兜底页 |
| 16 MiB 阈值/文稿过大 | 排除 | 80 B 文稿同样白屏 |
| Inspector 大纲修复导致 | 排除 | Inspector 面板统计与大纲正常刷新（8 字 / 40 字符 / 2 标题），故障只在编辑区 |
| 应用自身崩溃 | 排除 | 宿主进程存活，仅 WebKit 子进程崩溃 |

## 未取得的部分（不推测）

- WebContent 进程崩溃的具体异常签名：`~/Library/Logs/DiagnosticReports` 与 `/Library/Logs/DiagnosticReports` 在本轮时间窗内**没有**生成新的 `com.apple.WebKit.WebContent*.ips`（唯一相关文件是 07:16 旧构建的 `*.cpu_resource.diag`）。崩溃原因只能从 `WebProcessProxy::didClose ... reason=Crash` 确认到「进程异常终止」这一层。
- 未对 App 做任何调试注入（未附加 lldb、未改签名、未关沙盒），符合只读要求。
