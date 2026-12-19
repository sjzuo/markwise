# 编辑器架构（CodeMirror 6）

> 状态：Draft（当前实现与待验证设计并列）
> 来源：v1.1.2 ADR-01、ADR-07、ADR-09、ADR-13、§2.6、§4

## Package 归属

完整编辑器能力位于 `Packages/MarkwiseEditor`。App 通过公开 SwiftUI API 使用：

```swift
import MarkwiseEditor

MarkwiseEditorView(document: document, repository: repository)
```

Package 内部包含：

- `Sources/MarkwiseEditor/Public`：公开入口。
- `Sources/MarkwiseEditor/WebView`：WKWebView 与 macOS/iOS SwiftUI representable 适配。
- `Sources/MarkwiseEditor/Bridge`：原生 JSBridge 与会话协调。
- `Sources/MarkwiseEditor/Session`：文档快照、增量补丁、内容完整性、会话和持久化。
- `Editor`：Vite + TypeScript + CodeMirror 6 H5 源码与测试。
- `Resources/editor-dist`：H5 生产构建输出，由 SwiftPM 资源 Bundle 打包。

H5 资源通过 `Bundle.module` 加载；不依赖 App 的 `Bundle.main`，也不把 WebView 生命周期或 H5 产物放在 App 目录。

## 设计目标

以单一 CodeMirror 6 编辑器服务 macOS、iPadOS、iOS，通过 WKWebView 加载本地 Vite/TypeScript 构建产物。编辑器负责正文与 Markdown 结构；SwiftUI 原生 App 负责工具栏、导航、系统菜单和持久化外围业务。

## 运行结构

- WKWebView 加载本地 `editor-dist/index.html`，使用 loadFileURL 与受限资源读取范围。
- H5 工程由 Vite + TypeScript 构建，Vite `base` 使用相对路径以支持离线文件加载。
- CodeMirror 6 管理正文状态、事务、选择、语法树与扩展。
- 画布标题区是 CM6 外部的独立 textarea。
- CSS Variables 接收原生主题令牌。
- macOS 宿主使用 `NSViewRepresentable`；iOS 宿主使用 `UIViewRepresentable`；两者均封装在 Package 内部。

## 编辑呈现与扩展

唯一模式为 WYSIWYG / Live Preview。非焦点区域通过 Decoration 渲染 Markdown 排版并隐藏语法标记；焦点进入相应语法节点/行时恢复可编辑标记。不可提供源码模式开关。

核心扩展/模块：
- Markdown 语法树与 Live Preview 装饰；
- H1–H6 Gutter 徽标、折叠箭头与稳定标题 ID；
- 折叠意图状态与 FoldRange 持久化；
- 代码块语言标签、语法高亮、复制按钮；
- 表格上下文识别与结构操作；
- 大纲构建与稳定节点 ID；
- 块类型转换（段落、H1–H6、引用、无序列表、任务列表、分隔线）；
- 标题 DOM、滚动联动与统计；
- 主题 token 引擎与载荷校验。

## 数据与事件策略

- 用户编辑产生 ChangeSet；约 300ms trailing debounce 回传增量 content.change。
- 失焦、保存、页面隐藏或进程回收时发送全量 content.commit。
- 外部变更通过 doc.patch 增量应用，并从用户撤销历史中排除。
- selection.change 约 60ms 节流；outline.change 约 150ms 防抖；fold.change 约 300ms 防抖；scroll.change 约 100ms 节流。
- 中文 IME 合成期暂停对外事件与装饰重建；合成结束后合并派发。

## 性能与降级边界

原始目标包括：1 万行输入到下一帧 ≤16ms（P95）、滚动 ≥55fps、冷启动 ready ≤400ms。均为 Spike 验收目标，不是已测结果。

超长单行时可关闭部分块级装饰与折叠箭头，但仍维持 WYSIWYG。超过 5MB 的文档按原始方案拒绝进入编辑器，提供独立只读速览或建议拆分；此只读速览不属于编辑器源码模式。

## 构建与安全

- 在 `Packages/MarkwiseEditor` 执行 `npm ci` 与 `npm run build`，产物写入 `Resources/editor-dist`。
- SwiftPM 通过 `.copy("Resources/editor-dist")` 将编译资源打入 Package resource bundle。
- `ValidateEditorResourcesPlugin` 在插件规划阶段使用 Foundation 读取 `index.html` 文件属性；入口缺失或大小为 0 时，必须抛出包含 `npm ci && npm run build` 指引的明确错误，避免 SwiftPM 调度阶段的通用 missing-input 报错。
- 有效资源进入构建图后，build command 声明 `editor-dist` 目录与 `index.html` 为输入，跟踪资源内容变化；增量 stamp 使用 `context.pluginWorkDirectory` 下的 comment-only `.swift` 输出，由 Swift 编译器处理，不能作为资源复制进 Package 或 App Bundle。
- 不得通过声明普通非 Swift 输出文件作为 stamp，因为 SwiftPM 会将这类 build command 输出作为资源处理；也不得移除输入/输出依赖而导致增量构建跳过校验。
- 资源缺失或为空时，SwiftPM 与 Xcode 构建必须失败并显示自定义提示；恢复资源后增量构建必须重新成功。macOS 与 iOS Simulator 都要覆盖完整的增量回归序列，并确认 stamp 不进入任何资源 Bundle。
- 仅加载 App 内打包资源，不设计远程 H5 加载。
- 资源读取范围限制在 editor-dist 目录。
- Markdown HTML 块在 V1 不渲染；链接 scheme 白名单为 http/https/mailto。
- 图片资源经自定义 md-asset scheme 提供，禁止 file:// 直通。
- 主题 token 键和值在 Web 侧再次校验，字体族禁止 CSS 注入字符。

## 待验证

Swift Package macOS/iOS 编译、资源 Bundle 实际加载、增量资源守卫（成功→删除/清空→失败→恢复）、WKWebView 冷启动、CM6 大文档性能、中文 IME、表格语法边界、装饰与折叠稳定性、WebKit 各平台差异均需 CI 和设备验收。CI 通过不等同于真实设备交互验收。
