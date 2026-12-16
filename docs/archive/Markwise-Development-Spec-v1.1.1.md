# 多端 Markdown 编程与写作软件 · 开发文档

| 项目 | 内容 |
|---|---|
| 文档版本 | **v1.1.1（修订定稿 · 研发落地版）** |
| 基线 | v1.1 合并定稿（v1.0 + v1.1 修订与补充包） |
| 本次修订 | v1.1.1：5 处一致性修复（Schema / 快捷键 / 辅助函数注释 / TS 超时 / 折叠恢复）+ 2 处可读性优化，**不改章节编号、不改 ADR、不改核心架构** |
| 日期 | 2026-12-16 |
| 目标平台 | macOS 14+ / iPadOS 17+ / iOS 17+ |
| 技术栈 | Swift 6 · SwiftUI · SwiftData(CloudKit) · WKWebView · Vite · TypeScript · CodeMirror 6 |
| 读者 | iOS/macOS 工程师、前端工程师、QA、产品 |
| 状态 | 可排期、可拆解；M0 Spike（T0.1–T0.10）通过后冻结为 v1.1.1-final。若 T0.5 触发 1.3 的备选方案，只替换结构体，不动章节结构 |

## v1.1 修订摘要（相对 v1.0）

| # | 位置 | 类型 | 摘要 |
|---|---|---|---|
| 1 | §1.1.1 | 新增 | 术语与代码实体对照，收敛「库 / 文件夹 / 文稿 / 目录与简介」四个易混词 |
| 2 | §2.2.2 / §2.2.5 / §3.4.2 | 修正 | iMac 画布的 Title 归属（画布内 `<textarea>` 34px，非原生视图）；导出：V1.0 直接导出 `.md`，V1.1 才升级格式子菜单；补「导出时写入标题 H1」开关 |
| 3 | §3.2.2 | 修正 | `ThemeColorSet.syntax` 由 `[String:String]` 改为具名 `ThemeSyntaxColors`；新增 `AppSettings` 作为设置中心落点 |
| 4 | §4.2.1 / §4.2.2 / §4.2.4 | 修正 | `HeadingBadgeWidget` 调用与类定义签名对齐（四参）；`TableGutterWidget` 传真实 Table 节点 `from`；补 `headingFoldRangeAt` / `isRangeFolded` |
| 5 | §5.3 / §5.5 | 修正 | `JSBridge` 声明 `WKScriptMessageHandlerWithReply` 并注入 `EditorSession`；补齐 13 个事件与 4 个请求路由；新增 `setFlags` 命令 |
| 6 | §2.5.8 | 新增 | 一键生成主题 + HSL / OKLCH 自动派生规则 |
| 7 | §2.8 / §2.9 / §2.10 | 新增 | 原生设置中心 / 搜索与查找 / 回收站（最近删除）三章 |
| 8 | §7 | 修正+新增 | 重复的 `M3.7` 改为 `M3.8`，补 `M3.9` / `M3.10`；DoD 增第 13–15 条；T0.5 并入嵌套 Codable 验证 |

编号约定：v1.1 只新增 `1.1.1`、`2.5.8`、`2.8–2.10`、`M3.8–M3.10`，其余章节号不变，原有交叉引用无需改写。

**v1.1.1 修订点（本次）**：① §3.3.1 `Schema` 补 `AppSettings.self`；② §2.2.2 快捷键表补「菜单归属」并统一「收起 / 折叠」用词；③ §3.2.3 / §3.5.3 / §4.2.4 补辅助函数归属注释；④ §5.6 `request()` 补 `outstanding` 登记与 3000ms 超时；⑤ §6.2 折叠恢复改用 `[FoldRange]`。另加「快速导读」与 M3 章节映射。无架构变更。

---

## 快速导读（按角色）

| 角色 | 先读（本周必看） | 再读（动手前） | 首轮可跳过 |
|---|---|---|---|
| 产品 / 设计 | §1.1–1.5 定位与 MVP、§2.2 三端布局 | §2.8 设置中心、§2.9 搜索、§2.10 回收站、§2.5 主题面板 | §3.2 模型、§4 内核实现 |
| iOS / macOS | §3.1–3.8 模型 / 同步 / 多窗口、§3.2.2 模型定义 | §5 JSBridge、§2.2.2–2.2.4 布局与快捷键、§6 边界处理 | §4.3 令牌推导细节 |
| H5 / CM6 前端 | §4.1–4.4 插件、令牌、WebView 调优 | §5.3 / §5.4 接口表、§2.6 Gutter 与标题区、§4.2.4 表格操作 | §3.3 CloudKit 冲突细节 |
| QA / 测试 | §7 M0 清单与 DoD（重点第 13–15 条） | §6.4 边界清单、附录 A 错误码、附录 B 风险登记 | §0 ADR 论证过程 |

三条阅读提示：

1. **先看 §0 的 12 条 ADR**：它们回答"为什么这么做"，正文只回答"怎么做"；ADR 被证伪时正文同步改。
2. **接口争议以 §5.3 / §5.4 两张表为准**：正文代码是示例，签名与 payload 以表格为准。
3. **验收以 §7 的 DoD 为准**：正文描述得再好，不满足 DoD 即不算完成。

---

## 0. 架构决策摘要（ADR）

先给结论，后文展开论证。所有决策均可在 M0 阶段被证伪并回滚。

| ID | 决策 | 理由 | 放弃的方案 |
|---|---|---|---|
| ADR-01 | 编辑画布唯一实现为 CodeMirror 6 in WKWebView，iOS/iPadOS/macOS 共用同一 H5 包 | 三端渲染与折叠/高亮行为必须像素级一致；CM6 对 1 万行文档仍可保持 <16ms 输入延迟 | 原生 `NSTextView`/`UITextView` 各写一套（一致性成本高、Live Preview 装饰器需重写） |
| ADR-02 | 文档正文以 `String` 内联 + 超阈值转 `@Attribute(.externalStorage)` | CloudKit 单记录 1MB 上限，长文会打爆 record | 全文一律外置（读小文件路径变长、列表预览需二次 IO） |
| ADR-03 | 关系用「真实关系 + 影子 UUID 列」双写 | CloudKit 后端不支持 `@Attribute(.unique)`，且关系索引不可用；影子列可建索引并用于跨端容错修复 | 纯关系（无法索引、冲突后可能悬空） |
| ADR-04 | JSBridge 采用「信封 + 请求/响应 + 事件」三态协议，Native 侧用 `WKScriptMessageHandlerWithReply` | 天然支持 Promise 化 RPC，避免 `evaluateJavaScript` 回调地狱 | 纯单向 `postMessage`（无回执、无超时语义） |
| ADR-05 | 样式单一事实来源在原生 `ThemeSnapshot`：同时扇出到 SwiftUI `Environment` 与 H5 CSS Variables；Web **不回写样式**，只回 `theme.applied` 回执 | 原生 UI 与画布必须同源，否则"侧边栏比正文深一度"这类问题无法收敛；回执只用于检测丢包，不承载数据，因此不构成双向绑定 | 双向绑定（滑块与编辑器互相覆盖、循环刷新）；只由 H5 持有主题（原生 UI 无法一致） |
| ADR-06 | 折叠状态锚点用「标题内容哈希」而非行号 | 编辑后行号漂移，折叠会错位 | 存行号（简单但必错） |
| ADR-07 | 内容回传走增量 `ChangeSet`，全量文本仅在做保存/关闭/进程回收时发 | 万行文档每次全量序列化 ≈ 1MB × 10Hz，直接卡死主线程 | 每次变更全量回传 |
| ADR-08 | **SwiftData 库**为同一 store 内的筛选维度（`libraryID` 谓词），不做独立容器；**文件支撑库**（本地 / iCloud 文件夹）另行处理，见 ADR-12 | 切库若重建 `ModelContainer` 需 200–600ms 且会打断 CloudKit 同步、重载 WebView；谓词切换 < 16ms。文件支撑库的真相在磁盘，无法也不应塞进同一个库表 | 每库一个 CloudKit container（同步复杂、切库卡顿）；把本地文件夹内容全量导入 SwiftData 作为真相（外部编辑即失联） |
| ADR-09 | 标题区放在**画布内、CM6 之外**的独立 `<textarea>` DOM，而不是原生视图、也不是 CM6 widget | 满足「正文顶部内置」的产品要求，同时保住 IME（拼音合成不被 CM6 事务打断）与语义纯净（折叠/查找/大纲/字数都不受污染） | 原生 `TextField`（不在画布内，滚动联动需跨进程视差）、CM6 widget（折叠与全选会误伤，IME 高风险） |
| ADR-10 | 底部格式化工具栏用 **SwiftUI 原生**实现，不用 H5 工具条；Gutter 的表格菜单与标题块菜单同样走**原生 Popover** | 键盘吸附、收起、触觉、VoiceOver、以及「高亮跟随光标」只需消费一个值类型；H5 版在键盘动画期必然掉帧。菜单项需要 `NSMenu`/系统 Popover 的键盘导航与边缘翻转，且 H5 弹层会被 WebView 的滚动容器裁剪 | H5 工具栏（键盘遮挡/高度同步不可控，三端手势不一致）；H5 内自绘 popover（裁剪、无边缘翻转、无障碍要重做） |
| ADR-11 | 三个删除入口（移除库 / 删除文件夹 / 删除文稿）统一走 `TrashService` 软删，不做物理删 | CloudKit 不传播 `deleteRule: .cascade`，硬删会在其他设备留下悬空节点；软删还能支撑 5s 撤销与 30 天回收站 | 直接 `modelContext.delete()`（另一台设备必现孤儿数据，且无法撤销） |
| ADR-12 | 库分三种存储后端：`SwiftData`（库内数据库）/ `本地文件夹` / `iCloud 文件夹`；iCloud 另有 `CloudKit 同步` 模式。文件支撑库**以磁盘 `.md` 为唯一真相**，SwiftData 只保存索引与元数据（含侧车文件），一个库内**不允许混合后端** | 用户要 Git / 外部编辑器可读，就必须让文件是真相；若同时把正文当 SwiftData 真相，会出现"App 内改了、磁盘没改"的双真相。库级单一后端让切换、迁移、冲突策略都能收敛到一处 | 每篇文稿自由选后端（查询、导出、冲突全部爆炸）；文件库内容全量镜像进 DB 并双向写（双写必冲突） |

---

## 1. 产品概述与 MVP 范围

### 1.1 一句话定位

一个**极简、克制、高可读**的 Markdown 软件：既能像编辑器一样写技术文档（代码块、表格、任务列表、大纲跳转），又能像写作软件一样长时间阅读与书写（字号/字重/行宽/配色全局可调，三端视觉完全统一）。

#### 1.1.1 术语与代码实体对照（v1.1 新增）

全文只使用左列「规范术语」；别名仅出现在解释性语句里，不再作为章节标题或菜单名。代码实体名保持英文，不翻译、不缩写。

| 规范术语 | 代码实体 | 别名（统一收敛，不再单独使用） | 说明 |
|---|---|---|---|
| 库 | `Library` | 字库、知识库、工作区 | 顶层组织与存储边界单位，**一个库只有一个存储后端**（2.7.1） |
| 文件夹 | `Folder` | 目录（树节点） | 库内树形分层节点，V1 最多 3 层 |
| 文稿 | `Document` | 文件、笔记 | 最小编辑单元，对应一篇 Markdown 文档 |
| 目录与简介 | `LibraryInfoPopover` | 库详情 | 展示库的简介、结构目录与存储信息；**禁止**简称「目录」，以免与文件夹混淆（2.7.3） |

三条命名红线：

1. 「目录」只用于文件系统路径（`rootBookmark`、磁盘目录），树节点一律叫「文件夹」。
2. 「文件」只用于磁盘上的 `.md`（文件支撑库），App 内的编辑对象一律叫「文稿」。
3. 「同步」只指 iCloud / CloudKit 的跨设备同步；本机落库叫「保存」，不叫「同步」。

### 1.2 目标用户与核心场景

| 用户 | 场景 | 关键诉求 | 失败即流失的点 |
|---|---|---|---|
| 后端/客户端工程师 | 写设计文档、README、接口说明 | 代码块高亮、语言标签、一键复制、H1–H6 折叠 | 代码块渲染错位、复制拿到多余缩进 |
| 技术写作者 / 文档维护者 | 维护多篇长文、章节结构复杂 | 大纲跳转、折叠持久化、全文检索 | 折叠状态在重开后丢失 |
| 「长时间写作」用户（研究者、学生、博主） | 每天 1–3 小时连续写作 | 字重/行宽/背景可调、不刺眼、无干扰 | 字体切换后 Web 与原生 UI 不一致 |
| 多设备用户 | iMac 起草 → iPad 通勤改 → iPhone 速记 | iCloud 无缝、冲突不丢内容 | 冲突后内容被静默覆盖 |

**明确的非目标（V1 不做）**：多人实时协同编辑、插件市场、Wiki 双链、PDF 导出排版、MathJax/KaTeX 公式渲染（V1.2 再评估）、端到端加密。

### 1.3 核心场景走查（用于验收对齐）

1. **iMac 工作台**：打开 App → 左栏 A 区选中「工作库」→ B 区树定位 `design/api.md`（当前行圆角高亮）→ 中央编辑 → `⌘⌥2` 把光标行变 H2 → 点标题左侧徽标折叠第 3 章 → 右侧大纲同步隐藏子节点 → 关闭窗口 → 次日重开，库、树展开态、折叠状态原样恢复。
2. **切库联动**：A 区点「阅读库」→ B 区 180ms crossfade 换成阅读库目录 → 编辑器不关闭，若该库有上次文稿则自动切换，否则顶部提示「当前文稿不属于此库」并提供「切回」。
3. **iPad 分栏**：Split View 下 App 宽 520pt → 双层侧边栏收为 300pt 抽屉（A 48 + B 252）→ 键盘弹出 → 底部原生工具栏吸附键盘上方，显示 `H B I S \` </> ▦ ❝ • ☑ 🔗 ↺ ↻`，光标在代码块内时「</>」按钮高亮。
4. **iPhone 沉浸**：库列表 → 工作库 → 树中点「极简写作与专注力」→ 编辑器 → 底部弹窗调字号 15→17 → 右上大纲实时更新标题层级 → 点底部工具栏「</>」插入 ```swift 围栏 → `‹` 返回树，滚动位置保持。
5. **拖拽归属**：macOS 树中把「周末咖啡豆冲煮记录」从「随笔」拖到「项目」行中间区（into 态：整行描边）→ 松手 → 两侧树刷新 150ms 内完成，3s 内可撤销。
6. **跨端样式**：iPhone 上把强调色改为琥珀色 → iCloud 同步 → iMac 上所有已打开窗口（3 个）的 H5 画布在 1 帧内变为琥珀色，无白闪。

### 1.4 V1 必做（MVP 范围）

| 模块 | V1 范围 | 说明 |
|---|---|---|
| 文件管理 | **多库（Library）切换 + 双层联动侧边栏**、文件夹树（3 层）、新建/重命名/删除/移动、**三类节点 `…` 更多操作菜单（库 / 文件夹 / 文稿，共 14 项）**、**拖拽调整归属（含跨库）**、置顶、回收站、**库存储后端（SwiftData / 本地文件夹 / iCloud 文件夹 / CloudKit）** | 库即工作区，是产品的第一层组织单位；删除一律软删；整库类型转换排 V1.1 |
| 编辑内核 | Markdown 语法高亮、Live Preview（标记淡化/隐藏）、H1–H6 徽标+折叠、**左侧边槽 Gutter（徽标/箭头/表格图标共线）**、**画布内可编辑标题区 + 元信息**、围栏代码块（语言标签/复制/高亮）、任务列表、**表格边槽结构操作（首行表头开关/增删行列）**、行内代码、链接 | 图片粘贴 V1.1 |
| 大纲 | 提取标题树、点击跳转、当前行高亮、折叠联动 | 拖拽排序 V1.2 |
| 样式 | 主题（亮/暗/跟随系统）、背景/表面/强调色、正文字号 13–24、行高 1.4–2.0、字重 300–700、正文/等宽字体族独立、最大行宽 60–100ch | 自定义主题导入 V1.1 |
| 同步 | SwiftData + CloudKit 自动同步、冲突三方合并 | 实时协同不做 |
| 文件互通 | 导入 `.md`（含外部文件夹引用）、导出 `.md`、拖入拖出 | 批量导出 V1.1 |
| 多窗口 | macOS 多窗口、iPad 多场景、状态广播 | — |
| 搜索 | 当前文档查找、全库标题+正文搜索 | 正则搜索 V1.1 |

### 1.5 迭代规划

| 版本 | 主题 | 关键项 |
|---|---|---|
| V1.0 | 可用 | 上述 MVP |
| V1.1 | 效率 | 命令面板（`⌘⇧P`）、树内筛选、库模板与库图标自定义、图片粘贴与本地资源目录、批量导入导出、自定义主题 JSON、全库正则 |
| V1.2 | 结构 | 双向链接与反链面板、标签交叉视图、导出 PDF/HTML（打印样式表）、公式渲染 |
| V2.0 | 协作 | CloudKit Share 文档共享、评论批注、版本历史（`DocumentRevision` 落地） |

---

## 2. 多端信息架构与交互规范

### 2.1 统一的信息架构

```
Library（库，顶层切换单位）
├── Inbox（每个库一个隐式根，收纳未归类文稿）
├── Folder（可嵌套，V1 限 3 层，父节点为 Library）
│   └── Document
├── Tag（横切，V1.1 开放）
└── Trash（每个库独立，30 天自动清理）
```

四层心智恒定：**库（Library）→ 文件夹 → 文稿 → 章节（大纲）**。任何设备都是这四层，差别只在「一次能看见几层」：

| 设备 | 一次可见层 | 心智路径 |
|---|---|---|
| iMac / iPad 宽态 | 库 + 文件夹 + 文稿同屏（双层联动侧边栏） | 一次点击直达 |
| iPad 中窄态 | 库 → 树 → 文稿（单层栈 + 抽屉） | 两次点击 |
| iPhone | 库列表 → 树 → 文稿（三层导航栈） | 两次点击 + 返回 |

**关键约束**：`Library` 是数据模型层的隔离单位，**不是**独立 CloudKit 容器，也不是独立 SwiftData store。切换库 = 切换查询谓词（`libraryID == x`）+ 切换树视图状态，**不重建 `ModelContainer`、不重载 WebView**。理由见 ADR-08。

### 2.2 布局与尺寸规范

#### 2.2.1 双层联动侧边栏（Dual-Pane Sidebar）· 跨端通用规格

这是全局唯一的主导航结构，三端共用同一套语义与组件，仅装配方式不同。

```
┌─────────┬────────────────────┐
│ 库       │ 工作库          ⓘ │  ← A 区 / B 区
│ ┌─────┐ │ ┌───────┬────────┐ │
│ │个人  │ │ │＋新建文稿│＋文件夹│ │
│ └─────┘ │ ├───────┴────────┤ │
│ ┌─────┐ │ │ ⌄ 随笔          │ │
│ │工作  │ │ │   · 极简写作    │ │
│ └─────┘ │ │   · 周末咖啡    │ │
│  ...    │ │ · 十月读书摘录  │ │
│         │ │ · 年度计划草稿  │ │
│ ＋新建库 │ │                 │ │
└─────────┴────────────────────┘
   A: Rail      B: Library / File Tree Pane
```

**A 区 · 库切换栏（Library Rail）**

| 项 | 规格 |
|---|---|
| 宽度 | 分档 `64 / 72 / 76`：窗口宽度 < 1100pt → 64；1100–1440 → 72；> 1440 → 76。不提供手动拖动（避免与 B 区分隔条争夺手势） |
| 底色 | `--md-color-surface-sunken`（中性浅灰/深灰，随主题），与 B 区形成「暗 → 亮」层次，**不加边框**，仅靠色差分隔（边界处 0.5pt `--md-color-border` @ 40% alpha 可选） |
| 顶部分组标题 | 「库」11pt、`--md-color-text-tertiary`、字距 0.06em、上内边距 12pt、左内边距 14pt；宽 64 时可省略文字只留 4pt 短横线装饰 |
| 库条目 | 竖向排列，单条 56×56（72 宽档）/ 60×60（76 档），间距 6pt，圆角 12pt；图标 24pt（SF Symbol 或自定义 emoji+色块），名称 10pt 单行居中，超 5 字符截断加省略号 |
| 选中态 | 圆角 12pt 高亮底（`--md-color-accent` @ 12%）+ 图标与文字转 `--md-color-accent`；宽 64 档不显示名称，仅图标 + 下方 3×3pt 圆点指示 |
| 未选中态 | 图标 `--md-color-text-secondary`；hover 加 `--md-color-fill-hover`（6% 前景色）圆角底 |
| 溢出 | > 7 个库时 A 区独立滚动，上下各 16pt 渐隐遮罩（`mask-image: linear-gradient`），滚动条不显示 |
| 底部「＋新建库」 | 44×44，圆角 12，1pt 虚线边框 `--md-color-border`，图标 `plus`；hover 变实线 + accent 色；点击弹「新建库」小面板（名称、图标、颜色三选） |
| 无障碍 | 每项 `accessibilityLabel("库：工作库，12 篇文稿")`，`accessibilityAddTraits(.isSelected)` |

**B 区 · 库内容与文档树栏（Library / File Tree Pane）**

| 项 | 规格 |
|---|---|
| 宽度 | 默认 248pt，可拖 220–260pt（拖到 < 180pt 触发 snap 整体收起），双击分隔条复位 248 |
| 底色 | `--md-color-surface`（浅色主题近纯白 / 深色主题略亮于画布），与编辑画布（`--md-color-bg`）同样靠色差分层 |
| 头部（52pt） | 左：当前库名 15pt semibold（`--md-color-text`），下方可选 11pt 副行「12 篇 · 更新于今天」；右侧 28×28 圆角 8 图标按钮 `info.circle`，tooltip「目录与简介」 |
| 「目录与简介」 | 点击弹 `LibraryInfoPopover`（320×360，三段式：**简介区 / 结构目录概览 / 存储与状态区**，底部「导出此库」「库设置…」），完整规格见 2.7.3；tooltip 文案固定为「目录与简介」，不写「库详情」 |
| 主操作区 | 两枚等高按钮，高 32pt，间距 8pt，左右各 12pt 边距：**新建文稿**（accent 12% 底 + accent 文字 + `square.and.pencil`，快捷键 `⌘N`）、**新建文件夹**（1pt 边框 + 次级文字 + `folder.badge.plus`，`⌘⇧N`） |
| 树行高 | 28pt（紧凑）/ 30pt（舒适，设置项）；左右内边距 8pt；层级缩进 14pt/级 |
| 展开箭头 | 12pt `chevron.right`，展开时 `rotate(90°)`，0.18s `easeOut`；**占位恒定**（无子节点时保留空白 12pt，禁止文字左右跳动） |
| 图标 | 文件夹 `folder` / 展开 `folder.fill`（accent 20% 着色）；文稿 `doc.text`；均 14pt，与文字间距 6pt |
| 当前文稿高亮 | 整行圆角 8pt 高亮底（accent 12%）+ 文字 600 字重 + 行首 2pt 竖条（accent，圆角 1pt，高度 60%）；滚动到该行时不做动画（避免打开文档时列表"跳一下"） |
| 拖拽手柄 | hover 行时右侧出现 `line.3.horizontal` 12pt（或行首 4pt 处 6 点 grip），`cursor: grab`；拖动中 `grabbing` |
| 空态 | 库内无文稿：「还没有文稿」+ 主按钮「新建第一篇」；文件夹内空：行下方灰字「空文件夹」 |

**库切换的联动行为（本设计的核心）**

```
用户点 B 区外的库条目（A 区）
  → ① 立即记录当前库的树状态：滚动锚点 rowID、展开集合、选中文稿
  → ② 交换数据源：predicate 改为 libraryID == target
  → ③ 过渡动画 180ms：B 区内容 crossfade(opacity 1→0→1) + 水平位移 8pt
  → ④ 恢复目标库的树状态（首次进入则默认展开根、选中最近编辑文稿）
  → ⑤ 编辑器**不关闭**：若目标库存在 lastOpenedDocument 则切换文档；否则保留当前文稿并显示「该文稿不属于当前库」顶部细提示条（可点「切换回原库」）
```

- **禁用重入**：动画期间（180ms）点击其他库 → 取消当前动画，直接以最后一次点击为目标（不做队列），避免快速连点导致树闪烁。
- **每库独立状态**：`TreeViewState { scrollAnchorID, expandedFolderIDs, lastOpenedDocumentID }` 按 `libraryID` 存 `UserDefaults`（不进 SwiftData、不上云，纯本机 UI 状态）。
- **减动效**：`accessibilityReduceMotion == true` 时过渡降级为 0ms 直接替换。

**拖拽调整归属（V1 必做）**

| 项 | 规格 |
|---|---|
| 载荷 | `TreeDragPayload { kind: .document(UUID) \| .folder(UUID), sourceLibraryID: UUID }`，用 `.draggable(_:)` + `.dropDestination(for:)` |
| 放置判定 | 按指针在目标行内的相对 y 分三区：上 25% → **before**（插入线 2pt accent，横向贯穿，圆角 1pt）；下 25% → **after**；中间 50% → **into**（仅文件夹可用：整行 2pt accent 描边 + 8% 底色；文稿行中间区退化为 after） |
| 跨库拖拽 | 允许，落到 A 区某个库条目 = 移入该库根（`into` 态：库条目整块描边）；跨库移动不弹确认，但 3s 内提供「撤销移动」Toast |
| 悬停自动展开 | 拖到折叠文件夹的 `into` 区悬停 600ms → 自动展开 |
| 非法放置 | 文件夹拖进自身/后代（环）、超过 3 层深度、拖到回收站以外的系统区 → 红色 8% 底 + `not-allowed` 光标，松手无效果并触发一次轻触觉警告 |
| 边缘自动滚动 | 指针距树区上下边缘 < 32pt 时以 8pt/帧 滚动，速度随距离线性增大 |
| 落库 | 松手即写 `folderID` / `libraryID` + `sortIndex`（目标位置前后取中值，间隔不足 1 时触发一次全量重排：0,1024,2048…） |
| 拖动视觉 | 源行 `opacity 0.4`；跟手幽灵图（行快照，圆角 8，阴影 `--md-shadow-2`，宽 = 树宽 − 24，倾斜 0，透明度 0.95） |

**键盘可达性（macOS，树获得焦点时）**

| 按键 | 动作 |
|---|---|
| `↑` / `↓` | 移动选中（折叠的文件夹跳过其子项） |
| `→` / `←` | 展开 / 折叠；已展开时 `→` 进入首个子项 |
| `Return` | 打开文稿 / 重命名（`Return` 再按一次进入重命名，遵循 Finder 习惯） |
| `⌘⌫` | 移到回收站 |
| `⌥⌘↑` / `⌥⌘↓` | 同级上移 / 下移（写 `sortIndex`） |
| `⌘⌃F` | 聚焦树内搜索框（V1.1 提供树内筛选） |

#### 2.2.2 iMac / macOS（工作台形态）

```
┌────┬──────────────┬──────────────────────────┬──────────────┐
│库  │ 工作库     ⓘ │ ☰  api.md        642 字  │ 大纲 / 统计   │
│┌──┐├──────────────┤ ┌──────────────────────┐ │ 样式          │
││个││ ＋新建文稿    │ │ Title（画布内 34px）  │ │              │
│└──┘│ ＋新建文件夹  │ ├──────────────────────┤ │  280pt       │
│┌──┐│ ⌄ 随笔        │ │ WKWebView (CM6)      │ │              │
││工││   · 极简写作  │ │                      │ │              │
│└──┘│   · 周末咖啡  │ │                      │ │              │
│ ＋ ││ · 十月读书    │ └──────────────────────┘ │              │
│72pt││        248pt │        自适应            │  ⌘⌥0 折叠     │
└────┴──────────────┴──────────────────────────┴──────────────┘
```

> **与 ADR-09 对齐**：框图里的 `Title` 是 WKWebView 内 `#title-block` 的 `<textarea>`（默认 34px ≈ 16px × 2.1，clamp 26–40px），**不是原生视图**；字号随 `--md-font-size-base` 变化，规格见 2.6.1。

| 元素 | 规格 |
|---|---|
| A 区（Rail） | 72pt（默认档），见 2.2.1 |
| B 区（Library/File Tree） | 248pt，可拖 220–260 |
| 双层侧边栏总宽 | `72 + 248 = 320pt`；**`⌘0` 一次性收起/展开 A+B 整体**（不分别收起），收起后编辑区左移、工具栏 toggle 图标由 `sidebar.left` 变为 `sidebar.left.fill`（已收起态，非按下态），过渡 0.22s `easeOut` + 编辑区宽度同步动画（WKWebView 需在动画期间只做 `frame` 变化、不触发 JS 布局重排，见下方约束） |
| 编辑列 | 自适应；正文最大行宽由 `--md-measure` 控制并水平居中（标题与正文共用同一中轴） |
| Inspector | 280pt，`⌘⌥0` 收起 / 展开（与侧边栏互不影响）；分「大纲 / 统计 / 样式」三段 |
| 窗口最小尺寸 | 1024×640（双层侧边栏 + 编辑区最低可用宽度 480）；< 1180 时 B 区降为 220、A 区降为 64 |
| 工具栏 | 52pt，`unifiedCompact`；结构见 2.2.6 |

> **窗口缩放约束（易踩）**：拖动窗口宽度时，WKWebView 的 `frame` 连续变化会触发 H5 `resize` → CM6 重新测量 → 掉帧。做法：原生在 `windowDidResize` 中把 WebView 设为 `isHidden` 仅在结束时恢复不可取（会闪），正确做法是**节流下发 `viewport.update`**（60ms）并让 H5 侧对 `resize` 只更新 CSS 变量 `--md-measure`、不重建 EditorView。

**全键盘操作**（核心差异化，必须全部可用，不允许仅鼠标可达）：

| 快捷键 | 动作 | 菜单归属（三端文案必须与此一致） |
|---|---|---|
| `⌘N` / `⌘⇧N` | 新建文稿 / 新建文件夹（在当前库、当前选中文件夹内） | 文件 → 新建文稿 / 新建文件夹 |
| `⌘0` | 收起 / 展开**双层侧边栏（A+B 整体，不分别收起）** | 显示 → 侧边栏 |
| `⌘⌥0` | 收起 / 展开**右侧 Inspector**（不影响侧边栏） | 显示 → Inspector |
| `⌘⌃L` | 聚焦库切换栏（A 区），`↑↓` 选库、`Return` 切换 | 显示 → 聚焦库切换栏 |
| `⌘S` | 立即落盘（V1 自动保存，此为强制 flush） | 文件 → 立即保存 |
| `⌘⌥1…6` | 当前行设为 H1–H6；再按一次降为正文 | 格式 → 标题 → H1–H6 |
| `⌘B` `⌘I` `⌘E` `⌘K` | 加粗、斜体、行内代码、链接 | 格式 → 加粗 / 斜体 / 行内代码 / 链接 |
| `⌘⇧K` | 插入围栏代码块（有选区则包裹） | 插入 → 代码块 |
| `⌃⌘←` / `⌃⌘→` | 折叠 / 展开**光标所在标题**（单节） | 显示 → 折叠 → 当前标题 |
| `⌘⌥←` / `⌘⌥→` | 折叠 / 展开**全部标题** | 显示 → 折叠 → 全部 |
| `⌘F` `⌘G` | 查找、查找下一个（文稿内，见 2.9 ①） | 编辑 → 查找 / 查找下一个 |
| `⌘⇧O` | 全局搜索 / 快速打开（跨库，标题优先，见 2.9 ②） | 文件 → 全局搜索 |
| `⌘⇧P` | 命令面板（V1.1） | 显示 → 命令面板 |
| `⌘⌥T` | 样式面板 | 显示 → 样式面板 |
| `⌘Z` / `⌘⇧Z` | 撤销 / 重做（由 CM6 history 承载，原生菜单转发） | 编辑 → 撤销 / 重做 |

**快捷键消歧（v1.1.1 明确，避免口头沟通时混淆）**

| 易混点 | 结论 |
|---|---|
| `⌘0` vs `⌘⌥0` | 前者只收放**侧边栏（A+B 一起）**，后者只收放 **Inspector**；二者互不联动，也不改窗口尺寸、不改编辑区最大行宽 |
| 「收起」vs「折叠」 | **「折叠」只用于标题节**（折叠 / 展开某节、全部折叠）；侧边栏与 Inspector 一律用「收起 / 展开」。菜单文案、代码注释、Toast 统一按此用词，禁止把面板说成「折叠」 |
| `⌃⌘←/→` vs `⌘⌥←/→` | 前者作用于**当前标题一节**，后者作用于**全文所有标题**；两者都不改变源文本，仅改视觉与 `FoldRange.isFolded` |
| `⌘⌥` 前缀复用 | `⌘⌥1…6`（标题级别）、`⌘⌥←/→`（全折叠）、`⌘⌥0`（Inspector）、`⌘⌥T`（样式面板）互不冲突：数字键 / 方向键 / `0` / 字母分属不同键位 |
| 图标态 | 侧边栏展开 = `sidebar.left`，收起 = `sidebar.left.fill`；Inspector 展开 = `sidebar.right`，收起 = `sidebar.right.fill`。**不是同一个符号加底色**，三端一致 |
| 系统抢占 | 若某系统版本占用 `⌃⌘←/→`（Mission Control 切换空间），菜单项保留原绑定并标注「已被系统占用」，同时提供 `⌃⌘[` / `⌃⌘]` 作为备用绑定；`⌘⌥←/→` 仍是「全部折叠」，不参与兜底。菜单项必须显示**当前实际绑定**（读 `KeyboardShortcuts` 注册表，不硬编码文案） |

> 关键实现约束：编辑焦点在 WKWebView 内时，AppKit 菜单栏的 `⌘B` 等会先被 WebView 消费。必须实现 `NSResponder` 转发链：主菜单 item 的 `target=nil` 走 responder chain → `EditorHostView` 覆写 `performKeyEquivalent` → 若第一响应者是 WKWebView 则转成 `editor.command` 下发并 `return true`，避免 Web 与原生各执行一次（双重加粗 bug）。同理，树获得焦点时 `⌘B` 不能被转发到编辑器（用 `firstResponder is WKWebView` 严格判定）。

#### 2.2.3 iPad（横屏 / Split View）

**宽态（≥ 900pt，双层侧边栏完整保留）**

```
┌────┬──────────────┬───────────────────────────┐
│库  │ 工作库     ⓘ │ ☰  api.md         642 字 │ 44pt
│┌──┐├──────────────┤                           │
││个││ ＋文稿 ＋文件夹│  Editor Canvas            │
│└──┘│ ⌄ 随笔        │  WKWebView                │
│┌──┐│   · 极简写作  │                           │
││工││   · 周末咖啡  │                           │
│└──┘│ · 十月读书    │                           │
│64pt││        240pt │                           │
├────┴──────────────┴───────────────────────────┤
│ H B I S ` </> ▦ ❝ • ☑ 🔗 ↺ ↻  44pt 底部工具栏 │
└───────────────────────────────────────────────┘
```

| 规则 | 规格 |
|---|---|
| 断点 A：≥ 1180pt（iPad Pro 横屏全屏） | A 区 72 + B 区 260 + 编辑区；双层完整 |
| 断点 B：900–1180pt | A 区 64 + B 区 220 + 编辑区；B 区「新建文稿/新建文件夹」改为等宽两枚图标按钮（仅图标 + tooltip，省宽度） |
| 断点 C：700–900pt | **单层模式**：仅保留 B 区（320pt）+ 编辑区；A 区收进 B 区头部左上角的「库切换按钮」（库图标 + 名称 + `chevron.down`），点击弹出库列表 popover（280×360，行高 52，含选中态与底部「＋新建库」） |
| 断点 D：< 700pt（Split View 窄态 / Slide Over） | **抽屉模式**：双层侧边栏整体作为 300pt 左侧抽屉滑出，dim 20% 遮罩，点外部或右滑关闭；抽屉内仍是 A+B 双栏（A 48pt 紧凑版 + B 252pt），保持「先选库再选文稿」的心智 |
| 抽屉手势 | 屏幕左缘 20pt 起手右滑打开；抽屉内左滑关闭；手势与 CM6 的水平滚动冲突时由原生 `UIScreenEdgePanGestureRecognizer` 优先接管（只在编辑区左缘注册） |
| 顶部导航 | 44pt，左侧 `sidebar.left` 切换、中间文稿名（点按 inline 重命名）、右侧大纲 + 「⋯」 |
| 底部工具栏 | 见 2.3，**钉在键盘上沿**（`keyboardLayoutGuide`）；键盘收起时落到底部安全区并保持可见；键盘动画期间编辑区高度跟手变化，不与 H5 抢布局 |
| 多任务 | 支持 Split View / Slide Over；Slide Over 强制断点 D；`windowScene.requestGeometryUpdate` 时 100ms 内完成布局切换（只重排原生容器，H5 仅收 `viewport.update`，禁止重建 EditorView） |
| 横竖屏 | 旋转时保持「当前文稿 + 树展开集合 + 滚动锚点」，抽屉/双栏切换不重置导航栈 |
| Apple Pencil | V1 不做手写；Pencil 点击 = 光标定位（默认行为，不拦截） |

**断点切换的状态保真（必须逐项对齐）**

| 状态 | 断点 A→C（双栏 → 单层） | 断点 C→D（单层 → 抽屉） |
|---|---|---|
| 当前库 | 保持 | 保持 |
| 树展开集合与滚动锚点 | 保持（同一 `TreeViewState`） | 保持 |
| 当前文稿与光标 | 保持（WebView 不重载） | 保持 |
| 抽屉开合 | 单层模式下抽屉恒为「常驻」，切换时无动画直接替换容器 | 关闭态 |

#### 2.2.4 iPhone / iPhone Duo（紧凑竖屏 / 双屏）

**单屏模式（三层导航栈，默认）**

```
库列表（第一层）        文档树（第二层）        编辑器（第三层）
┌─────────────────┐   ┌─────────────────┐   ┌─────────────────┐
│ 库              │   │ ‹ 库   工作库  ⓘ│   │ ‹   api.md   ⋯  │
│ ┌─────────────┐ │   │ ＋文稿  ＋文件夹 │   │                 │
│ │●个人笔记  28│ │ → │ ⌄ 随笔          │ → │  Editor Canvas  │
│ └─────────────┘ │   │   · 极简写作    │   │  (沉浸 16pt)    │
│ ┌─────────────┐ │   │   · 周末咖啡    │   │                 │
│ │ 工作库    12│ │   │ · 十月读书摘录  │   │                 │
│ └─────────────┘ │   │ · 年度计划草稿  │   │                 │
│ ＋ 新建库        │   │                 │   │ B I </> ▦ • ☑ → │
└─────────────────┘   └─────────────────┘   └─────────────────┘
```

| 层 | 规格 |
|---|---|
| 第一层 · 库列表 | 大标题「库」34pt bold；库卡片行高 64pt、圆角 12、卡间 10pt，含图标 28pt + 库名 17pt + 副行「12 篇 · 3 天前」；当前库左侧 3pt 竖条；底部常驻「＋ 新建库」（`borderedProminent` 描边样式，非悬浮球）；库 ≥ 6 个时列表滚动、新建按钮固定在底部安全区上方 |
| 第二层 · 文档树 | 顶部 44pt：`‹ 库`（返回一层）+ 库名 + `ⓘ`；下方两枚等高按钮（新建文稿 / 新建文件夹，高 36pt，适配手指）；树行高 44pt（触控友好，比 macOS 高）、缩进 16pt/级、箭头命中区 44×44 |
| 第三层 · 编辑器 | 顶栏 44pt：`‹`（返回树，保留树滚动位置）+ 标题（超长中间截断）+ 字数 + `⋯`（重命名/移动/导出/删除） |
| 转场 | push 用系统默认（`NavigationStack`），返回时若从大纲跳转进入则直接回到编辑器；**从编辑器返回树不重载编辑器**（WebView 保留在栈中，`doc.load` 不重发） |
| 手势 | 全屏右滑返回（`interactivePopGestureRecognizer` 在编辑器页需开启，但左缘 20pt 内让位给 CM6 的光标拖动，冲突时以「水平位移 > 12pt 且垂直 < 8pt」判定为返回手势） |
| 长按树行 | 上下文菜单：重命名、移动到…（弹出库/文件夹选择器）、复制 Markdown、导出、删除 |
| 拖拽 | iPhone 支持长按拖动（`UIDragInteraction`），落点判定与 2.2.1 一致；受屏幕宽度限制，跨库拖拽改为「长按 → 移动到… → 选择目标库」的二段式，不做 A 区拖放 |
| 顶栏 | 默认半透明毛玻璃，滚动时向上收起 12pt 并提高不透明度（`scrollEdgeEffect`） |
| 专注模式 | 进入写作后顶栏 2s 无操作淡出（不透明度 0.15），点屏幕上部或上滑恢复；**库/树层不进入专注模式** |
| 设置面板 | 一律底部弹窗：`.presentationDetents([.height(120), .medium, .large])` + `presentationDragIndicator(.visible)`；字号/字重/行高「拖动即预览」 |
| 底部工具栏 | 吸附键盘上沿，键盘收起时落底保持可见；横向可滚动；`⌨︎` 收起键盘 |

**双屏 / 分屏联动模式（`DisplayTopology = .dual`）**

无公开 Foldable API，采用能力抽象 + 运行时探测：

| 形态 | 实现 | 说明 |
|---|---|---|
| 上下双屏（折叠/双屏设备） | 上屏 `Editor Canvas`，下屏 `库/树 + 大纲 + 统计 + 工具栏`；共享同一 `EditorSession` | 布局由 `DisplayTopology` 驱动，探测失败降级为单屏 |
| 外接/随航副屏 | 用独立 `UIWindowScene` 渲染 `TreePane` 或 `OutlinePane`，通过 `EditorSession` 的 `AsyncStream` 通信 | 仅 iPad/Mac Catalyst 路径，iPhone 上以 `UIScene` 会话数量判定 |

```swift
enum DisplayTopology: Equatable {
    case single                                  // 常规竖屏
    case dual(hinge: ClosedRange<CGFloat>)       // 折叠/双屏，hinge 为不可用区域在窗口中的 x 或 y 区间
    case externalDisplay                        // 副屏
}

protocol DisplayTopologyProviding {
    var topology: DisplayTopology { get }
    var topologyStream: AsyncStream<DisplayTopology> { get }
}
// V1 实现：SceneGeometryProvider（读取 windowScene.effectiveGeometry + 屏幕 safeArea 缺口特征）
// 探测不确定时一律降级 .single —— 宁可不联动，不可布局错乱。
```

#### 2.2.5 三类节点的「更多操作」菜单（…）

A 区库条目、B 区文件夹行、B 区文稿行**每一项**都有右侧 `…` 入口。三端同一套菜单定义，只是唤起方式不同。

**唤起矩阵**

| 平台 | 悬停 | 触屏 / 指针 | 右键 | 键盘 |
|---|---|---|---|---|
| macOS | 行 hover 时 `…` 从 `opacity 0` → 1（0.12s）；行被选中或菜单已打开时**常显** | 单击 `…` | 行内任意位置右键 = 选中该行 + 弹同一菜单 | 行聚焦后 `⇧F10` 或 `⌃Return` |
| iPad | 触控板 hover 同 macOS；纯触屏无 hover | 选中行 `…` 常显；**长按 500ms** 弹 `contextMenu`；`…` 常显于行尾 | — | 外接键盘同上 |
| iPhone | 无 | `…` **常显**（28×28 视觉 / 44×44 命中）；长按 500ms 同效 | — | — |

**行为约束（必须实现）**

1. **`…` 不改变选中态**：点 `…` 只开菜单，不切换当前文稿；右键 / 长按则**先选中该行再弹菜单**，避免"菜单是 A、高亮在 B"。
2. **长按与拖拽互斥**：指针位移 > 8pt 立即判定为拖拽并取消长按计时；静止满 500ms 才弹菜单。二者共用同一 `LongPressGesture(minimumDuration: 0.5, maximumDistance: 8)`。
3. **先关菜单再执行**：所有动作走 `dismiss()` → 下一 runloop 执行。否则"删除行"会在菜单仍持有旧 `rowID` 时把行干掉，触发 SwiftUI 越界崩溃。
4. **菜单尺寸**：宽 240pt（含图标列），行高 30pt，图标 13pt；macOS 右侧显示快捷键 hint，iOS 不显示。
5. **危险项规范**：置底 + 上方 8pt 分隔线 + `.destructive` 角色 + 红色（浅色 `#D93F3F` / 深色 `#FF6B6B`）；危险项与常规项之间**不允许**再夹其他常规项。
6. **菜单打开期间**：禁用该树的行拖拽与自动滚动，避免菜单锚点漂移。
7. **空白区右键**：树空白区弹「库级」菜单（新建文稿 / 新建文件夹 / 显示简介），不弹某一行的菜单。
8. **菜单开关埋点**：`rowMenu.open{kind}`，用于验证「移动/删除是否比新建更常被用」——这是后续是否把这两项提到行内快捷区的依据。

**① 库（Library）条目菜单**

| 菜单项 | 图标 | 行为 | 约束 |
|---|---|---|---|
| 新建库 | `plus.rectangle.on.folder` | 弹 `LibraryEditorSheet`（完整向导见 2.7.2）：名称、图标、**存储类型（SwiftData / 本地文件夹 / iCloud）**及对应路径/同步配置 | 创建成功后**自动切到新库**、B 区回到根、聚焦库名待改；文件库需先完成索引才允许编辑 |
| 重命名库 | `pencil` | A 区 64pt 放不下输入框，统一弹 **320×140 Popover**（输入框 + 取消/保存）；`Return` 提交、`Esc` 取消 | 提交时 trim；空名回退原名；重名自动加「 2」；**只改 name，不动 `libraryID`**；同步 B 区头部、窗口标题、A 区条目 |
| 目录与简介 | `info.circle` | 复用 B 区头部同一个 `LibraryInfoPopover`：简介、结构目录概览、**存储区（后端类型 / 路径 / 同步状态 / 索引 / 冲突）**、创建与更新时间 | 存储区见 2.7.3；「在 Finder 中显示」仅 macOS；「转换存储类型」V1.1 |
| 移除库 | `trash` | 二次确认：空库一次 `alert`；**非空库需输入库名确认**（type-to-confirm），文案列出「12 篇文稿 · 4 个文件夹」 | 走软删（`isTrashed`），进「最近删除」保留 30 天；见下方统一删除语义 |

**② 文件夹（Folder）条目菜单**

| 菜单项 | 图标 | 行为 | 约束 |
|---|---|---|---|
| 新建文稿 | `square.and.pencil` | 在该文件夹下建文稿并**立即进入编辑**，标题「未命名文稿」，同日重名加 `-2` | `⌘N` 作用于**当前选中的文件夹**；无选中时落到库根 |
| 新建子文件夹 | `folder.badge.plus` | 创建后直接进入行内重命名态，输入框自动聚焦全选 | 层级上限 3 层，到顶时该项置灰并 tooltip「最多 3 层」 |
| 重命名 | `pencil` | 行内 `TextField` 替换标题文本；`Return` / 失焦提交，`Esc` 撤销 | 重命名期间该行**禁用拖拽**；空名回退；同目录重名加后缀 |
| 移动到… | `folder` | `MovePickerSheet`：顶部分段「目标库」→ 下方树选择器（仅文件夹可选，含「库根」行）；底部「移动到」 | 自身与后代置灰（环检测）；跨库时底部提示「将同时切换到目标库」；成功后展开目标父级并滚动到该行，3s「撤销移动」 |
| 删除文件夹 | `trash` | 确认文案列出级联范围：「将删除 3 个子文件夹与 12 篇文稿」 | 红色；软删整棵子树（同一批次，5s 内可整体撤销）；若其中有正在编辑的文稿，先 `content.commit` 再删并关闭画布 |

**③ 文稿（Document）条目菜单**

| 菜单项 | 图标 | 行为 | 约束 |
|---|---|---|---|
| 重命名 | `pencil` | 行内重命名 | 提交后**三处同步**：`doc.title`、画布内标题区（下发 `title.set`）、顶部栏与窗口标题；**不改正文首行**（除非用户在设置里打开「标题与 H1 联动」） |
| 移动到… | `folder` | 同上 `MovePickerSheet` | 移动后 `folderID` / `libraryID` 与关系双写，`sortIndex` 取目标位置中值 |
| 复制副本 | `plus.square.on.square` | 在同目录生成「原标题 副本」（再次复制加「 副本 2」），**复制正文、折叠状态、标签**，不复制 `id` / `createdAt` / 外部文件映射 | 超 256KB 的正文写新 `externalBlob`，不与原文稿共享文件；复制后选中新行但不自动打开 |
| 导出 | `square.and.arrow.up` | **V1.0**：点击即唤起系统导出面板（macOS `NSSavePanel` / iOS `.fileExporter`），输出 UTF-8 `.md`；是否在首行写入 `# 标题` 由设置项「导出时将标题写入首行 H1」控制（默认关）。**V1.1**：升级为格式子菜单（Markdown / Markdown + YAML Front Matter / HTML / PDF） | 文件名清洗非法字符 `/:*?"<>\|`；多选导出到同一目录并逐个命名；不改写正文格式（见 3.4.2） |
| 删除文稿 | `trash` | 确认后软删进「最近删除」，5s Toast 可撤销 | 若正在编辑：先 commit，再关闭画布并切到同库上一篇；无上一篇则显示空白引导页 |

**统一删除语义（三个删除项共用一套，不允许各写各的）**

```
用户点「删除 / 移除」
  → TrashService.softDelete(ids, kind)     // 置 isTrashed = true, trashedAt = now，父级 updatedAt 刷新
  → 树查询默认 predicate 追加 isTrashed == false（行立即消失）
  → Toast「已删除 · 撤销」5s，撤销 = 把 isTrashed 改回 false（内存 token 持有原值）
  → 后台 purge：启动 + 每日 BGTask 物理删除 trashedAt > 30 天 的记录
```

- **为什么必须软删**：CloudKit 不传播 `deleteRule: .cascade`，硬删会在另一台设备留下悬空文件夹与孤儿文稿（这正是 3.2.1 第 4 条约束）。
- **撤销窗口只有 5s**：因为同步可能在 5s 内把删除推到其他设备；超过 5s 统一走「最近删除」（B 区底部固定入口，**V1.0 起提供**，规格见 2.10）。
- **移除库不级联物理删**：只把 `Library.isTrashed` 置位，其下 Folder/Document 各自置位（便于单独恢复某篇文稿）。

#### 2.2.6 顶部工具栏联动（三端一致语义）

顶部栏只承担「定位 + 状态 + 全局动作」，不放编辑命令（编辑命令在底部原生工具栏，见 2.3）。

```
[☰] [库名/文稿标题 ········] [642 字] [ⓘ/⋯] [样式] [大纲]
 ↑            ↑                 ↑        ↑
 侧边栏显隐   当前文稿标题       字数统计  次级动作
```

| 元素 | macOS | iPad | iPhone |
|---|---|---|---|
| 侧边栏显隐 | `sidebar.left` ↔ `sidebar.left.fill`（展开 / 收起两个符号，不靠底色区分）48×48，`⌘0` | 同（宽态控制 A+B；抽屉态 = 打开抽屉） | 树页无此按钮（抽屉即整页）；编辑器页为 `‹` 返回 |
| 标题 | 文稿标题 15pt semibold，左对齐紧随 toggle；副行「工作库 / 随笔」11pt tertiary。**仅当正文标题块已淡出（`scroll.change.offsetY > 64`）时才显示**，滚回顶部即隐藏，形成「标题接力」，避免同屏出现两个标题 | 居中 17pt，副行省略；同样遵守标题接力（`offsetY > 64` 才显示） | 居中 17pt，超长中间截断；同样遵守标题接力 |
| 字数统计 | `642 字` 12pt `--md-color-text-tertiary`，`monospacedDigit`；随输入更新（800ms 节流，见 `metrics.change`） | 同 | 同（窄屏只显示数字 + "字"） |
| 计数规则 | 中文按字计（CJK 字符数）+ 英文/数字按词计（`\b[\w'-]+\b`），公式：`cjkCount + latinWordCount`；≥ 10000 显示 `1.2 万字`；纯空白文档显示 `0 字` | 同 | 同 |
| 未保存指示 | 标题后 6pt 圆点：琥珀 = 有未落盘改动，消失 = 已保存；不弹提示、不阻塞 | 同 | 同 |
| 右侧动作 | 样式、大纲、更多（`⋯`） | 大纲、`⋯` | `⋯` |
| 滚动行为 | 固定不隐藏 | 固定 | 上滚收起 12pt |

**字数数据的链路**：CM6 `metrics.change`（800ms 节流）→ 原生 `EditorSession.wordCount` → 顶部栏 `Text`。禁止原生自己数（会与编辑器口径漂移）。

### 2.3 底部原生格式化工具栏（SwiftUI 实现，三端同一套组件）

**唯一实现方式**：SwiftUI 原生视图，不是 H5 工具条。理由：① 键盘吸附与收起必须由原生控制；② 按钮高亮跟随光标语法上下文，原生只需读一个值类型；③ 与系统键盘、触觉、VoiceOver 天然一致。

#### 2.3.1 停靠形态

| 平台 | 位置 | 高度 | 外观 |
|---|---|---|---|
| iPhone | 键盘上方（Keyboard Accessory）；键盘收起时吸附到安全区底部，**仍保持可见** | 44pt + 底衬安全区 | 与键盘同色系 `--md-color-surface-raised`，顶边 0.5pt 分隔线，无圆角（与键盘连成一体） |
| iPad | 同 iPhone；窄分栏同 | 48pt（触控更宽松） | 同上；横屏宽态用左右留 8pt、圆角 12 的浮岛变体 |
| macOS | 编辑区**底部停靠**（画布与工具栏之间 1pt 分隔），宽度随编辑列，不随窗口拉伸 | 40pt | `--md-color-surface` + 顶部 1pt `--md-color-border`，无圆角 |

**键盘跟手实现**（关键，不要用 `inputAccessoryView`）：

```swift
final class EditorContainerView: UIView {
    let webView = WKWebView(frame: .zero, configuration: .editorDefault())
    let bar = MarkdownToolbarHostingView()          // UIHostingController 包装的 SwiftUI 工具栏

    func setup() {
        addSubview(webView); addSubview(bar)
        webView.translatesAutoresizingMaskIntoConstraints = false
        bar.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: topAnchor),
            webView.leadingAnchor.constraint(equalTo: leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: bar.topAnchor),

            bar.leadingAnchor.constraint(equalTo: leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: trailingAnchor),
            // 关键：优先贴键盘上沿；键盘收起时 keyboardLayoutGuide.top == safeArea.bottom，自动落底
            bar.bottomAnchor.constraint(equalTo: keyboardLayoutGuide.topAnchor),
            bar.heightAnchor.constraint(equalToConstant: 44)
        ])
    }
}
```

> 为什么不设 `webView.inputAccessoryView`：WKWebView 的可编辑区在内部 `WKContentView` 上，外部赋值会被内部覆盖。用 `keyboardLayoutGuide` 把工具栏作为兄弟视图钉在键盘上方，是唯一稳定做法，且键盘动画期间自动跟手。

#### 2.3.2 按钮组与顺序

横向 `ScrollView(.horizontal)`，`showsIndicators: false`，分 7 组，组间 1pt 竖线分隔（高 18pt，`--md-color-border`）：

| 组 | 按钮 | 行为 | 激活态判定（来自 `syntaxContext`） |
|---|---|---|---|
| 1 · 标题 | `H`（显示当前级别文字，如 `H2`） | **单击循环**：正文 → H1 → H2 → … → H6 → 正文；**长按**弹 Popover 直选（与 Gutter 徽标菜单复用同一 `BlockTypeMenu` 组件，工具栏版只列 正文 + H1–H6，保持精简） | `headingLevel == n` → 文字显示 `Hn` 并高亮 |
| 2 · 行内 | `B` `I` `S` `` ` `` | 包裹 / 取消包裹选区；无选区时插入成对标记并把光标置于中间 | `activeMarks` 含 `bold` / `italic` / `strike` / `inlineCode` |
| 3 · 块级 | `</>` 围栏代码块 · `▦` 表格 · `❝` 引用 · `•` 无序 · `1.` 有序 · `☑` 任务 | 块级切换；`▦` 单击插入 **3×3** 标准表格（1 表头 + 2 数据行），长按可选 2×2 / 3×3 / 4×4 | `inCodeBlock` / `inTable` / `inQuote` / `listKind` |
| 4 · 插入 | `🔗` 链接 | 有选区 → 生成 `[文字](url)` 并弹 URL 输入；无选区 → 插入 `[](url)` 并弹文字输入 | `activeMarks` 含 `link` |
| 5 · 折叠 | `⌃⌄` 折叠/展开当前段落 | 折叠光标所在标题节；无标题时折叠光标所在块 | 该节已折叠 → 高亮 |
| 6 · 历史 | `↺` `↻` | 撤销 / 重做（转发 CM6 history，**不用**原生 `UndoManager`） | `canUndo` / `canRedo` |
| 7 · 键盘 | `⌨︎` | 收起键盘（`resignFirstResponder` → H5 失焦）；macOS 隐藏该按钮 | — |

**固定区**：最左「H」与最右「⌨︎」**不参与横向滚动**（左右各一个 `safeAreaInset`），中间 5 组滚动。这样 iPhone 窄屏也永远能摸到标题按钮与收起键盘。

**尺寸与命中**：视觉 32×32（macOS 28×28），圆角 8，图标 15pt；命中区 44×44（`contentShape(Rectangle())` 外扩）；组内间距 2pt，组间 10pt。

**激活态**：accent @ 12% 底 + 图标/文字转 accent + 底部 2pt accent 短横（宽 12pt，圆角 1pt），切换 0.12s。

#### 2.3.3 状态绑定（唯一数据源）

```swift
struct ToolbarButtonState: Equatable {        // 由 Web 回传，原生只读
    var headingLevel: Int = 0                 // 0 = 正文
    var activeMarks: Set<Mark> = []           // bold/italic/strike/inlineCode/link
    var inCodeBlock = false
    var inTable = false
    var inQuote = false
    var listKind: ListKind = .none            // bullet/ordered/task
    var paragraphFolded = false
    var canUndo = false, canRedo = false
}
```

流转：`CM6 → selection.change（60ms 节流，含 syntaxContext）→ EditorSession.toolbarState → SwiftUI @Observable → 工具栏重绘`。

**两条防抖**：① `ToolbarButtonState` 逐字段比较，只在实际变化时发布（否则每次光标移动都重绘 20 个按钮）；② 节流窗口内多次变化合并为最后一次（trailing），保证高亮延迟 ≤ 1 帧。

#### 2.3.4 其他规则

| 项 | 规格 |
|---|---|
| 触觉 | 点按 `.light`；长按弹层 `.medium`；撤销无可撤销时轻震并回弹 |
| 键盘遮挡 | `keyboardLayoutGuide` 自动处理；H5 侧不需要知道键盘高度，只有「光标避让」需要（走 `viewport.update`） |
| 系统表单辅助条 | 见 R-02：若 WKWebView 对 `contenteditable` 自带系统条，它会位于本工具栏**上方**；V1 接受"两条并存"并在 M0 实测，若过高改用「工具栏置顶 + 系统条保留」备选布局 |
| 横屏 | iPhone 横屏仍吸附键盘上方，左右安全区 inset；按钮可横向滚动 |
| 无障碍 | 每按钮 `accessibilityLabel` + `accessibilityValue("已激活")`；整体 `accessibilityElement(children: .contain)`，VoiceOver 顺序与视觉一致 |
| 可配置 | 「工具栏按钮」设置允许隐藏任意组（V1.1），V1 固定全量 |

### 2.4 标题折叠交互（三端一致）

| 交互 | 入口 | 行为 |
|---|---|---|
| 单节折叠 | 点击 H1–H6 左侧折叠箭头（悬停/命中区 24×24pt） | 该标题下所有内容（直到同级或更高级标题前）折叠；箭头 `⌄ → ›` 旋转 0.18s |
| 键盘折叠 | `⌃⌘←` / `⌃⌘→` | 折叠/展开光标所在标题节 |
| 批量 | `⌘⌥←` / `⌘⌥→`，或大纲栏右键「全部折叠」 | 全部标题折叠 / 展开 |
| 折叠态记忆 | 自动，写 `FoldRange[]`，300ms 防抖回传原生持久化 | 关窗/杀进程/换设备均恢复 |
| 折叠 + 光标 | 光标通过 `⌘F` 或大纲跳转落入折叠区 | 自动展开祖先标题（`reveal` 前先 `unfoldAncestors`） |
| 折叠 + 编辑 | 折叠区内被程序化修改（如外部导入） | 折叠锚点按内容哈希重算，失效锚点静默丢弃（不报错） |
| 折叠 + 层级转换 | H2 → H3（经徽标 Popover） | 折叠状态**保留**：`stableID` 不含层级，转换后按新层级重算可折叠范围（见 2.6.2） |

**折叠锚点算法（必须按此实现）**：

```
stableID = SHA1( normalize(text) + "#" + occurrenceIndex )[0..12]
normalize: 去行内标记（**、`、[]()）、折叠空白、小写
occurrenceIndex: 同名标题在**全文**中的第 n 次出现（0 基）
```

三条设计要点：

1. **不含层级**：`H2 为什么需要克制` 改成 `H3` 后折叠不应丢失。层级只存在于渲染与折叠范围计算中，不进哈希。
2. **occurrenceIndex 按全文计**：若按层级分组计数，把 `H2 A` 改成 `H3 A` 会让它和原有 `H3 A` 撞 id。
3. **不存行号**：渲染时用当前文档的标题索引重建 `stableID → lineRange`，找不到则丢弃。此设计使「在文档前部插入 200 行」不会打乱折叠。

### 2.5 全局外观与主题引擎（原生统一配置 → 三端一致）

#### 2.5.1 单一配置源（Single Source of Truth）

| 层 | 角色 | 允许写 | 允许读 |
|---|---|---|---|
| `ThemePreset` + `EditorAppearanceConfig`（SwiftData） | 唯一持久化真相 | 仅 `AppearanceCenter` | 全局 |
| `ThemeSnapshot`（内存值类型） | 运行时唯一快照 | 仅 `AppearanceCenter.update` | SwiftUI / WebView / 导出 |
| SwiftUI `Theme` Environment | 原生 UI 派生层 | 无人（只读派生） | 全部原生视图 |
| H5 CSS Variables | 编辑区派生层 | 仅 `theme.apply` 注入 | CM6 / CSS |
| H5 回传 | **只有 `theme.applied` 回执**，不含任何样式值 | — | 原生用于校验同步 |

四条铁律：

1. **H5 不持有任何写死的颜色/字体**：`tokens.css` 里的 `:root` 值仅作为首帧兜底，运行期一律被 `theme.apply` 覆盖。
2. **H5 不回写样式**（ADR-05）。回执只带 `revision` 与耗时，不带色值——否则会出现"A 窗口写回、B 窗口被覆盖"的环路。
3. **原生 UI 与 H5 同源**：`SwiftUI.Color` 与 CSS 值都由同一个 `ThemeSnapshot` 里的 hex 字符串产生，禁止两处各写一份十六进制。
4. **CI 门禁**：View 层禁止出现 `Color(red:green:blue:)` / `Color(hex:)` / 裸 `.font(.system(size:))`，只允许 `theme.color(.surface)`、`theme.font(.body)` 这类访问器（SwiftLint custom rule + 快照测试）。

#### 2.5.2 令牌分层（Primitive → Semantic → Component）

```
Primitive（原始值，不直接用于视图）
  palette.orange500 = #C2703D
        ↓
Semantic（语义角色，用户可编辑的就是这一层）
  color.accent = palette.orange500
  color.canvas / surface / surfaceSecondary / textPrimary / …
        ↓
Component（组件令牌，由语义派生，不暴露给用户）
  toolbar.background = surface
  sidebar.row.selected = accent @ 12%
  editor.gutter.badge.background = accent @ 8%
```

这么分层的原因：用户只需要理解 20 个语义角色；组件令牌有 80+ 个，若全部暴露，面板会变成调色实验台，且改一个语义色要手工同步十处。

#### 2.5.3 可自定义的配色角色

| 分组 | 角色 | 浅色默认 | 深色默认 | 用途 |
|---|---|---|---|---|
| 基础 | `canvas` | `#FBFAF8` | `#17161A` | 编辑画布 / 主内容底 |
| | `surface` | `#FFFFFF` | `#1F1E23` | 卡片、弹层、底部工具栏 |
| | `surfaceSecondary` | `#F7F5F2` | `#1B1A1F` | 侧边栏 B 区 |
| | `surfaceSunken` | `#F2F0EC` | `#141317` | 库切换栏 A 区、表头 |
| 文字 | `textPrimary` | `#1C1B19` | `#E8E6E2` | 正文 / 标题 |
| | `textSecondary` | `#5C5852` | `#A8A5A0` | 次级说明 |
| | `textTertiary` | `#8A857D` | `#6F6B66` | 占位、时间戳 |
| 强调 | `accent` | `#C2703D` | `#E0A030` | 选中、链接、按钮 |
| | `accentSoft` | accent @ 12% | accent @ 18% | 选中底、按钮底 |
| 线条 | `border` | `#1C1B19` @ 12% | `#FFFFFF` @ 14% | 边框 |
| | `divider` | @ 8% | @ 10% | 分割线 |
| 代码 | `codeBg` | `#F4F2EE` | `#111014` | 行内/块级代码底 |
| | `codeText` | `#2B2926` | `#DDD9D3` | 代码正文 |
| | `syntax.keyword/string/number/comment/function/type/operator/punctuation/tag/attribute` | 见 4.3 表 | 同左 | 语法高亮 10 色 |
| 状态 | `warning` | `#B26A00` | `#E0A030` | 提示 |
| | `danger` | `#D93F3F` | `#FF6B6B` | 删除、错误 |
| | `success` | `#2E7D4F` | `#4FBF84` | 成功 Toast |
| 交互 | `selection` | accent @ 22% | accent @ 28% | 文本选区 |
| | `fillHover` | textPrimary @ 6% | #FFF @ 8% | hover 底 |
| | `rowSelected` | accent @ 12% | accent @ 16% | 树选中行 |

**自动派生（用户只改 6 个核心色也能得到完整主题）**：`surfaceSecondary` / `surfaceSunken` 由 `surface` 按亮度 ±3% 推导；`border`/`divider` 由 `textPrimary` 的 alpha 推导；`accentSoft` / `rowSelected` / `selection` 由 `accent` 的 alpha 推导；`syntax.*` 若未显式指定，从 `accent` + 一组固定的色相偏移生成（保证同一主题内色相和谐）。任一角色被手动指定后即"锁定"，不再参与派生。

#### 2.5.4 预设主题、自定义主题与导出

**内置预设（4 套，不可删除，可「另存为」）**：纸白（Paper）、墨黑（Ink）、暖纸（Sepia，低蓝光）、高对比（Contrast，纯黑白 + 4.5:1 以上）。

| 操作 | 入口 | 行为 |
|---|---|---|
| 切换预设 | 面板顶部「主题」横向卡片（色块预览 + 名称） | 立即全量应用；不复制，仍引用预设 ID，预设后续升级可跟随 |
| 另存为自定义 | 面板底部「保存为自定义主题」 | 弹名称输入（≤ 24 字），写入 `ThemePreset(kind: .custom)`；当前配置改为引用新 ID |
| 修改已引用预设 | 任意角色/排版参数变更 | 标题出现「已修改」圆点；胶囊操作条提供「生成为新主题 / 覆盖当前主题（仅自定义主题）/ 还原」，规则见 2.5.8，避免"悄悄改了内置主题" |
| 重命名 / 删除 | 主题卡片长按或右键 | 仅自定义可改名/删除；删除后引用它的配置回退到「纸白」并提示 |
| 导出 | 面板 → 高级 → 导出主题 | `fileExporter` 输出 `.mdtheme`（JSON，见下）；导出前剔除本机字体路径等私有字段 |
| 导入 / 复用 | 双击 `.mdtheme`、或面板「导入主题」 | 校验 `schemaVersion` → 角色补全（缺失走默认）→ 生成新的 `ThemePreset`，**不覆盖**同 ID 主题 |

`.mdtheme` 结构（JSON，UTF-8，≤ 64KB）：

```json
{
  "schemaVersion": 1,
  "id": "8F2C1A6E-...",
  "name": "暖纸 · 琥珀",
  "kind": "custom",
  "base": "sepia",
  "colors": {
    "canvas": "#F7F1E3",
    "surface": "#FBF6EA",
    "accent": "#B5762A",
    "textPrimary": "#2A2419",
    "danger": "#B3352F"
  },
  "typography": {
    "proseFamily": "-apple-system",
    "monoFamily": "SFMono-Regular",
    "editorSize": 17,
    "editorWeight": 400,
    "lineHeight": 1.72,
    "monoSize": 14.5,
    "monoWeight": 400,
    "headingScale": 1.28,
    "headingWeight": 600,
    "measureCH": 74
  },
  "native": { "uiScale": 1.0, "uiFamily": "-apple-system" }
}
```

导入规则：`colors` 里未出现的角色由 `base` 预设补全，再走一次对比度校验；`typography` 越界值（如字号 40）clamp 到合法区间并记录警告，**不整包拒绝**。

#### 2.5.5 字体与排版参数（原生 UI 与编辑器分开配置）

| 分组 | 参数 | 控件 | 范围 / 默认 | 作用域 |
|---|---|---|---|---|
| 原生界面 | 界面字体族 | 菜单（系统 / 苹方 / 思源黑体…） | 系统 | 仅 SwiftUI |
| | 界面字号缩放 | Slider | 90%–130%，默认 100% | 仅 SwiftUI（叠加在 Dynamic Type 之上，`@ScaledMetric` 基线 × scale） |
| | 界面等宽字号 | Stepper | 11–15pt | 快捷键提示、统计数字 |
| 编辑器正文 | 正文字体族 | 菜单 | 系统 / 苹方 / 思源宋体 / 霞鹜文楷（V1 仅系统可用族） | 仅 H5 |
| | 正文字号 | Slider | 13–24px，默认 16 | 仅 H5 |
| | 正文字重 | Slider（步进 50） | 300–700，默认 400 | 仅 H5 |
| | 行高 | Slider | 1.4–2.0，默认 1.65 | 仅 H5 |
| | 最大行宽 | Slider | 60–100ch，默认 76 | 仅 H5 |
| | 段间距 | Stepper | 0.6–1.4em，默认 1.0 | 仅 H5 |
| 代码 | 等宽字体族 | 菜单（SF Mono / Menlo / JetBrains Mono） | SF Mono | 仅 H5 |
| | 代码字号 | Slider + 「跟随正文」开关 | 11–18px；跟随 = 正文 × 0.9 | 仅 H5 |
| | 代码字重 | Slider | 300–700，默认 400 | 仅 H5 |
| 标题 | 标题比例尺 | Slider | 1.15–1.45，默认 1.25 | 仅 H5；`Hn = base × scale^(6-n)` 之外再按 1.95/1.6/1.32/1.15/1/0.94 曲线插值 |
| | 独立字号模式 | Toggle | 关 | 开启后 H1–H6 六个 Slider 逐个指定，忽略比例尺 |
| | 标题字重 | Slider | 500–700，默认 600 | 仅 H5 |
| 边槽 | 徽标字号 / 高度 / 圆角 / 底色透明度 | Stepper × 4 | 9–12pt / 16–22px / 2–6 / 0–20% | 仅 H5（`--md-badge-*`） |

**关键边界：原生字号缩放不叠加到 H5**。若两边同时乘 1.3，用户会得到"巨大且无法回退"的界面。原生 `uiScale` 只改 SwiftUI 的 `Font` 尺寸；H5 字号完全由 `editorSize` 决定，两者在面板上分属「界面」与「编辑器」两组，并各带一行说明。

#### 2.5.6 面板结构与三端呈现

| 设备 | 呈现 | 尺寸 / 动效 |
|---|---|---|
| iMac | 右侧 Inspector 的「外观」段，或 `⌘⌥T` 独立浮动面板（`NSPanel`，360×620，`.floating`） | 变更即时下发，无「应用」按钮 |
| iPad | `popover`（锚定工具栏样式按钮） | 400×640 上限，超出滚动 |
| iPhone | 底部 sheet | detents `[.height(180), .medium, .large]`；拖动滑块时只更新内存快照 |

面板分区（自上而下）：**主题卡片**（4 预设 + 自定义）→ **配色**（按 2.5.3 分组，每组可折叠，高级色默认收起）→ **排版**（界面 / 正文 / 代码 / 标题 / 边槽 五个 DisclosureGroup）→ **高级**（导入导出、重置、对比度检查）。底部常驻「恢复默认」与当前主题名。

#### 2.5.7 应用管线、零闪烁与失败回滚

```
控件变更
  → AppearanceCenter.update(inout snapshot)        // 主线程，同一 runloop
      ├─ ① SwiftUI：@Observable 触发重绘（原生 UI 立即变）
      ├─ ② H5：CADisplayLink 合帧（16ms）→ theme.apply(diff, revision)
      │        └─ 200ms 内未收到 theme.applied → 重试一次 → 仍失败则工具栏亮小圆点
      └─ ③ 持久化：300ms trailing debounce → EditorAppearanceConfig / ThemePreset
               └─ ④ 跨设备：NSUbiquitousKeyValueStore(JSON) + SwiftData 双写，按 updatedAt 取新
```

- **预览与提交分离**：拖动期间只改内存与 UI；松手 300ms 后才落库，避免每帧一次 SwiftData 写。
- **主题整体切换不做过渡**：一次性替换全部令牌时强制 `no-anim` 一帧，颜色**瞬变**；只有局部 hover / 选中态保留 120ms 过渡。理由：主题切换做渐变动画会让 H5 与原生 UI 在 220ms 内颜色不同步，看起来像"两边打架"。
- **对比度守护**：`textPrimary` on `canvas` < 4.5:1 或 `textSecondary` < 3:1 时，面板顶部出现黄色提示条 + 「自动修正」（按 WCAG 把文字提亮/压暗到刚好达标）。**只警告不阻断**——高对比主题、特殊审美都有存在理由。
- **回退**：`theme.applied.revision < currentRevision` 时不重发（旧回执）；`> currentRevision` 说明 Web 侧状态超前，强制全量重下发一次。

#### 2.5.8 一键生成主题与智能派生（v1.1 新增）

**① 未保存修改态**

用户改任意颜色、字体、字号或字重后，立即进入「未保存修改态」：面板顶部预设栏右侧浮出胶囊操作条 —— `[生成为新主题]` `[还原]`；若 `activePresetID` 指向自定义主题，额外显示 `[覆盖当前主题]`（内置预设不提供该项）。

- `[还原]` = 丢弃本轮未提交的改动，回到 `ThemeSnapshot` 上一次**已落库**的值（不是回预设默认）。
- `[覆盖当前主题]` = 覆盖该自定义预设的 `lightColors` / `darkColors` / `typography`，`updatedAt` 刷新，随 iCloud 同步；覆盖前二次确认，其他设备在下一次 `theme.apply` 全量包收到。

**② 生成流程**

1. 点 `[生成为新主题]` → 轻量命名框：默认名 `<原主题名> 副本`，或按主色自动建议（如「暖砂 · 靛蓝」），≤ 24 字。
2. 勾选项「同时生成配套深色 / 浅色变体」，默认勾选；取消勾选则只生成当前极性，另一极性沿用 `base` 预设。
3. 确认 → 写入 `ThemePreset(kind: .custom, base: 当前 baseRaw)` → 设为 `activePresetID` → `AppearanceCenter` 全量下发（2.5.7）→ 原生 UI 与所有已打开 H5 编辑器同帧生效 → 300ms 防抖落库并随 iCloud 同步。
4. 失败回滚：落库失败，或 200ms 内无 `theme.applied` 回执，回退到生成前的 `ThemeSnapshot`；面板保留已填名称并提示「主题未保存」，不静默丢弃。

**③ 自动派生规则（HSL / OKLCH，实现取 OKLCH）**

用户只改核心色（如只改 `canvas` 或 `accent`）就生成主题时，系统按下表补全其余语义角色；**已手动指定（锁定）的角色不参与覆盖**。

| 目标角色 | 派生规则 |
|---|---|
| 明暗极性判定 | 计算 `canvas` 相对亮度 L（WCAG 公式）：L > 0.5 判浅色，否则深色 |
| `surface` / `surfaceSecondary` / `surfaceSunken` | 浅色：相对 `canvas` 亮度依次 +2% / −2% / −5%；深色：+4% / +2% / −2% |
| `textPrimary` / `textSecondary` / `textTertiary` | 继承 `canvas` 色相、饱和度压到 ≤ 8%；明度按对比度反解，保证 `textPrimary` on `canvas` ≥ 7:1、`textSecondary` ≥ 4.5:1 |
| `accentSoft` / `rowSelected` / `selection` | 浅色：`accent` 透明度 12% / 12% / 22%；深色：18% / 16% / 28% |
| `border` / `divider` / `fillHover` | 沿用 2.5.3 的 alpha 推导：`textPrimary` @12% / @8%，`fillHover` 用前景色 @6% |
| `syntax.*`（10 色） | 以 `accent` 色相为基准，按固定色相偏移表生成；保证 10 色两两 ΔE ≥ 8，且任一色 on `codeBg` 对比度 ≥ 4.5:1 |
| 配套反向主题（深 ↔ 浅） | 保留用户设定的 `accent` 色相：深色版明度提亮至 60%–68%（防刺眼）；`canvas` / `surface` 映射为对应极性的低饱和中性底色，文字对比度重新反解 |

**④ 实现约束**

- 派生是**纯函数**：`derive(base: ThemeColorSet, edits: [Role: String], locked: Set<Role>) -> ThemeColorSet`，同输入必同输出，可单测、可快照回归。
- 派生结果只写入**新预设**，绝不改动来源预设；`baseRaw` 记录派生起点，供「回到预设基线」使用。
- 生成后 `EditorAppearanceConfig.overrides` 必须清空（改为引用新 `presetID`），否则会出现"预设 + 覆盖"双份真相，用户在别的设备改预设时本机不跟随。

### 2.6 主编辑区结构（标题块 + 左侧边槽 Gutter）

主编辑区由三部分组成：**画布内标题区（最上，独立 DOM）** + **CM6 正文** + **正文左侧 56px 边槽（Gutter）**。三者共用同一条中轴，视觉上是一整块连续纸面；前两者都在同一个 WKWebView 内。

```
            ┌──────────┬────────────────────────────────┐
            │          │  极简写作与专注力               │ ← 标题区（<textarea>）
            │          │  642 字 · 今天 14:32           │ ← 元信息 12pt
            │          ├──┬─────────────────────────────┤
            │  Gutter  │H1│ 极简写作与专注力             │
            │   56pt   │⌄ │                             │
            │          │H2│ 为什么需要克制               │
            │          │› │                             │
            │          │▦ │ | 时间 | 地点 | 事项 |       │ ← 表格行边槽图标
            │          └──┴─────────────────────────────┘
            └──────────┴────────────────────────────────┘
                        ↑ 正文左缘（--md-measure 中轴）
```

#### 2.6.1 画布顶部内联文件名区（In-Canvas Title Block）

**位置与归属**：位于**编辑画布最顶部**、WKWebView **之内**，是一个独立于 CodeMirror 文档的 DOM 层（`#title-block`），不是系统导航栏、也**不是 Markdown 正文的一部分**。它和正文共享同一条 measure 中轴，看起来是纸面的第一块。

```
WKWebView
└── #canvas
    ├── #title-block   ← 普通 <textarea>，不进 CM6 文档，不进 Markdown 源文
    │     ├── <textarea id="doc-title">
    │     └── <div id="doc-meta">642 字 · 今天 14:32</div>
    └── .cm-editor      ← CM6 只管正文
```

**为什么放在画布内、却不用 CM6 承载**：放进 CM6 文档（哪怕做成 widget）会连中三个雷——折叠第一个 H1 会把它折进去、`⌘F` 会命中它、全选删除会删掉它；而 `contenteditable` 嵌在 CM6 事务里，中文拼音在候选阶段就会被事务打断（最高频的崩坏点）。做成**同层独立 DOM** 则三者都不成立：它是普通 `<textarea>`，IME 走系统原生路径，CM6 完全不知道它的存在。

| 项 | 规格 |
|---|---|
| 布局 | 顶部 24px 内边距、左右与正文同轴（`max-width: var(--md-measure)`，`margin-inline: auto`）、下内边距 10px，与正文之间仅留白、**不加分隔线** |
| 标题排版 | `font-size: calc(var(--md-font-size-base) * 2.1)`（clamp 26–40px）、`font-weight: 600`、`line-height: 1.25`、`font-family: var(--md-font-prose)`；`<textarea>` 隐藏滚动条、`rows` 随内容 1–2 行自适应（超过 2 行内部滚动） |
| 元信息行 | `12px`、`--md-color-text-tertiary`、`font-variant-numeric: tabular-nums`，内容 `642 字 · 今天 14:32`；`user-select: none`、`pointer-events: none`（避免误触） |
| 进入编辑 | 点击即聚焦；聚焦时底部浮出 1.5px accent 下划线（0.18s 展开），字号与位置**不跳动** |
| 提交 / 取消 | `Enter`（`enterkeyhint="done"`）或点击正文 → 提交；`Esc` → 复原为聚焦前的值 |
| 同步（防抖） | 输入时 `120ms` 防抖发 `title.change { title }`；原生写入 `doc.title`（**不调 `context.save()`**，交给 500ms 保存批次），`doc.updatedAt` 仅提交时更新；文件树 `@Query` 自动重绘，窗口/工具栏标题同帧更新 |
| 反向同步 | 原生侧改名（树内重命名、导入、其他设备同步）→ `title.set { title }`；**若用户正在该 textarea 聚焦编辑，则丢弃**，避免吞掉正在输入的内容 |
| 校验 | 禁止 `/ \ : * ? " < > \|`（替换为 `-`）、裁首尾空白、≤ 120 字符；同库重名自动加 ` 2`（不弹窗）；空值失焦 → 回退「未命名」并全选 |
| IME | 用 `<textarea>` 而非 `contenteditable`；`compositionstart` 期间只更新本地值、**不发任何消息**，`compositionend` 后 120ms 再发一次 `title.change`（与正文同一套 IME 策略，见 4.4.4） |
| 滚动联动 | 监听 `.cm-scroller` 的 `scroll`：`0–64px` 内 `translateY(-scrollY × 0.6)` 轻微视差；`> 64px` 压缩为 28px 单行并 `opacity → 0`；滚回顶部 40px 内反向恢复。设置项「固定标题区」可关闭 |
| 与顶部工具栏标题的关系 | 标题区淡出后，原生顶部栏的文稿标题**同帧**淡入接管（0.12s 交叉），任意时刻屏幕上只有一个标题；`scroll.change` 的 `atTop` 用于零延迟复位 |
| 键盘导航 | `Tab` 从标题进入正文首行；`⌥↑` 从正文首行回到标题（macOS），iOS 通过底部工具栏的 `H` 按钮不参与 |
| 无障碍 | `<textarea aria-label="文稿标题">`；元信息 `aria-live="off"`（避免字数变化频繁播报） |

**标题与正文的真实关系**：`doc.title` 与 Markdown 源文**完全解耦**——源文第一行可以是 H1，也可以是空。导出 `.md` 时按设置决定是否把标题写为 `# title`（默认**不写**，避免与正文 H1 重复）；导入时若首行是 H1 且与文件名同义，则取首行为标题并保留正文。

#### 2.6.2 左侧边槽 Gutter：H1–H6 徽标与折叠箭头

| 项 | 规格 |
|---|---|
| 槽宽 | `--md-gutter-w: 56px`（桌面/宽态）；≤ 700pt 紧凑态降为 44px，徽标同步缩小 |
| 定位 | 槽固定在正文左缘外侧，**不随水平滚动**；正文左缘恒定，因此所有行的徽标天然左对齐 |
| H 徽标 | 24×18px，圆角 4，底 `--md-color-accent` @ 8%，文字 10pt / 600 / `--md-color-accent`，内容 `H1`…`H6`；级别不同仅换文字不改尺寸（保持列对齐） |
| 折叠箭头 | 12pt `chevron.right`，紧贴徽标右侧 4px，展开时 `rotate(90°)`；**常显但 `opacity 0.55`**，行 hover / 光标所在节时升至 1.0；0.18s `easeOut` |
| 空节处理 | 标题下无内容时箭头 `visibility: hidden` 但**保留占位**（禁止徽标右移） |
| 垂直对齐 | 徽标与标题**首行基线**对齐（`top = lineTop + (lineHeight − 18) / 2`），标题折行时徽标始终贴首行，不居中于整块 |
| 命中区 | 徽标视觉 24×18、命中区**收紧到 28×22**（点开菜单是有后果的操作，不放大误触面）；箭头视觉 12pt、命中区 44×44（`::before` 向右扩域，`overflow: visible`），扩域部分**不覆盖正文点击**（`pointer-events` 仅作用于扩域自身的透明区域） |
| 交互 | 点击**箭头** → 折叠/展开该节；点击**徽标** → 弹块类型 Popover（见下）；`⌥点击徽标` → 选中整节（`⌘A` 语义的局部版，便于整章复制）；`双击徽标` → 折叠/展开该节（等价于点箭头）；`⌘点击` → 折叠同级全部 |
| 状态持久化 | 走 `fold.change` → `Document.folds`（`stableID` 锚点，见 2.4）；重开/换端恢复 |
| 与 Live Preview 的关系 | 徽标与箭头是 `Decoration.widget(side: -1)`，**在隐藏 `#` 标记的同时保留在 gutter 列**；因此 gutter 需要一个与正文对齐的固定宽度容器（`padding-left: var(--md-gutter-w)` + 绝对定位槽），不能依赖 inline 排布 |

**徽标 Popover：块类型 / 层级转换**

点击徽标后由**原生**弹 Popover（与表格操作同一套定位机制），内容为块类型转换菜单：

```
┌──────────────────────────┐
│ 正文                      │  ← 当前为标题时可选；当前为正文时置灰
├──────────────────────────┤
│ H1                       │
│ H2                     ✓ │  ← 当前层级打勾
│ H3                       │
│ H4                       │
│ H5                       │
│ H6                       │
├──────────────────────────┤
│ ❝ 引用                    │
│ • 无序列表                │
│ ☑ 任务列表                │
├──────────────────────────┤
│ ─ 分隔线（仅空行可用）     │
└──────────────────────────┘
```

**为什么菜单必须是原生 Popover**：H5 自绘弹层会被 WebView 的滚动容器裁剪，靠近窗口底部时无法自动向上翻转；原生 Popover 自带边缘翻转、外点关闭、`↑↓` + `Return` 键盘导航与 VoiceOver 分组朗读，四项都不用重写。定位只需回传徽标的 `getBoundingClientRect()`，原生按 `rect` 换算成窗口坐标后 `show(relativeTo:)`。

**键盘**：`↑↓` 移动高亮、`Return` 执行、`Esc` 关闭并把焦点交还画布（不改变光标）。Popover 打开期间编辑区为只读态，避免"菜单开着、底下文字还在被 IME 输入"的错乱。

| 菜单项 | 启用条件 | 转换后行为 |
|---|---|---|
| 正文（Paragraph） | 当前不是段落（标题 / 引用 / 列表 / 分隔线） | 剥离行首 `# > -` 等标记与紧随的一个空格；**行内文本完全保留**（`**粗体**`、`[链接](x)`、行内代码原样不动）；徽标与箭头消失，该节折叠锚被清理 |
| H1–H6 | 任意单行文本块（当前层级项打勾；点当前项无动作） | 先剥掉现有前缀，再写入对应数量的 `#` + 一个空格；徽标文字、层级色调同步；大纲 150ms 内更新层级 |
| 引用 | 任意单行文本块 | 行首加 `> `；已是引用则回到正文（即取消引用） |
| 无序列表 | 任意单行文本块 | 行首加 `- `；已是有序/任务列表则替换为 `- ` |
| 任务列表 | 任意单行文本块 | 行首加 `- [ ] `，光标落在方括号内 |
| 分隔线 | **仅当前行为空**（含空白） | 整行替换为 `---`，光标落到下一行行首；**有内容时置灰**，避免吞掉正文 |

**转换规则（逐条实现，不允许"看起来差不多"）**

1. **只动行首标记，不动行内内容**：所有转换以「剥离现有块前缀 → 应用目标前缀」两步完成，行内 Markdown 一个字符都不改。
2. **空格是语法的一部分**：`#` 与文本之间必须有且仅有一个空格；移除时连同该空格一起删，否则会留下 `#标题` 这类非法写法或多余缩进。
3. **光标位置**：按「前缀增删的字节差」映射（`ChangeSet.mapPos(pos, 1)`），保证光标仍停在原来的文字处；若光标原本在前缀内（如停在 `##` 中间），转换后落到行首文字前。
4. **单事务**：一次转换 = 一个 Transaction，`⌘Z` 一次回退。
5. **无变化不派发**：目标类型与当前一致时菜单项置灰并直接返回，不产生空事务（否则撤销栈会多出无效项）。
6. **层级变化不破坏折叠锚**：`stableID` 不含层级（见 2.4），H2→H3 后折叠状态自动跟随；若该行折叠态存在，转换后按新层级重算可折叠范围。
7. **标题 → 非标题时清理折叠**：该 `stableID` 从 `Document.folds` 中移除，并立即发一次 `fold.change`，避免残留锚点在下次打开时错配到同名标题。
8. **多行选区（V1.1）**：选区覆盖多个块时，对每个块分别应用；标题项只把每块首行转标题，其余行保持不变。

#### 2.6.3 表格行边槽：操作图标与上下文 Popover

**图标位置**：与 H 徽标**同一左对齐线**（同一 56px 槽、同一 x 起点、同一 24×18 视觉盒），锚定在表格**首行**行首。表格整体上下移动时图标随首行移动；滚出视口时消失。

| 项 | 规格 |
|---|---|
| 图标 | `tablecells` 14pt，视觉盒 24×18，底 `--md-color-fill-hover`，hover 升为 accent 12% 底 + accent 图标；`title="表格操作"` |
| 触发 | 单击 → 弹 **Popover**；`⌥点击` → 直接执行「添加行（下方）」；长按（iOS）等同单击 |
| Popover 实现 | **由原生弹出**：macOS `NSPopover`（`.transient`，箭头指向上报的 anchor rect）、iOS/iPadOS `UIPopoverPresentationController`（紧凑环境自动降级为 `.sheet` + detents）。内容为 SwiftUI `TableMenuView`，与全局主题共用同一份 token |
| 为什么不用 H5 自绘 | 键盘导航（↑↓ + Return）、退出动画、屏幕边缘自动翻转、VoiceOver 焦点管理、深浅色都免费；且与系统菜单视觉一致 |
| 锚点换算 | H5 上报 `getBoundingClientRect()`（CSS px == pt，前提 `zoomScale == 1`）；原生 `windowPoint = webView.convert(rect.origin, to: nil)`，若 `scrollView.zoomScale != 1` 需先除缩放再换算 |
| 可用性来源 | 菜单项 enabled 状态由 H5 的 `tableContext` 提供（见 5.4 `selection.change`），原生不解析 Markdown |
| 关闭 | 选任一项即关闭；点击外部或 `Esc` 关闭；关闭后焦点回到 CM6 原光标位置（不发新事务，避免撤销栈污染） |

**Popover 内容与表格规则（必须逐条实现）**

```
┌──────────────────────────┐
│ ☑ 首行为标题行            │ ← 带勾选状态，点一下切换
├──────────────────────────┤
│ ↑ 在上方添加行            │
│ ↓ 在下方添加行            │
│ → 在右侧添加列            │
│ ← 在左侧添加列            │
├──────────────────────────┤
│ ⌫ 删除当前行              │
│ ⌫ 删除当前列              │
└──────────────────────────┘
```

| 菜单项 | 启用条件 | 行为 | 边界保护 |
|---|---|---|---|
| **首行为标题行**（勾选式） | 恒可用 | **切换首行是否为表头结构**：勾选 = 在第 1 行后插入分隔行 `\| --- \| --- \|`，使首行成为 GFM 表头；取消勾选 = 删除分隔行，表格变为「无表头表格」 | 取消勾选后 GFM 不再将其解析为标准表格，编辑器用 `TableLoose` 扩展仍按表格渲染（见 4.2.4），导出保持原文 |
| 在上方添加行 | 光标不在表头行 | 在光标行**上方**插入空行 | 表头行的上方不可插入（会破坏表头位置）→ 置灰 |
| 在下方添加行 | 恒可用 | 在光标行**下方**插入空行；光标在表头行时插入到表头之后的第一个数据行（索引 1） | — |
| 在右侧添加列 | 恒可用 | 在光标列**右侧**插入空列，分隔行同步补一格，列宽继承左列 | — |
| 在左侧添加列 | 列数 ≥ 1 | 在光标列**左侧**插入空列；若光标在第 1 列，等价于在最前插入 | — |
| 删除当前行 | 数据行数 ≥ 2 | 删除光标所在行 | 表头行置灰；只剩表头 + 1 数据行时禁用（保证「至少 1 表头 + 1 数据行」） |
| 删除当前列 | 列数 ≥ 2 | 删除光标所在列 | 只剩 1 列时禁用（保证「至少 1 列」） |
| ─ 分隔 ─ | — | — | — |
| 对齐此列 ▸ | 列数 ≥ 1 | 左 / 居中 / 右 / 默认（改分隔行的 `:---` `:---:` `---:`） | 无分隔行（无表头态）时置灰，V1.1 |

**执行链路**（原生 Popover → CM6 事务，全程不经过 DOM 操作）：

```
点击 ▦ 图标
 → H5 计算 tableContext（行/列索引、行列数、hasHeader、可用性、anchorRect）
 → 发 gutter.tableMenu 请求 { anchor, context }
 → 原生按 context 构建 Popover（禁用项置灰，勾选项反映 hasHeader）
 → 用户点「在右侧添加列」
 → 原生 send(editor.command, { command: "table.op", args: { op: "addColumnRight" } })
 → H5 用一个 Transaction 完成：
      · 计算插入点（表头行 / 分隔行 / 该行对应单元格的 `|` 前）
      · 同步补齐分隔行（无表头态不补，见 4.2.4 TableLoose）
      · 光标用 mapping 保留在原单元格
      · 单事务 = 单条撤销记录（⌘Z 一次撤销整个「添加列」）
 → content.change 增量回传
```

> **三条硬规则**：① 表格结构变更必须是**一个** Transaction，否则用户要按 4 次 ⌘Z；② 所有行/列操作用「解析后的单元格坐标」而非字符串偏移，避免 `|` 在行内代码里时误判；③ 插入的单元格用空格填充而非空字符串（`|  |` 才合法），且补齐分隔行是所有列操作的前置条件。

---

### 2.7 库的存储后端与同步模式

#### 2.7.1 四种可选形态（语义先分清）

| 形态 | 数据真相 | 同步方式 | 适合 | 硬限制 |
|---|---|---|---|---|
| **SwiftData 库** | SwiftData 记录（正文 ≤256KB 内联，超出外置） | 本机 / CloudKit 私有库 | 纯 App 内写作、需要标签与全文检索、多窗口协作 | 外部工具看不见；单记录 1MB 上限（靠 ADR-02 规避） |
| **本地库（Local Folder）** | 用户选定目录里的 `.md` + 子文件夹 | 无（由用户自建 Git / 同步盘） | 已有笔记目录、要用 VS Code / Obsidian / `grep`、要进 Git | 需安全书签授权；App 被移动/重装后可能失效；元数据只能放侧车 |
| **iCloud 库 · 文件夹模式** | iCloud Drive 容器（或用户选定的 iCloud Drive 目录）内的 `.md` | 系统文件同步（`NSFileCoordinator` + `NSMetadataQuery`） | 要多端同步又要外部可读 | 冲突由系统产生「冲突副本」；协调器用错会损坏文件；同步延迟不可控 |
| **iCloud 库 · CloudKit 模式** | 同 SwiftData 库 | CloudKit（`NSPersistentCloudKitContainer` 等价路径） | 纯 App 内、要求秒级多端一致 | 无磁盘文件；不能与文件夹模式混用 |

两条不可协商的规则：

1. **一个库只能选一种后端**，创建时定，之后只能转换（2.7.4），不能"部分文稿在文件夹、部分在 DB"。
2. **文件支撑库里，磁盘是唯一真相**。SwiftData 中的 `Document.body` 只是缓存（用于列表预览与离线），写入必须先落盘成功再更新缓存；反过来会导致"App 里改好了，磁盘还是旧内容"。

#### 2.7.2 新建库向导（3 + 1 步）

```
① 基本信息        ② 存储方式            ③ 模式细节                 ④ 校验与索引
名称 / 图标 / 颜色   ○ SwiftData          ├ SwiftData：CloudKit 开关  路径可写？库嵌套？
                    ○ 本地文件夹          ├ 本地：选择目录 / 权限说明   同名库？循环引用？
                    ○ iCloud             └ iCloud：文件夹 / CloudKit  建立索引（可取消）
```

| 步骤 | 控件与文案要点 |
|---|---|
| ① | 名称 ≤30 字；图标 12 个 SF Symbol + 8 色板；「稍后可改」提示 |
| ② | 三张等高卡片（图标 + 标题 + 一行说明 + 右上角「推荐」标签）。**SwiftData 为默认**，首次用户不选也能继续 |
| ③ SwiftData | `Toggle「通过 iCloud 同步」`，默认开；未登录 iCloud 时置灰并给「去登录」。副文案：*仅本 App 可见，其他编辑器无法打开* |
| ③ 本地 | 「选择文件夹…」`NSOpenPanel(canChooseDirectories)`；两项互斥选择：*使用空文件夹* / *导入现有 `.md` 文件*。副文案：*文件保留在原位置，App 只读取与写回；删除库不会删除磁盘文件* |
| ③ iCloud | 分段控件：**iCloud Drive 文件夹**（可再选「App 容器」或「自选 iCloud Drive 目录」）/ **CloudKit 数据库**。下方一句话差异：*文件夹模式生成真实 `.md`，可被其他 App 打开；CloudKit 模式只在 App 内，同步更快但无文件* |
| ④ | 校验：目录可写（试写 `.markwise/probe` 后删除）、不在其他库目录之内、不是用户主目录根、不与现有库同名；随后进入索引，显示「已索引 128 / 1,240 个文件」+ 取消 |

**创建时的目录写入**：文件支撑库会在根目录写一个隐藏配置目录 `.markwise/`（`library.json` + `meta.json` + `folds/`）。若目录只读，**直接拒绝创建**并提示，不允许"以只读方式先建库"——后续所有写入都会失败，体验更差。

#### 2.7.3 A 区角标、库详情与状态机

**A 区条目**在图标右下角加 11pt 存储来源角标（白/深色描边 1pt 保证在任意底色上可辨）：

| 后端 | 角标 | 颜色 |
|---|---|---|
| SwiftData | `cylinder` | `textSecondary` |
| 本地文件夹 | `folder` | `textSecondary` |
| iCloud 文件夹 | `icloud` | `accent` |
| iCloud CloudKit | `cloud` | `accent` |

**状态点**（条目右上角 6pt，或角标叠加数字）：

| 状态 | 视觉 | 含义 | 允许操作 |
|---|---|---|---|
| `current` | 无点 | 已同步 / 无需同步 | 全部 |
| `indexing` | 蓝色环 + 旋转 | 首次索引或重建中 | 读；禁止跨库移动（避免索引半途） |
| `syncing` | 蓝色实心 + 呼吸 | iCloud 正在上传/下载 | 全部（写入排队） |
| `offline` | 灰色 | 无网络（仅 iCloud 模式） | 读缓存、写本地队列 |
| `authExpired` | 橙色 `!` | 安全书签失效 / 目录被移动或删除 | **只读** + 「重新授权」 |
| `conflict(n)` | 红色 + 数字 | 有 n 个冲突待处理 | 全部，但顶部常驻提示条 |
| `readOnly` | 锁 | 目录权限只读（用户手动改成只读） | 只读 + 说明 |

`authExpired` 的降级必须"可读不可写"：已缓存的正文仍可打开（从 SwiftData 缓存读），但保存按钮禁用、自动保存暂停，顶部细条常驻：*「本地库『工作笔记』的访问权限已失效」[重新授权] [在 Finder 中定位]*。

**「目录与简介」的存储区**（B 区头部 `info.circle` / 库菜单「目录与简介」）内容如下：

| 行 | 内容 | 操作 |
|---|---|---|
| 存储类型 | `SwiftData` / `本地文件夹` / `iCloud 文件夹` / `iCloud（CloudKit）` | 只读 |
| 位置 | 文件库显示可复制的绝对路径（`~/Documents/Notes` 缩写显示）；SwiftData 显示「App 数据库」 | 「在 Finder 中显示」（macOS）/「复制路径」 |
| 同步 | `仅本机` / `iCloud 已同步 · 2 分钟前` / `离线 · 3 项待上传` | 「立即同步」 |
| 规模 | 文稿数 / 文件夹数 / 总字数 / 磁盘占用 | — |
| 索引 | 上次索引时间、跳过文件数（忽略规则命中） | 「重建索引」 |
| 冲突 | `0` 或 `3 个待处理` | 「查看冲突…」 |
| 危险区 | 转换存储类型（V1.1）/ 移除库 | 见 2.7.4 |

**「目录与简介」Popover 三段式结构（`LibraryInfoPopover`，v1.1 定稿）**

为消除「目录」一词的歧义，Popover 固定分三段，自上而下：

```
┌──────────────────────────────────────┐
│ 个人笔记                        [编辑] │
│ 存放日常随笔、读书摘录与灵感草稿。      │  ← ① 简介区（纯文本 ≤200 字，点击可原位编辑）
├──────────────────────────────────────┤
│ 结构目录概览                          │  ← ② 目录区（当前库根级文件夹与计数）
│  📁 随笔                     2 篇    │
│  📁 技术笔记                 4 篇    │
│  📄 未归类文稿               2 篇    │
├──────────────────────────────────────┤
│ 存储：iCloud 文件夹 · 已同步           │  ← ③ 存储与状态区（见 2.7.3 上表）
│ 路径：~/Library/Mobile Documents/...  │
│ 规模：8 篇文稿 · 14,320 字            │
│ 创建：2026-10-01 · 更新：今天 14:32   │
├──────────────────────────────────────┤
│ [导出此库]               [库设置...]  │
└──────────────────────────────────────┘
```

- **① 简介区**：绑定 `Library.summary`，纯文本 ≤ 200 字；点「编辑」或直接点文本进入原位编辑，失焦或 `⌘Return` 自动保存，`Esc` 取消并回退。
- **② 目录区**：只列**根级**文件夹与「未归类文稿」的计数（不展开子树，不做全量统计）。点任一行 → 关闭 Popover，B 区树展开并滚动定位到该节点；点「未归类文稿」= 定位到库根下的未归类分组。
- **③ 存储与状态区**：与上表「目录与简介 → 存储区」共用同一个 `LibraryStatusCenter` 数据源，不另建查询；`authExpired` 时首行变橙色并就地显示「重新授权」。
- 底部操作：「导出此库」走 3.4.2（V1.1 起带格式子菜单）；「库设置…」进入设置中心的「库与同步」上下文（2.8）。
- 尺寸与定位：320×360，锚定 B 区头部 `info.circle`；内容超出时纵向滚动，底部操作条常驻不滚。

#### 2.7.4 跨库移动与存储类型转换

**单篇 / 文件夹「移动到…」**（复用 2.2.5 的 `MovePickerSheet`）：目标库与源库后端不同时，走 `ContentTransferService`，语义固定为**「读取真相 → 写入目标 → 校验成功 → 删除源」**，失败则源保持不动（不做半移动）：

| 源 → 目标 | 转换动作 | 元数据处置 |
|---|---|---|
| SwiftData → 文件库 | `body` 写为目标目录下的 `.md`；文件名 = 标题清洗后 + `.md`（重名加 `-2`） | `tags` / `folds` / 光标写入 `.markwise/meta.json`；`createdAt` 设为文件创建时间 |
| 文件库 → SwiftData | 读文件 → `repo.updateBody`；超 256KB 走外置 | 侧车里的 tags/folds 回填；文件保留（**移动语义才删源**） |
| 本地 ↔ iCloud 文件夹 | 复制文件 + 侧车，删除源（同卷直接 `moveItem`，跨卷 `copy` 后校验 hash 再删） | 原样复制；书签重新生成 |
| 文件库 ↔ 文件库（同 iCloud） | 同上；若目标已存在同名文件 → 冲突询问 | 冲突策略：保留两者（加时间后缀）/ 替换 / 跳过，可「应用到全部」 |

**整库转换**（`目录与简介 → 转换存储类型`，V1.1）：向导三步（目标类型 → 预检 → 执行），预检必须报出：文件总数与总体积、同名冲突数、目标磁盘剩余空间、iCloud 登录状态。执行采用 **staging 目录 + 全量校验后再切换**：先在目标位置建 `.<库名>.migrating/`，全部写完并逐文件比对 hash，成功后原子替换 `Library.storageKind` 与 `rootBookmark`；失败则删除 staging，原库不受影响。**不允许"边转边用"**。

#### 2.7.5 冲突处理策略（按后端分，不搞一套通吃）

| 后端 | 冲突来源 | 策略 |
|---|---|---|
| SwiftData / CloudKit | 两设备同时改同一 `Document` | 三方合并（3.3.3），字段级；无法合并时保留双版本为两条记录 |
| 本地文件夹 | 外部编辑器改了磁盘、App 内有未落盘修改 | 打开/写回前比对 `mtime + hash`：磁盘新 → 提示「磁盘版本已变更」三选一（加载磁盘 / 覆盖磁盘 / 另存副本）；App 新 → 直接写 |
| iCloud 文件夹 | 系统同步产生冲突副本（`file 2.md`、`file (冲突).md`） | 检测同目录同基名的冲突副本 → 归组到「冲突」面板；默认**不自动合并**，让用户逐条选保留哪版；选择后把另一版归档到 `.markwise/conflicts/` |
| 跨类型移动 | 目标已存在同名 | 迁移向导内解决（后缀/替换/跳过），不允许静默覆盖 |

### 2.8 原生设置中心信息架构（三端统一，v1.1 新增）

**入口与容器**

| 平台 | 入口 | 容器 |
|---|---|---|
| iMac | 菜单栏「Markwise → 设置…」`⌘,` | 原生 `Settings` Scene 窗口，宽 640pt，顶部图标页签，高度随页签内容自适应（560–680pt） |
| iPad / iPhone | 顶部栏 `⋯` → 「设置」 | 原生 `NavigationStack` 表单页（`Form` + `Section`），右侧推入，支持侧滑返回 |

设置项变更**即时生效**，不设「应用 / 确定」按钮；外观类变更走 2.5.7 管线，行为类变更通过 `editor.command` 的 `setFlags` 下发到已打开画布（5.3）。

| 分组页签 | 设置项 | 默认值 | 说明 |
|---|---|---|---|
| 外观与主题 | 主题预设管理 / 配色编辑器 / 字体·字号·字重 / 一键生成主题 / 导入·导出 `.mdtheme` | 跟随系统 · 纸白 | 直接复用 2.5.6 的面板组件，不重建一套 View |
| 编辑器行为 | 标题与正文首行 H1 联动 | 关 | 开启后改画布标题同步更新正文首行 `# H1`；正文无 H1 时在首行插入，有则原位替换（`AppSettings.linkTitleToH1`） |
| | 滚动时固定画布顶部标题区 | 关 | 开启后标题不随正文向上淡出（关闭 2.6.1 的视差/收缩，`pinTitle`） |
| | Live Preview 隐藏标记符号 | 开 | 关闭 = 纯源码高亮模式（`hideMarkup`） |
| | 显示标题左侧 H1–H6 徽标 | 开 | 关闭后仅保留折叠箭头，Gutter 槽宽不变（`showBadges`） |
| | 拼写检查与自动纠错 | 关 | 编程场景默认关；iOS 同时置 `autocorrectionType = .no`，避免代码与拼音被误纠 |
| | 导出时将标题写入首行 H1 | 关 | 避免与正文已有 H1 重复（3.4.2） |
| 库与同步 | 默认新建库存储方式 | SwiftData（iCloud） | 可选 SwiftData / 本地文件夹 / iCloud 文件夹；**只决定新建库向导 ② 的预选卡片**，不改已有库（2.7.2） |
| | iCloud 同步状态与立即同步 | 开 | 显示 CloudKit 与 `NSUbiquitousKeyValueStore` 状态，复用 3.3.2 观测 |
| | 冲突处理偏好 | 保留双方并生成副本 | 可选「每次询问」（`AppSettings.conflictPolicy`，3.3.3） |
| 存储与安全 | 最近删除保留时长 | 30 天 | 支持「立即清空回收站」与「清理本地缓存快照」；改动只对**此后**新删除的记录生效（2.10） |
| | 清理本地缓存快照 | — | 清理 merge-base 快照与缩略图缓存，不动正文与 `externalBlob` |
| | 本地文件夹权限管理 | — | 集中查看 / 重新授权失效的安全书签（3.8.4 `authExpired`） |

**落点**：外观与排版写 `EditorAppearanceConfig`（2.5.1 单一配置源）；编辑器行为、库与同步、存储与安全写 `AppSettings`（3.2.2）。两者均 300ms 防抖落库，`scenePhase == .background` 强制 flush。

### 2.9 搜索与查找交互规格（v1.1 新增）

V1.0 明确区分**文稿内查找**与**跨库全局搜索**两个入口，二者不合并、不共用 UI。

**① 文稿内查找（`⌘F` / 顶栏 `⋯` → 查找）**

- UI：编辑画布右上角浮出原生紧凑查找条（输入框 + `↑` `↓` 跳转 + 匹配计数 `3/18` + `Aa` 区分大小写 + `✕` 关闭）；锚定画布右上内边距 12pt，**不遮挡 Gutter**，不挤压正文行宽。
- 交互链路：输入防抖 100ms → `search.run`（5.3 #10）→ CM6 `SearchQuery`；命中点位于已折叠标题内部时，先展开全部祖先章节，再 `select + scrollIntoView({ y: "center" })`。
- 键位：`Return` 下一个、`⇧Return` 上一个、`⌘G` / `⌘⇧G` 沿用；`Esc` 关闭并把焦点还给编辑器。
- 零结果：输入框描边转 `danger`、计数 `0/0`，不弹窗。
- 匹配基准是**源码文本**，不因标记符号被 Live Preview 隐藏而漏命中。

**② 全局搜索（`⌘⇧O` / B 区顶部搜索框）**

- 范围：默认「当前库」，顶部分段控件可切「当前库 / 全部库」；跨库结果行标注库名。
- 检索策略（依次执行，命中满 50 条即止）：
  1. `Document.title` 优先：精确前缀 > 子串匹配，`localizedStandardContains`，大小写不敏感；
  2. 其次 `Document.searchText`（前 8KB 纯文本摘要），走 SwiftData `#Predicate` 异步查询；
  3. 仅检索 `isTrashed == false`；文件支撑库额外匹配 `relativePath` 的文件名部分。
- 结果展示：文稿标题（关键词高亮）+「库 › 文件夹」路径 + 命中正文前后 30 字摘要（关键词加粗）。
- 点击结果：跨库时先切库（2.2.1 的 180ms 过渡，不做 5 步联动动画），再打开文稿，并 `editor.reveal` 到首个命中行、选中命中词。
- 性能：1,000 篇规模目标 ≤ 150ms（DoD 14）。查询在 `ModelActor` 上执行，主线程只做渲染；输入 200ms 防抖；结果集超过 50 条时显示「仅显示前 50 条，请细化关键词」。
- 不做：正则、替换、搜索历史云同步（全库正则按 1.5 排在 V1.1，不在 V1.0）。

### 2.10 回收站（最近删除）交互规格（V1.0 纳入）

V1.0 已启用 `TrashService` 软删（ADR-11）。5s Toast 撤销窗口一过，用户必须有第二条找回路径，因此**回收站纳入 V1.0**，不等 V1.1。

**入口**

| 平台 | 位置 | 形态 |
|---|---|---|
| iMac / iPad | 双层侧边栏 B 区最底部固定一行 `🗑️ 最近删除 (N)` | 仅当 N > 0 显示计数徽标；点击把 B 区切换为回收站列表（同一 Pane 的模式切换，不新开窗口），再次点击返回树 |
| iPhone | 第一层「库列表」最底部，卡片下方 | 推入回收站列表页 |

**列表与信息**

- 按 `trashedAt` 倒序；库 / 文件夹 / 文稿统一展示，文件夹与库**折叠为一行**（不展开子项），行尾显示「含 N 篇」。
- 每行三行信息：名称、原路径（`库 › 文件夹`）、`剩余 N 天`（`trashRetentionDays - 已删除天数`，默认 30）。
- 空态：「最近删除是空的」+ 一行说明「删除的文稿会保留 30 天」。

**操作**

| 操作 | 行为 | 边界 |
|---|---|---|
| 恢复 | `TrashService.restore(id)`，恢复到原父节点 | 原父文件夹已删 → 恢复到所属库根，Toast「原文件夹已删除，已恢复至库根目录」；原库已删 → 弹选择器「先恢复该库 / 恢复到其他库 / 取消」，**不静默落到别的库** |
| 恢复文件夹 / 库 | 连同其子项一起恢复 | 只恢复同批次（`trashedAt` 相同）的子项；单独删过的子项仍留在回收站 |
| 彻底删除 | 二次确认（列出「N 篇文稿，不可恢复」）→ 物理删除记录 + 清 `externalBlob` + 清 merge-base 快照 | 文件支撑库**只删索引与侧车，绝不动磁盘 `.md`**（避免误删用户 Git 仓库） |
| 全部恢复 | 顶部批量操作 | 恢复顺序：先库 → 再文件夹 → 后文稿，避免恢复时父节点尚不存在 |
| 清空回收站 | 需输入「清空」二次确认 | 同样遵守「文件库不删磁盘文件」；执行后立即刷新 N |

- 到期清理：启动 + 每日 `BGTask` 物理删除 `trashedAt` 超过 `trashRetentionDays` 的记录（2.2.5 的 purge），清理前不提示。
- 与菜单的关系：2.2.5 三个删除入口只负责软删；**恢复与彻底删除只发生在回收站**，节点菜单里不再提供「彻底删除」，避免两个入口语义打架。

---

## 3. SwiftUI + SwiftData 原生层设计

### 3.1 分层

```
App/
├── AppShell/            场景、窗口、菜单、命令
├── Features/
│   ├── Library/         文件树、搜索、回收站
│   ├── Editor/          EditorHost(SwiftUI) + EditorWebView(NSViewRepresentable/UIViewRepresentable)
│   ├── Outline/         大纲与统计
│   └── Appearance/      样式面板 + ThemeCenter
├── Core/
│   ├── Persistence/     ModelContainer、Migration、Repository
│   ├── Sync/            CloudKit 事件、冲突合并、ExternalFileBridge
│   ├── Bridge/          JSBridge（Swift 侧）、MessageCodec
│   └── DesignSystem/    ThemeSnapshot、Token 映射、Typography
└── Resources/
    └── editor-dist/     Vite 产物（index.html + assets/*，离线内嵌）
```

依赖方向严格单向：`Features → Core`，`Core` 不得 import `Features`。`Bridge` 层不感知 SwiftData 模型，只认 `EditorDocumentSnapshot` 值类型——保证 H5 内核可被单独测试（在 Safari 里跑 Playwright）。

### 3.2 SwiftData 数据模型

#### 3.2.1 设计约束（先读，违反必踩坑）

1. **CloudKit 兼容**：所有属性必须有默认值或为 Optional；**不允许** `@Attribute(.unique)`；**不允许**非 Optional 的关系必需端。
2. **关系必须显式 inverse**，否则跨端同步会出现重复影子对象。
3. **关系不能建索引**（`#Index` 只接受存储属性），因此每个关系配一条 `xxxID: UUID?` 影子列并对其建索引。
4. **删除规则只在本机生效**：CloudKit 不传播 cascade。回收站逻辑必须自己写（软删除 + 定期 purge），不能依赖 `deleteRule: .cascade` 跨端删干净。
5. 大字段用 `@Attribute(.externalStorage)`，但**它不适合频繁写入**（每次写都产生新文件）。正文超过阈值时才迁移到外置。

#### 3.2.2 模型定义

```swift
import Foundation
import SwiftData

// MARK: - 枚举（用 String 原始值存储，避免 CloudKit 对枚举的兼容问题）

enum DocumentStorage: String, Codable { case inline, external }

/// 库的存储后端（创建时定，转换走 2.7.4）
enum LibraryStorageKind: String, Codable {
    case swiftData        // 库内数据库
    case localFolder      // 本地文件夹（安全书签）
    case ubiquityFolder   // iCloud Drive 文件夹
}
/// 仅对 swiftData 有意义
enum CloudSyncMode: String, Codable { case none, cloudKit }
enum LibraryAuthState: String, Codable { case valid, stale, denied, readOnly }

struct FoldRange: Codable, Hashable, Sendable {
    var stableID: String      // 标题内容哈希，见 2.4
    var headingLevel: Int     // 1...6
    var isFolded: Bool
}

// MARK: - Library（库，顶层组织单位）

@Model
final class Library {
    var id: UUID = UUID()
    var name: String = "新建库"
    var iconSymbol: String = "books.vertical"     // SF Symbol
    var colorHex: String = "#C2703D"
    var summary: String = ""                      // 「目录与简介」里的简介，≤ 200 字
    var sortIndex: Int = 0
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    var isArchived: Bool = false

    // MARK: 存储后端（见 2.7 / 3.8）
    var storageKindRaw: String = LibraryStorageKind.swiftData.rawValue
    var cloudSyncRaw: String = CloudSyncMode.cloudKit.rawValue   // 仅 swiftData 生效
    /// 文件库根目录的安全书签；CloudKit/纯 SwiftData 库为 nil
    var rootBookmark: Data?
    var displayPath: String = ""              // 供 UI 显示，不参与解析
    var lastIndexedAt: Date?
    var indexSkippedCount: Int = 0            // 被忽略规则跳过的文件数
    var authStateRaw: String = LibraryAuthState.valid.rawValue

    /// 软删（与 Folder/Document 同名同义，便于统一查询与 purge）
    var isTrashed: Bool = false
    var trashedAt: Date?

    @Relationship(deleteRule: .nullify, inverse: \Folder.library)
    var folders: [Folder]? = []
    @Relationship(deleteRule: .nullify, inverse: \Document.library)
    var documents: [Document]? = []

    #Index<Library>([\.sortIndex], [\.isArchived], [\.isTrashed, \.sortIndex], [\.trashedAt], [\.storageKindRaw])

    var storageKind: LibraryStorageKind {
        get { LibraryStorageKind(rawValue: storageKindRaw) ?? .swiftData }
        set { storageKindRaw = newValue.rawValue }
    }
    var cloudSync: CloudSyncMode {
        get { CloudSyncMode(rawValue: cloudSyncRaw) ?? .none }
        set { cloudSyncRaw = newValue.rawValue }
    }
    var authState: LibraryAuthState {
        get { LibraryAuthState(rawValue: authStateRaw) ?? .valid }
        set { authStateRaw = newValue.rawValue }
    }
    /// 文件支撑库才需要索引
    var needsIndexing: Bool { storageKind != .swiftData }

    init(name: String, iconSymbol: String = "books.vertical", sortIndex: Int = 0) {
        self.name = name
        self.iconSymbol = iconSymbol
        self.sortIndex = sortIndex
    }
}

// MARK: - Folder

@Model
final class Folder {
    var id: UUID = UUID()
    var name: String = "新建文件夹"
    var sortIndex: Int = 0
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    var isTrashed: Bool = false

    // 影子列（可索引）
    var parentID: UUID?
    var libraryID: UUID?

    // 关系
    var parent: Folder?
    var library: Library?
    @Relationship(deleteRule: .nullify, inverse: \Folder.children)
    var children: [Folder]? = []
    @Relationship(deleteRule: .nullify, inverse: \Document.folder)
    var documents: [Document]? = []

    #Index<Folder>([\.libraryID, \.parentID], [\.parentID], [\.isTrashed, \.sortIndex], [\.name])

    init(name: String, parentID: UUID? = nil, libraryID: UUID? = nil, sortIndex: Int = 0) {
        self.name = name
        self.parentID = parentID
        self.libraryID = libraryID
        self.sortIndex = sortIndex
    }
}

// MARK: - Document

@Model
final class Document {
    var id: UUID = UUID()
    var title: String = "未命名"
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now

    /// 正文：≤ 256KB 走 inline，超出走 externalBlob（两者互斥，读取时按 storage 决定）
    var body: String = ""
    var storageRaw: String = DocumentStorage.inline.rawValue
    @Attribute(.externalStorage) var externalBlob: Data?

    /// 派生字段（写入时同步维护，供列表/搜索/排序用，避免每次解析正文）
    var byteCount: Int = 0
    var lineCount: Int = 0
    var wordCount: Int = 0
    /// 截断至 8KB 的纯文本，供 SwiftData 谓词搜索 + Spotlight
    var searchText: String = ""

    /// 冲突检测
    var contentRevision: Int = 0
    var lastWriterDevice: String = ""     // UUID+机型短指纹
    var lastSyncedRevision: Int = 0

    var isPinned: Bool = false
    var isTrashed: Bool = false
    var trashedAt: Date?

    // 折叠状态（Codable 结构体数组，CloudKit 友好）
    var folds: [FoldRange] = []

    // 影子列
    var folderID: UUID?
    var libraryID: UUID?

    // 关系
    var folder: Folder?
    var library: Library?
    @Relationship(deleteRule: .nullify, inverse: \Tag.documents)
    var tags: [Tag]? = []

    // 文件支撑库中的相对路径（相对 Library 根目录，使用 `/` 分隔，禁止 `..`）
    var relativePath: String = ""
    var fileContentHash: String = ""     // 文件库：与磁盘比对用
    var fileModifiedAt: Date?

    // 单文件引用（非库绑定：用户单独"链接"某个 .md 时使用；文件库内一律走 relativePath）
    var externalRef: ExternalFileRef?

    #Index<Document>(
        [\.libraryID, \.isTrashed, \.updatedAt],
        [\.libraryID, \.relativePath],
        [\.libraryID, \.folderID, \.isTrashed, \.updatedAt],
        [\.isTrashed, \.isPinned, \.updatedAt],
        [\.updatedAt]
    )
    // 注意：searchText 的全文匹配走 NSPredicate CONTAINS，索引收益有限，V1 不做 FTS。

    var storage: DocumentStorage {
        get { DocumentStorage(rawValue: storageRaw) ?? .inline }
        set { storageRaw = newValue.rawValue }
    }

    init(title: String = "未命名", folderID: UUID? = nil, libraryID: UUID? = nil) {
        self.title = title
        self.folderID = folderID
        self.libraryID = libraryID
    }
}

// MARK: - Tag

@Model
final class Tag {
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = "#8E8E93"
    var createdAt: Date = Date.now
    var documents: [Document]? = []

    #Index<Tag>([\.name])

    init(name: String, colorHex: String = "#8E8E93") {
        self.name = name
        self.colorHex = colorHex
    }
}

// MARK: - 主题预设（内置 4 套 + 用户自定义，均可同步）

enum ThemeKind: String, Codable { case builtin, custom }

/// 语法高亮 10 色：**具名字段**而非 `[String: String]`。
/// CloudKit 对「Codable 结构体内嵌字典」的序列化支持不稳定，字典方案在 M0 一旦失败就要改结构，
/// 因此 v1.1 直接前移为具名结构体：零迁移成本，默认值与原字典逐项一致。
struct ThemeSyntaxColors: Codable, Hashable, Sendable {
    var keyword: String = "#9B3E8F"
    var string: String = "#3E7A3E"
    var number: String = "#9A5B12"
    var comment: String = "#8A857D"
    var function: String = "#2B5FA8"
    var type: String = "#7A4B12"
    var `operator`: String = "#5C5852"
    var punctuation: String = "#8A857D"
    var tag: String = "#2B5FA8"
    var attribute: String = "#9A5B12"

    /// 与 CSS 变量 `--md-color-syntax-*` 一一对应（4.3.1），顺序即 token 扇出顺序
    var tokenPairs: [(String, String)] {
        [("keyword", keyword), ("string", string), ("number", number),
         ("comment", comment), ("function", function), ("type", type),
         ("operator", `operator`), ("punctuation", punctuation),
         ("tag", tag), ("attribute", attribute)]
    }
}

struct ThemeColorSet: Codable, Hashable, Sendable {
    var canvas: String = "#FBFAF8"
    var surface: String = "#FFFFFF"
    var surfaceSecondary: String = "#F7F5F2"
    var surfaceSunken: String = "#F2F0EC"
    var textPrimary: String = "#1C1B19"
    var textSecondary: String = "#5C5852"
    var textTertiary: String = "#8A857D"
    var accent: String = "#C2703D"
    var border: String = "#1C1B1920"        // 8 位 hex 带 alpha，避免单独存 opacity
    var divider: String = "#1C1B1914"
    var codeBg: String = "#F4F2EE"
    var codeText: String = "#2B2926"
    var warning: String = "#B26A00"
    var danger: String = "#D93F3F"
    var success: String = "#2E7D4F"
    var selection: String = "#C2703D38"
    var fillHover: String = "#1C1B190F"
    var rowSelected: String = "#C2703D1F"
    /// 语法高亮 10 色：具名结构体，不用字典（理由见下）
    var syntax: ThemeSyntaxColors = ThemeSyntaxColors()
    static let paper = ThemeColorSet()
}

// 说明（v1.1）：语法色已收敛为 ThemeSyntaxColors 具名结构体。
// 原因：CloudKit 对「Codable 结构体内嵌字典」有序列化限制，字典方案一旦在 M0 失败就要改结构；
// 具名结构体无此风险，且字段名与 `--md-color-syntax-*` 同名，扇出 token 时不需要字符串映射表。
// 兼容：旧数据（若曾以字典写入）按字段名平铺解码即可，默认值兜底，无需 VersionedSchema 迁移。


struct ThemeTypography: Codable, Hashable, Sendable {
    var proseFamily: String = "-apple-system"
    var monoFamily: String = "SFMono-Regular"
    var editorSize: Double = 16
    var editorWeight: Int = 400
    var lineHeight: Double = 1.65
    var monoSizeFollowsBody: Bool = true
    var monoSize: Double = 14.4
    var monoWeight: Int = 400
    var headingScale: Double = 1.25
    var headingWeight: Int = 600
    var independentHeadingSizes: Bool = false
    var headingSizes: [Double] = [31.2, 25.6, 21.1, 18.4, 16, 15]   // H1…H6
    var measureCH: Double = 76
    var paragraphSpacingEM: Double = 1.0
    /// 原生界面（不叠加到 H5）
    var uiFamily: String = "-apple-system"
    var uiScale: Double = 1.0
    var uiMonoSize: Double = 12
}

@Model
final class ThemePreset {
    var id: UUID = UUID()
    var kindRaw: String = ThemeKind.custom.rawValue
    var name: String = "自定义主题"
    var baseRaw: String = "paper"            // 派生起点：paper / ink / sepia / contrast
    var sortIndex: Int = 0
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now

    /// 整包存 Codable：CloudKit 友好，新增角色时旧记录靠默认值解码
    var lightColors: ThemeColorSet = ThemeColorSet()
    var darkColors: ThemeColorSet = ThemeColorSet()
    var typography: ThemeTypography = ThemeTypography()

    #Index<ThemePreset>([\.kindRaw, \.sortIndex], [\.updatedAt])

    init(name: String, kind: ThemeKind = .custom, base: String = "paper") {
        self.name = name
        self.kindRaw = kind.rawValue
        self.baseRaw = base
    }
}

// MARK: - 全局外观配置（单例语义，用 scopeKey 保证唯一）

@Model
final class EditorAppearanceConfig {
    var id: UUID = UUID()
    /// "global" = 全局；"doc:<uuid>" = 单文档覆盖（V1.1 开放编辑入口，模型先留好）
    var scopeKey: String = "global"
    var updatedAt: Date = Date.now
    var lastWriterDevice: String = ""
    var revision: Int = 0                    // 每次落库 +1，用于 theme.applied 校验

    var themeModeRaw: String = "system"      // light / dark / system
    var activePresetID: UUID?                // nil = 跟随 mode 使用内置明暗默认
    /// 自定义覆盖：非 nil 时优先于预设（预设本身不被改动）
    var overrides: ThemeColorSet?
    var typography: ThemeTypography = ThemeTypography()

    // 行为
    var showHeadingBadges: Bool = true
    var hideMarkupInLivePreview: Bool = true
    var spellCheckEnabled: Bool = true

    #Index<EditorAppearanceConfig>([\.scopeKey])

    init(scopeKey: String = "global") { self.scopeKey = scopeKey }
}

// MARK: - 全局设置（设置中心 2.8 的持久化落点，v1.1 新增）

enum ConflictPolicy: String, Codable { case keepBoth, ask }

@Model
final class AppSettings {
    var id: UUID = UUID()
    var scopeKey: String = "app"                      // 单例语义，查询恒为 scopeKey == "app"
    var updatedAt: Date = Date.now

    // 编辑器行为（外观相关开关仍在 EditorAppearanceConfig，不重复存储）
    var linkTitleToH1: Bool = false                    // 标题与正文首行 H1 联动
    var pinTitleBlock: Bool = false                    // 滚动时固定画布顶部标题区
    var exportTitleAsH1: Bool = false                  // 导出时把标题写入首行 H1

    // 库与同步
    var defaultStorageKindRaw: String = LibraryStorageKind.swiftData.rawValue
    var conflictPolicyRaw: String = ConflictPolicy.keepBoth.rawValue

    // 存储与安全
    var trashRetentionDays: Int = 30

    #Index<AppSettings>([\.scopeKey])

    init(scopeKey: String = "app") { self.scopeKey = scopeKey }

    var defaultStorageKind: LibraryStorageKind {
        get { LibraryStorageKind(rawValue: defaultStorageKindRaw) ?? .swiftData }
        set { defaultStorageKindRaw = newValue.rawValue }
    }
    var conflictPolicy: ConflictPolicy {
        get { ConflictPolicy(rawValue: conflictPolicyRaw) ?? .keepBoth }
        set { conflictPolicyRaw = newValue.rawValue }
    }
}

// MARK: - 外部文件引用（值类型，作为 Document 的 Codable 属性）

struct ExternalFileRef: Codable, Hashable, Sendable {
    var bookmark: Data                 // security-scoped bookmark
    var displayPath: String
    var lastKnownModification: Date
    var lastKnownContentHash: String   // SHA256 前 16 字节 hex
    var syncPolicyRaw: String          // "externalWins" / "appWins" / "ask"
}
```

> **为什么 `ExternalFileRef` 是 Codable 结构体而非独立 `@Model`**：它随 `Document` 一起原子写入，不需要独立查询；独立模型会引入一对一的 CloudKit 关系同步开销，且 bookmark `Data` 跨设备无意义（指向本机路径），必须按设备隔离——放在 `Document` 内、并用 `lastWriterDevice` 判断是否本机生成，比拆表更省事。跨设备同步时 `bookmark` 字段会被忽略并置 `nil` 语义（见 3.4 迁移规则）。

#### 3.2.3 仓储层（唯一的写入入口）

```swift
@MainActor
final class DocumentRepository {
    private let context: ModelContext
    private let appearance: AppearanceCenter

    // 依赖的纯函数（定义在 TreeDomain.swift / SortIndexService.swift，不属于本类，便于单测与复用）：
    //   isDescendant(_:of:) —— 环检测：沿 parentID 链上溯，判断节点是否位于另一节点的子树内
    //   depth(of:)          —— 层级：库根 = 0，用于「文件夹最多 3 层」校验
    //   sortIndex(between:) —— 排序：取目标前后项中值；间隔 < 1 时触发全量重排并返回新值

    func createDocument(title: String, folderID: UUID?) throws -> Document { ... }

    /// 切库 = 换谓词，不换 context、不换 container（ADR-08）
    func documents(in library: Library) throws -> [Document] {
        let id = library.id
        return try context.fetch(FetchDescriptor<Document>(
            predicate: #Predicate { $0.libraryID == id && !$0.isTrashed },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))
    }

    /// 拖拽落库的唯一入口：校验环、深度、跨库一致性，最后写 sortIndex
    func move(_ item: TreeItem, to target: MoveTarget) throws {
        switch (item, target) {
        case (.document(let doc), .folder(let folder?, let position)):
            // isDescendant：TreeDomain 环检测（O(层级)），拦住"拖进自身子树"的非法落点
            guard !isDescendant(folder, of: doc) else { throw MoveError.cycle }
            doc.folderID = folder.id
            doc.libraryID = folder.libraryID      // 跨库时同步库归属，避免出现「文稿在 A 库但父文件夹在 B 库」
            doc.folder = folder
            doc.sortIndex = try sortIndex(between: position)   // sortIndex：SortIndexService，取前后中值，间隔不足则全量重排
        case (.document(let doc), .library(let library, let position)):
            doc.folderID = nil
            doc.libraryID = library.id
            doc.sortIndex = try sortIndex(between: position)   // sortIndex：SortIndexService，取前后中值，间隔不足则全量重排
        case (.folder(let f), .folder(let parent?, let _)):
            // isDescendant：同上，文件夹拖进自身后代会形成环，必须拒绝
            guard !isDescendant(parent, of: f) else { throw MoveError.cycle }
            // depth：TreeDomain 层级计算（库根 = 0）；V1 限 3 层，故父级深度必须 < 3
            guard try depth(of: parent) < 3 else { throw MoveError.tooDeep }
            f.parentID = parent.id
            f.libraryID = parent.libraryID
        case (_, .root(let library)):
            // 拖到库根
            break
        case (_, .trash):
            break   // 走 softDelete，不在此处理
        default:
            throw MoveError.invalidTarget
        }
        try context.save()
    }

    /// 唯一的内容写入路径：维护派生字段、revision、外置阈值迁移
    func updateBody(_ doc: Document, to text: String, writer: String) throws {
        let bytes = text.utf8.count
        if bytes > Self.externalThreshold {
            if doc.storage != .external {
                doc.externalBlob = Data(text.utf8)
                doc.body = ""
                doc.storage = .external
            } else {
                doc.externalBlob = Data(text.utf8)
            }
        } else {
            if doc.storage == .external {
                doc.body = text
                doc.externalBlob = nil
                doc.storage = .inline
            } else {
                doc.body = text
            }
        }
        doc.byteCount = bytes
        doc.lineCount = text.reduce(1) { $1 == "\n" ? $0 + 1 : $0 }
        doc.searchText = String(text.prefix(8192))
        doc.contentRevision += 1
        doc.updatedAt = .now
        doc.lastWriterDevice = writer
    }

    static let externalThreshold = 256 * 1024   // 256KB
}
```

### 3.3 iCloud (CloudKit) 同步与冲突解决

#### 3.3.1 容器配置

```swift
@main
struct MarkdownApp: App {
    let container: ModelContainer = {
        // 7 个 @Model，必须与 3.2.2 与 M2.1 完全一致；漏一个会在启动时报「模型不在 Schema 中」
        let schema = Schema([Library.self, Folder.self, Document.self, Tag.self,
                             ThemePreset.self, EditorAppearanceConfig.self, AppSettings.self])
        let config = ModelConfiguration(
            schema: schema,
            cloudKitDatabase: .automatic,   // 需开启 Push + iCloud 能力（CloudKit）
            allowsSave: true
        )
        do { return try ModelContainer(for: schema, configurations: config) }
        catch { fatalError("ModelContainer 初始化失败：\(error)") }   // 发布版应降级为本地库并提示
    }()

    var body: some Scene {
        WindowGroup { RootView() }
            .modelContainer(container)
    }
}
```

**必须配置的 Entitlements**：`com.apple.developer.icloud-container-identifiers`、`com.apple.developer.icloud-services = CloudKit`、`aps-environment`、`com.apple.developer.ubiquity-kvstore-identifier`（跨设备轻量状态）。SwiftData 模型一旦发布**不可任意改字段类型**，需 `VersionedSchema` + `SchemaMigrationPlan`（V1 就建立空迁移骨架，避免 V1.1 硬扛）。

#### 3.3.2 同步状态观测

```swift
final class SyncMonitor {
    private var token: NSObjectProtocol?
    func start() {
        token = NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification,
            object: nil, queue: .main) { note in
                guard let e = note.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                        as? NSPersistentCloudKitContainer.Event else { return }
                switch (e.type, e.endDate) {
                case (.import, .some):
                    // 外部变更已落地：通知 UI 重算列表 + 已打开文档做「外部变更检测」
                    NotificationCenter.default.post(name: .cloudImportFinished, object: nil)
                case (.export, .some):
                    break
                default: break
                }
            }
    }
}
```

#### 3.3.3 冲突策略（分层，不做粗暴 LWW）

CloudKit 自身对**同一 CKRecord 的并发修改**以 server record 为准（LWW），因此真正的合并必须在应用层做。三层策略：

| 层级 | 场景 | 策略 |
|---|---|---|
| L1 字段级 | 标题、置顶、fold、样式配置 | **字段级 LWW**：按 `updatedAt` 取新；同毫秒用 `lastWriterDevice` 字典序打破平局。样式配置因「用户最近一次意图优先」最符合直觉 |
| L2 正文 | 同一文档两台设备都改了正文 | **三方合并**：base = 本机 `lastSyncedRevision` 对应的本地快照；ours = 本机当前文本；theirs = 云上新文本。用行级 diff3 合并；冲突块保留双方并用标记包裹，同时落一份 `.conflict` 影子文档（绝不静默丢弃） |
| L3 结构性 | 一方删文件夹、另一方往里新建文档 | 已删父节点下的子节点**复活到 Inbox**，并 Toast「文件夹已删除，N 个文档已移至收件箱」 |

```swift
struct ThreeWayMerger {
    struct Result { var text: String; var conflictCount: Int; var shadow: String? }

    func merge(base: String, ours: String, theirs: String) -> Result {
        guard ours != theirs else { return .init(text: ours, conflictCount: 0, shadow: nil) }
        if ours == base { return .init(text: theirs, conflictCount: 0, shadow: nil) }  // 只有对方改
        if theirs == base { return .init(text: ours, conflictCount: 0, shadow: nil) }   // 只有我方改
        // 双方都改：行级 diff3（V1 用自实现的 LCS diff，O(n·m) 仅对 <5000 行启用；
        // 超阈值退化为「保留我方 + 影子文档存对方」）
        let (merged, conflicts) = Diff3.merge(base: base.lines, ours: ours.lines, theirs: theirs.lines)
        let shadow = conflicts > 0 ? "<!-- 冲突副本 · 来自其他设备 · \(Date.now) -->\n" + theirs : nil
        return .init(text: merged.joined(), conflictCount: conflicts, shadow: shadow)
    }
}
```

**正文基准快照的维护**：每次本地保存成功后写一份 `lastSyncedBody` 到 App Group 的 `Caches/merge-base/<docID>.md`（不进 SwiftData、不进 iCloud），仅保留最近 1 份，作为下次合并的 base。这样避免为 base 再建一张会同步的表。

**导入侧外部变更检测**（`cloudImportFinished` 后）：

```swift
func reconcileAfterImport(openDocs: [Document]) async {
    for doc in openDocs {
        let disk = try? await repo.readBody(doc)          // 重新从 context 取
        guard let disk, disk != editorCache[doc.id]?.text else { continue }
        editorCache[doc.id]?.applyExternal(disk)          // 走 JSBridge doc.patch（保留光标）
    }
}
```

> 要点：**外部变更永远以 patch 形式下发，不能 `doc.load` 整篇替换**，否则用户光标、撤销栈、折叠展开态全丢。`doc.patch` 用 `ChangeSet.of` 计算最小差异；差异行数 > 全篇 40% 时才降级为全量 + 光标恢复到原行号位置。

### 3.4 外部 `.md` 导入 / 导出与文件系统映射

#### 3.4.1 导入（两种语义，UI 必须区分）

| 模式 | 行为 | 存储 |
|---|---|---|
| **拷贝导入**（默认） | 复制内容进库，之后与源文件无关 | `Document.body` + `externalRef = nil` |
| **链接引用**（"打开文件夹"） | 建立书签，编辑即写回磁盘 | `Document.externalRef != nil`，库内为镜像副本（离线可用） |

```swift
func importLinked(url: URL) throws -> Document {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }

    let bookmark = try url.bookmarkData(
        options: [.withSecurityScope],
        includingResourceValuesForKeys: nil, relativeTo: nil)

    let data = try Data(contentsOf: url)
    let text = TextDecoder.decode(data)   // 处理 BOM / UTF-16 / CRLF，见 6.4

    let doc = Document(title: url.deletingPathExtension().lastPathComponent)
    doc.externalRef = ExternalFileRef(
        bookmark: bookmark,
        displayPath: url.path,
        lastKnownModification: (try? url.resourceValues(forKeys: [.contentModificationDateKey])
            .contentModificationDate) ?? .now,
        lastKnownContentHash: SHA256.short(data),
        syncPolicyRaw: "ask")
    try repo.updateBody(doc, to: text, writer: DeviceID.current)
    context.insert(doc)
    return doc
}
```

**写回磁盘**（必须走协调器，否则与编辑器/同步工具打架）：

```swift
func writeBack(_ doc: Document) throws {
    guard let ref = doc.externalRef else { return }
    var stale = false
    let url = try URL(resolvingBookmarkData: ref.bookmark,
                      options: [.withSecurityScope],
                      relativeTo: nil,
                      bookmarkDataIsStale: &stale)
    if stale { doc.externalRef?.bookmark = try url.bookmarkData(options: [.withSecurityScope], ...) }

    // 外部改动检测：磁盘 mtime / hash 与记录不一致 → 按 syncPolicy 决策
    let diskHash = (try? SHA256.short(Data(contentsOf: url))) ?? ""
    if diskHash != ref.lastKnownContentHash, ref.syncPolicyRaw == "ask" {
        pendingExternalConflict = ExternalConflict(url: url, docID: doc.id)
        return   // 弹出选择：保留磁盘 / 保留 App / 生成副本
    }

    let text = try repo.readBody(doc)
    let coordinator = NSFileCoordinator()
    var error: NSError?
    coordinator.coordinate(writingItemAt: url, options: .forReplacing, error: &error) { target in
        try? Data(text.utf8).write(to: target, options: .atomic)
    }
    if let error { throw error }
    doc.externalRef?.lastKnownContentHash = SHA256.short(Data(text.utf8))
}
```

> **与 3.8 的关系**：本节描述的是「单文件链接」语义，适用于把某一个 `.md` 单独挂进 SwiftData 库。若文稿属于**文件支撑库**（本地 / iCloud 文件夹），一律使用 `Library.rootBookmark + Document.relativePath`，`externalRef` 必须为 `nil`——两套机制同时存在会导致"改名后链接失效"和"同一文件被写两次"。创建库时选择的目录走 3.8，不逐文件建书签。

**跨设备注意**：`bookmark` 在另一台设备无意义。规则：读取到 `ExternalFileRef` 但 `lastWriterDevice != 本机` 时，**保留镜像内容、把 `externalRef.bookmark` 标记为不可用**，UI 显示「外部文件（本机未关联）」，提供「重新关联…」。禁止自动删除该文档。

#### 3.4.2 导出

- **V1.0 唯一格式：Markdown（`.md`）**。点击「导出」直接唤起系统面板，不弹格式选择层：macOS `NSSavePanel`（`allowedContentTypes = [.plainText]`，默认名 `标题.md`）/ iOS `.fileExporter`。
- **V1.1 扩展**（`ExportFormat`）：Markdown（`.md`）/ Markdown + YAML Front Matter / HTML（打印样式表与 4.3 令牌同源）/ PDF（`WKWebView.createPDF`）。
- 导出内容 = 原始 Markdown 源文（**不**做任何格式改写），行尾统一为 `\n`，UTF-8 无 BOM；文件名按非法字符清洗（`/ \ : * ? " < > |` → `-`），同目录重名加 `-2`。
- **标题行策略**：由「导出时将标题写入首行 H1」（`AppSettings.exportTitleAsH1`，默认关）控制。开启且正文首行不是 H1 时，在开头插入 `# <doc.title>\n\n`；首行已是 H1 时**不重复插入**（与 2.6.1 的导入规则互为逆操作）。
- 批量导出（V1.1）：`NSFileWrapper` 目录结构镜像文件夹树；单篇失败不中断整批，结束时汇总「成功 N / 失败 M」并列出失败原因与路径。

### 3.5 多窗口与跨端状态同步

#### 3.5.1 窗口模型

```swift
@main
struct MarkdownApp: App {
    var body: some Scene {
        // 库窗口（可多开）
        WindowGroup(id: "library") { LibraryWindow() }
            .commands { EditorCommands() }

        // 独立文档窗口（macOS 双击文档 / 「在新窗口打开」）
        WindowGroup(id: "editor", for: Document.ID.self) { $docID in
            EditorWindow(documentID: docID)
        }
        .defaultSize(width: 1100, height: 760)

        Settings { SettingsView() }
    }
}
```

```swift
@Environment(\.openWindow) private var openWindow
func openInNewWindow(_ id: Document.ID) {
    openWindow(id: "editor", value: id)
}
```

**同一 `Document.ID` 被两个窗口打开时必须共享一份 `EditorSession`**（否则两边各自自动保存会互相覆盖）：

```swift
@MainActor
final class EditorSessionRegistry {
    static let shared = EditorSessionRegistry()
    private var sessions: [UUID: EditorSession] = [:]   // 进程内单例
    func session(for id: UUID, repo: DocumentRepository) -> EditorSession {
        if let s = sessions[id] { return s }
        let s = EditorSession(documentID: id, repo: repo)
        sessions[id] = s
        return s
    }
}
```

`EditorSession` 持有：当前文本、光标、折叠集合、WebView 弱引用集合、`AsyncStream` 事件总线。多窗口即多 WebView 订阅同一 Session。

#### 3.5.2 样式实时广播

```swift
@MainActor
@Observable
final class AppearanceCenter {
    private(set) var snapshot: ThemeSnapshot
    private var continuations: [UUID: AsyncStream<ThemeSnapshot>.Continuation] = [:]

    func update(_ mutate: (inout ThemeSnapshot) -> Void) {
        mutate(&snapshot)
        snapshot.updatedAt = .now
        for c in continuations.values { c.yield(snapshot) }   // 扇出到所有打开的编辑器
        schedulePersist()                                      // 300ms 防抖写 SwiftData
    }

    func stream() -> AsyncStream<ThemeSnapshot> {
        AsyncStream { continuation in
            let id = UUID()
            continuations[id] = continuation
            continuation.yield(snapshot)
            continuation.onTermination = { [weak self] _ in
                Task { @MainActor in self?.continuations[id] = nil }
            }
        }
    }
}
```

广播链路：`设置面板 → AppearanceCenter.update → ① SwiftUI 环境刷新（同一 runloop，原生 UI 立即重绘）② 每个 EditorHost 的 AsyncStream 订阅 → CADisplayLink 合帧 → bridge.send(.themeApply) → CM6 应用 token → 回 theme.applied`。

**预设切换与"改参"走两条载荷**：

| 动作 | 载荷 | Web 行为 |
|---|---|---|
| 拖滑块 / 选色 | `mode: "diff"`，只含变化键 | `applyTokens` 合帧写入，保留其他键 |
| 切换预设 / 导入主题 / 回退 | `mode: "full"`，含全部 `--md-*` | 先清空所有 `--md-` 前缀键，再整体写入（见 4.3.5），强制一帧 `no-anim` |

**原生侧的 `Theme` 注入**：`RootView` 外层 `.environment(\.theme, snapshot.theme)`；`Theme` 是把 hex 解析成 `Color`、把 `ThemeTypography` 映射成 `Font` 的只读值类型，**不做任何业务判断**。它同时被 SwiftUI 与"生成 CSS 令牌"两处复用，是"两端同源"的物理保证。

**必须避免的两个坑**：
1. **扇出风暴**：滑块拖动时每帧都算 `ThemeSnapshot` 并全量下发，3 个窗口 × 60fps 会打满主线程。做法：`update` 内部合并到**下一个 `CADisplayLink` tick** 再扇出（16ms 合帧），token 只下发**变化的键**（diff）。
2. **持久化抖动**：`schedulePersist` 用 300ms trailing debounce + `.onDisappear` / `scenePhase == .background` 强制 flush。

**跨设备**：样式配置作为 SwiftData 模型同步；但 CloudKit 延迟可能达秒级，用户会感觉「iPhone 上改了，iPad 半天没变」。折中：同时写入 `NSUbiquitousKeyValueStore`（key `appearance.global.v1`，JSON，限额 1MB 足够），启动时与 SwiftData 版本按 `updatedAt` 取新，`NSUbiquitousKeyValueStore.didChangeExternallyNotification` 触发即时刷新。两条通道冲突时以 `updatedAt` 新者为准。

#### 3.5.3 库切换与会话联动

切库是**纯 UI 层状态替换**，不触及持久层容器，因此必须把「当前库」与「当前文稿」显式建模，否则多窗口会各自漂移。

但**文件支撑库**（2.7.1）多一步：切过去时要确保该库已索引完成（`lastIndexedAt != nil` 且无进行中的 `FileIndexer` 任务），否则树是空的、用户会以为"库坏了"。做法：`activate(libraryID)` 先查内存索引状态 → 未就绪则显示骨架屏 + 「正在索引 128/1,240」，索引完成再渲染树；索引可后台继续，但**不允许在索引未完成时进入编辑并保存**（此时 `relativePath` 可能还没建立）。

```swift
@MainActor
@Observable
final class LibraryCoordinator {
    private(set) var activeLibraryID: UUID?
    /// 每个库独立的树视图状态：只存本机 UI，不进 SwiftData / 不上云
    private var treeStates: [UUID: TreeViewState] = [:]

    struct TreeViewState: Codable {
        var scrollAnchorID: UUID?
        var expandedFolderIDs: Set<UUID> = []
        var lastOpenedDocumentID: UUID?
    }

    func switchLibrary(to id: UUID, animated: Bool) {
        guard id != activeLibraryID else { return }
        // currentTreeState()：LibraryCoordinator 私有方法，采集当前 B 区的滚动锚点 / 展开集合 / 选中文稿
        treeStates[activeLibraryID ?? UUID()] = currentTreeState()   // ① 存旧库状态
        withAnimation(animated ? .easeOut(duration: 0.18) : nil) {
            activeLibraryID = id
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(animated ? 40 : 0))
            // restoreTreeState(for:)：读 UserDefaults 的 tree.state.<uuid>，重建展开集合与滚动锚点；无记录则展开根
            restoreTreeState(for: id)                              // ④ 恢复新库状态
            // ⑤ 编辑器不关闭：目标库有上次文稿则切换，否则保留并提示
            if let doc = treeStates[id]?.lastOpenedDocumentID {
                EditorSessionRegistry.shared.activate(documentID: doc)
            } else {
                // showForeignDocumentBanner：本类 @Observable 标记，驱动顶部「当前文稿不属于活动库」提示条（2.2.1 ⑤）
                showForeignDocumentBanner = true
            }
        }
    }
}
```

| 规则 | 说明 |
|---|---|
| 每库状态持久化 key | `UserDefaults` 的 `tree.state.<libraryUUID>`（Codable JSON）。**不放 SwiftData**：滚动锚点、展开集合是设备局部状态，同步到其他设备只会造成错乱 |
| 快速连点 | `switchLibrary` 内部用「目标覆盖」语义：新请求直接改写 `activeLibraryID`，不排队；动画用 `.interruptible` 保证不叠加 |
| 多窗口一致 | 所有窗口共享同一 `LibraryCoordinator`（进程内单例）；一个窗口切库，其他窗口跟随（用户预期「库」是全局上下文）。若某窗口正编辑另一库的文稿，该窗口显示「当前文稿不属于活动库」提示条，不强制关闭文档 |
| 跨库拖拽 | 落库后 `LibraryCoordinator` 需让**两个库**的树都失效并重取（源库少一项、目标库多一项）；用 `@Query` 的 `libraryID` 谓词无法同时覆盖两库，做法是在 `move` 成功后向两库的 `TreeViewState` 各投一次 `reloadToken += 1` |

### 3.6 工具栏与样式面板的状态绑定机制

两者形态不同，但遵循同一条铁律：**状态只有一个拥有者，UI 只是投影**。跨端只允许「单一方向写入 + 值回传」，禁止双向绑定。

```
              ┌──────────────── EditorSession（@MainActor @Observable）───────────────┐
  CM6 ──selection.change──▶│ toolbarState: ToolbarButtonState（唯一拥有者）          │
  CM6 ──content.change────▶│ text / version / isDirty                               │
  CM6 ──scroll.change─────▶│ scrollOffset（只用于标题接力，不参与布局）              │
              └───────────────┬───────────────────────────────────────────────────────┘
                              │ 逐字段 Equatable 比较，仅变化时通知
                              ▼
                    MarkdownToolbarView（SwiftUI）
                              │ 点击按钮
                              ▼
                    session.command(...) ──editor.command──▶ CM6 执行
                              │ 结果不回写 UI，等下一帧 selection.change 自然回来
```

```swift
@MainActor
@Observable
final class EditorSession {
    private(set) var toolbarState = ToolbarButtonState()
    private(set) var text: String = ""
    private(set) var isDirty = false

    /// 唯一写入点：Web 回传时调用
    func apply(toolbar: ToolbarButtonState) {
        guard toolbar != toolbarState else { return }   // 不等则不通知，工具栏不重绘
        toolbarState = toolbar
    }

    /// 工具栏点击：只发命令，不预测结果
    func command(_ name: String, args: [String: Any] = [:]) {
        Task { try? await bridge.send("editor.command",
              payload: ["command": name, "args": args]) }
    }
}
```

**JSBridge 的事件落点（v1.1 补充）**：Web 的通道不直接改 View 状态，统一先落到 `EditorSession`，再由 Session 决定「写仓储 / 更新 `@Observable` / 弹原生 Popover」。下列 14 个方法是 5.5 `route` 的唯一目标，签名必须与 5.4 的 payload 表一致（方法体均为 5–15 行委托，略）：

```swift
extension EditorSession {
    func handleContentChange(_ p: [String: AnyCodable]?)    // → repo.apply(patches:) + isDirty
    func handleContentCommit(_ p: [String: AnyCodable]?)    // → repo.commit(text:) + merge-base 更新
    func handleSelectionChange(_ p: [String: AnyCodable]?)  // → apply(toolbar:)（toolbarState 唯一写入点）
    func handleOutlineChange(_ p: [String: AnyCodable]?)    // → outlineStream.yield + 右侧大纲面板
    func handleFoldChange(_ p: [String: AnyCodable]?)       // → repo.save(folds:) + FoldRange 归一化
    func handleMetricsChange(_ p: [String: AnyCodable]?)    // → wordCount 等派生值（顶部栏消费）
    func handleScrollChange(_ p: [String: AnyCodable]?)     // → scrollOffset（只驱动标题接力，不参与布局）
    func handleTitleChange(_ p: [String: AnyCodable]?)      // → repo.rename(title:)（不 save，交给批次）
    func handleThemeApplied(_ p: [String: AnyCodable]?)     // → AppearanceCenter.ack(revision:ok:)
    func handleFocusChange(_ focused: Bool)                 // → menuValidity / 工具栏可用性
    func handleCodeCopy(_ p: [String: AnyCodable]?) throws -> Any  // → NSPasteboard/UIPasteboard + 触觉
    func handleLinkOpen(_ p: [String: AnyCodable]?) throws -> Any  // → scheme 白名单校验 + openURL
    func presentTableMenu(_ p: [String: AnyCodable]?) async -> Any // → 原生 Popover（2.6.3）
    func presentBlockMenu(_ p: [String: AnyCodable]?) async -> Any // → 原生 Popover（4.2.7）
}
```

**为什么"不预测结果"**：若点「粗体」就本地翻转高亮，遇到「选区已加粗 → 实际是取消」会错一拍；等 CM6 的 `selection.change` 回来（≤ 16ms）既准确又省事。

**样式面板的绑定**：

```swift
@MainActor @Observable
final class AppearanceCenter {
    var snapshot: ThemeSnapshot          // 面板直接 @Bindable 绑到这里
    private var lastBroadcast: ThemeSnapshot?

    func commit() {                       // 面板每次拖动都调，内部合帧
        scheduleBroadcast()               // 16ms（下一 CADisplayLink tick）
        schedulePersist()                 // 300ms trailing debounce → SwiftData
    }

    private func broadcastIfNeeded() {
        guard let diff = ThemeSnapshot.diff(from: lastBroadcast, to: snapshot) else { return }
        lastBroadcast = snapshot
        for host in EditorHostRegistry.shared.all { host.apply(theme: diff) }   // 只下发变化的键
    }
}
```

| 规则 | 说明 |
|---|---|
| 面板 → 原生 UI | 经 `@Observable` 让 SwiftUI 环境重算（颜色、字号、工具栏高度） |
| 面板 → H5 | 调参下发 `mode:"diff"`（仅变化键），切预设下发 `mode:"full"`（Web 先清 `--md-` 再整体写）；H5 在 rAF 内批量 `setProperty`，并回 `theme.applied`（见 4.3.3–4.3.6） |
| 面板 → 持久化 | 300ms 防抖写 `EditorAppearanceConfig`；`scenePhase == .background` 强制 flush |
| H5 → 面板 | **不存在这条边**。H5 从不回报样式，避免滑块与编辑器互相打架 |
| 工具栏 → 样式 | 无。工具栏不改字号/颜色（「代码块」只插入语法，不改等宽字号） |
| 撤销耦合 | 工具栏撤销只作用于正文，**不影响样式**；样式面板用「恢复默认」而非撤销栈 |

### 3.7 行菜单编排（`RowActionService`）

菜单只是 UI，真正要防的是「新建 / 移动 / 复制 / 导出 / 删除」五类动作各自散落在 View 里，出现三种删除路径、两种移动规则。统一收口到一个 `@MainActor` 服务：

```swift
@MainActor
final class RowActionService {
    private let context: ModelContext
    private let session: EditorSession
    private let trash: TrashService

    // 新建
    func createDocument(in folder: Folder?, library: Library) throws -> Document
    func createFolder(in parent: Folder?, library: Library) throws -> Folder
    func createLibrary(name: String, symbol: String, colorHex: String) throws -> Library

    // 重命名（三处同步在这里做，不散在 View）
    func rename(_ target: RowTarget, to rawName: String) throws

    // 移动（含环检测 + sortIndex 取中值 + 跨库提示）
    func move(_ targets: [RowTarget], to destination: MoveDestination) throws -> MoveReceipt

    // 复制（正文 / 折叠 / 标签；超阈值走新 externalBlob）
    func duplicate(_ doc: Document, into folder: Folder?) throws -> Document

    // 导出
    func export(_ docs: [Document], format: ExportFormat, to dir: URL) throws -> [URL]

    // 删除 / 撤销 / 清理
    @discardableResult
    func trash(_ targets: [RowTarget]) throws -> TrashToken      // 递归收集子树，避免逐个 delete
    func undoTrash(_ token: TrashToken) throws
}
```

四条硬约束：

| 约束 | 原因 |
|---|---|
| 所有写操作先进 `RowActionService`，View 只发 `RowTarget` | 级联、影子列、`updatedAt` 三件事必须在同一处维护，否则必然漏写 |
| `trash()` 返回 `TrashToken`（含 ids + 原 `isTrashed` 值），撤销只认 token | 撤销窗口内可能有新的删除，按「最近一次」撤销会删错 |
| 重命名改 `name`/`title` 后**必须**刷新父级 `updatedAt` 与 `sortIndex` 快照 | 树的排序与「更新于今天」副行依赖它 |
| 移动/复制/删除都在**单个 `modelContext.transaction`** 内 | 中途失败会留下半移动的子树（跨库时尤其明显） |

---

### 3.8 文件支撑库（本地 / iCloud 文件夹）

#### 3.8.1 目录契约

```
<LibraryRoot>/
├── notes/
│   └── api.md
├── projects/
│   └── plan.md
└── .markwise/                 ← 唯一由 App 写入的隐藏目录
    ├── library.json           { schemaVersion, libraryID, name, createdAt }
    ├── meta.json              { "<relpath>": { tags, folds, cursor } }
    └── conflicts/             ← 被替换/归档的冲突副本
```

五条规则：

1. **只索引 `.md` / `.markdown`**，其余文件忽略并计入 `indexSkippedCount`（不报错）。
2. 忽略 `.markwise`、`.git`、`node_modules`、以 `.` 开头的目录；深度 ≤ 8 层。
3. 单文件 > 5MB 跳过索引（UI 标注「文件过大，未索引」），不阻止用户手动打开。
4. 文件名即标题：`title` 由文件名派生，重命名文稿 = 重命名文件；反之磁盘改名后索引同步更新（不产生"两个标题"）。
5. `.markwise` 目录缺失时**不要自动重建并覆盖**——先判断是不是用户误删；重建只补 `library.json`，`meta.json` 丢失则 tags/folds 回退为空（记录一次 `bridge.log`/诊断日志，不弹窗吓用户）。

#### 3.8.2 索引与增量监听

| 后端 | 初始索引 | 增量 |
|---|---|---|
| 本地文件夹 | 后台 `DirectoryEnumerator`（`skipsHiddenFiles`），每 200 条一批 upsert | macOS `FSEvents`；iOS 无 FSEvents → `NSFilePresenter` + 前台每 10s 轻量扫描（只比 mtime/size） |
| iCloud 文件夹 | `NSMetadataQuery`（`NSMetadataQueryUbiquitousDataScope`）首次 gather | `NSMetadataQueryDidUpdate` 通知，`isGathering` 结束后再消费 |

```swift
actor FileIndexer {
    func fullScan(_ library: Library) async throws -> IndexReport
    func apply(batch: [FileEntry], into context: ModelContext) throws

    /// 快筛：mtime + size 相同则跳过 hash；打开文档时才计算 contentHash
    func diff(disk: [FileEntry], db: [Document]) -> (added: [FileEntry], updated: [FileEntry], removed: [UUID])
}

struct FileEntry: Sendable {
    let relativePath: String
    let modifiedAt: Date
    let byteCount: Int
    let isDirectory: Bool
}
```

- **upsert 键是 `relativePath`（库内唯一）**，不是文件名：`notes/api.md` 与 `projects/api.md` 是两篇。
- 10,000 文件的初始索引目标 < 3s（不含正文 hash），索引期间 UI 可读、可打开已索引文稿。
- 删除判定要**二次确认**：一次扫描没看到 ≠ 文件被删（可能是 iCloud 尚未下载 / 权限临时失败）。连续两次扫描（间隔 ≥ 5s）都缺失才标记 `isTrashed`，避免同步中途把整库"删空"。

#### 3.8.3 读写：必须过 `NSFileCoordinator`

```swift
func read(_ relativePath: String) throws -> String {
    let url = try resolve(relativePath)                    // 校验不含 `..`、未逃出根目录
    var coordError: NSError?
    var data = Data()
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordError) { u in
        data = (try? Data(contentsOf: u)) ?? Data()
    }
    if let coordError { throw coordError }                  // 绝不吞掉协调器错误
    return TextDecoder.decode(data)
}

func write(_ text: String, to relativePath: String, expectedHash: String?) throws {
    let url = try resolve(relativePath)
    // ① 写前冲突检测：磁盘 hash 与打开时不一致 → 交给上层三选一，不覆盖
    if let expectedHash, try SHA256.short(Data(contentsOf: url)) != expectedHash {
        throw FileLibraryError.externalModified(relativePath)
    }
    var coordError: NSError?
    NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordError) { u in
        try? Data(text.utf8).write(to: u, options: .atomic)  // 原子写，避免半截文件被 iCloud 同步出去
    }
    if let coordError { throw coordError }
}
```

**为什么写入前要查 hash 而不是查 mtime**：iCloud 下载与 Git checkout 都会改 mtime 但内容相同；只比 mtime 会误报冲突，一天能弹十几次。

**路径安全**：`resolve()` 必须做三件事——标准化、拒绝 `..`、解析符号链接后仍确认前缀在根目录内。否则一个恶意/误建的软链接就能让"保存"写到库外。

#### 3.8.4 状态计算（派生，不落库）

```swift
enum LibraryStatus: Equatable {
    case current, syncing, offline, authExpired, readOnly
    case indexing(done: Int, total: Int)
    case conflict(Int)
}

@MainActor @Observable
final class LibraryStatusCenter {
    private(set) var status: [UUID: LibraryStatus] = [:]   // libraryID → status

    func refresh(_ library: Library, pendingUploads: Int, conflicts: Int) {
        let auth = LibraryAuthState(rawValue: library.authStateRaw) ?? .valid
        status[library.id] = switch (auth, library.storageKind) {
        case (.stale, _), (.denied, _):        .authExpired
        case (.readOnly, _):                   .readOnly
        case (_, .swiftData) where pendingUploads > 0: .syncing
        case (_, .swiftData):                  .current
        case (_, .localFolder):                .current          // 本地库没有"同步"概念
        case (_, .ubiquityFolder) where conflicts > 0: .conflict(conflicts)
        case (_, .ubiquityFolder) where pendingUploads > 0: .syncing
        case (_, .ubiquityFolder):             .current
        }
    }
}
```

`authState` 只在两种时机更新：解析书签失败（→ `stale`）、目录不可写（→ `readOnly`）。其余状态都是**每次刷新时算出来的**，不写库，避免多设备把"离线"这种瞬时状态同步过去。

#### 3.8.5 类型转换：staging 后原子切换

```swift
func convert(_ library: Library, to target: LibraryStorageKind) async throws {
    let staging = try makeStagingDirectory(for: library, target: target)  // .<name>.migrating/
    defer { try? FileManager.default.removeItem(at: staging) }

    let docs = try repo.documents(in: library)
    for (i, doc) in docs.enumerated() {
        try await transfer(doc, to: staging, target: target)               // 逐篇写 + 校验 hash
        await progress.update(i + 1, total: docs.count)
    }
    try await verifyAll(staging, matches: docs)                            // 数量 + 逐文件 hash
    try atomicallySwitch(library, to: target, root: staging)               // 改 storageKind/书签，最后删 staging
}
```

- 转换期间库进入 `readOnly`（写请求排队），避免"边转边写"产生漏迁。
- 任何一步失败 → 删 staging、`storageKind` 不变、原库可用。
- CloudKit 模式 → 文件夹模式时，需先等 `lastSyncedRevision` 追平，否则会丢最后一次未上传的修改。

## 4. H5 编辑器内核设计（CodeMirror 6）

### 4.1 工程与构建

```
editor/
├── index.html
├── vite.config.ts
├── src/
│   ├── main.ts                 # 引导：读启动参数 → 建 EditorState → 首帧
│   ├── bridge/
│   │   ├── protocol.ts         # 通道名、类型、Schema 常量
│   │   ├── native.ts           # 发送/接收、请求排队、超时
│   │   └── ready.ts            # editor.ready 握手 + 能力协商
│   ├── theme/
│   │   ├── tokens.ts           # 令牌定义与 CSS 注入
│   │   └── tokens.css          # 默认值（首帧前生效）
│   ├── cm/
│   │   ├── setup.ts            # extensions 组装
│   │   ├── livePreview.ts      # 标记淡化/隐藏 + 标题徽标
│   │   ├── headingFold.ts      # foldService + 折叠状态
│   │   ├── codeBlock.ts        # 语言标签 + 复制 + 高亮
│   │   ├── taskList.ts
│   │   ├── table.ts
│   │   ├── outline.ts          # 大纲提取 + 变更派发
│   │   └── commands.ts         # 工具栏命令映射
│   └── util/
│       ├── debounce.ts
│       ├── hash.ts             # 稳定 ID（与 Swift 侧同算法）
│       └── diff.ts             # 变更压缩
└── dist/                       # 产物 → 拷贝进 App bundle Resources/editor-dist
```

**构建约束**：
- 目标 `es2022`，`build.target: 'safari17'`（三端 WKWebView 版本对齐 iOS 17 / macOS 14）。
- 单文件入口 + `manualChunks: undefined`，产物 ≤ 3 个文件（`index.html` + 1 JS + 1 CSS），总量 gzip ≤ 450KB（CM6 + lang-markdown + 常用语言包按需懒加载）。
- `base: './'`，所有资源相对路径，`loadFileURL(_:allowingReadAccessTo:)` 可离线加载。
- 语言高亮：`@codemirror/language-data` 体积巨大，**禁止全量引入**；改为注册 12 种常用语言（swift、ts、js、json、bash、python、go、rust、sql、html、css、yaml），其余回退无高亮 + 语言标签仍显示。
- 不用 React/Vue/Svelte。UI 组件（弹层、菜单）用原生 `<dialog>` + 少量手写 DOM。

### 4.2 插件架构

CM6 的一切都是 `Extension`。分层：**基础层（编辑能力）→ 语义层（Markdown 解析）→ 表现层（装饰、Widget）→ 通信层（回传）**。

```ts
// src/cm/setup.ts
import { EditorState } from "@codemirror/state"
import {
  EditorView, keymap, drawSelection, dropCursor, highlightSpecialChars,
  rectangularSelection, crosshairCursor, lineNumbers, highlightActiveLineGutter
} from "@codemirror/view"
import { history, historyKeymap, defaultKeymap, indentWithTab } from "@codemirror/commands"
import { markdown, markdownLanguage } from "@codemirror/lang-markdown"
import { syntaxHighlighting, bracketMatching, foldGutter } from "@codemirror/language"
import { search, searchKeymap } from "@codemirror/search"
import { closeBrackets, closeBracketsKeymap } from "@codemirror/autocomplete"

export function baseExtensions(opts: SetupOptions) {
  return [
    history(),
    drawSelection(),
    dropCursor(),
    rectangularSelection(),
    crosshairCursor(),
    EditorState.allowMultipleSelections.of(true),
    EditorView.lineWrapping,
    bracketMatching(),
    closeBrackets(),
    highlightSpecialChars(),
    search({ top: false }),
    keymap.of([...closeBracketsKeymap, ...defaultKeymap, ...searchKeymap, ...historyKeymap, indentWithTab]),
    markdown({
      base: markdownLanguage,
      codeLanguages: lazyCodeLanguages,        // 12 种按需加载
      addKeymap: true,
    }),
    syntaxHighlighting(mdHighlightStyle),
    // 语义/表现层
    livePreview(opts),
    headingFoldExtension(opts),
    codeBlockExtension(opts),
    taskListExtension(),
    tableExtension(),
    outlineExtension(),
    // 通信层
    contentObserver(opts),
    selectionObserver(opts),
    EditorView.theme({ "&": { height: "100%" } }),
  ]
}
```

#### 4.2.0 Gutter 布局模型（所有边槽 widget 的前提）

CM6 没有内置「左侧槽」，必须用 CSS 造出来，且不能影响滚动与换行：

```css
.cm-editor { --md-gutter-w: 56px; }
.cm-content { padding-left: var(--md-gutter-w); }        /* 正文整体右移，腾出槽 */
.cm-line   { position: relative; }                       /* 让槽内元素可绝对定位 */
.cm-gutter-slot {
  position: absolute;
  left: calc(-1 * var(--md-gutter-w));
  width: var(--md-gutter-w);
  display: inline-flex;
  align-items: center;
  justify-content: flex-end;                             /* 右对齐到正文左缘 − 8px */
  padding-right: 8px;
  height: 100%;
  pointer-events: none;                                  /* 槽本身不挡正文点击 */
}
.cm-gutter-slot > * { pointer-events: auto; }
@media (max-width: 700px) { .cm-editor { --md-gutter-w: 44px; } }
```

三条约束：① **只**在 `.cm-content` 上加 `padding-left`，不要动 `.cm-scroller`（会把滚动条一起推走）；② 槽内元素用 `pointer-events: none` 包裹、子元素单独开启，否则整条左侧会吃掉正文点击；③ 折叠态 `.cm-line` 的高度由 CM6 接管，槽元素 `height: 100%` 才能在折行标题上正确垂直居中于首行（配合 `align-items: flex-start` + `padding-top` 修正基线）。

#### 4.2.1 Live Preview（`livePreview.ts`）

目标：**光标不在其内时隐藏 Markdown 标记符号，光标进入则原样显示**（Typora / Obsidian 实时预览式）。这是全局最容易失控的模块，规则必须写死：

| 语法 | 非焦点态 | 焦点态（光标在同一语法节点内） |
|---|---|---|
| `# 标题` | 隐藏 `#`，显示 H1 徽标 | 显示 `#` |
| `**粗体**` | 隐藏 `**`，加粗显示 | 显示 `**` |
| `` `code` `` | 隐藏反引号，加灰底 | 显示反引号 |
| `[文本](url)` | 文本蓝色下划线，隐藏 url | 全部显示 |
| ``` ```lang ``` | 隐藏围栏行，显示代码块卡片头 | 显示围栏行 |
| `- [ ]` | 渲染成 checkbox | 显示 `- [ ]` |
| `---` / `***` | 渲染为分隔线 Widget | 显示原文 |

实现要点：

```ts
import { ViewPlugin, Decoration, WidgetType, EditorView } from "@codemirror/view"
import { RangeSetBuilder } from "@codemirror/state"
import { syntaxTree } from "@codemirror/language"

class HeadingBadgeWidget extends WidgetType {
  constructor(
    readonly level: number,
    readonly anchorPos: number,
    readonly rangeTo: number | null,   // 该节可折叠终点；null = 空节（箭头占位但不显示）
    readonly folded: boolean
  ) { super() }
  eq(o: HeadingBadgeWidget) {          // 必须实现，否则每帧重建（含 folded，否则箭头不翻转）
    return o.level === this.level && o.rangeTo === this.rangeTo && o.folded === this.folded
  }
  toDOM(view: EditorView) {
    const wrap = document.createElement("span")
    wrap.className = "cm-gutter-slot"          // 固定在 --md-gutter-w 槽内的定位锚
    wrap.setAttribute("aria-hidden", "true")

    const arrow = document.createElement("button")
    arrow.type = "button"
    arrow.className = "cm-fold-arrow" + (this.folded ? " is-folded" : "")
    arrow.tabIndex = -1
    if (this.rangeTo == null) arrow.style.visibility = "hidden"   // 占位，不位移
    arrow.addEventListener("mousedown", e => {
      e.preventDefault(); e.stopPropagation()
      if (this.rangeTo == null) return
      view.dispatch({
        effects: this.folded
          ? unfoldEffect.of({ from: this.anchorPos, to: this.rangeTo })
          : foldEffect.of({ from: this.anchorPos, to: this.rangeTo }),
        annotations: foldIntentAnnotation.of({ level: this.level, folded: !this.folded }),
      })
    })

    const badge = document.createElement("span")
    badge.className = `cm-h-badge cm-h${this.level}`
    badge.textContent = `H${this.level}`
    badge.setAttribute("role", "button")
    badge.setAttribute("aria-label", `标题 H${this.level}，打开块类型菜单`)
    badge.title = "块类型 / 层级"

    // 单击徽标 = 弹块类型 Popover（原生定位、原生渲染）
    badge.addEventListener("mousedown", e => {
      e.preventDefault(); e.stopPropagation()
      if (e.altKey) {                                // ⌥点击 = 选中整节（保留原能力）
        view.dispatch({ selection: { anchor: this.anchorPos, head: this.rangeTo ?? this.anchorPos } })
        return
      }
      const rect = badge.getBoundingClientRect()
      bridge.request("gutter.blockMenu", {
        anchor: { x: rect.left, y: rect.top, w: rect.width, h: rect.height },
        context: blockContextAt(view.state, this.anchorPos),  // { kind, level, canConvert, lineEmpty }
      })
    })

    // 双击徽标 = 折叠/展开该节（等价于点箭头）
    badge.addEventListener("dblclick", e => {
      e.preventDefault(); e.stopPropagation()
      if (this.rangeTo == null) return
      view.dispatch({
        effects: this.folded
          ? unfoldEffect.of({ from: this.anchorPos, to: this.rangeTo })
          : foldEffect.of({ from: this.anchorPos, to: this.rangeTo }),
      })
    })

    wrap.append(badge, arrow)      // 徽标在左、箭头紧贴其右（箭头靠正文，保证徽标列对齐）
    return wrap
  }
  ignoreEvent() { return false }
}

export function livePreview(opts: SetupOptions) {
  return ViewPlugin.fromClass(class {
    decorations = Decoration.none
    constructor(readonly view: EditorView) { this.rebuild() }
    update(u: ViewUpdate) {
      // 只在文档变化 / 选区跨节点 / 视口变化时重建
      if (u.docChanged || u.viewportChanged || u.selectionSet) this.rebuild()
    }
    private rebuild() {
      const builder = new RangeSetBuilder<Decoration>()
      const { from, to } = this.view.viewport
      const sel = this.view.state.selection.main
      syntaxTree(this.view.state).iterate({
        from, to,
        enter: node => {
          const insideSel = sel.from <= node.to && node.from <= sel.to
          const flags = this.view.state.field(editorFlags, false) ?? opts  // editorFlags：StateField<EditorFlags>，由 setFlags 命令写入（5.3）
          const hide = flags.hideMarkup && !insideSel
          switch (node.name) {
            case "ATXHeading1": case "ATXHeading2": case "ATXHeading3":
            case "ATXHeading4": case "ATXHeading5": case "ATXHeading6": {
              const level = +node.name.slice(-1)
              if (flags.showBadges) {
                // 与 HeadingBadgeWidget 构造函数严格四参：level / anchorPos / rangeTo / folded
                const foldRange = headingFoldRangeAt(this.view.state, node.from)   // { from, to } | null
                const folded = isRangeFolded(this.view.state, node.from)
                builder.add(node.from, node.from, Decoration.widget({
                  widget: new HeadingBadgeWidget(level, node.from, foldRange?.to ?? null, folded),
                  side: -1,
                }))
              }
              builder.add(node.from, node.from, Decoration.line({
                attributes: { class: `cm-heading cm-h${level}` }
              }))
              if (hide) {
                // 隐藏 "# " 前缀：仅替换标记本身
                const marker = /^#{1,6}\s/.exec(this.view.state.sliceDoc(node.from, node.to))
                if (marker) builder.add(node.from, node.from + marker[0].length, Decoration.replace({}))
              }
              break
            }
            case "StrongEmphasis": {
              if (hide) {
                builder.add(node.from, node.from + 2, Decoration.replace({}))
                builder.add(node.to - 2, node.to, Decoration.replace({}))
              }
              builder.add(node.from, node.to, Decoration.mark({ class: "cm-strong" }))
              break
            }
            // InlineCode / Link / Strikethrough 同理
          }
        }
      })
      this.decorations = builder.finish()
    }
  }, { decorations: v => v.decorations,
       provide: plugin => EditorView.atomicRanges.of(v => v.plugin(plugin)?.decorations ?? Decoration.none) })
}
```

**必须做原子化**：`EditorView.atomicRanges` 提供被 `replace` 的区间，否则左右方向键会「陷进」被隐藏的标记里，光标表现像故障。

**性能红线**：`rebuild()` 必须只在 `viewport` 内构建（`from/to` 已限制），10 万行文档也能保持 O(可见行) 复杂度；`WidgetType.eq` 必须实现，否则滚动时每帧重建 DOM。

#### 4.2.2 标题折叠（`headingFold.ts`）

```ts
import { foldService, foldEffect, unfoldEffect, foldedRanges } from "@codemirror/language"
import { StateField, StateEffect } from "@codemirror/state"
import { syntaxTree } from "@codemirror/language"

const HEADING = /^ATXHeading([1-6])$/

/// 计算某标题的折叠区间：从标题行末尾，到下一个「同级或更高级」标题行首
export const headingFoldService = foldService.of((state, lineStart) => {
  const line = state.doc.lineAt(lineStart)
  const tree = syntaxTree(state)
  let level = 0
  tree.iterate({
    from: line.from, to: line.to,
    enter: n => { const m = HEADING.exec(n.name); if (m) level = +m[1] }
  })
  if (!level) return null

  const doc = state.doc
  let endLine = doc.lines
  for (let i = line.number + 1; i <= doc.lines; i++) {
    const l = doc.line(i)
    let nextLevel = 0
    tree.iterate({
      from: l.from, to: l.to,
      enter: n => { const m = HEADING.exec(n.name); if (m && n.from === l.from) nextLevel = +m[1] }
    })
    if (nextLevel > 0 && nextLevel <= level) { endLine = i - 1; break }
  }
  if (endLine <= line.number) return null
  return { from: line.to, to: doc.line(endLine).to }
})
```

**给 livePreview / 表格边槽用的只读查询（v1.1 补充）**：装饰层需要知道「这个标题能否折叠、当前是否折叠」，但不应自己重算区间——必须复用 `foldService`，否则两侧判定会漂移：

```ts
import { foldable, foldedRanges } from "@codemirror/language"

/// 某标题的可折叠区间（空节返回 null）；内部查 foldService，与真实折叠行为同源
export function headingFoldRangeAt(
  state: EditorState, headingFrom: number
): { from: number; to: number } | null {
  const line = state.doc.lineAt(headingFrom)
  return foldable(state, line.from)
}

/// 该标题当前是否已折叠：按「区间包含」判定，祖先被折叠时子标题的箭头也应为折叠态
export function isRangeFolded(state: EditorState, headingFrom: number): boolean {
  const r = headingFoldRangeAt(state, headingFrom)
  if (!r) return false
  let folded = false
  foldedRanges(state).between(r.from, r.to, (from, to) => {
    if (from <= r.from && to >= r.to) { folded = true; return false }
  })
  return folded
}
```

**折叠状态的持久化**：CM6 的 `foldedRanges` 不可直接序列化，需要单独的 `StateField` 记录「用户意图」：

```ts
interface FoldIntent { stableID: string; level: number; folded: boolean }

const setFoldIntent = StateEffect.define<FoldIntent>()
const setAllFoldIntents = StateEffect.define<FoldIntent[]>()

const foldIntentField = StateField.define<FoldIntent[]>({
  create: () => [],
  update(value, tr) {
    let next = value
    for (const e of tr.effects) {
      if (e.is(setFoldIntent)) {
        next = next.filter(f => f.stableID !== e.value.stableID).concat(e.value)
      } else if (e.is(setAllFoldIntents)) {
        next = e.value
      }
    }
    return next
  }
})
```

折叠动作 → ① `foldEffect`（视觉折叠）② `setFoldIntent`（意图记录）③ `bridge.post('fold.change', {...})`（防抖 300ms）。

打开文档时：`doc.load` 携带 `folds: FoldRange[]` → 用当前文档的标题索引重建 `stableID → pos` → 对每个命中项 dispatch `foldEffect`。**未命中的 stableID 静默丢弃**，不要试图按行号近似。

#### 4.2.3 围栏代码块（`codeBlock.ts`）

三件事：语言标签、一键复制、语法高亮。

```ts
class CodeBlockHeaderWidget extends WidgetType {
  constructor(readonly lang: string, readonly code: string, readonly blockFrom: number) { super() }
  eq(o: CodeBlockHeaderWidget) { return o.lang === this.lang && o.code.length === this.code.length }
  toDOM() {
    const bar = document.createElement("div")
    bar.className = "cm-code-header"
    bar.contentEditable = "false"

    const tag = document.createElement("span")
    tag.className = "cm-code-lang"
    tag.textContent = this.lang || "text"

    const btn = document.createElement("button")
    btn.className = "cm-code-copy"
    btn.type = "button"
    btn.setAttribute("aria-label", "复制代码")
    btn.innerHTML = `<svg width="14" height="14">…</svg>`
    btn.addEventListener("click", e => {
      e.preventDefault(); e.stopPropagation()
      // 统一走原生剪贴板 + 原生 Toast，保证与系统行为一致（含 Handoff / 通用剪贴板）
      bridge.post("codeblock.copy", { text: this.code, language: this.lang })
      btn.classList.add("is-copied")
      setTimeout(() => btn.classList.remove("is-copied"), 1200)
    })

    bar.append(tag, btn)
    return bar
  }
  ignoreEvent() { return true }   // 点击不移动光标
}
```

- 头部以 `Decoration.widget` 挂在围栏行行首，`side: -1`；CSS 用 `position: sticky; top: 0` 让长代码块滚动时头部吸顶。
- 复制内容 = `FencedCode` 节点的**内容**（去掉围栏行与语言后缀），保留内部缩进，末尾统一追加 `\n`。
- 高亮由 `markdown({ codeLanguages })` 自动接管；未知语言不报错，只显示标签。
- Live Preview 非焦点态隐藏围栏行时，头部 Widget 仍需保留（否则无法复制）——因此「隐藏围栏」用 `Decoration.replace` 仅替换**三个反引号与语言串**，保留行本身。

#### 4.2.4 任务列表 / 表格

- 任务列表：`Task` 节点 → `Decoration.replace` 把 `[ ]` / `[x]` 换成 `<input type="checkbox">`；`change` 事件 dispatch 一个事务，把字符 `[ ]`↔`[x]` 原位替换（不要删了重插，会破坏撤销粒度）。
- 表格本体：V1 做**渲染增强**（列对齐、斑马纹、表头底色）+ **结构操作**（见下），不做单元格富文本编辑；Tab 键在表格内跳格用 `keymap` 拦截，超出最后一格时自动补一列（V1.1）。

**表格边槽图标与结构操作（对应 2.6.3）**

图标与 H 徽标同一槽位，锚定表头行行首：

```ts
class TableGutterWidget extends WidgetType {
  constructor(readonly tableFrom: number) { super() }
  eq(o: TableGutterWidget) { return o.tableFrom === this.tableFrom }
  toDOM(view: EditorView) {
    const el = document.createElement("span")
    el.className = "cm-gutter-slot cm-table-gutter"
    const btn = document.createElement("button")
    btn.type = "button"
    btn.className = "cm-table-btn"
    btn.setAttribute("aria-label", "表格操作")
    btn.innerHTML = ICON_TABLECELLS          // 14pt，内联 SVG
    btn.addEventListener("mousedown", e => {
      e.preventDefault(); e.stopPropagation()
      const rect = btn.getBoundingClientRect()           // CSS px == pt（zoomScale = 1）
      // 用表头行位置反查上下文，保证与「当前光标在哪格」解耦
      const ctx = tableContextAt(view.state, this.tableFrom)
      if (!ctx) return
      bridge.request("gutter.tableMenu", {
        anchor: { x: rect.left, y: rect.top, w: rect.width, h: rect.height },
        context: ctx,
      })
    })
    el.append(btn)
    return el
  }
  ignoreEvent() { return true }              // 不移动光标
}

// 只在「表格首行（表头行）」挂一次，避免每行一个图标
case "Table": {
  const headerLine = state.doc.lineAt(node.from)
  if (!foldedSet.has(headerLine.number)) {          // 表头所在行被折叠时不挂
    builder.add(headerLine.from, headerLine.from, Decoration.widget({
      widget: new TableGutterWidget(node.from),     // 必须传真实 Table 节点的 from
      side: -1,
    }))
  }
  break
}
```

**表格上下文（原生菜单的启用依据）**：把「解析后的单元格坐标」而非字符串偏移交给原生。

```ts
export interface TableContext {
  rowIndex: number         // 0 = 首行
  colIndex: number
  rowCount: number         // 含首行
  colCount: number
  hasHeader: boolean       // 首行之后是否紧跟分隔行 `|---|`
  canAddRowAbove: boolean  // !hasHeader || rowIndex > 0
  canDeleteRow: boolean    // 数据行数 ≥ 2（至少留 1 表头 + 1 数据行）
  canDeleteCol: boolean    // colCount > 1
  anchorRect: { x: number; y: number; w: number; h: number }   // 图标 rect，供 Popover 定位
}

export function tableContextAt(state: EditorState, pos: number): TableContext | null {
  const tree = syntaxTree(state)
  let node: SyntaxNode | null = tree.resolveInner(pos, -1)
  while (node && node.name !== "Table") node = node.parent

  // 无表头表格（无分隔行）不会被 GFM 解析成 Table，
  // 由 TableLoose 扩展产生的 LooseTable 节点兜底，保证图标仍可挂载
  // findLooseTable：TableLoose 扩展提供，按 pos 找视觉表格块，返回伪节点（不参与 AST）
  if (!node) node = findLooseTable(state, pos)
  if (!node) return null

  const startLine = state.doc.lineAt(node.from).number
  const line = state.doc.lineAt(pos)
  const rowIndex = line.number - startLine

  // 列索引：按「未转义的 |」切分，统计光标前的分隔符数量
  const raw = state.sliceDoc(line.from, pos)
  const colIndex = Math.max(0, raw.split(/(?<!\\)\|/).length - 2)

  // countTableRows：表格工具（tableOps.ts），统计表体行数（含表头行）
  const rowCount = countTableRows(state, node)
  // countColumns：表格工具，按表头行的未转义 | 计数列数（行内代码里的 | 不计）
  const colCount = countColumns(state, startLine)
  // isDelimiterRow：表格工具，判断该行是否为 |---| 分隔行（决定 hasHeader）
  const hasHeader = isDelimiterRow(state.doc.line(startLine + 1))
  const dataRows = hasHeader ? rowCount - 1 : rowCount

  return {
    rowIndex, colIndex, rowCount, colCount, hasHeader,
    canAddRowAbove: !hasHeader || rowIndex > 0,
    canDeleteRow: dataRows >= 2,
    canDeleteCol: colCount > 1,
    // gutterRectOf：Gutter 布局模块（4.2.0），返回该行行首槽位在视口中的 rect，供 Popover 定位
    anchorRect: gutterRectOf(startLine),
  }
}
```

**结构操作实现（单事务；行/列插入位置精确；表头开关即增删分隔行）**：

```ts
type TableOp =
  | "toggleHeader"
  | "addRowAbove" | "addRowBelow"
  | "addColLeft"  | "addColRight"
  | "deleteRow"   | "deleteCol"

export function applyTableOp(view: EditorView, op: TableOp): boolean {
  const state = view.state
  const ctx = tableContextAt(state, state.selection.main.head)
  if (!ctx) return false
  const { rowIndex, colIndex, colCount, hasHeader, rowCount } = ctx
  const changes: { from: number; to: number; insert: string }[] = []
  const emptyRow = "|" + "  |".repeat(colCount)              // 空格填充才合法
  const delimiter = "|" + " --- |".repeat(colCount)

  switch (op) {
    case "toggleHeader": {
      // docLine(state, i, ctx)：表格工具，取「表内第 i 行」对应的 Doc Line（0 = 表头行），越界抛错
      const first = docLine(state, 0, ctx)                    // 表格首行
      if (!hasHeader) {
        changes.push({ from: first.to, to: first.to, insert: "\n" + delimiter })
      } else {                                               // 删分隔行（连同其前换行）
        const delim = docLine(state, 1, ctx)
        changes.push({ from: delim.from - 1, to: delim.to })
      }
      break
    }
    case "addRowAbove": {
      const line = docLine(state, Math.max(rowIndex, 1), ctx) // 表头行上方禁止 → 菜单已置灰
      changes.push({ from: line.from, to: line.from, insert: emptyRow + "\n" })
      break
    }
    case "addRowBelow": {
      const target = hasHeader && rowIndex === 0 ? 1 : rowIndex + 1
      const line = docLine(state, target, ctx)
      changes.push({ from: line.to, to: line.to, insert: "\n" + emptyRow })
      break
    }
    case "addColLeft":
      // insertColumn：表格工具，返回插列 changes（逐行补单元格；有表头时同步补分隔行）
      changes.push(...insertColumn(state, colIndex, hasHeader))        // 内部按 hasHeader 决定是否补分隔行
      break
    case "addColRight":
      changes.push(...insertColumn(state, colIndex + 1, hasHeader))
      break
    case "deleteRow": {
      const line = docLine(state, rowIndex, ctx)
      changes.push({ from: line.from - 1, to: line.to })     // 连同前一个换行
      break
    }
    case "deleteCol":
      // removeColumn：表格工具，返回删列 changes（含分隔行同步；至少保留 1 列）
      changes.push(...removeColumn(state, colIndex, hasHeader))
      break
  }

  view.dispatch({
    changes,
    // mapSelection：表格工具，按 changes 映射光标 / 选区，保证操作后仍停在原单元格
    selection: mapSelection(state.selection, changes),       // 光标留在原单元格
    scrollIntoView: true,
    userEvent: "input.table",
  })
  return true
}
```

**`TableLoose` 扩展（无表头表格的兜底渲染）**：GFM 要求表格必须有分隔行，取消「首行为标题行」后原文在标准解析下不再是表格。为不牺牲编辑体验，注册一个只作用于**表现层**的 ViewPlugin：扫描连续 ≥ 2 行「以 `|` 开头且含 ≥ 2 个未转义 `|`」的文本块，若其第二行不是分隔行，则给这些行加 `Decoration.line({ class: "cm-loose-table" })`（等宽、斑马纹、列视觉对齐），并在首行挂表格图标。

- 该扩展**不改变 AST、不参与 Markdown 语义**，因此导出/导入、大纲、字数统计都不受影响；
- 若用户在无表头表格的上一行写了普通段落，只要不以 `|` 开头即不误判；
- 转成标准表格只需点一次「首行为标题行」，届时 `TableLoose` 自动让位给真正的 `Table` 节点（同一次 transaction 后重建装饰）。

**三条硬规则**：
1. 表格结构变更必须是**一个** Transaction（否则用户要连按 4 次 `⌘Z`）。
2. 任何行/列操作用「解析后的单元格坐标」，不用字符串偏移——行内代码里的 `|` 会让偏移全错。
3. 插入的单元格用**空格**填充（`|  |` 才合法）；有表头时补分隔行是所有列操作的前置条件，无表头时不补（补了就等于擅自开启表头）。

#### 4.2.5 大纲解析（`outline.ts`）

不依赖 DOM，直接遍历语法树，输出结构化树：

```ts
export interface OutlineNode {
  id: string          // stableID，与折叠共用
  level: number       // 1...6
  text: string        // 去掉行内标记
  line: number        // 1 基
  pos: number         // 文档偏移，供 reveal
  folded: boolean
  children: OutlineNode[]
}

function buildOutline(state: EditorState, foldedIDs: Set<string>): OutlineNode[] {
  const flat: OutlineNode[] = []
  syntaxTree(state).iterate({
    enter: n => {
      const m = /^ATXHeading([1-6])$/.exec(n.name)
      if (!m) return
      const line = state.doc.lineAt(n.from)
      const raw = state.sliceDoc(n.from, n.to).replace(/^#{1,6}\s/, "")
      const text = raw.replace(/[*_`~\[\]()]/g, "").trim()
      flat.push({
        id: stableID(text, occurrenceIndex(text, flat)),   // 不含层级，改级后折叠不丢
        level: +m[1], text, line: line.number, pos: line.from,
        folded: false, children: [],
      })
    }
  })
  // 用栈把 flat 组装成树
  return nest(flat)
}

/** 归一化：去行内标记、折叠空白、小写（折叠/大纲/转换三处共用同一实现，禁止各写一份） */
export function normalizeHeadingText(text: string) {
  return text.replace(/[*_`~\[\]()]/g, "").replace(/\s+/g, " ").trim().toLowerCase()
}

/** 同名标题在全文中的出现序号（0 基）——按全文计，不按层级分组 */
function occurrenceIndex(text: string, prior: OutlineNode[]) {
  const key = normalizeHeadingText(text)
  return prior.filter(n => normalizeHeadingText(n.text) === key).length
}

/** 12 位内容哈希；**不含层级**，因此 H2→H3 折叠锚点仍命中 */
export function stableID(text: string, occurrence: number) {
  return sha1(`${normalizeHeadingText(text)}#${occurrence}`).slice(0, 12)
}

/** 在任意位置反查标题的 stableID（块转换时清理折叠锚用；只在菜单动作时调用，O(n) 可接受） */
export function stableIdAt(state: EditorState, pos: number): string | null {
  const line = state.doc.lineAt(pos)
  const m = /^(#{1,6})\s+(.*)$/.exec(line.text)
  if (!m) return null
  const key = normalizeHeadingText(m[2])
  let occurrence = 0
  for (let i = 1; i < line.number; i++) {
    const t = state.doc.line(i).text.replace(/^#{1,6}\s+/, "")
    if (normalizeHeadingText(t) === key) occurrence++
  }
  return stableID(m[2], occurrence)
}
```

派发时机：文档变化后 **150ms 防抖**；若标题集合（id 数组）未变，只更新 `folded` 与 `line` 字段，不下发整棵树——大纲面板因此不会滚动跳动。

#### 4.2.6 画布内标题区（`titleBlock.ts`）与正文的协同

标题区是**画布内、CM6 外**的一个 DOM 单元，代码量很小，但协同规则必须钉死。

```ts
// index.html 结构
// <div id="canvas">
//   <div id="title-block">
//     <textarea id="doc-title" rows="1" enterkeyhint="done"></textarea>
//     <div id="doc-meta"></div>
//   </div>
//   <div id="editor"></div>
// </div>

export function mountTitleBlock(host: HTMLElement) {
  const ta = document.createElement("textarea")
  ta.id = "doc-title"
  ta.rows = 1
  ta.spellcheck = false
  ta.setAttribute("enterkeyhint", "done")
  ta.setAttribute("aria-label", "文稿标题")

  let composing = false
  let committed = ""
  let timer: number | undefined

  const autosize = () => {                       // 1–2 行自适应，超出内部滚动
    ta.style.height = "auto"
    ta.style.height = Math.min(ta.scrollHeight, 2 * lineHeight(ta)) + "px"
  }

  ta.addEventListener("compositionstart", () => { composing = true })
  ta.addEventListener("compositionend", () => { composing = false; schedule() })
  ta.addEventListener("input", () => { autosize(); if (!composing) schedule() })

  function schedule() {
    clearTimeout(timer)
    timer = setTimeout(() => {
      const value = sanitizeTitle(ta.value)      // 去非法字符、裁空白、≤120
      if (value !== committed) {
        committed = value
        post("title.change", { title: value, length: value.length })
      }
    }, 120) as unknown as number
  }

  ta.addEventListener("keydown", e => {
    if (e.key === "Enter") { e.preventDefault(); ta.blur(); focusEditor() }
    if (e.key === "Escape") { ta.value = committed; ta.blur() }
  })

  on("title.set", ({ title }) => {               // 反向同步：正在编辑则丢弃
    if (document.activeElement === ta) return
    ta.value = title
    committed = title
    autosize()
  })

  host.append(ta)
  return { ta, autosize }
}

/** 滚动联动：0–64px 视差，>64px 收缩淡出 */
function bindScrollSync(scroller: HTMLElement, block: HTMLElement) {
  let raf = 0
  scroller.addEventListener("scroll", () => {
    if (raf) return
    raf = requestAnimationFrame(() => {
      raf = 0
      const y = scroller.scrollTop
      const progress = Math.min(y / 64, 1)
      block.style.transform = `translateY(${-y * 0.6}px)`
      block.style.opacity = String(1 - progress)
      block.style.pointerEvents = progress >= 1 ? "none" : "auto"
      bridge.postThrottled("scroll.change", {
        offsetY: y,
        maxOffsetY: scroller.scrollHeight - scroller.clientHeight,
        atTop: y < 2,
        firstVisibleLine: view.state.doc.lineAt(view.viewport.from).number,
      }, 100)
    })
  }, { passive: true })
}
```

**四条协同规则**：

| 规则 | 原因 |
|---|---|
| 标题**不进入** CM6 文档，也不参与 `doc.load` 的 `text` | 否则折叠、查找、大纲、字数统计全被污染，导出还会多出一个 H1 |
| 标题输入**不走** `content.change`，只走 `title.change` | 两条链路语义不同：一个是带 `baseVersion` 的正文补丁，一个是元数据字段；混用会在冲突合并时把标题当正文合并 |
| `title.set` 到达时若标题区聚焦则**丢弃** | 多设备同步时避免把用户正在打的字覆盖掉 |
| 标题区 `⌘A` / `⌘F` 不转给 CM6 | 焦点在 `<textarea>` 时 `⌘A` 应选中标题文本；`⌘F` 由原生拦截为「正文查找」并先让标题失焦 |

#### 4.2.7 块类型转换（`blockConvert.ts`）

H 徽标 Popover 的所有操作最终都归到这一条函数：**剥前缀 → 加前缀 → 映射光标**。三个动作合成一个 Transaction。

```ts
export type BlockKind =
  | "paragraph" | "h1" | "h2" | "h3" | "h4" | "h5" | "h6"
  | "quote" | "bulletList" | "taskList" | "divider"

export interface BlockContext {
  kind: BlockKind
  level: number         // 1–6，非标题为 0
  canConvert: boolean   // 当前行是否为单一文本块（排除代码块/表格内）
  lineEmpty: boolean    // 决定「分隔线」是否可用
}

/** 代码块内、表格单元格内不允许做块转换（否则会破坏围栏与列结构） */
function inCodeOrTable(state: EditorState, pos: number): boolean {
  for (let n: SyntaxNode | null = syntaxTree(state).resolveInner(pos, -1); n; n = n.parent) {
    if (n.name === "FencedCode" || n.name === "Table") return true
  }
  return false
}

export function blockContextAt(state: EditorState, pos: number): BlockContext {
  const line = state.doc.lineAt(pos)
  const text = line.text
  const canConvert = !inCodeOrTable(state, pos)
  const heading = /^(#{1,6})\s/.exec(text)
  if (heading) {
    return { kind: `h${heading[1].length}` as BlockKind, level: heading[1].length,
             canConvert, lineEmpty: false }
  }
  if (/^>\s?/.test(text))        return { kind: "quote", level: 0, canConvert, lineEmpty: false }
  if (/^[-*+]\s\[[ xX]\]\s?/.test(text)) return { kind: "taskList", level: 0, canConvert, lineEmpty: false }
  if (/^[-*+]\s/.test(text))     return { kind: "bulletList", level: 0, canConvert, lineEmpty: false }
  if (/^---+$/.test(text.trim())) return { kind: "divider", level: 0, canConvert, lineEmpty: false }
  return { kind: "paragraph", level: 0, canConvert, lineEmpty: text.trim() === "" }
}

export function convertBlock(view: EditorView, to: BlockKind): boolean {
  const state = view.state
  const sel = state.selection.main
  const line = state.doc.lineAt(sel.head)
  const ctx = blockContextAt(state, sel.head)
  if (!ctx.canConvert || ctx.kind === to) return false        // 无变化不派发，避免脏撤销栈
  if (to === "divider" && !ctx.lineEmpty) return false        // 分隔线只在空行可用，否则会吞正文

  // ① 剥离：算出「前缀长度」与「正文起点」（顺序敏感：任务列表先于无序列表）
  const raw = line.text
  let prefixLen = 0
  let body: string
  if (/^(#{1,6})\s/.test(raw))               prefixLen = /^(#{1,6})\s/.exec(raw)![0].length
  else if (/^>\s?/.test(raw))                prefixLen = /^>\s?/.exec(raw)![0].length
  else if (/^[-*+]\s\[[ xX]\]\s?/.test(raw)) prefixLen = /^[-*+]\s\[[ xX]\]\s?/.exec(raw)![0].length
  else if (/^[-*+]\s/.test(raw))             prefixLen = /^[-*+]\s/.exec(raw)![0].length

  if (/^---+$/.test(raw.trim())) {
    body = ""                                  // 分隔线整行丢弃
  } else {
    body = raw.slice(prefixLen)
  }

  // ② 加目标前缀（分隔线是整行替换，其余为行首插入）
  let next = body
  switch (to) {
    case "paragraph":  next = body; break
    case "h1": case "h2": case "h3":
    case "h4": case "h5": case "h6":
      next = "#".repeat(Number(to[1])) + " " + body.replace(/^#+\s*/, "")
      break
    case "quote":      next = "> " + body; break
    case "bulletList": next = "- " + body; break
    case "taskList":   next = "- [ ] " + body; break
    case "divider":    next = "---"; break
  }
  if (next === raw) return false

  // ③ 光标映射：文本偏移保持不变，被夹在前缀里时落到正文起点
  const offsetInBody = Math.max(0, sel.head - line.from - prefixLen)
  const newPrefixLen = Math.max(0, next.length - body.length)
  const mapped = to === "divider"
    ? Math.min(state.doc.length, line.to + 1 + (next.length - raw.length))   // 分隔线：落到下一行行首
    : line.from + Math.min(next.length, newPrefixLen + offsetInBody)

  view.dispatch({
    changes: { from: line.from, to: line.to, insert: next },
    selection: { anchor: mapped, head: mapped },
    userEvent: "input.convertBlock",
    scrollIntoView: true,
  })

  // ④ 标题 → 非标题：清理残留折叠锚点（锚点不含层级，必须显式清；标题→标题则保留）
  if (ctx.level > 0 && !/^h[1-6]$/.test(to)) {
    const id = stableIdAt(state, line.from)
    if (id) clearFoldIntent(view, id)
  }
  return true
}
```

**为什么必须两步而不是正则直接替换**：`## 标题 **粗体**` 这种行，直接 `replace(/^#+/, ...)` 看似够用，但遇到 `-  [ ]`（两个空格）、`>` 无空格、`1.` 有序列表等变体就会残留字符，转换几次后行首会积出 `# # - ` 这种垃圾标记。剥干净再加，是唯一稳妥做法。

**与工具栏 `H` 按钮的关系**：两者调用同一个 `convertBlock`。工具栏只有"循环"和"直选"，徽标 Popover 提供的是**完整块类型**集合（含引用/列表/分隔线），指向同一个函数，避免两套转换逻辑产生行为分歧。

### 4.3 CSS Variables 设计令牌（Design Tokens）

#### 4.3.1 命名规范与需求映射

`--md-{类别}-{语义}[-{变体}]`，全部 kebab-case，**禁止**出现具体色值名（`--md-light-gray`）或组件名（`--md-toolbar-bg` 允许，但组件令牌必须引用语义令牌）。

保留 `--md-` 前缀而不是裸 `--bg-canvas`，有两个工程原因：① `document.documentElement.style` 里混有 WKWebView 与第三方库写入的变量，前缀便于"先清空本引擎全部令牌再整体替换"；② 避免与宿主注入的样式（如 `--accent-color`）冲突。

| 需求示例名 | 本项目实际令牌 | 说明 |
|---|---|---|
| `--bg-canvas` | `--md-color-bg` | 画布底 |
| `--bg-surface` | `--md-color-surface` | 卡片/弹层/工具栏 |
| `--text-primary` | `--md-color-text` | 正文 |
| `--accent-color` | `--md-color-accent` | 强调/选中 |
| `--editor-font-family` | `--md-font-prose` | 正文字体族 |
| `--editor-font-size` | `--md-font-size-base` | 正文字号 |
| `--editor-font-weight` | `--md-font-weight-base` | 正文字重 |
| `--code-font-family` | `--md-font-mono` | 等宽字体族 |
| `--code-font-size` | `--md-code-size` | 代码字号（跟随正文时用 `calc()`） |

| 类别 | 令牌 | 说明 |
|---|---|---|
| 颜色 | `--md-color-bg` | 画布底色（= 需求里的 `--bg-canvas`） |
| | `--md-color-surface` / `--md-color-surface-raised` | 卡片、底部工具栏 / 浮层 |
| | `--md-color-surface-secondary` | 侧边栏 B 区（与 surface 微差，保持层次） |
| | `--md-color-surface-sunken` | 下沉表面：库切换栏（A 区）、表格表头 |
| | `--md-color-fill-hover` / `--md-color-fill-active` | 交互填充：6% / 12% 前景色叠加 |
| | `--md-color-row-selected` | 树/列表选中行底色（accent 12%） |
| | `--md-color-text` / `-secondary` / `-tertiary` / `-quaternary` | 四级文字 |
| | `--md-color-accent` / `-hover` / `-soft` | 强调色（`-soft` = 12% alpha，用于按钮底） |
| | `--md-color-border` / `-strong` | 分隔线 |
| | `--md-color-code-bg` / `--md-color-code-text` | 行内/块级代码 |
| | `--md-color-selection` / `-selection-unfocused` | 选区 |
| | `--md-color-heading-1..6` | 标题色调（默认由 accent 派生） |
| | `--md-color-syntax-*` | 语法高亮 10 色：`keyword` `string` `number` `comment` `function` `type` `operator` `punctuation` `tag` `attribute` |
| | `--md-color-warning` / `-danger` / `-success` | 状态色（删除确认、Toast、校验提示） |
| 字体 | `--md-font-prose` | 正文族 |
| | `--md-font-mono` | 等宽族 |
| | `--md-font-size-base` | 正文字号（px） |
| | `--md-font-weight-base` | 正文字重 |
| | `--md-font-weight-code` | 代码字重（独立于正文） |
| | `--md-font-weight-heading` | 标题字重，默认 600 |
| | `--md-line-height` | 行高（无单位） |
| | `--md-letter-spacing` | 0 或 -0.005em（大字号时） |
| 排版 | `--md-measure` | 正文最大行宽（ch） |
| | `--md-gutter-w` | 左侧边槽宽度（56px / 紧凑 44px），H 徽标与表格图标共用同一左对齐线 |
| | `--md-para-spacing` | 段间距（em） |
| | `--md-heading-1-size` … `-6` | 跟随模式：base × 比例尺 `calc()`；独立模式：直接写入 px（原生下发） |
| | `--md-code-size` | 跟随正文时 `calc(var(--md-font-size-base) * 0.9)`；独立模式写入 px |
| | `--md-heading-scale` | 标题比例尺 1.15–1.45（仅用于 `calc()` 派生） |
| | `--md-gutter-badge-size` / `-h` / `-radius` / `-bg-alpha` | 边槽徽标字号 / 高度 / 圆角 / 底色透明度（对应 2.5.5 边槽组） |
| 空间 | `--md-space-1..8` | 4 8 12 16 24 32 48 64 |
| 形状 | `--md-radius-s` `-m` `-l` | 4 / 8 / 12 |
| | `--md-shadow-1` `-2` | 浮层 |
| 动效 | `--md-dur-fast` `-base` | 120ms / 220ms |
| | `--md-ease-standard` | `cubic-bezier(.32,.72,0,1)` |

#### 4.3.2 默认值与派生

```css
/* src/theme/tokens.css —— 首帧前即生效，避免 FOUC */
:root {
  --md-color-bg: #FBFAF8;
  --md-color-surface: #FFFFFF;
  --md-color-surface-secondary: #F7F5F2;    /* 侧边栏 B 区 */
  --md-color-surface-sunken: #F2F0EC;       /* 库切换栏 A 区 */
  --md-color-fill-hover: rgb(28 27 25 / 6%);
  --md-color-selection: rgb(194 112 61 / 22%);
  --md-color-row-selected: rgb(194 112 61 / 12%);
  --md-color-text: #1C1B19;
  --md-color-text-secondary: #5C5852;
  --md-color-text-tertiary: #8A857D;
  --md-color-accent: #C2703D;
  --md-color-border: rgb(28 27 25 / 12%);
  --md-color-divider: rgb(28 27 25 / 8%);
  --md-color-code-bg: #F4F2EE;
  --md-color-code-text: #2B2926;
  --md-color-warning: #B26A00;
  --md-color-danger: #D93F3F;
  --md-color-success: #2E7D4F;
  --md-font-prose: -apple-system, "PingFang SC", sans-serif;
  --md-font-mono: "SFMono-Regular", Menlo, monospace;
  --md-font-size-base: 16px;
  --md-font-weight-base: 400;
  --md-font-weight-heading: 600;
  --md-font-weight-code: 400;
  --md-line-height: 1.65;
  --md-measure: 76ch;
  --md-gutter-badge-size: 10px;
  --md-gutter-badge-h: 18px;
  --md-gutter-badge-radius: 4px;
  --md-gutter-badge-bg-alpha: 8%;

  /* 由基准值派生，Web 侧单向计算，原生不下发（独立字号模式下原生直接下发 px，覆盖以下 calc） */
  --md-heading-scale: 1.25;
  --md-heading-1-size: calc(var(--md-font-size-base) * 1.95);
  --md-heading-2-size: calc(var(--md-font-size-base) * 1.6);
  --md-heading-3-size: calc(var(--md-font-size-base) * 1.32);
  --md-heading-4-size: calc(var(--md-font-size-base) * 1.15);
  --md-heading-5-size: var(--md-font-size-base);
  --md-heading-6-size: calc(var(--md-font-size-base) * 0.94);
  --md-code-size: calc(var(--md-font-size-base) * 0.9);   /* 原生改为独立字号时下发固定 px */
}

@media (prefers-color-scheme: dark) {
  :root[data-theme="system"] { color-scheme: dark; /* 同 :root[data-theme="dark"] 的色板 */ }
}
:root[data-theme="dark"] {
  color-scheme: dark;
  --md-color-bg: #17161A;
  --md-color-surface: #1F1E23;
  --md-color-surface-secondary: #1B1A1F;
  --md-color-surface-sunken: #141317;
  --md-color-text: #E8E6E2;
  --md-color-text-secondary: #A8A5A0;
  --md-color-accent: #E0A030;
  --md-color-border: rgb(255 255 255 / 14%);
  --md-color-code-bg: #111014;
  --md-color-danger: #FF6B6B;
}
```

#### 4.3.3 原生 → Web 的 token 载荷

**拖动滑块时只发 diff，切换主题时发全量**——两种载荷刻意分开，避免"切换主题还要逐键对比 80 个令牌"。

```json
{
  "mode": "diff",
  "tokens": {
    "--md-color-accent": "#E0A030",
    "--md-font-size-base": "17px",
    "--md-line-height": "1.72",
    "--md-font-weight-base": "380"
  },
  "colorScheme": "dark",
  "revision": 42,
  "presetID": "8F2C1A6E-9C4B-4E1D-9A61-2C0E5B7D3A11"
}
```

```json
{
  "mode": "full",
  "tokens": {
    "--md-color-bg": "#17161A",
    "--md-color-surface": "#1F1E23",
    "--md-color-surface-secondary": "#1B1A1F",
    "--md-color-surface-sunken": "#141317",
    "--md-color-text": "#E8E6E2",
    "--md-color-text-secondary": "#A8A5A0",
    "--md-color-accent": "#E0A030",
    "--md-color-border": "#FFFFFF24",
    "--md-color-code-bg": "#111014",
    "--md-color-syntax-keyword": "#D98CD0",
    "--md-font-prose": "-apple-system, \"PingFang SC\", sans-serif",
    "--md-font-mono": "SFMono-Regular, Menlo, monospace",
    "--md-font-size-base": "17px",
    "--md-font-weight-base": "400",
    "--md-line-height": "1.72",
    "--md-heading-scale": "1.28",
    "--md-code-size": "15.3px",
    "--md-measure": "74ch",
    "--md-gutter-badge-size": "10px",
    "--md-gutter-badge-h": "18px"
  },
  "colorScheme": "dark",
  "revision": 43,
  "presetID": "8F2C1A6E-9C4B-4E1D-9A61-2C0E5B7D3A11"
}
```

约束：`tokens` 的键必须以 `--md-` 开头、值必须是字符串（数字带单位）、单条载荷 ≤ 16KB（全量实测约 2.4KB，远低于上限）。`revision` 单调递增，Web 侧丢弃小于已应用 revision 的载荷。

#### 4.3.4 零闪烁刷新（关键技术点，逐条落实）

「零闪烁」= 用户看不到任何白底闪、字号跳变、滚动位置跳动。五道保险：

1. **首帧前注入**：`WKUserScript` 在 `.atDocumentStart` 注入 `window.__BOOT_TOKENS__ = {...}`（含当前主题与字号），`tokens.css` 用 `:root` 默认值兜底，`main.ts` 在 `new EditorView()` **之前**同步执行 `applyTokens(__BOOT_TOKENS__)`。绝不在 `DOMContentLoaded` 之后才注入——那是白闪的根源。
2. **禁止首帧过渡**：`<html class="no-anim">`，`* { transition: none !important }` 在第 3 帧（`requestAnimationFrame` ×3）后移除 `no-anim`。否则字号从 16→17 会「长大」而不是直接变成 17。
3. **合帧写入**：`applyTokens` 内部把所有 `setProperty` 收集到一次 `requestAnimationFrame` 中批量写，避免多键连续写触发多次样式重算（`style.setProperty` 每次都可能回流）。
4. **背景色同源**：`webView.isOpaque = false`；`webView.underPageBackgroundColor = UIColor(theme.surface)`（macOS `NSColor`）；`scrollView.backgroundColor = .clear`。Web 侧 `html, body { background: var(--md-color-bg) }`。三处颜色必须来自同一 token，任一处写死 → 滚动回弹时露出白边。
5. **滚动锚定**：`EditorView.updateListener` 检测「仅主题/字号变化、无文档变化」时，记录 `view.scrollDOM.scrollTop` 与首个可见行，`applyTokens` 后一帧内恢复（`EditorView.scrollIntoView` 或直接设回 `scrollTop`）。CM6 本身有滚动锚定，但字号变化幅度大时仍会漂。
6. **原生层先改、同帧改完**：主题切换时先设 `window.backgroundColor` / `underPageBackgroundColor`，再在同一 `CATransaction` 内下发 tokens。若先下发 H5 再改原生底，滚动回弹的那一帧会露出旧底色（深色主题下就是一道白边）。
7. **预热而非重建**：切换主题**不重载 WebView**。若因崩溃重建，新 WebView 先 `alpha = 0` 挂载、收到 `editor.ready` 后再淡入 120ms，同时用最后一份 `ThemeSnapshot` 走 `atDocumentStart` 注入，避免"重建 → 白屏 → 闪一下"的三段式观感（重建恢复流程见 4.4.6）。

```ts
// src/theme/tokens.ts
let pending: Record<string, string> | null = null
let raf = 0

export function applyTokens(tokens: Record<string, string>, colorScheme: "light" | "dark") {
  pending = { ...(pending ?? {}), ...tokens }
  document.documentElement.dataset.theme = colorScheme
  document.documentElement.style.colorScheme = colorScheme

  if (raf) return
  raf = requestAnimationFrame(() => {
    raf = 0
    const root = document.documentElement.style
    for (const [k, v] of Object.entries(pending!)) root.setProperty(k, v)
    pending = null
  })
}
```

#### 4.3.5 `applyTheme`：全量替换与清理

diff 适合调参，切换预设必须"先清后写"，否则上一套主题里被改过、新主题里没定义的键会残留（典型现象：换到浅色主题后某处仍是深色）。

```ts
// src/theme/tokens.ts
const ENGINE_PREFIX = "--md-"

export function applyTheme(tokens: Record<string, string>, colorScheme: "light" | "dark") {
  const root = document.documentElement
  // ① 清空本引擎写入的全部令牌（只清前缀，不碰外部注入的变量）
  for (const name of Array.from(root.style)) {
    if (name.startsWith(ENGINE_PREFIX)) root.style.removeProperty(name)
  }
  // ② 写入新令牌（仍是 rAF 合帧，避免逐条回流）
  applyTokens(tokens, colorScheme)
  // ③ 强制一帧无过渡，防止背景色渐变导致的"两边颜色不同步"
  root.classList.add("no-anim")
  requestAnimationFrame(() => requestAnimationFrame(() => root.classList.remove("no-anim")))
}
```

**为什么先清后写而不是"覆盖 + 保留"**：令牌是有语义的，`--md-color-selection-row` 在 A 主题存在、B 主题可能改成 `--md-color-row-selected`（版本升级时期）。保留旧键会让"看起来生效了但局部没变"这类 bug 极难定位。

#### 4.3.6 令牌校验（Web 侧兜底）

原生已经做过一次校验，Web 侧仍要再挡一层，因为它接收的是 H5 包与原生版本可能不匹配的载荷：

| 校验 | 失败处理 |
|---|---|
| 键名匹配 `/^--md-[a-z0-9-]+$/` | 丢弃该键 + `bridge.log(warn)` |
| 颜色值匹配 `#RGB[A]` / `#RRGGBB[AA]` / `rgb()` / `color(srgb …)` | 丢弃，保留引擎默认值 |
| 数值令牌必须以 `px` / `ch` / `em` / 无单位数字结尾 | 丢弃 |
| 字体族禁止包含 `url(`、`;`、`}` | 丢弃（防 CSS 注入） |
| `revision` ≤ 已应用值 | 整包丢弃 |
| 全量包缺少 `--md-color-bg` / `-text` / `-accent` | 拒绝应用并回 `theme.applied{ok:false}`，原生回退到上一版快照 |

字体族那条不是洁癖：`--md-font-prose` 最终会拼进 `font-family` 声明，若上游把用户输入直接塞进来，一个 `}` 就能闭合规则注入任意 CSS。

### 4.4 WKWebView 细节调优

#### 4.4.1 统一配置工厂

```swift
extension WKWebViewConfiguration {
    static func editorDefault() -> WKWebViewConfiguration {
        let c = WKWebViewConfiguration()
        c.websiteDataStore = .default()
        c.suppressesIncrementalRendering = false      // 允许渐进渲染，冷启动更快
        c.allowsInlineMediaPlayback = true
        c.defaultWebpagePreferences.allowsContentJavaScript = true

        // 允许离线离线加载本地 dist：不需要 read access 到整个 bundle
        let ucc = WKUserContentController()
        ucc.addUserScript(WKUserScript(
            source: "window.__NATIVE__ = true;",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true))
        c.userContentController = ucc

        // 关闭所有自动缩放/自动适配
        let prefs = WKWebpagePreferences()
        prefs.preferredContentMode = .desktop
        c.defaultWebpagePreferences = prefs
        return c
    }
}
```

`index.html` 中的 viewport 必须同时约束（`user-scalable=no` 在 WKWebView 内有效，Safari 内无效——这是选择 WKWebView 的一个附带收益）：

```html
<meta name="viewport"
      content="width=device-width, initial-scale=1, maximum-scale=1, minimum-scale=1,
               user-scalable=no, viewport-fit=cover">
```

#### 4.4.2 各端要点

| 项 | iOS / iPadOS | macOS |
|---|---|---|
| 缩放 | `scrollView.pinchGestureRecognizer?.isEnabled = false`；`scrollView.maximumZoomScale = 1` | `allowsMagnification = false`；拦截 `magnify(with:)` |
| 滚动惯性 | 默认即可；`scrollView.decelerationRate = .normal`；**不要**关 `bounces`（关掉手感很硬） | `webView.enclosingScrollView?.verticalScrollElasticity = .allowed` |
| 安全区域 | 编辑器容器 `directionalLayoutMargins` 用 `safeAreaInsets` 与 `keyboardLayoutGuide` 双重约束；H5 侧 `env(safe-area-inset-*)` 兜底 | 不要在 webView 上加 `safeAreaInsets`（无意义） |
| 键盘 | `keyboardLayoutGuide` 约束工具栏；H5 监听 `visualViewport` 仅在「光标被键盘遮挡」时 `scrollIntoView` | 无 |
| 选区菜单 | 覆写 `WKWebView.buildMenu(with:)` + `canPerformAction`，白名单：剪切/复制/粘贴/全选/查找；移除「翻译」「查询」等干扰项 | 右键菜单 `NSMenu` 由 Web 侧 `contextmenu` 事件接管，原生只提供「在 Finder 中显示图片」等文件相关项 |
| 输入辅助 | `autocorrectionType = .no`（代码场景）、`spellCheckingType` 由设置控制、`inlinePredictionType = .no`（iOS 17 自动补全气泡，写作时干扰） | — |
| 拖放 | `UIDragInteraction` 关闭（避免误拖出） | 允许拖入 `.md` 文件，由原生处理 |
| 进程回收 | `webViewWebContentProcessDidTerminate` → 见 6.2 | 同 |

**选区菜单定制（iOS）**：

```swift
final class EditorWebView: WKWebView {
    override func buildMenu(with builder: UIMenuBuilder) {
        super.buildMenu(with: builder)
        builder.remove(menu: .lookup)
        builder.remove(menu: .share)
        builder.remove(menu: .translate)
    }
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        let allow: Set<String> = [
            "cut:", "copy:", "paste:", "select:", "selectAll:", "pasteAndMatchStyle:"
        ]
        return allow.contains(NSStringFromSelector(action)) ? super.canPerformAction(action, withSender: sender) : false
    }
}
```

#### 4.4.3 加载路径

```swift
func loadEditor(into webView: WKWebView) {
    guard let dir = Bundle.main.url(forResource: "editor-dist", withExtension: nil) else { return }
    let index = dir.appendingPathComponent("index.html")
    webView.loadFileURL(index, allowingReadAccessTo: dir)   // 本地加载，无网络、无 ATS 问题
}
```

**不要用 `loadHTMLString`**：它会丢失 `baseURL` 语义导致相对资源 404，且每次都要拼字符串，冷启动慢 30–80ms。

#### 4.4.4 中文输入法（IME）合成期防抖

这是中文写作场景的**第一优先级**的问题，处理不好会出现「打拼音时正文跳动、候选词丢字、工具栏疯狂闪烁」。

| 阶段 | 事件 | 处理 |
|---|---|---|
| 开始合成 | `compositionstart` | 置 `isComposing = true`；**停止派发** `content.change` / `selection.change` / `outline.change`；**冻结** Live Preview 装饰重建（否则每次按键都会隐藏/显示标记，视觉抖动） |
| 合成中 | `compositionupdate` | 只允许光标与 IME 候选窗口更新；CM6 事务照常产生（文本仍需进入 doc），但不对外回传 |
| 结束合成 | `compositionend` | `isComposing = false`；**300ms** 后再恢复上报与装饰重建（等待上屏文本稳定） |
| 兜底 | `beforeinput` 的 `insertCompositionText` | 与 `compositionstart` 同样视为合成中 |

```ts
let isComposing = false
let resumeTimer: number | undefined

const imeGuard = EditorView.domEventHandlers({
  compositionstart: () => { isComposing = true; clearTimeout(resumeTimer); return false },
  compositionend: () => {
    clearTimeout(resumeTimer)
    resumeTimer = setTimeout(() => {
      isComposing = false
      flushPendingReports()          // 合成期积压的内容/选区事件在此合并发出一次
      requestRebuildDecorations()    // 一次性重建，避免中途抖动
    }, 300) as unknown as number
    return false
  },
})

// 所有回传统一加这道闸
function emit(channel: string, payload: unknown) {
  if (isComposing) { pending.push([channel, payload]); return }
  post(channel, payload)
}
```

**为什么是 300ms 而不是 0**：拼音上屏后用户常立刻继续输入下一个词，立即重建装饰会让「刚变成 H2 的行」闪一下；300ms 是实测不粘手又不闪烁的折中值。

**iOS 额外两条**：
- `autocorrectionType = .no`、`spellCheckingType = .no`（`⌘,` 设置可开），否则英文混排时中文候选会被系统联想打断；
- `inlinePredictionType = .no`（iOS 17 的内联预测气泡）在中文下会遮挡候选栏，必须关闭。

#### 4.4.5 键盘弹出时的滚动与光标居中

| 诉求 | 做法 |
|---|---|
| 键盘弹出时把光标滚到可视线内 | H5 监听 `visualViewport.resize`：`keyboardInset = window.innerHeight - visualViewport.height`；仅当光标矩形落在 `[top + 12, bottom - keyInset - 12]` 之外时才 `view.dispatch({ effects: EditorView.scrollIntoView(pos, { y: "nearest", yMargin: 24 }) })` |
| 不因键盘改变布局高度 | 布局高度由原生 `keyboardLayoutGuide` 决定（WebView `frame` 变矮），H5 **不要**再叠加 `padding-bottom`，否则双重抬升，光标会被顶到屏幕中部 |
| 光标在屏幕下半部 | `y: "nearest"` 不够，改用 `y: "center"`（让光标行居中），但需在滚动后 120ms 内锁一次 `scrollDOM.scrollTop`，防止 iOS 自动再校正一次导致「跳两下」 |
| 键盘收起 | `visualViewport` 恢复后不做任何补偿，直接让布局自然变高；若出现空白带，说明原生用了 `contentInset` 而非 `frame`，检查 `scrollView.contentInsetAdjustmentBehavior = .never` |
| 标题区聚焦 | 标题 `<textarea>` 聚焦时 `#title-block` 滚动到顶部（`scrollIntoView({ block: "nearest" })`），且正文不滚动 |

```ts
const vv = window.visualViewport!
let lastKeyInset = 0
vv.addEventListener("resize", () => {
  const keyInset = Math.max(0, window.innerHeight - vv.height)
  if (Math.abs(keyInset - lastKeyInset) < 8) return    // 忽略 1px 级抖动
  lastKeyInset = keyInset
  requestAnimationFrame(() => ensureCaretVisible(keyInset))
})

function ensureCaretVisible(keyInset: number) {
  const { head } = view.state.selection.main
  const coords = view.coordsAtPos(head)
  if (!coords) return
  const top = 8, bottom = window.innerHeight - keyInset - 8
  if (coords.top >= top && coords.bottom <= bottom) return
  view.dispatch({ effects: EditorView.scrollIntoView(head, { y: "center" }) })
  const after = view.scrollDOM.scrollTop
  setTimeout(() => { view.scrollDOM.scrollTop = after }, 120)   // 锁一次，防系统二次校正
}
```

#### 4.4.6 消除首屏白闪（与零闪烁主题的配合）

四件事必须同时做，缺一就会出现 1 帧白底：

1. `webView.isOpaque = false` + `backgroundColor = .clear`；
2. `webView.underPageBackgroundColor = UIColor(AppTheme.color(.bg))`（macOS `NSColor`）；
3. `loadFileURL` **之前**在 `WKUserContentController` 注入 `window.__BOOT_TOKENS__`（当前主题、字号、字重、明暗），`main.ts` 在 `new EditorView()` 之前同步 `applyTokens`；
4. `index.html` 的 `<html>` 上直接内联 `style="background: #FBFAF8"` 与 `class="no-anim"`，等首帧渲染后再由 JS 换成真实 token 并移除 `no-anim`。

原生侧在 WebView 加载完成前，用一个与背景同色的占位视图（`backgroundColor = AppTheme.color(.bg)`）盖住，`editor.ready` 到达后再淡出（0.1s）。这样即使 WebView 首帧稍慢，用户看到的也是同色渐变而不是白屏。

---

## 5. 原生与 H5 双向通信协议（JSBridge）

### 5.1 传输层选型

| 方向 | 机制 | 理由 |
|---|---|---|
| Web → Native | `window.webkit.messageHandlers.bridge.postMessage(envelope)` | 唯一稳定通道 |
| Web → Native（需回执） | `WKScriptMessageHandlerWithReply`（iOS 14+/macOS 11+） | 原生 `reply` 直接 resolve JS Promise，天然 RPC |
| Native → Web | `webView.callAsyncJavaScript(_:arguments:in:contentWorld:.page)` | **参数用 Swift 值安全序列化**，避免手拼 JSON 转义地狱；支持返回 Promise |
| Native → Web（高频、无回执） | 同上，但走 `contentWorld: .page` 的预注册函数 `window.__bridge.emit(env)` | 统一下沉到 JS 侧总线 |

```swift
enum BridgeWorld {
    // .page 是唯一正确选择：CM6 实例挂在 page world，isolated world 拿不到
    static let page = WKContentWorld.page
}
```

**为什么不用 isolated content world 做安全隔离**：编辑器内核与桥接必须共享同一个 JS 堆（要访问 `EditorView` 实例）。隔离 world 只适合注入「不可信页面的工具脚本」。本项目所有 H5 代码均随 App 打包、无远程加载，安全面可控。

### 5.2 信封结构（JSON Schema）

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "md.bridge.envelope.v1",
  "type": "object",
  "required": ["v", "type", "channel", "ts"],
  "additionalProperties": false,
  "properties": {
    "v":       { "type": "integer", "const": 1 },
    "type":    { "type": "string", "enum": ["request", "response", "event"] },
    "id":      { "type": "string", "pattern": "^[0-9a-f]{16}$",
                 "description": "request/response 必填；event 禁止出现" },
    "channel": { "type": "string", "pattern": "^[a-z]+(\\.[a-zA-Z]+)+$" },
    "ts":      { "type": "integer", "description": "Unix ms" },
    "payload": { "type": "object" },
    "error":   {
      "type": "object",
      "required": ["code", "message"],
      "properties": {
        "code":    { "type": "string", "enum": [
          "BAD_REQUEST", "UNKNOWN_CHANNEL", "NOT_READY", "TIMEOUT",
          "CONFLICT", "IO_ERROR", "PAYLOAD_TOO_LARGE", "INTERNAL" ] },
        "message": { "type": "string", "maxLength": 512 },
        "detail":  { "type": "object" }
      }
    }
  },
  "allOf": [
    { "if": { "properties": { "type": { "const": "request"  } } }, "then": { "required": ["id"] } },
    { "if": { "properties": { "type": { "const": "response" } } }, "then": { "required": ["id"] } }
  ]
}
```

约定：
- `id` 由发起方生成（16 位 hex），**响应的 `id` 必须回填请求的 `id`**。
- 请求超时默认 **3000ms**（`doc.load` 为 8000ms），超时后 JS 侧 reject 并记一条 `editor.error`。
- 单条消息 `payload` 序列化后 **≤ 2MB**；超过必须分片（`doc.load.chunk`，见 6.1）。
- 版本不匹配（`v != 1`）：双方立即拒绝，原生弹「编辑器组件版本不匹配」并上报。

### 5.3 Native → Web 接口表

| # | channel | type | payload | 语义 / 约束 |
|---|---|---|---|---|
| 1 | `doc.load` | request | `{ documentId, text, encoding, version, folds: FoldRange[], readOnly, restoreCursor?: {line, ch} }` | 整篇载入。**只在首次打开 / 进程恢复时使用**。`version` = Swift 侧 `contentRevision`，后续回传必须带回以便冲突判定 |
| 2 | `doc.patch` | request | `{ documentId, baseVersion, patches: [{from, to, insert}], reason: "remoteSync"\|"externalFile"\|"undo" }` | 增量替换（外部同步 / 文件写回）。**保留光标与撤销栈**；`patches` 按 `from` 升序，不重叠 |
| 3 | `theme.apply` | event | `{ mode: "diff"\|"full", tokens: Record<string,string>, colorScheme: "light"\|"dark", revision, presetID? }` | 唯一样式下发通道。`diff` 用于滑块拖动（JS 侧 rAF 合帧），`full` 用于切换预设/首次载入（Web 先清 `--md-` 前缀再整体写入，见 4.3.5）；单包 ≤ 16KB；Web 丢弃 `revision` 不大于已应用值的包 |
| 4 | `editor.command` | request | `{ command, args? }` | 见下方命令字典 |
| 5 | `editor.reveal` | request | `{ line, column?, select?: boolean, unfoldAncestors?: boolean }` | 大纲跳转。默认 `unfoldAncestors: true` |
| 6 | `editor.folds` | event | `{ folds: FoldRange[] }` | 全量恢复折叠（`⌘⌥←` 全折叠 / 打开文档时二次下发） |
| 7 | `editor.setReadOnly` | event | `{ readOnly: boolean }` | 阅读模式 |
| 8 | `editor.focus` | event | `{}` | 聚焦（原生点画布空白区时） |
| 9 | `viewport.update` | event | `{ keyboardInset, safeArea: {top,bottom,left,right}, width, height }` | 仅用于「光标避让」，不改布局 |
| 10 | `search.run` | request | `{ query, caseSensitive, regex, direction }` | 原生 `⌘F` 搜索框输入转发 |
| 11 | `clipboard.didWrite` | event | `{ ok }` | 原生剪贴板写完回执（用于 JS 侧显示「已复制」） |
| 12 | `title.set` | event | `{ title, source: "rename"\|"sync"\|"import" }` | 原生写入/外部变更标题后下发给画布内标题区。**H5 若正聚焦编辑该 `<textarea>` 则丢弃**，避免吞掉用户正在输入的内容 |

**`editor.command` 命令字典**（`command` 取值强约束，新增须改协议版本）：

| command | args | 行为 | 对应快捷键 |
|---|---|---|---|
| `heading` | `{ level: 1...6 \| 0 }` | 当前行设/取消标题（0 = 正文） | `⌘⌥1…6` |
| `bold` / `italic` / `strike` / `inlineCode` | `{}` | 包裹/取消包裹选区 | `⌘B` `⌘I` `⌘⇧X` `⌘E` |
| `link` | `{ url?: string }` | 有 URL 直接插入，无则回传 `link.request` 让原生弹输入框 | `⌘K` |
| `codeBlock` | `{ language?: string }` | 插入/包裹围栏；有选区则包裹并保留原缩进 | `⌘⇧K` |
| `taskList` | `{}` | 切换任务列表 | — |
| `table` | `{ rows: number, cols: number }` | 插入空表格骨架 | — |
| `table.op` | `{ op: "toggleHeader"\|"addRowAbove"\|"addRowBelow"\|"addColLeft"\|"addColRight"\|"deleteRow"\|"deleteCol" }` | 表格结构操作，见 2.6.3 / 4.2.4；**单事务执行**，光标按映射保留在原单元格；`toggleHeader` 即增删分隔行 | — |
| `quote` / `bulletList` / `orderedList` | `{}` | 块级切换 | — |
| `block.convert` | `{ to: "paragraph"\|"h1"…"h6"\|"quote"\|"bulletList"\|"taskList"\|"divider" }` | 块类型整体转换，走 4.2.7 的 `convertBlock`：剥旧前缀 → 加新前缀 → 映射光标，**单事务**；目标与当前一致时直接返回 `{ changed: false }` | — |
| `undo` / `redo` | `{}` | 历史 | `⌘Z` / `⌘⇧Z` |
| `indent` / `outdent` | `{}` | Tab / ⇧Tab | — |
| `fold` / `unfold` / `foldAll` / `unfoldAll` | `{ pos?: number }` | 折叠 | `⌃⌘←` 等 |
| `insertText` | `{ text, select?: [number, number] }` | 通用插入（emoji、模板） | — |
| `setFlags` | `{ showBadges?: boolean, hideMarkup?: boolean, spellCheck?: boolean, pinTitle?: boolean }` | 运行时切换编辑器渲染开关（2.8 设置中心 → 已打开画布即时生效）：写入 `EditorFlags` StateField → 重建装饰与 `#title-block` class；**不改文档、不进撤销栈**；未传的字段保持原值 | — |

### 5.4 Web → Native 接口表

| # | channel | type | payload | 触发 / 节流 |
|---|---|---|---|---|
| 1 | `editor.ready` | event | `{ engineVersion, protocolVersion, capabilities: ["livePreview","fold","codeHighlight",…], docId }` | WebView 初始化完成、可接受命令。**原生收到前所有下发命令排队** |
| 2 | `content.change` | event | `{ docId, baseVersion, patches: [{from,to,insert}], fullTextLength, crc32 }` | 用户输入。**300ms trailing 防抖**；`patches` 为 `ChangeSet` 压缩结果；单条 > 200KB 时改为 `{ needsFullText: true }`，由原生请求全量 |
| 3 | `content.commit` | event | `{ docId, baseVersion, text }` | 全量提交（失焦 / `⌘S` / 页面隐藏 / 进程即将回收）。**必达语义** |
| 4 | `selection.change` | event | `{ from, to, line, column, syntaxContext: { headingLevel, marks: string[], inCodeBlock, inTable, inQuote, listKind, paragraphFolded, canUndo, canRedo }, tableContext?: TableContext }` | 光标/选区。**60ms 节流**，`syntaxContext` 直接驱动底部工具栏 20 个按钮的高亮（见 2.3.3）；`marks ⊆ ["bold","italic","strike","inlineCode","link"]`；`tableContext` 仅在 `inTable` 时携带 |
| 5 | `outline.change` | event | `{ docId, nodes: OutlineNode[], truncated: boolean }` | 文档变化后 150ms 防抖；`truncated=true`（>2000 标题）时节点仅到 3 级 |
| 6 | `fold.change` | event | `{ docId, folds: FoldRange[] }` | 用户折叠动作后 300ms 防抖，全量折叠集（数量小，全量更简单可靠） |
| 7 | `codeblock.copy` | request | `{ text, language }` | 点复制按钮。原生写 `UIPasteboard`/`NSPasteboard` → `Haptic` + Toast → resolve |
| 8 | `link.open` | request | `{ href, kind: "external"\|"anchor"\|"file" }` | 点链接。外部链接走 `openURL` 前必须校验 scheme 白名单（`http` `https` `mailto`）；`file` 一律拒绝 |
| 9 | `image.request` | request | `{ mime, base64, width, height }` | 粘贴图片（V1.1）。原生存 `Attachments/` 并返回相对路径 |
| 10 | `metrics.change` | event | `{ words, chars, lines, readingMinutes, cursorLine }` | 800ms 节流，驱动统计面板 |
| 11 | `metrics.request` | request | `{}` | 原生主动要一次统计（切到统计页时） |
| 12 | `bridge.log` | event | `{ level, message, detail? }` | 诊断。生产环境仅 `warn`/`error` 上报 |
| 13 | `editor.error` | event | `{ code, message, stack? }` | 内核异常。原生记录并提示「编辑器需要重新加载」 |
| 14 | `editor.didFocus` / `editor.didBlur` | event | `{}` | 焦点事件，原生用于切换菜单可用性 |
| 15 | `scroll.change` | event | `{ offsetY, maxOffsetY, atTop, firstVisibleLine }` | 正文滚动。**100ms 节流 + 首尾各补一帧**；驱动画布内标题区的视差/收缩淡出（2.6.1）与顶部栏标题接力。`atTop` 用于零延迟复位 |
| 16 | `gutter.tableMenu` | request | `{ anchor: {x,y,w,h}, context: TableContext }` | 点表格边槽图标。原生据此定位并弹 **Popover**（`NSPopover` / `UIPopoverPresentationController`），返回 `{ presented: true }`；选择项回传走 `editor.command` 的 `table.op` |
| 17 | `title.change` | event | `{ title, length }` | 画布内标题区输入。**120ms 防抖**；IME 合成期不发（`compositionend` 后 300ms 补发）；原生写入 `doc.title` 但不 `save()`，`updatedAt` 仅提交时更新 |
| 18 | `gutter.blockMenu` | request | `{ anchor: {x,y,w,h}, context: { kind, level, canConvert, lineEmpty } }` | 点标题行 `H` 徽标。原生据此弹**块类型 Popover**，当前 `kind` 项打勾、`lineEmpty=false` 时「分隔线」置灰；选择后回传 `editor.command` 的 `block.convert`。返回 `{ presented: true }`；ESC 关闭返回 `{ presented: false }` |
| 19 | `theme.applied` | event | `{ revision, ok, appliedCount, durationMs, error? }` | 样式应用回执。**不含任何样式值**（保持单向真相）。原生 200ms 未收到则重试一次；`ok=false` 回退上一版快照并在工具栏亮「主题未同步」圆点 |

**内容回传的两级策略（重要）**：

```
用户按键
  └─ CM6 updateListener → ChangeSet
       ├─ 每 300ms（trailing）：content.change（增量 patches，体积通常 < 2KB）
       ├─ 失焦 / ⌘S / visibilitychange：content.commit（全量，必达）
       └─ 每次保存成功后：原生更新 lastSyncedRevision 与 merge-base
```

原生侧应用 patch 时**必须校验版本**：`baseVersion != doc.contentRevision` 表示期间有外部写入（同步 / 另一窗口），此时**不应用 patch**，改为请求 `content.commit` 全量并走三方合并。这条规则是「多窗口编辑同一文档不互相覆盖」的唯一保障。

### 5.5 Swift 侧实现

```swift
import WebKit

enum BridgeError: Error { case notReady, timeout, payloadTooLarge, unknownChannel }

@MainActor
final class JSBridge: NSObject, WKScriptMessageHandlerWithReply {
    static let channelName = "bridge"
    /// 注入的会话：由 `EditorHost.bind(_:)` 设置。弱引用，避免 WebView ↔ Session 循环持有
    weak var session: EditorSession?
    private weak var webView: WKWebView?
    private var isReady = false
    private var queue: [Envelope] = []            // ready 前排队的下发命令
    private var pending: [String: CheckedContinuation<Any?, Error>] = [:]
    private let encoder = JSONEncoder()

    struct Envelope: Codable {
        var v = 1
        var type: String                          // request / response / event
        var id: String?
        var channel: String
        var ts: Int = Int(Date().timeIntervalSince1970 * 1000)
        var payload: [String: AnyCodable]?
        var error: BridgeFailure?
    }

    func attach(_ webView: WKWebView) {
        self.webView = webView
        webView.configuration.userContentController.addScriptMessageHandler(
            self, contentWorld: .page, name: Self.channelName)
    }

    // MARK: Native → Web

    @discardableResult
    func send(_ channel: String, payload: [String: Any], expectsReply: Bool = false) async throws -> Any? {
        let env: [String: Any] = [
            "v": 1,
            "type": expectsReply ? "request" : "event",
            "id": expectsReply ? Self.makeID() : NSNull(),
            "channel": channel,
            "ts": Int(Date().timeIntervalSince1970 * 1000),
            "payload": payload
        ].compactMapValues { $0 is NSNull ? nil : $0 }

        guard isReady || channel == "theme.apply" else {     // theme 允许在 ready 前下发（首帧前注入另走 UserScript）
            queue.append(try decode(env))
            return nil
        }
        return try await callAsync(env, expectsReply: expectsReply)
    }

    private func callAsync(_ env: [String: Any], expectsReply: Bool) async throws -> Any? {
        guard let webView else { throw BridgeError.notReady }
        // 用 callAsyncJavaScript 而非字符串拼接：Swift 值 → JS 值的序列化由 WebKit 负责
        let script = expectsReply ? "return await window.__bridge.handle(env)"
                                  : "window.__bridge.handle(env); return null;"
        let result = try await webView.callAsyncJavaScript(
            script,
            arguments: ["env": env],
            in: nil,
            contentWorld: .page)
        return result
    }

    // MARK: Web → Native（WKScriptMessageHandlerWithReply）

    func handle(_ message: WKScriptMessage) async -> (Any?, String?) {
        guard let dict = message.body as? [String: Any],
              let env = try? decode(dict) else { return (nil, "BAD_REQUEST") }

        switch env.type {
        case "event":
            await route(event: env)
            return (["ok": true], nil)

        case "request":
            do {
                let value = try await route(request: env)
                return (value, nil)
            } catch {
                return (nil, (error as? BridgeError).map(String.init(describing:)) ?? "INTERNAL")
            }

        case "response":
            // Web 侧作为 server 回包（如 link.request 的输入结果）
            if let id = env.id, let c = pending.removeValue(forKey: id) {
                c.resume(returning: env.payload)
            }
            return (["ok": true], nil)

        default:
            return (nil, "BAD_REQUEST")
        }
    }

    // MARK: 路由（v1.1：全部落到 EditorSession，禁止在此直接改 ModelContext）

    private func route(event env: Envelope) async {
        switch env.channel {
        case "editor.ready":     isReady = true; flushQueue()
        case "content.change":   session?.handleContentChange(env.payload)
        case "content.commit":   session?.handleContentCommit(env.payload)
        case "selection.change": session?.handleSelectionChange(env.payload)
        case "outline.change":   session?.handleOutlineChange(env.payload)
        case "fold.change":      session?.handleFoldChange(env.payload)
        case "metrics.change":   session?.handleMetricsChange(env.payload)
        case "scroll.change":    session?.handleScrollChange(env.payload)
        case "title.change":     session?.handleTitleChange(env.payload)
        case "theme.applied":    session?.handleThemeApplied(env.payload)
        case "editor.didFocus":  session?.handleFocusChange(true)
        case "editor.didBlur":   session?.handleFocusChange(false)
        default: break
        }
    }

    private func route(request env: Envelope) async throws -> Any? {
        switch env.channel {
        case "codeblock.copy":   return try session?.handleCodeCopy(env.payload)
        case "link.open":        return try session?.handleLinkOpen(env.payload)
        case "gutter.tableMenu": return await session?.presentTableMenu(env.payload)
        case "gutter.blockMenu": return await session?.presentBlockMenu(env.payload)
        default: throw BridgeError.unknownChannel
        }
    }
}
```

> `AnyCodable`、`decode(_:)` 等样板代码略。要点：**所有 Web→Native 的 request 都走 `WKScriptMessageHandlerWithReply`**，JS 侧拿到的是 Promise；`reply` 的第二个参数为 `nil` 表示成功，返回字符串即错误码。

### 5.6 TS 侧实现

```ts
// src/bridge/protocol.ts
export const CHANNELS = {
  // native -> web
  docLoad: "doc.load",
  docPatch: "doc.patch",
  themeApply: "theme.apply",
  command: "editor.command",
  reveal: "editor.reveal",
  folds: "editor.folds",
  setReadOnly: "editor.setReadOnly",
  viewport: "viewport.update",
  search: "search.run",
  // web -> native
  ready: "editor.ready",
  contentChange: "content.change",
  contentCommit: "content.commit",
  selectionChange: "selection.change",
  outlineChange: "outline.change",
  foldChange: "fold.change",
  codeCopy: "codeblock.copy",
  linkOpen: "link.open",
  metricsChange: "metrics.change",
  error: "editor.error",
  didFocus: "editor.didFocus",
  didBlur: "editor.didBlur",
} as const

export type Channel = (typeof CHANNELS)[keyof typeof CHANNELS]
```

```ts
// src/bridge/native.ts
interface Envelope<T = unknown> {
  v: 1
  type: "request" | "response" | "event"
  id?: string
  channel: Channel | string
  ts: number
  payload?: T
  error?: { code: string; message: string; detail?: unknown }
}

type Handler = (payload: any) => unknown | Promise<unknown>

const handlers = new Map<string, Handler>()

/** 未完成的请求：id → 结算器 + 超时定时器 */
interface Pending {
  resolve: (v: any) => void
  reject: (e: Error) => void
  timer: number
}
const outstanding = new Map<string, Pending>()

/** 统一收口：reply Promise 与 response 信封两条路径都走这里，保证「只结算一次」 */
function settle(
  id: string,
  r: { value?: unknown; payload?: unknown; ok?: boolean; error?: { code: string; message?: string } },
) {
  const p = outstanding.get(id)
  if (!p) return                       // 超时后迟到的回包：静默丢弃，不产生未捕获的 rejection
  clearTimeout(p.timer)
  outstanding.delete(id)
  if (r.error) p.reject(new Error(r.error.code || "INTERNAL"))
  else p.resolve(r.value ?? r.payload)
}

function makeId(): string {
  const b = new Uint8Array(8)
  crypto.getRandomValues(b)
  return Array.from(b, x => x.toString(16).padStart(2, "0")).join("")
}

const nativeHandler = (window as any).webkit?.messageHandlers?.bridge

/** Web -> Native：事件（无回执） */
export function post(channel: string, payload?: unknown) {
  nativeHandler?.postMessage({ v: 1, type: "event", channel, ts: Date.now(), payload })
}

/** Web -> Native：请求（Promise）。依赖 WKScriptMessageHandlerWithReply；默认 3000ms 超时（5.2） */
export function request<T = unknown>(channel: string, payload?: unknown, timeout = 3000): Promise<T> {
  if (!nativeHandler) {
    // 浏览器内调试模式：走 mock，便于 Playwright 单测
    return Promise.resolve(mockNative(channel, payload)) as Promise<T>
  }
  const env: Envelope = { v: 1, type: "request", id: makeId(), channel, ts: Date.now(), payload }

  return new Promise<T>((resolve, reject) => {
    // ① 先登记再发送：reply 可能在同一个 microtask 内返回，晚一步登记就会丢包
    const timer = window.setTimeout(() => {
      outstanding.delete(env.id!)
      reject(new Error("TIMEOUT"))       // 与附录 A 的 TIMEOUT 对齐；原生侧同样是 3000ms
    }, timeout)
    outstanding.set(env.id!, { resolve, reject, timer })

    // ② WebKit 的 postMessage(env) 返回 Promise<reply>；response 信封是备用通道，两条路先到先得
    const reply = nativeHandler.postMessage(env) as Promise<any> | undefined
    reply?.then(
      (r: any) => settle(env.id!, r?.errorCode
        ? { error: { code: r.errorCode } }
        : { ok: r?.ok, value: r?.value }),
      (e: any) => settle(env.id!, { error: { code: "INTERNAL", message: String(e) } }),
    )
  })
}

/** Native -> Web：统一入口，由原生 callAsyncJavaScript 调用 */
;(window as any).__bridge = {
  async handle(env: Envelope) {
    if (env.v !== 1) throw new Error("PROTOCOL_MISMATCH")

    if (env.type === "response") {
      settle(env.id!, env)              // 与 reply Promise 共用收口，重复回包只生效一次
      return null
    }

    const h = handlers.get(env.channel)
    if (!h) throw new Error("UNKNOWN_CHANNEL")
    return await h(env.payload)
  },
}

export function on(channel: string, handler: Handler) {
  handlers.set(channel, handler)
}
```

### 5.7 关键时序

**打开文档 → 首次可编辑**

```
Swift                                  Web
  │  create WKWebView + UserScript(BOOT_TOKENS)
  │  loadFileURL(index.html)
  │ ───────────────────────────────────►│  main.ts 启动
  │                                     │  applyTokens(BOOT_TOKENS)   ← 首帧前
  │                                     │  new EditorState(empty)
  │                                     │  new EditorView
  │◄───────── editor.ready ─────────────│  (engineVersion, capabilities)
  │  send(doc.load)  —— 队列立即 flush   │
  │────────────────────────────────────►│  dispatch(replaceWholeDoc)
  │                                     │  applyFolds() + restoreCursor()
  │                                     │  buildOutline() → outline.change
  │◄───────── outline.change ───────────│
  │◄───────── selection.change ─────────│
  │  isReady = true                     │  可编辑
```

**输入 → 保存（含多窗口冲突防护）**

```
用户按键
 → CM6 transaction
 → updateListener(timer 300ms trailing)
 → content.change { baseVersion: 42, patches }
 → Swift: guard baseVersion == doc.contentRevision (42)
        ├─ 相等：应用 patch → doc.contentRevision = 43 → debounce 500ms 保存 SwiftData
        └─ 不等（另一窗口/同步已写入 43）：
              send(doc.patch) 反向下发对端变更
              同时 request content.commit 取全量 → 三方合并 → 落库
```

---

## 6. 性能优化、离线可用性与边界处理

### 6.1 万行大文件

| 指标 | 目标 | 手段 |
|---|---|---|
| 打开 1 万行 / 400KB | < 800ms 到可编辑 | `loadFileURL` + UserScript 预置 token + `doc.load` 分片（>2MB 时按 512KB 分片，`doc.load.chunk` + `doc.load.end`） |
| 输入延迟 | < 16ms（P95） | 装饰只在 `viewport` 内构建；`WidgetType.eq` 必实现；`syntaxTree` 遍历用 `node.to <= viewport.to` 提前剪枝 |
| 滚动帧率 | ≥ 55fps | 禁用 `backdrop-filter` 于滚动容器；`will-change` 只加在代码块头部；长代码块 `content-visibility: auto` |
| 内存 | < 250MB（1 万行文档 × 2 窗口） | 关闭时主动 `webView.loadHTMLString("")` + 从 Session 解绑，避免 WKWebView 常驻 |
| 保存 | 500ms 内落盘 | 增量 patch 进内存模型；全量写 SwiftData 500ms 防抖；`externalStorage` 写入放到 `Task.detached`（注意 ModelContext 需 `@MainActor` 的 context，因此只在 context 上改属性，文件 IO 由 SwiftData 内部处理） |

**装饰成本的三条硬规则**：
1. 任何 `ViewPlugin` 的 `update` 中，`docChanged || viewportChanged || selectionSet` 之外**禁止**重建 decoration。
2. 单次构建的 decoration 数量上限 5000，超出时只处理「光标附近 ±200 行 + 当前 viewport」。
3. 严禁在 `update` 里读取 `getBoundingClientRect()`（触发布局）。

### 6.2 WebView 进程回收恢复

WKWebView 在内存压力下会杀掉 content process，表现为**白屏但无 crash 日志**。

```swift
extension EditorHost: WKNavigationDelegate {
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        // 1. 立即把最后已知文本标记为 dirty，禁止在恢复前用旧缓存覆盖
        session.markRecovering()
        // 2. 重建 WebView（不要 reload，被杀的进程 reload 也可能白屏）
        let fresh = makeEditorWebView()
        replaceWebView(with: fresh)
        // 3. 重新走 doc.load：文本来源优先级
        //    a. session.latestText（内存，最可信）
        //    b. repo.readBody(doc)（SwiftData）
        //    c. 磁盘 merge-base 快照（兜底）
        // 折叠：直接用 [FoldRange]（与 3.2.2 同构），不要压成"反转的 stableID 列表"
        pendingRestore = RestorePlan(text: session.latestText,
                                     cursor: session.lastSelection,
                                     folds: doc.folds)          // [FoldRange]：stableID + headingLevel + isFolded
        // 4. 恢复后向用户提示一次（Toast，不打断）："编辑器已恢复"
    }
}
```

**`folds` 的传递与恢复（v1.1.1 明确）**：`RestorePlan.folds` 直接取 `doc.folds`（`[FoldRange]`），在重建后的 `doc.load` 里以 `folds: FoldRange[]` 原样下发（5.3 #1）。H5 侧用当前标题索引把 `stableID` 重建为位置，再对命中项 dispatch `foldEffect`；未命中项静默丢弃（4.2.2）。**禁止**在 Swift 侧把折叠状态压成 `reversedStableIDs` 之类的自定义结构——它与 `FoldRange.headingLevel` / `isFolded` 会形成两套真相，且标题改名后无法按层级兜底。

**必须同时做的三道防线**：
1. **失焦即 commit**：`editor.didBlur` 与 `scenePhase != .active` 时强制 `content.commit` 全量，保证 `latestText` 永远不落后于用户最后输入。
2. **周期性快照**：每 30s 把 `latestText` 写到 `Caches/autosave/<docID>.md`（原子写），最多保留 3 份。
3. **首启恢复检测**：启动时若发现 `autosave` 快照比 SwiftData 内容新（`crc32` 不同且 mtime 更晚），提示「发现未保存的恢复副本」，用户确认后合并。**禁止自动覆盖**。

### 6.3 深浅色切换同步

| 层 | 动作 |
|---|---|
| 系统外观变化 | `traitCollectionDidChange` / `viewDidChangeEffectiveAppearance` → `AppearanceCenter.recompute()` |
| 原生 UI | SwiftUI `Color` 用 `.init(uiColor:)/.init(nsColor:)` 动态色，或直接用 token 派生的 `Color`；**不允许**写死 hex |
| H5 | `theme.apply` 下发新 token + `colorScheme`；CSS 层 `:root[data-theme]` 立即生效 |
| 同步时序 | 用户在控制中心切换外观 → 原生与 Web 各自由系统通知驱动，**手工保证同帧**：原生在 `traitCollectionDidChange` 中先算 snapshot，再在同一 `CATransaction` 内更新 SwiftUI 与下发 Web（Web 侧 `applyTokens` 用 rAF 合帧，可能晚 1 帧——可接受，但必须保证 `webView.underPageBackgroundColor` 同步改，否则那一帧露白边） |
| 禁止 | 用 `prefers-color-scheme` 单独驱动 Web（会与原生 `themeMode=light` 强制亮色冲突）。**`data-theme` 属性是唯一开关**，`prefers-color-scheme` 仅用于 `data-theme="system"` 时的媒体查询兜底 |

### 6.4 边界与异常清单

| 场景 | 处理 |
|---|---|
| BOM / UTF-16 / GB18030 文件 | `TextDecoder` 探测：BOM 优先，否则 UTF-8 严格解码失败时回退 GB18030（`TextDecoder('gb18030')`，WebKit 支持）；导入后统一转 UTF-8 保存，原编码记入 `externalRef` 注释 |
| CRLF / 混合行尾 | 载入时统一 `\r\n\|\r → \n`；导出时按 `externalRef` 原行尾还原（默认 `\n`） |
| 文件末尾无换行 | 保存时补一个 `\n`（Git 友好），且记录 `hadTrailingNewline` 以还原 |
| 超长单行（>50 万字符，如压缩后的 JSON） | 警告并建议关闭 Live Preview（`hideMarkup=false`）；CM6 `lineWrapping` 会带来布局成本 |
| 超大文档（>5MB） | 拒绝在编辑器打开，提供「只读预览（分页渲染）」；或提示拆分 |
| Markdown 中的 HTML 块 | V1 **不渲染**（安全 + 样式失控），显示为等宽文本；V1.2 引入白名单净化（复用 DOMPurify 策略）后再开 |
| 图片相对路径 | 渲染时把 `![](img/a.png)` 重写为 App 内部 `md-asset://` scheme，由 `WKURLSchemeHandler` 提供，禁止 `file://` 直通（会越权读盘） |
| 链接点开 | 白名单 `http/https/mailto`；`javascript:` `file:` `data:` 一律拒绝 |
| 循环引用 / 同名标题 | `stableID` 含 occurrenceIndex，天然区分 |
| 空文档 / 仅标题 | 大纲返回空数组，折叠集为空，不报错 |
| 撤销跨同步 | 外部 `doc.patch` 进入时用 `Transaction.addToHistory.of(false)`，**不污染用户撤销栈** |
| 时区/时钟漂移 | 冲突比较用 `contentRevision` 而非纯时间戳；时间戳仅作 tie-break |
| CloudKit 未登录 | `CKAccountStatus` 检查，降级本地模式并在设置页常驻提示；**不得**因此阻断编辑 |
| 磁盘满 | 保存失败 → 保留内存副本 + 顶部红条「无法保存（空间不足）」+ 重试按钮，**绝不清空编辑器** |

---

## 7. 研发里程碑与任务拆解

人力假设：iOS/macOS 2 人、前端 1 人、设计 1 人、QA 1 人（兼职）。周期 14 周（V1.0）。

### M0 · 技术验证 Spike（第 1–2 周，必须先做，失败即改方案）

| # | 验证项 | 通过标准 | 风险 |
|---|---|---|---|
| T0.1 | CM6 在本机 WKWebView 冷启动 | iPhone 13 / iPad Air 4 / iMac 2019 上，`loadFileURL` → `editor.ready` **≤ 400ms**（Release，预热后 ≤ 250ms） | 高 |
| T0.2 | 1 万行文档输入延迟 | Safari Web Inspector Timeline：输入到下一帧 ≤ 16ms（P95），滚动 ≥ 55fps | 高 |
| T0.3 | iOS 底部工具栏最终形态 | 实测 WKWebView 是否自带系统表单辅助条；若自带，确认"两条并存"时视口不抖动、工具栏不与键盘脱节、`keyboardLayoutGuide` 动画无残影 | **最高（可能影响交互设计）** |
| T0.4 | `callAsyncJavaScript` 双向吞吐 | `content.change` 300ms 一次 × 10 分钟，无内存增长、无消息丢失 | 中 |
| T0.5 | SwiftData + CloudKit 双设备并发写正文；`ThemeColorSet` 内嵌 Codable 结构体序列化 | 冲突后三方合并成功，无内容丢失；record 未超 1MB；`ThemeSyntaxColors` / `ThemeTypography` 内嵌字段 round-trip 无 warning（若仍报 unsupported，按 1.3 的具名结构体替换，不迁移数据） | 高 |
| T0.6 | 外部 `.md` 书签 + `NSFileCoordinator` 写回 | iOS/macOS 均能写回且不触发 iCloud 冲突副本 | 中 |
| T0.7 | 零闪烁主题切换 | 120ms 内连续切换亮/暗 20 次，录屏逐帧检查无白闪、无滚动跳动 | 中 |
| T0.8 | 切库与拖拽落库时延 | 切库（1000 文稿）到树可交互 ≤ 100ms；拖拽落库到两侧树刷新 ≤ 150ms | 中 |
| T0.9 | Gutter 基线对齐 | 折行标题（3 行）/ 空节 / 表格首行三种情况下，徽标与图标左缘 x 一致（≤ 1px），徽标贴首行基线；扩域不吞正文点击 | 中 |
| T0.10 | 中文 IME 合成稳定性 | 拼音连续输入 30 字 + 候选切换 + 回删，正文零丢字、装饰零抖动；标题区同样通过 | 高 |

> **M0 的出口**：T0.1/T0.2/T0.3/T0.5 必须全部通过，否则回到 ADR 评审（可能的回退方案：编辑内核换原生 `NSTextView` + 自研 Markdown 装饰层，成本 +6 周）。

### M1 · H5 编辑器内核（第 3–6 周，前端主导）

| 任务 | 产出 | 验收 |
|---|---|---|
| M1.1 工程与构建 | Vite + TS + dist 打包脚本，产物 ≤ 3 文件 / gzip ≤ 450KB | CI 产出体积门禁 |
| M1.2 基础编辑 | 高亮、行号（默认关）、查找、撤销、Tab 缩进 | Playwright 用例 30+ |
| M1.3 Live Preview | 标题/粗斜体/行内代码/链接/分隔线/任务列表 | 逐语法金标截图比对（视觉回归） |
| M1.4 折叠 | `foldService` + 意图态 + 恢复 | 编辑后折叠不错位（插入 200 行用例） |
| M1.5 代码块 | 语言标签、复制、12 种语言高亮、吸顶头 | 复制内容与原文逐字节一致 |
| M1.6 大纲 | 树构建、防抖派发、id 稳定性 | 1000 标题文档下 < 30ms |
| M1.7 token 引擎 | CSS 变量全量/清空重写、diff 下发、rAF 合帧、`theme.applied` 回执、载荷校验（键名/颜色/字体族注入） | 20 次连切预设无闪烁、无残留旧键；连续拖动字号 60 次仅产生 ≤ 60 帧写入且最终值正确 |
| M1.8 JSBridge | 双向、超时、队列、错误码 | 契约测试（见 M4） |
| M1.9 Gutter 布局与徽标 | 56/44px 槽、H1–H6 徽标 + 折叠箭头（空节占位不移位）、点徽标弹 `gutter.blockMenu`、双击折叠、⌥点击选中整节 | 折行标题下徽标贴首行；扩域不挡正文点击；Popover 定位不超出窗口 |
| M1.10 表格边槽与结构操作 | `TableContext` 解析（含 `hasHeader`）、图标锚定首行、`table.op` 七种操作单事务执行、`TableLoose` 无表头兜底渲染 | 增删行列各 1 次 `⌘Z` 完整撤销；`toggleHeader` 增删分隔行后视觉/导出均正确；1 列、仅 1 数据行时正确置灰 |
| M1.11 滚动回传 | `scroll.change` 100ms 节流 + 首尾补帧 | 快速滚到顶/底无丢帧，标题接力不双显 |
| M1.12 标题区与 IME | `<textarea>` 标题区、120ms 防抖 `title.change`、`title.set` 反向更新、滚动视差淡出；`compositionstart/end` 闸门 | 拼音输入 30 字不丢字、不抖动；标题与树节点同步 ≤ 16ms；滚动回顶无「双标题」 |
| M1.13 块类型转换 | `blockContextAt` / `convertBlock`、原生块类型 Popover（段落 / H1–H6 打勾 / 引用 / 无序 / 任务 / 分隔线）、前缀剥净再应用、光标映射、标题降级清理折叠锚 | 12 种转换两两互转 144 组用例：转后行首无残留 `# > -` 垃圾字符、行内格式逐字节不变、`⌘Z` 一次回退；H2→H3 折叠状态不丢 |

### M2 · 原生数据层（第 4–8 周，Swift 主导，与 M1 并行）

| 任务 | 产出 | 验收 |
|---|---|---|
| M2.1 模型与迁移 | 7 个 `@Model`（Library / Folder / Document / Tag / ThemePreset / EditorAppearanceConfig / AppSettings）+ `VersionedSchema` 骨架；`ThemeColorSet` 新增角色时靠默认值向后兼容 | 冷启动 migration 无警告；旧版 `.mdtheme`（缺 syntax/status 角色）导入不崩；`ThemeSyntaxColors` 具名结构体 round-trip 通过 |
| M2.2 仓储层 | 唯一写入路径、派生字段、外置阈值 | 单测覆盖 90%+ |
| M2.3 CloudKit | 容器、事件监听、冲突合并、base 快照 | 双设备并发 50 次无丢内容 |
| M2.4 外部文件 | 导入（拷贝/链接）、写回、冲突询问 | 与 Obsidian/VS Code 同时编辑不撕裂 |
| M2.5 会话与广播 | `EditorSession`、`AppearanceCenter`、多窗口共享 | 3 窗口同时编辑，无互相覆盖 |
| M2.6 导入导出 | 单/批量、编码处理、文件名清洗 | 100 个真实 .md 样本回环无损 |
| M2.7 库存储后端 | `LibraryStorageKind` / 云同步模式、`LibraryEditorSheet` 三步向导、`FileIndexer`（本地 FSEvents + iCloud NSMetadataQuery）、`FileLibraryService` 协调读写、`LibraryStatusCenter`、跨类型 `ContentTransferService` | 10,000 文件首次索引 < 3s；外部改文件后 2s 内树与画布提示；书签失效降级为只读且可重新授权；跨类型移动 200 篇逐一校验 hash 无丢失 |

### M3 · 三端 UI（第 6–11 周）

| 任务 | 验收 |
|---|---|
| M3.1 iMac 三栏 + 快捷键全链路（§2.2.2） | 全部快捷键可达、无双触发；窗口 1024×640 不错版；`⌘0` 整体收放侧边栏 | 
| M3.2 iPad 四档断点 + 底部原生工具栏（§2.2.3 / §2.3） | A→B→C→D 断点连续缩放无闪烁、无状态丢失；键盘收起/弹出编辑区不跳 |
| M3.3 iPhone 三层导航栈 + 底部弹窗（§2.2.4 / §2.3.1） | 库→树→文稿 返回链正确、树滚动位置恢复；顶栏自动淡出；sheet 拖动时字号实时变更 |
| M3.4 大纲 / 统计面板（§2.2.2 / §2.6.2） | 点击跳转且自动展开祖先；当前行高亮跟随 |
| M3.5 外观与主题面板三端形态（§2.5.4–2.5.8） | 主题卡片 / 配色 / 排版 / 高级四区；原生 UI 与 H5 同源；`.mdtheme` 导入导出；对比度警告；同一主题三端截图 diff 在 1pt / 色差 ΔE ≤ 2 内；导入缺字段的旧主题不崩；改 `uiScale` 只影响原生、改 `editorSize` 只影响画布 |
| M3.6 双层侧边栏 A/B 区（§2.2.1） | A 区三档宽度（64/72/76）正确；切库 180ms 过渡无闪烁、快速连点不排队；每库滚动/展开状态独立恢复 |
| M3.7 节点「更多操作」菜单（§2.2.5） | 三类节点 `…` 唤起（hover / 长按 500ms / 右键 / `⇧F10`）、14 个菜单项全部落地、`MovePickerSheet` 环检测、重命名三处同步、删除统一软删 + 5s 撤销；长按与拖拽不误触（位移 8pt 判定）；菜单开着删行不崩溃；跨库移动后树自动展开并定位；非空库移除必须输入库名才能确认 |
| M3.8 文档树交互与拖拽（§2.2.1） | 重命名 inline、回收站；before/after/into 三区判定准确率 100%（20 组用例）；跨库拖拽与非法放置（环、超深）均有正确反馈 |
| M3.9 设置中心（§2.8） | 三端入口与四组页签；外观项复用 2.5 面板、行为项经 `setFlags` 即时生效并写 `AppSettings`；iMac `⌘,` 640pt 窗口不错版、`scenePhase` 切换不丢改动 |
| M3.10 搜索与回收站（§2.9 / §2.10） | `⌘F` 自动展开祖先并定位；`⌘⇧O` 1,000 篇 ≤ 150ms 且跨库跳转定位；回收站恢复 / 降级恢复 / 清空（输入确认）全通过，文件库不删磁盘文件 |

### M4 · 集成、性能与发布（第 11–14 周）

| 任务 | 验收 |
|---|---|
| M4.1 协议契约测试 | 每条 channel 的请求/响应/错误码有自动化用例；版本不匹配有兜底 |
| M4.2 性能基准 | 建立 5 档文档（1KB/50KB/400KB/2MB/5MB）基准表，回归不得超过基线 10% |
| M4.3 崩溃与恢复 | 注入 `webContentProcessDidTerminate`，恢复成功率 100%，文本零丢失 |
| M4.4 无障碍 | 全部按钮 `accessibilityLabel`；Dynamic Type 下原生 UI 不裁切（H5 内字号由设置控制，不用 Dynamic Type） |
| M4.5 真机矩阵 | iPhone SE3/15/16 Pro Max、iPad Air、iMac 2019、MacBook Air M1 |
| M4.6 TestFlight / 公证 | macOS 公证通过、iOS 归档通过、App Store 隐私清单（无数据收集） |

### 验收标准（Definition of Done）

1. **功能**：MVP 清单 100% 通过；无 P0/P1 缺陷；P2 ≤ 10 且均有 owner。
2. **性能**：上述 6.1 全部指标达标（真机实测，非模拟器）。
3. **一致性**：三端同一文档同一样式配置下，截图 diff 在「字体渲染亚像素」容忍范围内一致（正文行宽、标题比例、代码块内边距三项误差 ≤ 1pt）；Gutter 内 H 徽标与表格图标的左缘 x 坐标差 ≤ 1px。
4. **数据安全**：50 次双设备并发编辑、10 次强制杀进程、5 次磁盘满模拟，**零内容丢失**。
5. **协议**：所有 channel 有文档、有类型、有测试；破坏性变更走 `v:2`。
6. **命名与标题**：标题改名后，文件树行、窗口标题、工具栏标题在同一帧（≤ 16ms）完成更新；非法字符与重名后缀规则各有单测。
7. **表格操作**：七种结构操作（含 `toggleHeader`）在「1 列 / 仅 1 数据行 / 单元格内含 `|` / 行列含行内代码 / 无表头表格」五类边界下均有正确启用态与结果，且单次 `⌘Z` 可完整回退。
8. **中文输入**：拼音连续输入 30 字、含候选词切换与回删，零丢字、零错位；合成期工具栏高亮不闪烁；标题区同样达标。
9. **块类型转换**：H 徽标 Popover 中 12 种目标类型（段落 / H1–H6 / 引用 / 无序 / 任务 / 分隔线）从任意源类型转换，行首无残留标记、行内格式不变、光标不跳到行首或行尾；标题降级后折叠锚点被正确清理，重新升级不会"复活"旧折叠。
10. **节点菜单**：库/文件夹/文稿三类节点的 `…` 菜单项与启用态 100% 符合 2.2.5；删除一律软删且 5s 撤销可达；菜单在 macOS hover、iPad 长按、iPhone 常显三种入口下行为一致，且都不会误改当前选中项。
11. **外观一致性**：同一 `ThemeSnapshot` 下，原生侧边栏/顶栏/工具栏与 H5 画布的 canvas、surface、text、accent 四组颜色逐像素取样一致（ΔE ≤ 2）；切换预设无旧令牌残留、无白闪；`.mdtheme` 导出→导入回环后令牌集合完全相等。
12. **存储后端**：四种形态均可创建、打开、编辑、跨库迁移；文件支撑库的磁盘改动 2s 内反映到树，App 内保存 1s 内落盘且内容与编辑器逐字节一致；书签失效时进入只读并可一键恢复；同一库不会出现两套真相（`externalRef` 与 `relativePath` 互斥校验有单测）。
13. **一键生成主题**：改颜色 / 字体 / 字号后点「生成为新主题」，自动补全配套明暗色且对比度达标（`textPrimary` ≥ 7:1、`textSecondary` ≥ 4.5:1）；重开 App 与跨设备同步后自定义主题完整保留，原生界面与 H5 编辑区零色差（ΔE ≤ 2）；`[还原]` 与失败回滚均能回到落库前状态。
14. **全局与文稿内搜索**：`⌘F` 可自动展开被折叠章节并定位匹配项、计数准确；`⌘⇧O` 在 1,000 篇文稿规模下响应 ≤ 150ms，点击结果能跨库跳转并定位正文首个命中行。
15. **回收站闭环**：软删除超过 5s 撤销窗口后，可在「最近删除」中找到并完整恢复文稿、文件夹或整库；原父文件夹不存在时自动降级恢复至库根目录并提示，无孤儿数据；彻底删除与清空回收站不影响文件支撑库的磁盘 `.md`。

---

## 附录 A · 错误码

| code | 含义 | 处理方 |
|---|---|---|
| `BAD_REQUEST` | 信封/载荷不合 Schema | 丢弃 + 上报 |
| `UNKNOWN_CHANNEL` | 未注册通道 | 丢弃 + 上报（版本不匹配信号） |
| `NOT_READY` | `editor.ready` 前收到需就绪的请求 | 排队 |
| `TIMEOUT` | 3000ms 无响应 | reject + 提示 |
| `CONFLICT` | `baseVersion` 不匹配 | 转为全量 commit + 合并 |
| `IO_ERROR` | 磁盘/书签失败 | 提示 + 重试 |
| `PAYLOAD_TOO_LARGE` | > 2MB | 分片或改走 fullText |
| `INTERNAL` | 未捕获异常 | 提示「重新加载编辑器」 |

## 附录 B · 风险登记

| ID | 风险 | 概率 | 影响 | 缓解 |
|---|---|---|---|---|
| R-01 | CM6 在低端设备冷启动超 400ms | 中 | 高 | 预编译 dist、去掉语言包懒加载抖动、首帧空文档先可交互再灌内容 |
| R-02 | iOS WKWebView 自带表单辅助条与原生工具栏叠加 | **高** | 中 | M0 实测；方案 A 原生工具栏作为「系统条之上」的独立行；方案 B 用 `inputmode` + 关 `autocorrect` 减小系统条概率；不接受私有 API |
| R-03 | CloudKit 关系同步产生重复对象 | 中 | 高 | 影子列 + 启动时一致性修复任务（按 `id` 去重，保留 `updatedAt` 新者） |
| R-04 | 三方合并误判导致内容丢失 | 低 | **极高** | 任何冲突必留 `.conflict` 影子文档；合并只在本机执行且有 base 快照；上线前 fuzz 测试 1 万组 |
| R-05 | 双屏形态无公开 API，探测不可靠 | 高 | 中 | 能力抽象 + 默认降级 `.single`；V1 仅在明确硬件上开启实验开关 |
| R-06 | 外部文件与第三方编辑器竞争写 | 中 | 中 | `NSFileCoordinator` + hash 校验 + 冲突询问；绝不静默覆盖 |

## 附录 C · 关键接口速查（给新人）

```swift
// 打开文档
let session = EditorSessionRegistry.shared.session(for: doc.id, repo: repo)
session.bind(webView: webView)      // 内部：bridge.attach + 队列 doc.load

// 下发样式
for await snap in appearance.stream() { session.apply(theme: snap) }

// 工具栏
Task { try? await session.command(.heading, args: ["level": 2]) }

// 大纲
session.onOutline = { nodes in outlineVM.update(nodes) }
```

```ts
// 内核侧注册
on("doc.load", (p) => { view.setState(makeState(p.text, p.folds, p.restoreCursor)); })
on("editor.command", (p) => { runCommand(view, p.command, p.args); return { ok: true } })
on("theme.apply", async (p) => {
  if (p.revision <= lastAppliedRevision) return { ok: true, stale: true }   // 旧包丢弃
  const t0 = performance.now()
  if (p.mode === "full") applyTheme(p.tokens, p.colorScheme)
  else applyTokens(p.tokens, p.colorScheme)
  lastAppliedRevision = p.revision
  // 回执走 event，不阻塞原生；rAF 后统计，确保样式已真正生效
  requestAnimationFrame(() => emit("theme.applied", {
    revision: p.revision, ok: true,
    appliedCount: Object.keys(p.tokens).length,
    durationMs: Math.round(performance.now() - t0),
  }))
  return { ok: true }
})

// 回传
const debouncedChange = debounce((u: ViewUpdate) => {
  const patches = collapse(u.changes)   // ChangeSet → [{from,to,insert}]
  post("content.change", { docId, baseVersion, patches, fullTextLength: view.state.doc.length, crc32 })
}, 300)
```

---

**文档结束**。下一步动作：M0 Spike 立项（T0.1–T0.10 各出一页验证记录），T0.3 / T0.5 / T0.7 结论分别回填 §2.3、§3.3、§4.3.4。本轮 v1.1 合并稿即冻结候选：M0 无回退项时只补验证记录、不改章节结构；T0.5 触发字典→结构体备选方案时，改动只落在 §3.2.2 的 `ThemeSyntaxColors`。

> （注：部分内容由豆包 AI 生成）