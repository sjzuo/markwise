# 具体 UI 问题与修改建议（可直接指导工程修改）

- 全部结论基于 2026-12-19 的真实运行截图与像素测量，不是静态阅读推断。
- 严重度：**P0** 阻断/错乱；**P1** 明显偏离设计、影响观感或出现"假控件"；**P2** 可见偏差、单项影响有限；**P3** 细节。
- 本轮只读：以下"建议修改"均为文字方案，**未改动任何代码**。

---

## BUG-UI-01（P1）空态主按钮使用系统强调蓝，且缺次按钮与图标胶囊

- **复现**：启动应用 → 选中任一库 → 不选中文稿（或库内无文稿）。
- **实际**：画布居中显示裸 `doc.text` 图标（28pt）+ "还没有文稿"（18/semibold）+ 13px 说明 + **单个系统蓝胶囊按钮"新建文稿"**；右侧检查器仍占 240px。
- **预期（设计稿 空文库工作区 / 首次启动空状态）**：48×48 圆角 12 的 `#F4F4F4` 图标胶囊；标题 20/600；说明 14/22 两行；**黑色实心**"＋ 新建文稿"（高 36、圆角 8）+ **白底描边**"新建文件夹"；检查器默认收起。
- **定位**：`MarkwiseApp/Markwise/Markwise/Features/Workbench/States/WorkbenchEmptyDocumentView.swift:5`（`.buttonStyle(.borderedProminent)`）；`States/WorkbenchEmptyLibraryView.swift:18`（同）。
- **建议**：
  1. 用自定义 `PrimaryButtonStyle` 替换 `.borderedProminent`：`background(#111111) / foreground(#FFFFFF) / cornerRadius(8) / height(36) / 13px 500`；删除按钮加 `SecondaryButtonStyle`（白底 + `#E2E2E2` 1px 描边）。
  2. 图标外包 `RoundedRectangle(cornerRadius: 12).fill(#F4F4F4).frame(48,48)`。
  3. 文案：标题 `20/600`，说明 `14/22`，`frame(maxWidth: 420)` 使两行折行与设计一致。
  4. 空态时 `isInspectorVisible` 默认 `false`（或空态不渲染右栏）。
- **证据**：`截图/应用-主工作区-空文稿态.png` vs `截图/设计稿-空文库工作区.png`。

## BUG-UI-02（P1）检查器"外观设置"退化为只读两行

- **复现**：选中文稿 → 观察右栏"外观设置"。
- **实际**：仅两行 label/value：「画布主题 纯白」「正文字号 16 pt」，不可交互。
- **预期**：画布主题分段控件（纯白/浅灰/夜间）、正文字体分段控件（无衬线/衬线/等宽）、阅读版心 `74 ch`、聚焦显示语法标记开关（黑色勾选）。
- **定位**：`Features/Workbench/Inspector/InspectorView.swift:159-178`。
- **建议**：新增 `AppearancePreferences`（`@AppStorage` 或环境对象），把三组控件接到编辑器 CSS 变量（`--editor-canvas` / `--font-ui` / 版心宽度 / livePreview 标记显示），用自绘分段控件（选中 `#111111` 底 + 白字，未选 `#EFEFEF` 底）与自绘开关（黑底白勾），**不要**用 `.pickerStyle(.segmented)` 与 `.toggleStyle(.switch)`（会带系统蓝）。
- **证据**：`截图/应用-主工作区-编辑态.png` vs `截图/设计稿-文稿操作菜单.png`（含完整检查器）。

## BUG-UI-03（P1）全局字体未内嵌，Epilogue / Geist / Geist Mono 全部回退

- **复现**：任意界面看标题与正文；中英文均为系统字形（SF Pro / 苹方）。
- **实际**：`style.css` 仅声明字体名，无 `@font-face`；仓库 `find` 无任何 `woff/woff2/ttf/otf`；设计稿走 Google Fonts CDN（应用不能依赖网络）。
- **预期**：标题 Epilogue 600、UI/正文 Geist、代码与徽标 Geist Mono。
- **定位**：`Packages/MarkwiseEditor/Editor/src/style.css:1-4`；`WorkbenchTypography`（SwiftUI 侧同样未嵌入）。
- **建议**：把 3 个字体子集（woff2）放入 `Packages/MarkwiseEditor/Editor/src/fonts/` 并在 CSS 首部加 `@font-face`；SwiftUI 侧用 `Font.custom("Epilogue", size:)` 并把字体打进 App bundle（`Info.plist` 的 `ATSApplicationFontsPath` 或 Bundle resources）。中文保持苹方（设计稿中文亦为系统字体）。
- **影响面**：这是"气质差距"的最大单一来源，优先级应高于任何单点像素修正。

## BUG-UI-04（P1）三类 `…` 菜单内容缺失（各只剩"重命名"）

- **复现**：分别点击 文稿行 `…`、文件夹行 `…`（目录与简介）、文库行 `…`。
- **实际（AX 实测）**：菜单分别只有 `重命名` / `重命名` / `重命名库` 一项。
- **预期**：
  - 文稿：重命名 / 移动到… / 复制副本 / 导出 /（分隔）删除文稿（红）
  - 文件夹：新建文稿 / 新建子文件夹 / 重命名 / 移动到… /（分隔）删除文件夹（红）
  - 文库：重命名库 / 存储与同步 /（分隔）新建库 /（分隔）移除库（红）
- **定位**：`Features/Workbench/FileTree/FileTreeView.swift:51、225、286`（文档/文件夹 Menu）；`Features/Workbench/Sidebar/LibrarySidebarView.swift:120`。
- **建议**：补齐 `Button` 项并加 `.foregroundStyle` 危险色（设计稿 `#DC2626`）；原生 `Menu` 无法做 12px 圆角毛玻璃分组，若要还原浮层观感，需要自绘 `NSPopover`/SwiftUI `Popover` 容器（可放到第 3 批）。
- **证据**：AX 输出（菜单项列表）与 `截图/应用-文库操作菜单.png`、`截图/应用-文件夹操作菜单.png`。

## BUG-UI-05（P1）新建库弹窗：系统蓝 + 标签重复 + 圆角偏大

- **复现**：侧栏底部「＋ 新建库」。
- **实际**：
  1. 分段控件选中态为**系统蓝**；输入框聚焦为**系统蓝 focus ring**；
  2. **"存储方式"出现两次**（一次节标题，一次作为 Picker 的内嵌标签，渲染在分段控件左侧同一胶囊内）；
  3. 弹窗圆角约 20px；说明区为裸文本，无 `#F4F4F4` 卡片底；底部"取消/创建文库"为系统灰胶囊。
- **预期**：12px 圆角；"存储方式"只出现一次；选中态 `#111111`；说明卡片 `#F4F4F4` + 12 圆角；取消为描边按钮、创建为黑实心。
- **定位**：`Features/Libraries/Creation/LibraryCreationSheet.swift:46-47`（`fieldLabel("存储方式")` 紧跟 `Picker("存储方式", …)`，Picker 的 label 未 `.labelsHidden()`）。
- **建议**：`Picker(...).labelsHidden()` 并保留外层 `fieldLabel`；换自绘分段控件；`cornerRadius(12)`；说明区套 `RoundedRectangle(fill: #F4F4F4)`；主/次按钮换成 BUG-UI-01 中定义的两个 ButtonStyle。
- **证据**：`截图/应用-新建库弹窗.png` vs `截图/设计稿-新建库弹窗.png`。

## BUG-UI-06（P1）侧边栏"设置"是死控件

- **复现**：点击侧栏底部「⚙ 设置」（有下拉箭头暗示可点）。
- **实际**：无任何响应（AX 中该行只有 `text 设置`，无 button/menu 语义）。
- **预期**：打开"外观与主题 / 排版偏好"浮层（纯白纸张/极简浅灰/夜间墨黑；正文字体三类；阅读版心 74ch·舒适；聚焦行轻显语法标记；显示左侧标题折叠边槽）。
- **定位**：`Features/Workbench/Sidebar/LibrarySidebarView.swift:69-79`（纯 `HStack`，无 Button/action）。
- **建议**：包成 `Menu`/`Button` 打开设置浮层；该浮层与 BUG-UI-02 的选项应绑同一份 `AppearancePreferences`，避免两处状态分叉。
- **证据**：`截图/应用-侧边栏设置点击无响应.png`（点击后界面无变化，可见设置右侧的 `⌄` 指示）。

## BUG-UI-07（P2）文库栏 184 vs 160、文件树 248 vs 240

- **实际**：分隔线位于 x=184、x=433；设计稿 HTML 为 160、400。
- **定位**：`Features/Workbench/WorkbenchView.swift:76`（`.frame(width: 184)`）、`:98`（`.frame(width: 248)`）。
- **说明**：`markwise_design_system.md` 写的是 184/248，与 HTML 冲突（设计稿歧义，见总报告第四节）。
- **建议**：先由产品确认口径；若以 HTML 为准，改为 160/240，并同步修正 md；顺带修掉因栏宽过大导致的文库名称截断（BUG-UI-10）。

## BUG-UI-08（P2）文库栏底色 `#EFEFEF` ≠ 设计 `#F3F3F3`

- **定位**：`Features/Workbench/Theme/WorkbenchTheme.swift:40`（`libraryRail: 0xEFEFEF`）。
- **建议**：改为 `0xF3F3F3`；`appBackground` 保持 `#F7F7F7`（与设计一致）。
- **证据**：像素采样，见总报告表。

## BUG-UI-09（P2）画布头部高度与内容不符（79 vs 52）

- **实际**：原生标题栏（~31）+ 48px 工具条，分隔线落在 y=79；内容含"侧栏开关 + 面包屑 + 检查器开关"。
- **预期**：52px 自绘顶区（含交通灯），内容为"面包屑 + 搜索 + 检查器开关 + `…`"。
- **定位**：`Features/Workbench/WorkbenchEditorPane.swift:66-70`（`.frame(height: 48)` + 底部分隔线）；窗口标题栏样式在 App 入口（`windowStyle` / `.titlebarAppearsTransparent`）。
- **建议**：把工具条高度改为 32（配合 20px 顶区/交通灯内嵌，合计 52）；补右上角"搜索"与"更多"两个 icon button（先接 `⌘F` 与现有菜单占位），移除或弱化左侧"显示/隐藏侧边栏"按钮（设计稿无此按钮）。

## BUG-UI-10（P2）文库名称被截断（"数据安全…"、"第七轮本…"）

- **实际**：184px 宽内同时放 12px 图标 + 名称 + 存储类型图标 + `…` + 展开箭头，名称可用宽度不足。
- **定位**：`Features/Workbench/Sidebar/LibrarySidebarView.swift`（行内 HStack + 右侧菜单/箭头）；宽度来自 `WorkbenchView.swift:76`。
- **建议**：按设计稿恢复 160px 后重排行内元素顺序与间距（图标 12 + gap 8 + 名称 12px + 存储图标 12 + `…` 20 + 箭头 16），并把悬停才显示的 `…`（见 BUG-UI-11）改为「悬停/选中才占位」，未悬停时让出宽度给名称。

## BUG-UI-11（P2）文件树/文库每行 `…` 常显

- **实际**：每一行都渲染 `ellipsis` 菜单按钮，长列表形成明显的右侧"噪声列"。
- **预期**：设计稿主工作区 `…` 仅在 `group-hover` / 选中行显示（HTML 类 `opacity-0 group-hover:opacity-100`）。
- **定位**：`Features/Workbench/FileTree/FileTreeView.swift:225-240、286-291`；`Sidebar/LibrarySidebarView.swift:120-125`。
- **建议**：行内加 `@State isHovering`，`opacity(isHovering || isSelected ? 1 : 0)`，并用 `.animation(.easeOut(duration: 0.12))`（设计 token 120ms）。

## BUG-UI-12（P2）三类菜单为原生 NSMenu，缺设计稿浮层视觉

- **实际**：系统字体、小圆角、无图标、无分组、无危险色。
- **建议**：与 BUG-UI-04 一并处理，自绘浮层（12px 圆角、白 90% + `.ultraThinMaterial`、项高 28、图标 14、组间距 6、危险项 `#DC2626`、进入动效 180ms `cubic-bezier(0.2,0,0,1)`）。

## BUG-UI-13（P2）缺底部浮动格式工具栏

- **实际**：编辑器底部无工具栏。
- **预期**：设计稿的居中浮条（B / I / S / `<>` / 链接 / 引用 / 列表 / 任务 / 代码 / 表格 / 图片 / 撤销 / 重做），白 90% 毛玻璃 + 12px 圆角 + 1px `#E2E2E2`。
- **定位**：`Packages/MarkwiseEditor/Editor/src/main.ts`（无 toolbar 实现，`grep toolbar` 无匹配）。
- **建议**：在 `#editor-root` 内追加固定定位浮条，动作全部走 CodeMirror command；高 40，距底 24，命令状态用 `EditorView` 的 selection 变化驱动 enabled 态。

## BUG-UI-14（P2）表格操作弹窗 / 标题转换弹窗未实现

- **实际**：两类浮层在 Swift 与 TS 源码中均无对应实现（`grep 标题转换|表格操作|插入行` 无匹配），界面无入口。
- **预期**：表格边槽菜单（首行为标题行/上下加行/左右加列/删行删列）；斜杠或标题徽标菜单（转为正文、H1–H6、无序/任务列表）。
- **建议**：优先做"标题徽标 → 转换菜单"，复用 BUG-UI-12 的浮层组件；表格操作为第二批。

## BUG-UI-15（P2）编辑器缺少 56px 左侧边槽

- **实际**：`.cm-content` 为 `max-width:760px; margin:0 auto; padding:8px 28px 96px`，无 56px 边槽；折叠箭头/标题徽标无处安放。
- **预期**：统一 56px 左边槽轴线承载 H1–H6 折叠箭头与层级徽标，正文版心不随折叠移动。
- **定位**：`Packages/MarkwiseEditor/Editor/src/main.ts:69-72`；`style.css`（`.cm-gutters` 透明无宽度）。
- **建议**：给 `.cm-content` 加 `padding-left: 56px`（或用 `gutter` 扩展固定 56px 并透明），正文使用 `--editor-measure: 74ch` 控制宽度。

## BUG-UI-16（P3）窗口标题栏为系统样式，显示 "Markwise" 文本

- **实际**：系统标题栏 + 居中标题 "Markwise" + 左侧交通灯；设计为自绘 20px 顶区、无标题文字、交通灯内嵌。
- **建议**：`windowStyle(.hiddenTitleBar)` + 顶区 20px 占位，交通灯与面包屑同一行基线。

## BUG-UI-17（P3）文件树标签字号偏小

- **实际**：文稿行标签 `WorkbenchTypography.ui(14, weight: .medium)`（`FileTreeView.swift:60`），实测字面 9px 高；设计稿 label-lg 13/18。
- **建议**：统一为 13/18，行高保持 32–34。

## BUG-UI-18（P3）检查器大纲缺层级缩进与右侧对齐值样式

- **实际**：大纲项为单层文本流；统计项 label/value 用 12px 但行距与分隔线节奏偏紧。
- **预期**：H1–H4 逐级缩进（设计为 12px 递增），数值右对齐、`#555555`，节间 1px `#E2E2E2` 分隔，节标题 12px 500 + `#8E8E93`。
- **定位**：`Features/Workbench/Inspector/InspectorView.swift`（大纲与统计区）。

## BUG-UI-19（P3）空态/弹窗文案字号与设计差 1–2px

- 空态说明 13 vs 14；弹窗标题 16 vs 16/600（应用为默认 title3 semibold）；`选择文件夹…` 按钮为系统胶囊 vs 设计描边按钮。
- 建议随 BUG-UI-01/05 一并替换按钮样式后统一核对。

## BUG-UI-20（P3）设计稿版本与规范文件需对齐（流程问题，非代码）

- `markwise_design_system.md` 的三栏宽度（184/248）与 13 个 HTML（160/240/240）冲突；`docs/design/UI 设计/iMac/主工作区/主工作区代码.html` 为旧版（缺文库行存储类型图标）。
- 建议：以 `UI 设计/iMac/*.html` 为唯一视觉源，md 只保留 token（颜色/字号/间距/圆角/动效）不再重复布局尺寸；旧版 HTML 归档到 `docs/design/archive/`。
