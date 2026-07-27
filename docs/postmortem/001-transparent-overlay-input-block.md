# 001 · 透明覆盖层阻断输入

## 现象

主菜单能正常显示，默认按钮焦点与悬停外观也正确，但鼠标点击“开启新旅途”没有反应。

## 根因

`CommonOverlayLayer` 的持久化 `OverlayRoot` 是一个覆盖全窗口的 `Control`。它使用了默认 `MOUSE_FILTER_STOP`，即使模态、转场和全局锁子节点全部隐藏，透明父节点仍会位于页面上方并阻止鼠标事件。

战斗行动项还有一个同类问题：展示用的 Label/Container 子节点接收了鼠标事件，导致根卡片无法稳定处理点击、长按和拖拽。

## 修复

- `OverlayRoot.mouse_filter = MOUSE_FILTER_IGNORE`。
- 需要拦截输入的可见子层自行使用 `MOUSE_FILTER_STOP`。
- `ActionItemView` 的所有展示子节点统一使用 `MOUSE_FILTER_IGNORE`，由根节点处理交互。

## 测试缺口

原有测试直接调用 Controller 方法，能验证状态机，却没有验证 Godot GUI 的命中测试和真实 Signal 链。

新增 `tests/app_full_flow_test.tscn`，向实际 Viewport 注入鼠标移动、按下和释放事件，并检查真实悬停控件。用例覆盖：

- 主菜单设置模态和“开启新旅途”。
- 单词书、发音与返回栈。
- 章节、剧情推进与选择锁。
- 战斗暂停、行动项、队列、题目、错误反馈、重播和结算。
- 战后剧情返回首页。

## 可推广规则

1. 持久存在的全屏 UI 宿主默认必须鼠标穿透。
2. 只有当前可见且确实需要阻断输入的层才能使用 `MOUSE_FILTER_STOP`。
3. 复合可点击控件的展示子节点应鼠标穿透，交互集中在单一根节点。
4. 至少保留一个通过 Viewport 注入真实鼠标事件的端到端用例；只调用方法不算 UI 交互验证。
