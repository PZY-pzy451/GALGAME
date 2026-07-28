# AGENTS.md

## Mission
严格按产品与技术规范实现 Godot UI/UX 纵向切片，并在不改变 V6.0 UI/UX 架构的前提下实现 V7.0 小说改编数据与场景骨架。

## Non-negotiable
1. Godot 4.7.1 Standard，静态类型GDScript，Compatibility。
2. 不实现CardType、CardRole、EffectResolver、DeckBuilder、抽卡、支付、排行或后端。
3. 战斗对象统一使用ActionItemViewModel。
4. UI只渲染ViewModel并发Signal；Controller验证；Autoload不持有具体控件。
5. 功能文字必须是真实Godot文本节点。
6. 所有异步过程有加载、错误、重试和输入锁。
7. 按IMPLEMENTATION_PLAN顺序，一任务一提交，提交标题以任务ID开头。
8. 每任务运行解析和相关测试，并更新CHANGELOG_Codex.md。
9. V7.0 严格按 `docs/v7/IMPLEMENTATION_PLAN.md` 的 N00-N17 顺序执行，并同步更新 `CHANGELOG_CONTENT.md`。
10. 拒绝、休息、延迟原谅和无障碍辅助不得降低永久关系。
11. 姓名、声音结晶、证据和关系物品不得出售、分解或抽取。
12. 剧情文字必须由内容数据提供，不得嵌入 Screen 脚本。
13. 不得杜撰正史事实；缺失事实记录到 `BLOCKERS_CONTENT.md`。
