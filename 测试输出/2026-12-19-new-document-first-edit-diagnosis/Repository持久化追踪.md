# Repository 持久化追踪

跟踪方式：lldb 断点 `EditorSessionPersistence.persist(_:)`（`EditorSessionPersistence.swift:171`）与 `LocalFolderDocumentRepository.saveDocument(_:expectedRevision:)`（`:113`），钩子打印 `document.title`、`document.relativePath`、`body.count`、`expectedRevision`。

## 一、记录汇总

| 组 | 时刻 | PERSIST（会话内 title / rev / 新长度） | SAVE_LOCAL（rel / 长度） | 结果 |
|---|---|---|---|---|
| A（本地库，重命名后） | 08:29:44.996 / 45.279 | `无标题文稿 2` / rev=0 / 13 | `无标题文稿 2.md` / 13 | **失败**：文件不存在 → `.notFound` |
| B（数据库库，重命名后） | 08:30:38.998 | `无标题文稿` / rev=0 / 10 | —（无此步） | 内容成功；**旧 title 写回** |
| D（已有文稿重命名后） | 08:34:35.555 / 35.604 | `R7-LOCAL-01` / rev=0 / 59 | `R7-LOCAL-01.md` / 59 | **失败**：文件已被改名 → `.notFound` |
| C2/C3（重开后的会话） | — | 新 title（与 UI 一致） | 新 rel | 成功 |

## 二、失败点精确定位

`LocalFolderDocumentRepository.swift`：

```swift
113  func saveDocument(_ document: MarkwiseDocument, expectedRevision: Int) async throws -> MarkwiseDocument {
114      try validateLibrary(document.libraryID)
115      guard let oldRelative = document.relativePath else { throw LocalFolderRepositoryError.notFound }
116      let oldURL = try safeURL(for: oldRelative)
117      guard fileManager.fileExists(atPath: oldURL.path) else { throw LocalFolderRepositoryError.notFound }
```

- A 组：`oldRelative = "无标题文稿 2.md"`，重命名后该文件已变成 `R10-A-01.md`，`fileExists` 为 false → 第 117 行抛出。
- D 组：`oldRelative = "R7-LOCAL-01.md"`，文件已变成 `R10-D-EXIST.md`，同样在第 117 行抛出。
- 该守卫的入参完全来自 `EditorSessionPersistence.persist` 里那份**会话内的 `document`**：

```swift
171  private func persist(_ candidate: EditorSession) async throws {
172      var updated = document          // ← 会话创建时的快照，重命名后未刷新
173      updated.body = candidate.snapshot.text
...
179          let saved = try await repository.saveDocument(updated, expectedRevision: document.contentRevision)
185      } catch let error as DocumentRepositoryError {
186          if case .revisionConflict = error { throw EditorSessionPersistenceError.revisionConflict }
189          throw EditorSessionPersistenceError.persistenceFailure
```

- 注意：`revisionConflict` 分支**没有**被触发（说明仓库中的 contentHash 与 rev 校验并非失败原因），失败纯粹是"路径不存在"。

## 三、为什么当时不会"顺便"把内容写到新文件名

`saveDocument` 第 124–136 行确实支持"内容写入新文件名并删除旧文件"（按 `document.title` 生成 `uniqueMarkdownFilename`）。但这套逻辑的前提是**旧文件存在**（第 117 行守卫先通过）。重命名已经把旧文件搬走，因此连"写到新文件名"的机会都没有。

## 四、数据库库分支

`SwiftDataDocumentRepository.saveDocument` 以 `id` 定位记录，不依赖路径，因此：

- 内容写入成功（Inspector `7 字 / 10 字符` 可证）；
- 但它会把 `document.title`（旧值 `无标题文稿`）一并写回记录 → 重命名被静默回退（列表与重启后均显示「无标题文稿」）。

## 五、磁盘实测（收尾时）

```
-rw-r--r--  27 B  Dec 19 08:27  无标题文稿.md        （C1 成功）
-rw-r--r--  19 B  Dec 19 08:35  R10-A-01.md          （C3 成功，原为 0 B）
-rw-r--r--   0 B  Dec 19 08:36  R10-A-02.md          （A2 缺陷，画布有字）
-rw-r--r--  99 B  Dec 19 08:01  R10-D-EXIST.md       （C4 缺陷，原 R7-LOCAL-01，画布多了 10 字符）
-rw-r--r--  19 B  Dec 19 08:26  R10-EDIT-01.md       （C2 成功）
-rw-r--r--  23 B  Dec 19 08:02  R9-EDIT-01.md
-rw-r--r--   0 B  Dec 19 08:02  R9-EDIT-02.md        （第九轮缺陷样本）
```

`/private/tmp/r7lib/.markwise-index.json` 中 `R10-A-01.md → 9A5D6F07…`，与桥消息 `docId` 完全一致，排除"消息发给了另一个文档"的可能。
