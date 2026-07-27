# Codex Changelog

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
