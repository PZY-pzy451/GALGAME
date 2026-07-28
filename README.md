# 五十音异世界 Codex 交付包 V7.0

阅读顺序：`AGENTS.md` → `docs/PRODUCT_SPEC.md` → `docs/TECH_SPEC.md` → `docs/IMPLEMENTATION_PLAN.md` → `docs/ACCEPTANCE_TESTS.md`。

技术：Godot 4.7.1 Standard、静态类型GDScript、Compatibility、1920×1080、canvas_items+expand。

禁止：卡牌类型、效果解释器、构筑、抽卡、支付、排行榜、远程后端、第三方运行时插件。

## 运行与验收

- 直接运行工程：用 Godot 4.7.1 打开 `project.godot`。
- V6.0 基础验收：`.\tools\run_headless_tests.ps1 -GodotExecutable <Godot console 路径>`。
- V7.0 内容验收：`.\tools\run_v7_headless_tests.ps1 -GodotExecutable <Godot console 路径>`。
- 完整 40 项验收：`.\tools\run_all_tests.ps1 -GodotExecutable <Godot console 路径>`。
- Windows/Android 交付包和 SHA-256：见 `docs/003-cross-platform-release-package.md`。
- V7.0.0 完整运行包：`dist/五十音异世界_V7.0.0_完整可运行包.zip`，详见 `docs/020-v7-complete-runtime-package.md`。

## V7.0 完成状态

- N00–N17 已全部完成。
- N17 自动审计 19 章唯一来源映射、41 条不可交易记录、四类关系保护和六种答案唯一提交。
- `V7_N00_N17_SUITE_OK: 18 tests`、`HEADLESS_SUITE_OK: 22 tests` 与 `ALL_HEADLESS_SUITES_OK: 40 tests` 全部通过。
- Windows 7.0.0 单文件 EXE 已实际启动；Android 7.0.0 arm64 APK 已通过 v2/v3 签名、Manifest、SDK 与 ABI 验证。
