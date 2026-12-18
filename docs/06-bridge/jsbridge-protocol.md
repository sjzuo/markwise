# JSBridge 协议基线

> 状态：Draft（从 v1.1.2 协议表迁移；尚未形成独立契约测试）
> 来源：v1.1.2 ADR-04、§5.1–5.6、附录 A

## 目标与传输

协议连接 Swift 原生层与 WKWebView 页面世界中的编辑器实例：
- Web → Native：`window.webkit.messageHandlers.bridge.postMessage(envelope)`。
- 需要请求回执的 Web → Native 调用使用 WKScriptMessageHandlerWithReply，映射为 JS Promise。
- Native → Web：`callAsyncJavaScript`，参数由 WebKit 序列化；高频无回执消息经页面世界中的 `window.__bridge.emit` 总线。

编辑器实例位于 page world，原始设计选择 WKContentWorld.page。该安全边界与 WebView 本地资源加载假设仍需安全评审。

## Envelope v1

| 字段 | 规则 |
|---|---|
| v | 整数，固定为 1 |
| type | request / response / event |
| id | request/response 必填，16 位 hex；event 不带 id |
| channel | 小写点分隔通道名 |
| ts | Unix 毫秒时间戳 |
| payload | 对象 |
| error | 错误对象，含 code、message、可选 detail |

请求响应必须复用相同 id。默认请求超时 3000ms，doc.load 8000ms。单条 payload 最大 2MB；主题 token 单包最大 16KB。协议版本不匹配时拒绝处理并上报。

## Native → Web 通道摘要

| 通道 | 类型 | 用途 |
|---|---|---|
| doc.load | request | 首次打开/进程恢复时载入全文、版本、折叠与光标 |
| doc.patch | request | 外部同步或文件变化的增量替换 |
| theme.apply | event | diff/full 主题令牌下发 |
| editor.command | request | 格式化、列表、表格、折叠、撤销等命令 |
| editor.reveal | request | 大纲跳转与祖先展开 |
| editor.folds | event | 恢复折叠集合 |
| editor.setReadOnly | event | 阅读模式只读标记 |
| editor.focus | event | 聚焦编辑器 |
| viewport.update | event | 键盘、安全区与视口尺寸 |
| search.run | request | 原生搜索请求 |
| title.set | event | 外部标题更新 |

## Web → Native 通道摘要

| 通道 | 类型 | 用途 |
|---|---|---|
| editor.ready | event | 编辑器就绪与能力声明 |
| content.change | event | 增量 ChangeSet |
| content.commit | event | 全量正文提交 |
| selection.change | event | 选区、语法上下文与表格上下文 |
| outline.change | event | 大纲树 |
| fold.change | event | 折叠集合 |
| codeblock.copy | request | 原生剪贴板写入 |
| link.open | request | 经 scheme 校验后打开链接 |
| image.request | request | 图片附件写入（V1.1） |
| metrics.change / metrics.request | event/request | 字数与阅读统计 |
| bridge.log / editor.error | event | 诊断与异常 |
| editor.didFocus / editor.didBlur | event | 焦点状态 |
| scroll.change | event | 滚动位置与标题接力 |
| gutter.tableMenu / gutter.blockMenu | request | 请求原生 Popover |
| title.change | event | 标题元数据更新 |
| theme.applied | event | 主题应用回执，不回传主题值 |

完整 payload、字段约束、节流参数与命令字典以原始 v1.1.2 §5.3–5.4 为当前基线；本文件先提取通道职责，后续应生成可机器校验的 JSON Schema 与 Swift/TypeScript 共享契约。

## fold.change 载荷与持久化语义

Web → Native 的 `fold.change` 是 event，payload 必须且只能包含：

```ts
{
  docId: string,
  folds: Array<{ stableID: string; level: 1 | 2 | 3 | 4 | 5 | 6; folded: boolean }>
}
```

- `stableID` 为 12 位小写十六进制 SHA-1 前缀；同一文稿内必须唯一。
- `folds` 是当前文稿完整标题集合，不是仅包含已折叠标题的增量集合；无可折叠内容的标题不进入集合。
- H5 在折叠/展开或文稿标题结构变化后 300ms trailing 发送全量状态；页面隐藏、pagehide 和 beforeunload 时立即 flush 尚未发送的状态。
- Native 必须校验 docId、字段集合、stableID、标题级别和唯一性；非法载荷返回 `BAD_REQUEST`。
- 持久化只更新 `Document.folds`，不得增加 `contentRevision`、更新正文 `updatedAt` 或改变 `lastSyncedRevision`。
- `doc.load` 从持久化文稿读取完整折叠集合；H5 按当前 stableID 映射恢复，未命中项静默丢弃。

## 内容一致性规则

1. content.change 携带 baseVersion；原生仅在版本匹配时应用增量。
2. 版本不匹配时不直接应用旧 patch，转入全量提交与合并流程。
3. content.commit 是必达语义，用于失焦、保存、页面隐藏与进程回收。
4. 外部 doc.patch 不进入用户撤销栈。
5. editor.ready 前需就绪的下行命令排队；ready 后按序释放。

## 错误码

BAD_REQUEST、UNKNOWN_CHANNEL、NOT_READY、TIMEOUT、CONFLICT、IO_ERROR、PAYLOAD_TOO_LARGE、INTERNAL。

## 契约测试要求

每个 channel 均需覆盖 schema 校验、成功响应、错误响应、超时、版本不匹配、超大载荷与 ready 前排队。破坏性变更提升协议版本；不得只改正文示例而不更新接口表与测试。


### content.change 校验字段（强制）

- `fullTextLength`：非负整数，单位 UTF-16 code units；TypeScript 使用 `string.length`，Swift 使用 `string.utf16.count`。
- `crc32`：固定 8 位小写十六进制字符串，正则 `^[0-9a-f]{8}$`；算法 CRC-32/ISO-HDLC（CRC-32/IEEE 802.3），输入为完整文稿的 UTF-8 字节序列，结果左侧补零。
- 固定参数：width=32、poly=0x04C11DB7（反射实现常量 0xEDB88320）、init=0xFFFFFFFF、refin/refout=true、xorout=0xFFFFFFFF；校验向量 `123456789` → `cbf43926`。
- 接收端应用 patches 后必须同时校验 UTF-16 长度和 CRC32；失败时不得确认同步，转请求全量 commit / 冲突恢复。
