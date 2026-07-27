# AGENTS.md

## Mission
严格按产品与技术规范实现Godot UI/UX纵向切片。

## Non-negotiable
1. Godot 4.7.1 Standard，静态类型GDScript，Compatibility。
2. 不实现CardType、CardRole、EffectResolver、DeckBuilder、抽卡、支付、排行或后端。
3. 战斗对象统一使用ActionItemViewModel。
4. UI只渲染ViewModel并发Signal；Controller验证；Autoload不持有具体控件。
5. 功能文字必须是真实Godot文本节点。
6. 所有异步过程有加载、错误、重试和输入锁。
7. 按IMPLEMENTATION_PLAN顺序，一任务一提交，提交标题以任务ID开头。
8. 每任务运行解析和相关测试，并更新CHANGELOG_Codex.md。
