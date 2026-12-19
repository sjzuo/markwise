# EditorBridge 消息追踪

跟踪方式：lldb 断点命中 `EditorBridge.userContentController(_:didReceive:replyHandler:)`（`EditorBridge.swift:196`）与 `WeakEditorScriptMessageHandler`（`:24`），以及 `guard isReady`（`:312`）；钩子把消息体写入 `events2.log`（`MSG` = 进入桥，`BRIDGE_MSG` = 已解析，`BRIDGE_NOT_READY` = 未就绪分支）。

## 一、A 组（本地库 R10-A-01，重命名后输入）

```
08:29:41.940 MSG          channel=content.change  docId=9a5d6f07-9661-45cb-be90-aee9e55637ca  baseVersion=0  crc32=22ef78ca  fullTextLength=13  patches=[{from=10, insert=XYZ}]  source=user
08:29:41.997 BRIDGE_MSG   （同上，已完成 payload 解析）
08:29:42.113 MSG          channel=metrics.change  chars=13 words=7 lines=1 cursorLine=1
08:29:44.813 MSG          channel=content.commit  docId=9a5d6f07-…  text="A组首次输入 123XYZ"  baseVersion=0
08:29:44.868 BRIDGE_MSG   （同上）
08:29:44.996 PERSIST      无标题文稿 2 rev=0 newLen=13      ← 会话内 title 为旧值
08:29:45.279 SAVE_LOCAL   无标题文稿 2 bodyLen=13 rel=无标题文稿 2.md   ← 会话内 relativePath 为旧值
```

**观察**

1. `docId` 与会话一致（`9a5d6f07-…` 正是 `R10-A-01` 的 id，索引 `.markwise-index.json` 可核对），**不存在 id 不匹配**。
2. `baseVersion=0` 与 `document.contentRevision=0` 一致，`crc32`、patch 边界均通过校验，因此消息被正常受理并调用 `persist`——不是"被 session 拒绝"。
3. 全过程**没有** `doc.load failed` NSLog，说明问题不在加载阶段。
4. 失败码链路：`LocalFolderRepositoryError.notFound` → `EditorSessionPersistenceError.persistenceFailure`（`EditorSessionPersistence.swift:185-192`）→ `EditorSessionCoordinator` 映射为 `"IO_ERROR"`（`:95/:143`）→ `replyHandler(nil, "IO_ERROR")`（`EditorBridge.swift:242`）。

## 二、B 组（数据库库 R10-B-01）

```
08:30:38.731 MSG          channel=content.change  docId=a22aed4e-b051-488e-804b-23d517eb60b1  chars? fullTextLength=10
08:30:38.844 BRIDGE_NOT_READY  channel=content.change      ← 落在 `guard isReady` 行（断点位置，非拒绝结论）
08:30:38.998 PERSIST      无标题文稿 rev=0 newLen=10        ← title 同样是旧值
（无 SAVE_LOCAL）
```

**观察**：数据库库按 id 保存，`PERSIST` 之后没有文件写入步骤，保存成功；但 `document.title` 是旧值，写回记录后重命名被覆盖（截图 03/04）。

## 三、D 组（已有文稿 R7-LOCAL-01 → R10-D-EXIST）

```
08:34:35.237 MSG          channel=content.commit  docId=af28c1f5-c829-4c40-8315-23fc8dea0add  baseVersion=0
08:34:35.555 PERSIST      R7-LOCAL-01 rev=0 newLen=59
08:34:35.604 SAVE_LOCAL   R7-LOCAL-01 bodyLen=59 rel=R7-LOCAL-01.md
```

**观察**：与 A 组同一失败模式；此处旧路径 `R7-LOCAL-01.md` 已因重命名而不存在，本应 99+新增 的文本全部未落盘。

## 四、反向验证：重开后的会话

C2/C3 两例（切走再切回、重启后打开）未出现 `PERSIST` 旧标题现象，`SAVE_LOCAL` 的 `rel` 与新文件名一致，落盘成功。说明桥与持久化链路本身健康，缺陷仅在"会话内的文档元数据未随重命名更新"。

## 五、桥消息字段说明（供后续排查复用）

| 字段 | 含义 | 本轮取值 |
|---|---|---|
| `channel` | 消息类型 | `editor.ready` / `doc.load` / `content.change` / `content.commit` / `metrics.change` / `fold.change` |
| `docId` | 文稿 UUID（小写） | 与文稿 id 一致 |
| `baseVersion` | H5 认为的文档版本 | 0（新建/未改） |
| `crc32` + `patches` | 增量校验与补丁 | 均合法 |
| `text` | commit 的全文 | 与画布一致 |
| `ts` | H5 侧时间戳（ms） | 略早于原生接收时刻，属正常 |
