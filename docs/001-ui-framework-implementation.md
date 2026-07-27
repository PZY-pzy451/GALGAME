# 001 · V5.0 UI/UX 框架实现说明

## 实现范围

本实现以 `五十音异世界_Godot_UIUX完整框架设计_V5.0.docx` 为设计权威，完成 Godot 4.7 客户端 UI/UX 框架。按原文边界，战斗底部对象统一为“行动项”；未引入卡牌类型、具体效果解析器、构筑平衡、敌人 AI、题库算法或付费系统。

## 运行入口

- 项目入口：`res://app/bootstrap/bootstrap.tscn`
- 参考分辨率：1920×1080
- 拉伸：`canvas_items + expand`
- 渲染：GL Compatibility

打开 `project.godot` 后直接运行即可。首次进入没有存档，“继续聆听”按钮保持禁用；点击“开启新旅途”会写入 `user://shion_save.json`。

## 架构

- `SceneRouter`：验证并串行化导航请求，在淡入淡出完成后提交当前路由；返回栈保存深拷贝 Payload，页面不直接替换场景。
- `SaveService`：通过临时文件校验、原子替换和 `.bak` 回退读取/写入本地安全节点，并发布可重试的保存状态。
- `AudioService`：管理互斥语音播放状态，阻止正常/慢速音频叠音。
- `BootstrapScreen`：AppRoot、PackedScene 实例化、页面 Signal 连接和全局覆盖层宿主。
- `CommonOverlayLayer`：模态、Toast、场景淡入淡出和全局输入锁。
- `ScreenBase`：Safe Area、背景、默认焦点和通用 Loading/Empty/Error/Locked 状态层。
- `ActionItemViewModel`：V5.0 规定的无类型行动项 UI 数据载体。

页面按钮只发出 Signal；Bootstrap 或 BattleScreen Controller 验证请求、调用服务并刷新页面状态。
首页已拆分为独立 `HomeViewModel`、`HomeView` 和 `HomeController`，存档摘要是章节、进度、词汇数与同步状态的统一来源。
章节选择已拆分为 `ChapterSelectViewModel`、`ChapterSelectView` 和 `ChapterSelectController`；锁定章节可查看但不能进入，列表、预览、信息和解锁原因始终来自同一 ViewModel。
剧情阅读已拆分为 `NarrativeViewModel`、`NarrativeView` 和 `NarrativeController`；剧情节点、打字机、标签选择与输入锁由 Controller 验证，View 只渲染状态和发送意图。
单词书已拆分为 `VocabularyViewModel`、`VocabularyView` 和 `VocabularyController`；筛选、搜索、详情和单实例语音状态同源，浏览条件可通过路由 Payload 恢复。
战斗静态 HUD 由 `BattleViewModel` 与 `BattleScreenController` 驱动，玩家/敌人/意图/伙伴/阶段和通用行动资源均来自完整 Mock。
三槽行动队列同样由 `BattleScreenController` 校验；`HandLayout` 只排列 0–8 个持有 `ActionItemViewModel` 的 `ActionItemView`。
题目覆盖层由 `QuestionViewState` 与 `QuestionController` 驱动，选择、输入和排序共用同一音频互斥与提交锁。
反馈覆盖层由 `FeedbackViewState` 与 `FeedbackController` 驱动，正误分支共用底层锁、资源浮字、重播白名单和单次完成边界。
结算页由 `BattleResultViewModel` 与 `BattleResultController` 驱动；继续剧情始终经过 AppRoot 的原子保存门控，失败留页可重试。

## 场景清单

| 场景 | 路径 | 状态 |
|---|---|---|
| 启动与路由根 | `res://app/bootstrap/bootstrap.tscn` | 完成 |
| 标题主菜单 | `res://app/main_menu/main_menu.tscn` | 完成 |
| 游戏首页 | `res://features/home/home_screen.tscn` | 完成 |
| 章节选择 | `res://features/story/chapter_select_screen.tscn` | 完成 |
| 剧情阅读 | `res://features/narrative/narrative_screen.tscn` | 完成 |
| 单词书 | `res://features/vocabulary/vocabulary_screen.tscn` | 完成 |
| 通用覆盖层 | `res://app/shared/common_overlay_layer.tscn` | 完成 |
| 战斗主界面 | `res://features/battle/scenes/battle_screen.tscn` | 完成 |
| 通用行动项 | `res://features/battle/ui/action_item_view.tscn` | 完成 |
| 题目覆盖层 | `res://features/battle/ui/question_overlay.tscn` | 完成 |
| 反馈覆盖层 | `res://features/battle/ui/feedback_overlay.tscn` | 完成 |
| 行动项详情 | `res://features/battle/ui/action_item_detail_overlay.tscn` | 完成 |
| 战斗暂停 | `res://features/battle/ui/battle_pause_overlay.tscn` | 完成 |
| 战斗结算 | `res://features/battle/ui/battle_result_screen.tscn` | 完成 |

## 已实现交互

- 新游戏/继续游戏、返回栈、页面淡入淡出、重复点击锁。
- 首页主线、复习、单词书和设置导航。
- 章节选择、锁定章节、预览、奖励摘要和进入章节。
- 剧情推进、2 项选择、提交后立即锁定及战斗跳转。
- 单词筛选、词条详情、正常/慢速播放、熟悉标记和复习队列入口。
- 通用模态、设置滑块、公告、帮助、玩家档案、系统状态与 Toast。
- 行动项点击选择、长按详情、拖放到三槽、撤回、费用验证和声能显示。
- 题目正常/慢速播放、四选一、提交锁、正确/错误反馈和再听一次。
- 暂停、设置叠加、重开、放弃二次确认、结算安全保存和回到剧情。
- 鼠标、触摸友好点击面积、键盘/手柄默认焦点与 Esc/返回键优先级。

## 测试

使用本机 Godot 4.7.1：

```powershell
godot --headless --path . --editor --quit
godot --headless --path . res://tests/ui_smoke.tscn
godot --headless --path . res://tests/battle_flow_test.tscn
godot --headless --path . res://tests/app_full_flow_test.tscn
godot --path . --resolution 1920x1080 res://tests/ui_snapshot_runner.tscn
```

`tests/snapshots/` 是 12 个主要页面/覆盖层的实际运行基线；该目录通过 `.gdignore` 排除，不会被导入成游戏资源。

`app_full_flow_test.tscn` 使用 Viewport 真实鼠标命中测试完成 49 个验证步骤，并会在退出前恢复测试前的存档文件。
