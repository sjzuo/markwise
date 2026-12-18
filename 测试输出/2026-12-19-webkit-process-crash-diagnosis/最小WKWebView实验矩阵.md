# 最小 WKWebView 实验矩阵

## 实验设计

在 `/tmp/wkdiag` 建立一个最小 macOS App（`Diag.app`，纯 AppKit + WKWebView，无 SwiftUI、无 Markwise 代码、无业务逻辑），通过 `--mode` 切换六种加载方式。

用一个二进制、四种签名，只改签名变量：

| 变体 | 沙盒 | Hardened Runtime | 额外 entitlements |
|---|---|---|---|
| `DiagSB` | 开 | 开 | `user-selected.read-write`、`get-task-allow`（**与正式 App 完全一致**） |
| `DiagSBnet` | 开 | 开 | 同上 **+ `com.apple.security.network.client`** |
| `DiagNoSB` | 关 | 开 | 无 |
| `DiagAdhoc` | 关 | 关（ad-hoc） | 无 |

签名证书：`Apple Development: shaojiazuo@163.com (63QCZZZ693)`（与正式 App 同一 TeamIdentifier `6U95EEA546`）。

每个进程记录导航代理事件（`didStartProvisional` / `didCommit` / `didFinish` / `didFail`）、`webViewWebContentProcessDidTerminate`、Scheme Handler 调用情况，并以 `evaluateJavaScript` 校验脚本是否真正执行。

## 结果矩阵

| 加载方式 | DiagSB（沙盒，无 network.client） | DiagSBnet（沙盒 + network.client） | DiagNoSB（无沙盒） |
|---|---|---|---|
| 1. `loadHTMLString` | **CRASH**（WebContent 启动即终止） | PASS（commit→finish，JS `text=diag-html`） | PASS |
| 2. 本地静态 HTML（包内 `loadFileURL`） | **CRASH** | PASS | PASS |
| 3. HTTPS `https://example.com` | **CRASH** | PASS（JS 读到正文） | PASS |
| 4. 自定义 Scheme + 最简单 HTML | **CRASH** | PASS（handler 被调用 1 次，`SCHEME 200`） | PASS |
| 5. 自定义 Scheme + ES Module JS | **CRASH** | PASS（`JS_OK ... text=MODULE_EXECUTED`） | PASS |
| 6. 自定义 Scheme + 正式 `editor-dist` | **CRASH** | PASS（3 次 `SCHEME 200`：index.html / js / css；`title=Markwise Editor`） | PASS |

崩溃样本（第 1 项）：

```
[START] mode=html pid=9826
(约 32 ms 后) WEBPROCESS TERMINATED (webContentProcessDidTerminate)
RESULT mode=html WEBCONTENT_CRASH
```

通过样本（第 6 项，`DiagSBnet`）：

```
NAV didStartProvisional
SCHEME 200 index.html 509B text/html
NAV didCommit
SCHEME 200 assets/index-Dh2XSDct.js 532016B text/javascript
SCHEME 200 assets/index-BiRwFvq1.css 6489B text/css
NAV didFinish
JS eval result: JS_OK title=Markwise Editor
```

## 关键判读

1. **崩溃与加载内容、与自定义 Scheme 无关**：`DiagSB` 在 `loadHTMLString` 这种最简场景就已经崩，六种方式无一例外。
2. **唯一变量是 `com.apple.security.network.client`**：同一个二进制、同一证书、同样开启 App Sandbox 与 Hardened Runtime，仅多这一个 entitlement，六种方式全部通过——包括加载正式 `editor-dist` 并执行其 ES Module。
3. **崩溃发生在 WebContent 进程启动阶段，而非页面解析阶段**：`evaluateJavaScript` 从未执行、导航从未 commit，`webContentProcessDidTerminate` 在启动后数十毫秒内回调。
4. 关掉沙盒（`DiagNoSB`）也能通过，说明 Hardened Runtime 本身不足以引发崩溃；**App Sandbox 与缺失 network 权限的组合**才会。

## 说明

- `DiagSB` 的 `file` 模式与自定义 Scheme 模式最初还出现「读取 `/tmp` 外部目录被拒」的干扰（`SCHEME 404`），这是沙盒正常行为，已把静态资源改为打包进 `.app/Contents/Resources` 后复测，排除该干扰。
- 原始日志见 `附件/最小程序原始日志/`（18 份），程序源码见 `附件/Diag-main.swift`，两套 entitlements 见 `附件/sandbox.entitlements`、`附件/net.entitlements`。
