# M0 编辑画布空白 & 标题区错位：修复测试用例

- 关联缺陷：真机验收（2026-12-18）报告「H5 编辑画布空白、点击无法输入、字数恒 0」与「原生文档标题区被排到画布垂直中部」。
- 修复范围：`Packages/MarkwiseEditor/vite.config.ts`（产物改为经典脚本 + `defer`）、`WorkbenchEditorPane.swift`（标题区去除纵向弹性占位）。
- 测试模式约束：只读验证，不修改源码；仅执行构建、测试与观测。

## 0. 环境

| 项目 | 值 |
| --- | --- |
| 机器 | Mac mini（macOS，arm64） |
| Swift | 6.4.2 |
| Node / Vite | v22.23.2 / 6.4.6 |
| 用例根目录 | 仓库根 `Markwise` |
| 前置 | `cd Packages/MarkwiseEditor && npm install && npm run build` |

## 1. 自动化用例

### TC-AUTO-01 产物不得使用 ES module
- 命令：`cd Packages/MarkwiseEditor && npm run test:dist`
- 断言：
  1. `editor-dist/index.html` 中不存在 `<script type="module">`；
  2. 不存在 `crossorigin` 属性与 `modulepreload`；
  3. 脚本标签带 `defer`（保证 `#editor-root` 已存在后执行）。
- 通过标准：3 项断言全绿。
- 覆盖缺陷：file:// 下 WebKit 拒绝执行 module script 导致画布空白。

### TC-AUTO-02 产物引用可用的相对 bundle
- 命令：同上
- 断言：`src` 以 `./` 开头；目标文件存在；体积 > 100 KB；内容包含 `cm-editor`。
- 通过标准：全绿。

### TC-AUTO-03 样式随页面交付
- 命令：同上
- 断言：存在相对 `stylesheet` 链接，或 bundle 内含运行时 `<style>` 注入。
- 通过标准：二者至少其一成立（当前为 IIFE 内联样式）。

### TC-AUTO-04 file:// 下 CodeMirror 必须挂载并渲染正文
- 命令：`cd Packages/MarkwiseEditor && npm run test:render`
- 方法：真实 `WKWebView.loadFileURL` 加载构建产物，注入与 App 相同的 `window.__MARKWISE_BOOT__`，读取 DOM。
- 断言：
  - `document.querySelector('.cm-content')` 存在；
  - `.cm-line` 数量 > 0；
  - `#editor-root` 高度 ≥ 100pt；
  - 画布文本含「Markwise」。
- 通过标准：PASS 输出。
- 覆盖缺陷：画布空白、正文不渲染。

### TC-AUTO-05 file:// 下画布必须可聚焦并接受输入
- 命令：同上
- 断言：聚焦后 `document.activeElement === .cm-content`；模拟插入文本后字符数增加。
- 通过标准：PASS 输出。
- 覆盖缺陷：点击无法输入。

### TC-AUTO-06 JSBridge 协议回归
- 命令：`cd Packages/MarkwiseEditor && npm run test:bridge`
- 通过标准：32/32 通过。

### TC-AUTO-07 Swift 单元测试
- 命令：
  - `swift test --package-path Packages/MarkwiseCore`
  - `swift test --package-path Packages/MarkwiseEditor`
- 通过标准：37 项 + 19 项，0 失败。

### TC-AUTO-08 双平台构建
- 命令：
  - `xcodebuild -project MarkwiseApp/Markwise/Markwise.xcodeproj -scheme Markwise -configuration Debug -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build`
  - 同项目，destination 改为 `generic/platform=iOS Simulator`
- 通过标准：两次 `BUILD SUCCEEDED`。

## 2. 手工 / 真机用例

### TC-MAN-01 标题区贴顶
- 步骤：打开任意文稿。
- 期望：工具栏下方紧接文档标题（约 129pt 高），编辑画布从标题下方开始并占满剩余高度。
- 观测方式：几何日志或截图；标题块顶边应与工具栏底边相接。
- 覆盖缺陷：标题区被排到垂直中部。

### TC-MAN-02 画布可读可写
- 步骤：打开文稿 → 查看正文 → 点击画布输入文字 → `⌘Z` 撤销。
- 期望：正文立即显示；输入即时出现；字数统计随输入变化；撤销恢复。
- 覆盖缺陷：空白画布、字数恒 0。

### TC-MAN-03 空态不受影响
- 步骤：不选中文稿。
- 期望：「还没有文稿 / 新建文稿」仍在画布中垂直居中（空态居中为设计预期）。

### TC-MAN-04 布局稳定性
- 步骤：切换侧边栏、检查器；缩放窗口至最小 900×620 与全屏。
- 期望：标题始终贴顶，画布高度自适应，不出现漂移或空白带。

### TC-MAN-05 长标题
- 步骤：使用超长标题文稿（两行）。
- 期望：标题最多两行，标题块随内容增高，画布相应缩短，不覆盖正文。

### TC-MAN-06 暗色外观
- 步骤：切换系统深色外观后重新打开文稿。
- 期望：画布背景与文字颜色随 `prefers-color-scheme` 生效，无白底闪烁。
