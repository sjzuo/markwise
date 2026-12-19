# Inspector 后台线程与取消验证（提交 `1cddc36`）

## 1. 被测变更

提交：`1cddc36a37489b4c35c0eae2d995d7db7ec1d025` `fix(inspector): isolate summary parsing from main actor`（+7 / −2，仅 `Features/Workbench/Inspector/InspectorView.swift`）

代码事实：

- `InspectorDocumentSummary`、其 `init(request:body:)`、`maximumVisibleHeadings`、`InspectorHeadingItem.init` 均标注 `nonisolated`（:212-283）。
- 解析循环每 128 行检查 `Task.isCancelled`，命中即 `throw CancellationError()`。
- `InspectorView` 中 `task(id:)` 使用 `Task.detached(priority: .userInitiated)` + `withTaskCancellationHandler { } onCancel: { worker.cancel() }`（:53-70），结果仅在与当前 request 匹配时发布。

## 2. 验证方法

真实运行 Debug 应用，在「R15 性能文库」中打开 15 MiB 文稿与含 529 个标题的 `headings-250.md`，用 `sample` 抓全线程调用树，判断解析帧落在哪个线程；再通过 UI 连续切换与开关检查器观察行为正确性。

## 3. 实测结果

### 3.1 线程归属（关键证据）

采样文件：`性能采样/sample-open-15mib.txt.gz`（8 s / 1 ms，总 8374 样本）

| 线程 | 样本 | 解析相关帧 |
| --- | --- | --- |
| `Thread_39530045: Main Thread` | 6387 | `InspectorDocumentSummary` **0** 次 |
| `Thread_39532860: com.apple.root.user-initiated-qos.cooperative` | 260 | `InspectorDocumentSummary.init(request:body:)` 14 帧 |

解析栈帧行号覆盖 `InspectorView.swift:230/232/238/239/251/252/255/264`，全部位于 cooperative 背景线程。

二次采样 `性能采样/sample-headings.txt.gz`（切换 `headings-250`）：

- 背景 cooperative 线程 8 + 1 样本承载 `InspectorDocumentSummary.init`；
- 主线程块内无 `InspectorDocumentSummary` 帧。

**结论：摘要解析已脱离主 actor（PASS）。**

### 3.2 统计正确性

| 文稿 | 采样/UI 观测 | 期望 | 结果 |
| --- | --- | --- | --- |
| `headings-250.md` | 标题/表格 530 / 0，字数 10,062，字符数 130,154 | 529 个 `## ` + 1 个文档标题 H1 | PASS |
| `big-15MiB.md` | 字数 433,892，字符数 6,399,907，标题 0 | 无标题纯文本 | PASS |
| `big-over16MiB.md` | 字数 491,744，字符数 7,253,224（标题栏仍可读） | 超限但统计仍可用 | PASS（编辑器报错，统计未崩） |
| `empty.md` | 0 字 / 0 字符 / 无标题 | 0 | PASS |

### 3.3 连续切换与取消

- 连续切换 6 篇（含 2 篇 9–15 MiB 大文稿）：总耗时约 7.5 s，无崩溃、无 Inspector 错乱，末态字符数 23 与 `small-b.md` 一致。
- 关闭检查器（`Help: 隐藏检查器`）→ `文档统计` 从 AX 树消失；重新打开 → 统计重新出现且数值正确，说明 `task(id:)` 生命周期切换后仍能重新启动解析。
- 采样中 `CancellationError` / `Task.isCancelled` 命中 **0** 次：取消路径执行时间极短，未被 1 ms 采样捕获。

**结论：取消机制在代码层成立，但本轮未能取得"取消确实被触发并中断解析"的运行证据 → NEEDS REVIEW。**

## 4. 观察项

- 快速切换大文稿期间进程 RSS 由 751.2 MB 增至 840.4 MB（+89.2 MB / 6 次切换）。可能为正常文档缓存，也可能是 `Task.detached` 结果未及时释放；建议后续用 Instruments Allocations 做一次长时切换基线（本轮未做，NOT TESTED）。
- 大文库切换后曾观察到检查器统计栏短暂显示空值（截图 `截图/shot-external-edit.jpg` 即该瞬间），随后恢复。与"整库重算快照期间清空再回填"的实现相关，属 BUG-15-01 的表现之一。

## 5. 判定

| 断言 | 结果 |
| --- | --- |
| 摘要解析不在主线程执行 | **PASS** |
| 15 MiB 文稿解析期间主线程无解析帧 | **PASS** |
| 取消可在解析中生效 | **NEEDS REVIEW**（无运行证据） |
| 标题数/字数统计正确 | **PASS** |
| 关闭再打开检查器不破坏状态 | **PASS** |
