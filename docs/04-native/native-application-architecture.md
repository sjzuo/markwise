# 原生应用架构（SwiftUI / SwiftData）

> 状态：Draft（持续实现与验证）
> 来源：v1.1.2 §3.2–3.8、§5.5、§6

## 原生层职责

原生 App 负责应用壳、导航与窗口、系统工具栏、文件访问、持久化、同步协调、主题事实来源和应用级业务编排。视图不应直接散落业务写操作；写操作通过服务与仓储收口。

## Xcode 工程与 Package 边界

正式工程位于 `MarkwiseApp/Markwise/Markwise.xcodeproj`，当前使用一个 `Markwise` App Target 构建 macOS 与 iOS/iPadOS。

工程依赖两个本地 Swift Packages：

- `Packages/MarkwiseCore`：跨平台文稿/文库领域模型、业务规则、用例与仓储协议。
- `Packages/MarkwiseEditor`：自包含编辑器能力，包含公开 SwiftUI 入口、WKWebView 宿主、JSBridge、编辑器会话、H5 源码、Node/Vite 配置、测试与编译资源。

依赖方向为 `MarkwiseEditor → MarkwiseCore`；Core 不得反向依赖 Editor。App 只需引用 `MarkwiseEditorView`，不直接管理编辑器内部的 WebView、Bridge 或 H5 文件。

Editor Package 在内部使用条件编译适配 macOS `NSViewRepresentable` 与 iOS `UIViewRepresentable`，并通过 SwiftPM 的 `Bundle.module` 加载 `Resources/editor-dist`。应用壳、文件树、Inspector、窗口生命周期、菜单和应用级服务仍归 App。

当前 macOS Workbench 使用原生 SwiftUI 壳；iOS App Target 可构建，但移动端应用壳尚未按最终 UI 设计完成。不得把 macOS Workbench 直接视作移动端设计。

## 主要组件

| 组件 | 职责 |
|---|---|
| LibraryCoordinator | 活动库、每库树状态、多窗口库上下文 |
| DocumentRepository | 文稿唯一写入入口、派生字段、正文存储阈值 |
| EditorSession / EditorSessionPersistence | 编辑器会话状态、增量补丁校验、版本冲突处理与仓储持久化；归属 MarkwiseEditor |
| MarkwiseEditorView | Editor Package 的公开 SwiftUI 入口 |
| EditorWebView | Package 内部 WKWebView 宿主，按平台适配 |
| JSBridge | H5 与原生间的消息路由，不直接承担 ModelContext 写入 |
| AppearanceCenter | ThemeSnapshot、原生/H5 主题广播与持久化 |
| RowActionService | 创建、重命名、移动、复制、导出等树操作 |
| TrashService | 统一软删除、撤销与回收站恢复 |
| FileIndexer / FileLibraryService | 文件支撑库索引、文件协调读写与冲突检测 |

## 启动恢复与设备本地偏好

- 由原生 App 在窗口内容呈现前解析活动文库；H5 编辑器不负责选择文库。
- `LibrarySelectionStore` 以稳定 `LibraryID` 持久化当前设备上一次成功打开的文库。建议使用独立的设备本地偏好存储，不把该字段放入 CloudKit 同步的 `LibraryRecord` 或共享 `AppSettings`。
- 启动解析顺序：读取最近使用 ID → 查询并确认文库仍存在 → 检查本地文件夹访问状态 → 恢复活动文库；无记录/已移除时按 `createdAt` 稳定排序回退到第一个文库。
- 若文库仍存在但本地文件夹书签失效/目录不可达，结果应明确区分为“需要恢复访问”，保留最近使用 ID，不覆盖成回退文库。
- 空库列表由原生应用壳显示空状态；不在启动时自动创建库。
- 最近使用文库的写入时机应是用户成功切换/打开文库之后；不能在启动解析尚未成功时覆盖原值。
- 文稿、光标和编辑器会话的恢复由独立的 EditorSession/文稿恢复机制负责。

## 数据模型基线

原始设计列出七个 SwiftData 模型：Library、Folder、Document、Tag、ThemePreset、EditorAppearanceConfig、AppSettings。主要标识与关系使用 UUID；关系字段同时保留影子 UUID 列以支持索引与一致性修复（具体字段以 v1.1.2 §3.2.2 为准）。

Document 正文设计为 String 内联 + 超阈值外置 Data；仓储阈值为 256KB。派生字段包括 byteCount、lineCount、searchText、contentRevision、updatedAt、lastWriterDevice。注意 searchText 当前仅截取前 8192 字符/单位的方案与全文搜索需求不一致，属于未决项。

EditorAppearanceConfig 保存编辑器外观与行为配置；AppSettings 保存全局行为、默认存储形态、冲突策略和回收站保留期。ExternalFileRef 是随 Document 保存的 Codable 值类型，包含书签、路径显示、修改时间、内容 hash 与冲突策略；书签具设备局部性，跨设备不能直接复用。

## 仓储与写入原则

- DocumentRepository 是正文写入唯一入口，负责内联/外置迁移、字节数/行数/revision 等派生字段更新。
- 树结构移动在服务层集中处理，校验循环、深度、跨库归属与排序索引。
- 同一文稿在同一进程多个窗口共享 EditorSession，避免独立自动保存互相覆盖。
- Bridge 路由先交给 EditorSession，再决定调用仓储或更新 UI 状态；不得从 View 或 Bridge 直接散落 ModelContext 写入。

## 同步与冲突（概要）

字段级元数据按更新时间与设备标识仲裁；正文冲突使用 base/ours/theirs 三方合并，冲突块保留并创建影子文稿。冲突策略仍需按产品规范与后续测试逐步实现。

**API 核查结论（阶段四补充）：** Apple 文档说明 SwiftData 底层使用 `NSPersistentCloudKitContainer` 处理 CloudKit 同步；但 SwiftData 的公开 `ModelContainer` API 未提供取得内部容器实例的接口。原始 `eventChangedNotification` 属于该 Core Data 容器的公开 API，不能仅凭底层实现关系就假设 SwiftData 应用可直接订阅内部容器事件。若需事件级监控，应通过 Spike 评估公开可用的 SwiftData 观察路径，或改用应用自行持有的 Core Data stack。CloudKit 关系限制、唯一性约束与模型迁移详见 [SwiftData 与 CloudKit 技术核查](../07-storage-sync/swiftdata-cloudkit-design.md)。

## 文件支撑库

本地文件夹和 iCloud 文件夹库以磁盘 Markdown 为唯一内容真相，SwiftData 保存索引和元数据。索引键为 relativePath；读写通过 NSFileCoordinator；写入前比对内容 hash；路径解析需拒绝目录穿越并检查符号链接最终路径仍在根目录内。外部文件变化不得静默覆盖。

## 多窗口与主题

EditorSessionRegistry 以 Document ID 复用会话；AppearanceCenter 将 ThemeSnapshot 扇出给 SwiftUI 与所有打开的 H5 编辑器。主题配置变更合帧广播，约 300ms 防抖持久化；应用进入后台时应强制 flush。
