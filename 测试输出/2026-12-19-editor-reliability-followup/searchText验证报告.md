# searchText 验证报告

基线：`9f936873082a0c76922b1325480418e18c79c14a`
被测：`MarkwiseApp/Markwise/Markwise/Features/Documents/Persistence/SwiftDataDocumentRepository.swift`
方法：源码副本 + `/tmp/r21b/harness` 真实调用内存 SwiftData；原始日志 `仓储实测日志.txt`。

## 1. 实现现状

```swift
// 73 行 rename
record.searchText = [normalized, record.body].joined(separator: "\n")
// 96 行 save
accepted.searchText = [accepted.title, accepted.body].joined(separator: "\n")
// 161 行 move（本轮修复）
record.searchText = [destinationTitle, record.body].joined(separator: "\n")
```

三处均为真实 LF（源码单反斜杠 `\n`）。

## 2. 结果：PASS（16/16）

| 用例 | 场景 | 期望 | 实测 | 状态 |
|---|---|---|---|---|
| C1.1 | 重命名 | `新标题` + LF + 正文 | `"新标题\n重命名前的正文"`，`hasLF=true`、`hasCR=false` | PASS |
| C1.2 | 重命名无字面 `\n` | 无 `\`+`n` 两字符序列 | `literalBackslashN=false` | PASS |
| C1.3 | 重命名保留正文 | 原文 | `重命名前的正文` | PASS |
| C1.4 | 重命名保留 ID | 不变 | 不变 | PASS |
| C2.1 | 移动（目标有同名） | 生成 `重名 2` | `重名 2` | PASS |
| C2.2 | 移动 searchText | 新标题 + LF + 正文 | `"重名 2\n移动正文"`，LF 为 0x0A | PASS |
| C2.3 | 移动无字面 `\n` | 无 | `false` | PASS |
| C2.4 | 移动保留正文 | 原文 | `移动正文` | PASS |
| C2.5 | 移动保留 ID | 不变 | 不变 | PASS |
| C3.1 | 保存后 searchText | 标题 + LF + 新正文 | `"保存测试\n新正文内容"` | PASS |
| C3.2 | 保存无字面 `\n` | 无 | `false` | PASS |
| C3.3 | 保存保留正文 | 新正文 | `新正文内容` | PASS |
| C3.4 | 保存保留 ID | 不变 | 不变 | PASS |
| C3.5 | 保存推进版本 | revision = 1 | 1 | PASS |
| C3.6 | 重新读取的持久化值 | 仍为 LF | `"保存测试\n新正文内容"` | PASS |
| C4.1 | 创建路径（附录） | 标题 + LF + 正文 | `"创建测试\n创建正文"` | PASS |

## 3. 字节级判定方法

断言不使用肉眼比较，而是：

1. 直接与 `title + "\n" + body` 的 Swift 字符串做 `==` 比较；
2. 扫描 Unicode 标量，确认存在 `U+000A`、不存在 `U+005C` 后紧跟 `U+006E`；
3. 同时确认不存在 `U+000D`（CR）。

控制台输出示例：

```
PASS | C2.2 move searchText is newTitle+LF+body | value="重名 2\n移动正文" hasLF=true hasCR=false literalBackslashN=false scalars=9
```

## 4. 结论

重命名、移动、保存、新建四条路径的 `searchText` 均为“标题 + 真实 LF + 正文”，标题/正文/ID 均未丢失。第二十轮 P3-02 已修复。
