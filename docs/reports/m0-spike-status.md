# M0 技术验证记录

> 状态：进行中。代码脚手架已提交候选分支；所有构建与运行指标均待本地 macOS 环境实测。

## 本轮范围

- macOS 14+ SwiftUI 宿主。
- WKWebView 加载本地 H5 构建产物。
- Vite + TypeScript + CodeMirror 6 基础编辑器。
- 单一编辑画布；不提供源码/预览分屏或模式切换。

## 任务状态

| 编号 | 验证项 | 当前状态 | 证据/下一步 |
|---|---|---|---|
| T0.1 | SwiftUI + WKWebView 最小宿主 | 未验证 | 在 macOS 安装 Xcode Command Line Tools 后执行 Swift 构建并启动 |
| T0.2 | Vite + TypeScript + CodeMirror 6 | 未验证 | 执行 npm install、npm run build |
| T0.3 | WYSIWYG / Live Preview | 未完成 | 当前仅为基础 Markdown 编辑器，尚未实现语法标记显隐与排版装饰 |
| T0.4 | H1–H6、Gutter、标题折叠 | 未完成 | 后续 Spike |
| T0.5 | ThemeSnapshot 到 CSS Variables | 未完成 | 后续 Spike；主题唯一事实来源必须在原生层 |
| T0.6 | 中文 IME、光标与选区 | 未验证 | 需在 macOS 真机手动测试 |
| T0.7 | JSBridge 与增量 ChangeSet | 未完成 | 后续 Spike |
| T0.8 | 表格与代码块编辑 | 未完成 | 后续 Spike |
| T0.9 | 长文档性能 | 未验证 | 需在 Release 构建下基准测试 |
| T0.10 | M0 汇总报告 | 进行中 | 待 T0.1–T0.9 完成 |

## 已知限制

- 本环境无法证明 macOS/Xcode 构建成功；未运行的测试均标记为未验证。
- 当前编辑器样式仅用于技术链路启动，不代表最终 UI 视觉验收。
- 尚未实现 JSBridge、持久化、主题中心、Live Preview 装饰、标题折叠与工具栏。
- 当前不实现未提供 UI 设计的设置面板及移动端界面。
