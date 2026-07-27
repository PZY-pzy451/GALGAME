# Codex Changelog

## C01 — 设计 Token 与基础组件（2026-07-27）

- 增加 `ui/design_tokens.gd`，集中提供 V6.0 颜色、间距、圆角、字号、动效、Safe Area 与触控尺寸。
- 增加 `V6Panel`、`V6Button`、`V6Tooltip` 和 `V6StatePanel` 可复用组件。
- 按钮覆盖 normal、hover、pressed、disabled、focus 五态，全部交互区至少 64×64，焦点使用高对比描边。
- Tooltip 同时支持悬停与键盘/手柄焦点，延迟 350ms；Loading、Empty、Error 使用真实 Godot 文本节点与非纯颜色状态提示。
- 增加可直接运行的 `ui/previews/c01_component_gallery.tscn` 独立组件预览。
- 现有 `UIFactory` 的颜色常量改为引用 `DesignTokens`，消除运行时的第二套颜色来源。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C01_DESIGN_SYSTEM_OK`，覆盖规范映射、按钮五态、触控区、Tooltip、三种页面状态、重试 Signal 和独立预览。
- `UI_SMOKE_OK: 7 scenes`。
- `APP_FULL_FLOW_OK: 44 verified steps`。
- 组件预览在 1920×1080 完成实际渲染和人工检查；1280×720、2400×1080 无错误运行。

## C00 — 工程初始化对齐 V6.0（2026-07-27）

- 将 V6.0 产品、技术、实施、验收、机器可读规格和视觉参考纳入仓库。
- 将项目特性从 `Forward Plus` 更正为 `GL Compatibility`，保持 1920×1080、`canvas_items + expand`。
- 增加 `tests/c00_project_setup_test.tscn`，验证 Godot 4.7.1 stable、主场景、分辨率、Theme、目录和无第三方插件。
- 为 `build`、`dist`、参考图和线框目录增加 `.gdignore`，阻止生成物及文档素材进入运行资源扫描。
- 忽略原始 V6.0 ZIP，仓库以解压后的规范文件为实现依据。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C00_PROJECT_SETUP_OK`。
- 主场景无交互启动 240 帧：通过。
- `UI_SMOKE_OK: 7 scenes`。
