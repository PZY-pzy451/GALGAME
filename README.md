# 五十音异世界 Codex 交付包 V6.0

阅读顺序：`AGENTS.md` → `docs/PRODUCT_SPEC.md` → `docs/TECH_SPEC.md` → `docs/IMPLEMENTATION_PLAN.md` → `docs/ACCEPTANCE_TESTS.md`。

技术：Godot 4.7.1 Standard、静态类型GDScript、Compatibility、1920×1080、canvas_items+expand。

禁止：卡牌类型、效果解释器、构筑、抽卡、支付、排行榜、远程后端、第三方运行时插件。

## V6.0 运行与验收

- 直接运行工程：用 Godot 4.7.1 打开 `project.godot`。
- 全量自动验收：`.\tools\run_headless_tests.ps1 -GodotExecutable <Godot console 路径>`。
- Windows/Android 交付包和 SHA-256：见 `docs/003-cross-platform-release-package.md`。
