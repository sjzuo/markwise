# 本地文件夹库：索引、读写与安全

> 状态：Draft · 平台差异与文件协调策略待实现验证
> 来源：v1.1.2 ADR-12、§2.7、§3.4.1、§3.8、§6.4、M0 T0.6 / M2.4 / M2.7、R-06

## 1. 内容真相与目录契约

本地文件夹库以用户指定的本地根目录内 Markdown 文件为正文唯一真相；Markwise 不为此模式提供 iCloud 同步。用户自行将目录放入 iCloud Drive 或其他同步盘不属于 Markwise 的同步保证范围。SwiftData 只保存索引、元数据与可重建缓存。单文件外部链接是另一种模式，不得与文件支撑库的 relativePath 混用。

目录约定：
~~~text
LibraryRoot/
  notes/*.md
  projects/*.md
  .markwise/
    library.json
    meta.json
    conflicts/
~~~

索引规则沿用 v1.1.2：只索引 .md / .markdown；忽略 .markwise、.git、node_modules 和隐藏目录；深度上限 8；单文件超过 5MB 可跳过自动索引，但必须允许明确的手动打开/只读处理路径。

## 2. 授权与路径安全

- 目录选择使用系统文件选择器；持久化 security-scoped bookmark，而不是仅保存绝对路径。
- 每次访问重新解析 bookmark 并开始/结束 security-scoped access。
- bookmark stale、权限拒绝、目录移动时进入只读/重新授权状态，不删除索引内容。
- 相对路径必须规范化，拒绝绝对路径、..、空路径和不允许的分隔形式。
- 解析符号链接后再次确认最终目标仍位于授权根目录内。
- 不在日志中写入正文、完整敏感路径或 bookmark 数据。

## 3. 文件访问与协调

所有可能与其他进程、File Provider 或 iCloud 同步竞争的读写必须使用协调访问。不要在主线程执行可能等待云端文件下载或远端文件提供者的同步 I/O。

读路径：
1. 解析书签与相对路径。
2. 通过 NSFileCoordinator 协调读取。
3. 若文件尚未下载，展示“正在从 iCloud 获取”并异步重试；不可把文件暂时缺失解释为已删除。
4. 解码 BOM/UTF-16/UTF-8；严格 UTF-8 失败时的 GB18030 回退需在平台测试确认。
5. 统一内部换行格式，但保留原始编码、行尾和末尾换行元数据，以支持可逆导出。

写路径：
1. 读取磁盘当前内容并计算 hash。
2. 若与上次载入 hash 不同，返回 ExternalModified，不覆盖。
3. 通过 NSFileCoordinator 协调写入；使用同目录临时文件与原子替换策略。
4. 写入成功后重新计算 hash，更新索引与元数据。
5. 任何协调错误都必须向上抛出，不允许 try? 吞错。

## 4. 索引与删除判定

- upsert 唯一键为库内 relativePath，不是文件名。
- 首次扫描后台分批执行；索引中状态可见，已索引文稿可用。
- mtime + size 仅作为快速筛查；重要内容变化通过 hash 确认。
- iCloud 元数据可见不代表文件内容已下载。文件不存在/不可读时不能立即标记删除。
- 删除判定需多次观察并排除权限错误、未下载、查询尚在 gathering 等状态。
- 原方案“连续两次扫描间隔至少 5 秒”作为候选防抖策略，需真机验证，不能替代明确的 iCloud 下载状态处理。

## 5. 变更监听按平台拆分

| 平台/来源 | 候选机制 | 备注 |
|---|---|---|
| macOS 本地目录 | FSEvents 或目录扫描 | 需处理事件合并、重命名与目录重挂载 |
| iOS/iPadOS 本地目录 | NSFilePresenter 或前后台扫描 | 需确认授权范围和外部编辑器可见性 |
| 外部同步盘（用户自行配置） | 由对应 File Provider / 同步工具处理 | 不属于 Markwise 同步能力；必须防范外部竞争写入 |

本地文件夹库不把 iCloud Drive 作为独立后端。若用户自行把目录放入 iCloud Drive 或其他同步盘，Markwise 仅按普通外部目录处理，不承诺同步时序或冲突语义；仍须采用文件协调并避免阻塞主线程。

## 6. .markwise 侧车文件

- library.json 保存库身份与 schemaVersion。
- meta.json 保存 tags/folds 等 App 私有元数据；它是可丢失、可重建的辅助信息，不是正文真相。
- .markwise 或 meta 文件缺失时，不自动覆盖或静默重建用户数据；先做诊断与恢复提示。
- 冲突副本放在 .markwise/conflicts/ 前必须保证其不会被普通索引再次当作正式文稿重复导入。

## 7. 本地索引中的软删除元数据

本地文件夹库的 `.markwise-index.json` 除文稿/文件夹身份和软删除路径集合外，还必须保存对应的 `documentTrashDates` 与 `folderTrashDates`。删除时间由 Markwise 写入，不能从文件 mtime 推断。

- 旧版索引没有时间戳字段时，解码为两个空映射；保留原有身份和软删除集合。
- 首次将项目移入回收站时写入时间戳；已经在回收站的项目再次被父级级联覆盖时，保留原时间戳。
- 恢复父级只恢复与父级本次级联时间戳一致的后代。
- 单独恢复仍嵌套在已删除父目录中的子目录时，将实际目录移动到文库根目录，并对身份、软删除集合和时间戳映射执行同一次路径重映射，使它立即出现在正常文件树。
- 文稿或文件夹重命名、移动时，时间戳映射必须随 relativePath 一起迁移；恢复或永久清理时删除相应时间戳元数据。
- 索引写入失败必须向上抛错，不得报告软删除或恢复成功。

## 8. 转换存储后端

沿用 staging 思路：先复制到临时目标、逐文稿校验 hash、校验数量与元数据，再切换 LibraryStorageKind。转换期间源库只读；任何失败都删除 staging 并保持源库可用。CloudKit 源库转换前必须确认待同步写入的处理策略；“lastSyncedRevision 追平”目前尚无 SwiftData 公共事件证据，须先解决同步状态可观测性问题。

## 8. 验收

- [ ] macOS / iOS / iPadOS 书签授权、撤销、stale 与重新授权。
- [ ] 用户自行配置的外部同步盘出现文件暂不可用、离线或低磁盘空间时的安全降级。
- [ ] 与 VS Code / Obsidian / Git 同时修改同一文件。
- [ ] 文件被重命名、移动、删除、软链接指向库外。
- [ ] 扫描期间目录被移动、权限被撤销、查询重新 gather。
- [ ] 原子写入中断与进程终止。
- [ ] 侧车文件缺失、损坏、版本升级。
- [ ] 10,000 文件索引性能在真实设备和本地/云端目录分别测量。

## 9. 官方依据

- https://developer.apple.com/documentation/uikit/synchronizing-documents-in-the-icloud-environment
- https://developer.apple.com/documentation/foundation/improving-performance-and-stability-when-accessing-the-file-system
- https://developer.apple.com/documentation/foundation/nsmetadataqueryubiquitousdocumentsscope
