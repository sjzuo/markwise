# SwiftData 与 CloudKit 技术设计核查

> 状态：Draft · 技术 Spike 必须验证
> 来源：v1.1.2 ADR-02、ADR-03、ADR-08、§2.7、§3.2–3.3、M0 T0.5 / M2.1 / M2.3
> 核查日期：2026-12-16

## 1. 目标与边界

本文件核查 SwiftData + CloudKit 私有数据库同步方案。它不把 SwiftData 的自动同步等同于应用可直接操控 CloudKit 传输，也不把 Core Data 专属 API 当作 SwiftData 的公开扩展点。

存储形态按新建库逻辑规格收敛为两种：
- 本地存储（文件夹模式）：用户指定本地目录，磁盘 Markdown 文件为唯一内容真相；Markwise 默认不提供同步。
- 数据库存储：SwiftData 持久化记录为内容真相；iCloud 同步由应用级全局开关统一控制，所有数据库库同步启停一致。
- 不再提供独立 iCloud Drive 文件夹模式。用户自行将本地目录放入 iCloud Drive 不属于 Markwise 同步保证范围。

## 2. API 核查结论

### 2.1 SwiftData 自动同步的底层

Apple 文档明确说明，SwiftData 使用 Core Data 的 NSPersistentCloudKitContainer 处理 CloudKit 同步；启用所需 iCloud / CloudKit 与 Background Modes 能力，并定义兼容的模型 Schema 后，ModelContainer 可自动处理跨设备同步。

这解释了原设计为何出现 Core Data 类型，但不代表应用代码持有 SwiftData 内部创建的 NSPersistentCloudKitContainer 实例。

### 2.2 原始事件监听代码的问题

原方案通过 NotificationCenter 监听 NSPersistentCloudKitContainer.eventChangedNotification。

该通知、事件类型和事件请求属于 NSPersistentCloudKitContainer 公共 API。若应用自行创建并持有 Core Data 容器，可以按该 API 监控其事件；但 SwiftData 的公开 ModelContainer API 没有提供取得内部 Core Data 容器实例的接口。

因此：
- 不得把上述 observer 代码直接标为 SwiftData 的已确认事件监听实现。
- 不得为了监听事件而私自假设可从 SwiftData ModelContainer 取出底层容器。
- 不得同时维护两套容器写同一 SQLite store，除非 Apple 明确支持且 Spike 证明安全。
- 若产品必须依赖 Core Data CloudKit 事件级可观测性，应评估改用 Core Data stack，而不是依赖未公开桥接。

### 2.3 建议的监控分层

SwiftData 路径先采用“可观测状态，不伪造同步事件”的设计：
1. 本地保存状态：由 Repository 的 save 成功/失败、dirty 文稿数、最近本地保存时间维护。
2. 远端变化观察：评估 SwiftData 对外可观察的模型变更、ModelContext 通知与应用激活时重新 fetch；不得将普通 fetch 变化直接断言为 CloudKit import 完成。
3. 账号与能力状态：单独检查 iCloud 可用性和配置前提；账号可用不等于当前变更已上传。
4. 同步结果/错误：仅在公开 API 能提供可靠证据时展示“已同步”；否则 UI 使用“等待 iCloud 同步 / 状态未知”等保守措辞。
5. 诊断：保留应用级操作日志、保存错误、数据版本和用户反馈导出；不采集正文内容。

## 3. CloudKit Schema 约束

Apple 当前 SwiftData 文档明确指出：
- CloudKit 不支持 @Attribute(.unique)，因为服务端不能保证并发写入下的唯一性。
- CloudKit 关系必须为 Optional；服务端不保证关系变更原子处理。
- 关系 inverse 应明确设置，避免同步到达顺序不确定时形成错误关系。

由此得到模型要求：
- UUID 主键作为应用级身份；需要唯一语义时使用 fetch + 应用层去重/修复，而不是数据库唯一约束。
- 所有 CloudKit 关系端按 Optional 设计，并明确 inverse。
- 影子 UUID 字段可用于查询、索引和一致性修复，但不能假设“影子字段 + 关系”自动原子一致；两者的更新必须由仓储事务和启动修复流程覆盖。
- 软删除与回收站逻辑由应用层维护，不依赖 CloudKit 传播 cascade。
- Codable 值类型、数组、外置大字段和嵌套结构必须通过目标 OS 版本的 round-trip / 双设备测试；“具名结构体更稳”仍是设计假设，不是 Apple 对所有 Codable 结构的兼容承诺。

## 4. 模型迁移

从 V1 起建立显式版本化 Schema：
- 每个发布模型版本固定列出模型类型。
- 每次 schema 变更增加版本，不重写历史版本定义。
- 通过 SchemaMigrationPlan 声明轻量或自定义迁移阶段。
- 对新增字段提供兼容默认值；字段类型变更、拆分/合并、关系变化必须有迁移策略。
- CloudKit 已部署 Schema 与本地迁移分别验证；开发环境成功不等于生产 CloudKit Schema 已部署。

## 5. 全局同步开关与库级状态：必须先验证

产品决策已改为一个应用级 iCloud 同步开关，统一控制所有数据库库。各库仍需按 Library ID 区分数据、同步状态和错误，但不再提供单库启停。必须验证全局开关在运行时切换时，SwiftData / CloudKit 容器的创建、关闭、重开和本机数据保留策略；不得假设修改一个布尔值即可安全切换同步配置。

因此实现前必须完成技术 Spike，验证以下至少一条路径：
- 采用受支持的持久化容器配置，在应用启动时根据全局设置决定同步配置；
- 验证运行中切换全局开关时的容器生命周期、待同步数据处理、本地 store 保留和重启恢复；
- 证明所有数据库库均纳入同一开关控制，同时同步状态仍可按 Library ID 追踪。

不得把 UI 层的每库开关或状态字段误当作数据隔离。若 SwiftData 的公开 API 无法安全支持全局开关的动态切换，必须在实现前提交架构决策，选择安全的重启生效或其他受支持方案，不得伪造即时切换。

同步状态仍遵循保守原则：仅在公开 API 提供可靠完成证据时显示「已同步」；否则显示等待同步或状态未知。

## 6. 需要做出的架构选择

| 选择 | 适用条件 | 当前状态 |
|---|---|---|
| SwiftData + CloudKit 自动同步 | 不要求应用取得底层容器事件，只需内容最终同步与保守状态提示 | 首选候选 |
| Core Data + NSPersistentCloudKitContainer | 必须使用公开的容器事件、持久化历史或精细同步控制 | 备选，需估算迁移成本 |
| 直接 CloudKit API | 需要自定义记录/冲突/订阅语义，愿意自行承担同步引擎 | 不建议用于当前 MVP |

## 7. M0 / M2 验证清单

- [ ] 三端目标系统上启用 CloudKit entitlement 与 Background Modes，验证首次初始化和无账号降级。
- [ ] 验证模型所有关系 optional、inverse 明确，CloudKit Schema 可成功部署。
- [ ] 同一文稿双设备并发编辑，断网、重连、进程终止后验证内容完整。
- [ ] 验证内联正文、externalStorage、Codable 主题字段、FoldRange 数组的双端 round-trip。
- [ ] 验证重复 UUID / 重复逻辑对象修复策略。
- [ ] 验证 VersionedSchema 的升级、失败回滚与生产 Schema 部署流程。
- [ ] 验证应用能否通过公开 API 获得可靠的远端变化提示；若不能，更新 UI 同步状态定义。
- [ ] 同一设备创建多个数据库库，验证全局开关统一启停同步，且各库数据、状态、错误与重试按 Library ID 正确区分。
- [ ] 验证全局 iCloud OFF 时任何数据库库均不会上传；卸载 App 后本机数据清除提示与导出流程正确。
- [ ] 验证 iCloud ON 的库卸载单台设备后云端数据仍保留，并可在重装后按 Library ID 恢复。
- [ ] 对比 SwiftData 与 Core Data 方案的事件可观测性、开发成本和数据迁移风险。

## 8. 官方依据

- https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices
- https://developer.apple.com/documentation/swiftdata/modelcontainer
- https://developer.apple.com/documentation/swiftdata/schemamigrationplan
- https://developer.apple.com/documentation/swiftdata/versionedschema
- https://developer.apple.com/documentation/coredata/nspersistentcloudkitcontainer/eventchangednotification

> 本文件为基于公开文档的设计核查，不代表已在 Markwise 工程中完成编译或真机验证。
