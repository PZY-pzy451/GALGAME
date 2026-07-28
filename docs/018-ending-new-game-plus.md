# N16 结局与二周目

## 范围

N16 在既有 C16、E00 章节框架上完成结局元进度：

1. C16 读取五件失败记录后，交还空白标签并把白书改名为众声录。
2. E00 提供无倒计时等待，并以“暂时合上书”完成尾声。
3. 尾声完成后开放章节回看、自由复习和二周目入口。
4. 二周目回到 P00，只重置剧情位置、选择旗标、安全检查点和显示摘要。
5. 学习掌握、永久关系、失败记录与结局元进度必须完整保留。

本任务不增加评分、卡牌、抽取、支付、交易、排行或后端。

## 数据与状态设计

- `ending_flow.json` 保存 C16/E00 的真实剧情提示、按钮文字、关联物品、
  回看章节顺序以及重置/保留区块白名单。
- `EndingFlowLoader` 将结局配置与 `chapters.json`、`items.json` 和五件失败
  记录交叉校验，拒绝未知章节、物品、状态区块或不符合正史的最终按钮。
- `EndingState` 保存周目数、C16 完成、众声录改名、空白标签、最终等待、
  E00 完成及三个解锁状态。布尔状态单调前进，不能撤销永久解锁。
- 存档升级到 schema v4；旧 schema v3 自动补入空结局状态。

## 交互与分层

- `ChapterFrameworkView` 只渲染结局 ViewModel，并发出完成、等待、合书、
  回看、自由复习、二周目和自定义标签 Signal。
- `ChapterFrameworkController` 验证章节、前置条件、周目和标签内容，再调用
  `SaveService`。所有写入过程均进入输入锁，并提供错误与重试。
- C16 未完成前不能前往 E00；E00 未完成前不能使用回看、自由复习或二周目。
- 章节回看复用现有 19 章目录；自由复习复用现有单词书入口。

## 验收计划

- 结局数据严格映射 C16、E00、众声录、空白标签和给下次来的糖。
- 五件失败记录未读完时拒绝完成 C16。
- E00 最后按钮真实显示“暂时合上书”，等待过程没有倒计时字段。
- 尾声完成后三个入口可用，并由真实 Godot 控件发出唯一 Signal。
- 二周目将剧情恢复到 P00，学习掌握、关系和失败记录保持逐字段一致。
- 二周目可保存自定义空白标签，标签不会写入 `learning_progress`。
- 写入失败进入 ERROR，重试成功后恢复 READY 并继续对应导航。

## 验收结果

- `N16_ENDING_NEW_GAME_PLUS_OK: codex, blank label, replay, mastery preserved`
- `V7_N00_N16_SUITE_OK: 17 tests`
- `N04_CHAPTER_STATE_SAVE_OK: schema v4, separated state, safe resume, migration`
- `APP_FULL_FLOW_OK: 136 verified steps`
- `C18_VERTICAL_SLICE_OK: 136 verified steps`
- `HEADLESS_SUITE_OK: 22 tests`
