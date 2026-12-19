# SwiftUI 视图生命周期分析

## 一、结构（只读阅读，结论以运行为准）

```swift
// EditorWebView.swift:94
private struct EditorPlatformWebView: NSViewRepresentable {
    let document: MarkwiseDocument
    let repository: any DocumentRepository
    let onDocumentUpdated: () -> Void
    let onLoadFailure: (String) -> Void

    func makeCoordinator() -> EditorWebViewCoordinator {
        EditorWebViewCoordinator(document: document, repository: repository, ...)   // 快照在此刻固定
    }

    func makeNSView(context: Context) -> WKWebView {
        EditorWebViewFactory.makeWebView(coordinator: context.coordinator)
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}   // ← 空实现
}
```

外层 `MarkwiseEditorView` 对编辑视图施加 `.id(document.id.rawValue)`，即**只有文档 id 变化时 SwiftUI 才会重建**。

## 二、运行观测（lldb 断点 `EditorWebView.swift:100/104/108`）

```
08:22:26.885 MAKE_COORD  307C7A5D-… | 无标题文稿
08:22:27.045 MAKE_NSVIEW 307c7a5d-…
08:22:27.206 UPDATE_NSVIEW called
08:22:54.259 VM_RENAME   307C7A5D-… -> R10-EDIT-01
08:22:54.26  （无 MAKE_COORD / 无 MAKE_NSVIEW）
08:23:04.135 UPDATE_NSVIEW called
```

**关键事实**：重命名前后文档 **id 不变**（重命名只改标题与相对路径），因此：

1. `.id(document.id.rawValue)` 不变 → SwiftUI 不重建视图 → `makeCoordinator` / `makeNSView` 都不再执行；
2. 即使 SwiftUI 调用了 `updateNSView`，该函数是空实现，也不会有任何刷新动作；
3. 结果：`EditorWebViewCoordinator → EditorSessionCoordinator → EditorSessionPersistence` 里的 `document` 永远是**创建那一刻**的 `无标题文稿 2 / 无标题文稿 2.md`。

## 三、与"画布短暂消失 5 秒"的关系

干净实例中，重命名后 AX 树里的 `HTML content / text entry area` 节点会短暂消失，约 5 s 后回到同一个位置（`text entry area \n`）。

- 由于没有 `MAKE_NSVIEW`，可以判定**不是 webview 重建**；
- 更可能是 SwiftUI 重排（选中项/标题栏布局切换）导致的 AX 树刷新与画面重绘；
- **这一现象与本缺陷无因果关系**：它只造成"输入时机暂时不可点"，而且消失恢复后再输入依然丢失（A 组即如此）。
- 无法完全排除"重排期间按键投递丢失"的叠加影响，但 A 组在文字已经进入 CodeMirror（`content.change` 有真实 payload）的情况下仍失败，说明主因不在此。

## 四、状态同步的"被遗忘的通道"

| 触发点 | 更新了 Repository | 更新了 WorkbenchSnapshot / selectedDocument | 更新了运行中的编辑会话 |
|---|---|---|---|
| `createDocument` | ✅ | ✅ | ✅（新建会话即用新文档） |
| `refreshSelectedDocument`（`onDocumentUpdated`） | 读 | ✅ | —（会话本身即写入方） |
| **`renameDocument`** | ✅ | ✅ | **❌** |
| 切换文稿 / 重新打开 | — | ✅ | ✅（重建会话，从仓库重新取） |

`WorkbenchViewModel.renameDocument`（`:130-141`）只做了三件事：调用仓库重命名、`refreshSnapshot`、替换 `selectedDocument`。代码中不存在任何 `editorSession.refresh...` 之类的调用。

## 五、修复点建议（未实施）

1. 在 `EditorPlatformWebView.updateNSView` 中比较 `document.title / relativePath / contentRevision`，变化时调用协调器的 `syncDocument(_:)`；
2. 或者把 `.id()` 改为包含"文档元数据版本"，让重命名触发会话重建（代价是一次 webview 重载）；
3. 或让 `EditorSessionPersistence.persist` 在写入前用 `fetchDocument(id:)` 取最新元数据，彻底摆脱快照依赖（最稳，且能顺带修掉数据库库的标题回退）。
