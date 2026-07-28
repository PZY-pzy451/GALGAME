# Content Changelog

## N01 — 源内容追踪（2026-07-28）

- 导入 `source_traceability.csv`，保留小说序章、十六章与尾声共 19 条来源记录。
- 新增 `SourceTraceData` 与 `SourceTraceabilityLoader`，校验 CSV 表头、字段数量、唯一游戏章节 ID 及其与 N00 章节标题、页码和篇章的一致性。
- 为剧情 ViewModel 增加开发来源信息；开发构建显示真实 Godot `Label`，发行模式完全隐藏。
- 兼容 V6 的 `prologue` 路由 ID，并在进入战斗或返回时继续传递规范化章节 ID。
- 将 CSV 设置为 Godot `keep` 导入方式，确保开发版导出仍可通过 `FileAccess` 读取原始追踪表。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N01_SOURCE_TRACEABILITY_OK: 19 unique chapter mappings`。
- `C09_NARRATIVE_OK`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N00 — 内容 Schema 与加载器（2026-07-28）

- 导入 V7.0 的 19 个章节、13 个角色、36 件物品、19 个学习单元和 16 个遭遇 JSON。
- 新增 `ChapterContentData`、`StoryNodeData`、`CharacterData`、`ItemData`、`LearningUnitData` 与 `EncounterData` 静态类型 Resource。
- 新增 `NovelContentLoader`，统一处理 JSON 解析、必填字段、唯一 ID、跨表章节引用与章节关系装配。
- 将章节 `flow` 转换为 189 个稳定 ID 的数据驱动 `StoryNodeData`，Screen 脚本无需嵌入剧情文字。
- 所有物品模型默认且强制保持不可出售、不可分解、不可抽取。
- 增加 N00 Schema 测试，覆盖完整加载以及损坏 JSON、缺字段和字段数量错误的拒绝路径。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK: 19 chapters, 13 characters, 36 items, 19 learning units, 16 encounters`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。
