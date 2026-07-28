# N05 角色档案与关系事件

## 目标

- 从 `content/novel/data/characters.json` 生成 13 名主要角色的可浏览档案。
- 档案必须展示角色弧、视觉母题、玩法接口、Godot 接口、关系说明与创作护栏，功能文字均使用真实 Godot `Label`。
- 关系事件写入独立持久化状态，不混入剧情选择旗标。
- 拒绝、休息、暂不原谅和答错只记录边界事件，不得降低永久关系。

## 分层

- `CharacterData`：V7 角色事实的唯一数据源。
- `CharacterProfileViewModel`：把 `CharacterData` 转成只读 UI 数据。
- `CharacterArchiveController`：加载并验证角色目录、处理档案选择。
- `CharacterArchiveView`：只渲染 ViewModel 并发出 `profile_selected` Signal。
- `RelationshipEventData`：验证关系事件命令。
- `RelationshipState`：幂等应用事件，并在数据层钳制受保护事件的负向永久变化。
- `ChapterSaveState`：持久化规范化后的 `relationship_state`，接受一次性的 `relationship_events` 更新命令。

## 关系事件规则

受保护事件类型：

- `refusal`
- `rest`
- `not_forgiven`
- `wrong_answer`

这些事件即使收到负数 `permanent_delta`，实际写入也必须为 `0`；事件仍会留下记录，以便剧情承认角色边界。事件以 `event_id` 幂等，同一事件重复保存不会重复累计。

C01 火堆圆糖选择接入首批生产事件：

- 一起慢慢尝：支持事件，永久关系 `+1`。
- 表达喜欢甜味：支持事件，永久关系 `+1`。
- 这次不想吃：拒绝事件，永久关系变化 `0`。

关系数值不改变战力、题目结果或主线解锁。

## UI 入口

首页角色陪伴卡打开“角色档案”覆盖层，默认选中阿芽。左侧为 13 名角色的可滚动真实按钮，右侧为当前角色完整档案。覆盖层沿用现有模态输入阻断、焦点循环和关闭恢复机制。

## 验收

- 加载并浏览 13 名角色，所有档案字段来自 `characters.json`。
- 对任意受保护事件施加负向永久变化，持久化结果不下降。
- 同一事件重复应用不重复累计。
- C01 三种圆糖回应均生成正确事件，拒绝分支永久关系不下降。
- N00-N05 专项、Godot 解析、现有全量 headless 套件和完整流程全部通过。
