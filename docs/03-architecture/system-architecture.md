# 系统总体架构

> 状态：Draft（架构方案与当前实现并列维护）
> 来源：v1.1.2 ADR-01–13、§3、§4、§5、§6

## 架构目标

在 macOS、iPadOS、iOS 提供一致的 Markdown 编辑行为；原生 App 负责应用体验、数据与系统集成，H5 负责共享编辑内核。编辑器以独立 Swift Package 交付，外部 App 只依赖公开入口。

## 工程与 Package 结构

当前正式工程与 Package 结构：

- `MarkwiseApp/Markwise/Markwise.xcodeproj`：一个跨平台 `Markwise` App Target，构建 macOS 与 iOS/iPadOS。
- `Packages/MarkwiseCore`：平台无关领域模型、业务规则、用例和仓储协议。
- `Packages/MarkwiseEditor`：自包含编辑器 Package，包含 Swift 编辑器会话、WKWebView 宿主、JSBridge、H5 源码、Bridge 测试、Node/Vite 构建配置和编译资源。
- `Packages/MarkwiseEditor/Editor`：H5/CodeMirror 源码。
- `Packages/MarkwiseEditor/Sources/MarkwiseEditor/Resources/editor-dist`：Vite 生产构建输出，由 SwiftPM 复制到资源 Bundle。

依赖方向为 `MarkwiseApp → MarkwiseEditor → MarkwiseCore`，App 也可直接依赖 Core；Core 不得依赖 Editor。Editor Package 内部用条件编译适配 macOS `NSViewRepresentable` 和 iOS `UIViewRepresentable`，资源通过 `Bundle.module` 加载。应用窗口、导航、库列表、文件树、Inspector、菜单和设置均由原生 App 实现。

## 逻辑分层

| 层 | 主要职责 | 主要组件 |
|---|---|---|
| SwiftUI 应用层 | 导航、侧栏、工具栏、设置、窗口与系统交互 | WorkbenchView、LibrarySidebarView、FileTreeView、InspectorView |
| 原生应用服务层 | 文稿会话、主题广播、行操作、回收站、导入导出 | Library/Document services、EditorSessionPersistence |
| 数据与存储层 | 模型、仓储、同步、外部文件与文件支撑库 | SwiftData、DocumentRepository、CloudKit、FileLibraryService |
| Bridge 层 | Native/H5 请求、响应、事件、错误与版本控制 | MarkwiseEditor 内的 EditorBridge、Envelope、通道路由 |
| H5 编辑器层 | 编辑事务、Live Preview、折叠、大纲、主题令牌 | CodeMirror 6、Vite、TypeScript |
| 平台运行时 | WebView 生命周期、键盘、剪贴板、文件访问 | Package 内 WKWebView 适配、NSFileCoordinator、系统 API |

## 关键架构决策

- ADR-01：三端共用 WKWebView 内的 CodeMirror 6 编辑器。
- ADR-04：Bridge 使用信封 + 请求/响应 + 事件三态。
- ADR-05：原生 ThemeSnapshot 是样式唯一事实来源，H5 只回执。
- ADR-07：正文变更增量回传；保存/关闭/回收时全量提交。
- ADR-08：SwiftData 库通过 libraryID 谓词隔离，不为每库创建独立 ModelContainer。
- ADR-09：标题区位于画布内但在 CM6 之外。
- ADR-10：格式化工具栏和关键 Popover 使用原生 SwiftUI。
- ADR-11：删除统一软删。
- ADR-12：SwiftData 数据库、外部本地文件夹、外部 iCloud 文件夹为不同库存储形态；文件支撑库以磁盘文件为真相。
- ADR-13：唯一编辑呈现模式为 WYSIWYG / Live Preview。

## 启动与活动文库恢复

- `LibrarySelectionStore`（原生实现）只持久化当前设备最近一次成功打开的稳定 `LibraryID`；该偏好存放在设备本地设置，不进入 `LibraryRecord`、SwiftData 同步模型或 CloudKit。
- 原生 Workbench 启动时先读取该 ID，再通过 `LibraryRepository` 解析并验证文库是否仍登记。
- 历史 ID 缺失或对应文库已移除时，按稳定的创建时间顺序选择第一个可用文库；不得依赖未排序的数据库 fetch 结果。
- 本地文件夹授权失效与文库不存在是不同状态。授权失效时保留活动文库 ID，交由文件夹访问恢复流程处理，不自动回退。
- 无文库时进入空状态；应用不得自动创建示例文库。
- 活动文库选择与活动文稿/编辑会话恢复分离，避免把文库恢复误作文稿恢复。

## 核心数据流

### 编辑与保存

CM6 产生 ChangeSet → JSBridge content.change → Package 内 EditorSession / EditorSessionPersistence → DocumentRepository。增量事件用于持续更新；失焦、保存或页面隐藏时 content.commit 提交全量文本。

### 外部更新

CloudKit/外部文件变化 → 仓储检测版本与差异 → doc.patch → CM6 应用外部变更。外部 patch 不进入用户撤销栈；版本不匹配时不直接套用旧 patch，而进入全量提交/合并路径。

### 主题

设置面板 → AppearanceCenter / ThemeSnapshot → SwiftUI 环境与各 EditorSession → theme.apply → CSS Variables → theme.applied 回执。H5 不回写主题值。

## 存储形态

- SwiftData 库：正文可内联或超过阈值后外置存储。
- 本地文件夹库：磁盘 Markdown 文件是唯一正文真相，SwiftData 仅索引/元数据。
- iCloud 文件夹库：同样以磁盘文件为真相，通过文件协调与元数据查询观察变化。
- CloudKit 同步：独立于 iCloud 文件夹存储形态，是 SwiftData 数据库库的跨设备同步路径。

## 风险与待验证项

1. SwiftData 底层使用 `NSPersistentCloudKitContainer`，但公开 `ModelContainer` API 未暴露内部容器实例；原始 `eventChangedNotification` 监听代码不能直接认定为 SwiftData 可用实现。详见 [SwiftData 与 CloudKit 技术核查](../07-storage-sync/swiftdata-cloudkit-design.md)。
2. SwiftData + CloudKit 的模型约束、关系、外置字段大小与并发冲突必须通过 Spike 验证。
3. `searchText` 前 8KB 截断与全文搜索需求冲突，暂不裁决。
4. Bridge 吞吐、WKWebView 冷启动、IME、主题零闪烁均为待实测目标。
5. 文件支撑库的文件协调、索引删除二次确认和权限恢复需单独测试。

## 质量属性

优先级最高的是内容完整性、IME 输入正确性、跨端一致性、外部文件安全与编辑响应速度。具体数字均以 M0/M4 验证记录为准。
