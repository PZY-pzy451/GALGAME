# 016 众声篇章节框架

## 范围

N14 为 C12–C16 与 E00 建立可运行的章节骨架，并把 C11 的清音篇出口接入 C12。六个章节继续复用 ChapterFramework 的 ViewModel、Controller、View 与 Screen，不复制页面业务逻辑。

本任务包含：

- C12、C13、C14、C15、C16、E00 六个独立 `PackedScene`；
- C11 → C12 → C13 → C14 → C15 → C16 → E00 的连续导航；
- 与 `learning_map.json` 一致的浊音、半浊音、拗音和句子复习数据；
- 白钟全局删除的五类状态骨架；
- 扩展为 P00–E00 共 19 条入口的章节目录；
- 加载、错误、重试和导航输入锁。

N14 只定义删除类别和逐章状态快照，不创建具体失败记录。具体失败记录、查询和恢复流程属于 N15。

## 数据结构

`VoicedChapterFrameworkData` 扩展 `ChapterFrameworkData`，增加：

- `voiced_stage`：G、Z、D、B/P、综合或句子复习；
- `voiced_kana`：与章节学习单元严格一致的目标假名；
- `deletion_state`：该章对应的 `GlobalDeletionState` 快照。

`GlobalDeletionState` 只允许以下五类稳定 ID：

- `VOICED_SOUND`：浊音；
- `REFUSAL`：拒绝；
- `LOW_FREQUENCY`：低频声音；
- `FAILURE_RECORDS`：失败记录；
- `SECOND_ANSWERS`：第二种答案。

每类状态只能为 `PRESERVED`、`THREATENED`、`DELETED` 或 `RESTORED`；全局状态只能为 `THREATENED`、`DELETING` 或 `RESTORED`。C16 到达五类全部删除，E00 将五类全部恢复。Loader 会拒绝 N15 才应出现的具体记录 ID 字段。

## 分层与导航

- `VoicedChapterFrameworkLoader` 负责读取、类型化和交叉校验六章数据。
- `ChapterFrameworkController` 合并清音篇与众声篇，只向 View 发布只读字典。
- `ChapterFrameworkView` 使用真实 `Label` 显示阶段、目标假名和五类删除状态，只发出导航 Signal。
- `ChapterSelectController` 合并两套框架后提供 19 条章节入口。
- `ChapterFrameworkScreen` 根据已验证的场景路径组合共用页面；Autoload 不持有具体控件。

相邻导航仍使用已存在的 `seion_chapter` 路由契约，以显式 `allow_same_route` 替换当前预览。路由名称保持兼容，不代表众声篇数据被归入清音篇。

## 验收

- 六个众声篇/尾声场景均可加载、实例化，根节点章节 ID 正确。
- 阶段、目标假名、章节顺序与现有章节、学习和遭遇数据一致。
- C11 可以进入 C12；E00 没有下一章且没有独立遭遇。
- C16 的五类目标全部为 `DELETED`；E00 的五类目标全部为 `RESTORED`。
- 删除状态在 E00 前不能从 `DELETED` 恢复，未知类别和具体失败记录字段会被拒绝。
- 章节目录恰好有 19 条，C12 位于索引 13，E00 位于索引 18。
- 功能文字均由真实 Godot 文本节点渲染。

专项标记：

- `N14_VOICED_CHAPTER_FRAMEWORK_OK: 6 scenes, voiced data, deletion state`
- `V7_N00_N14_SUITE_OK: 15 tests`
- `HEADLESS_SUITE_OK: 22 tests`
