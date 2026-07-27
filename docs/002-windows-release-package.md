# Windows 发布包

## 交付物

- 目录版：`dist/五十音异世界_Windows_x64/`
- 压缩包：`dist/五十音异世界_Windows_x64_V5.0.0.zip`
- 主程序：`五十音异世界.exe`
- 目标平台：64 位 Windows 10/11
- 游戏版本：5.0.0
- Godot 版本：4.7.1 stable

主程序使用嵌入式 PCK，是单文件独立程序，不需要安装 Godot 或携带单独的资源包。

## 导出配置

项目的 `export_presets.cfg` 包含 `Windows x64` 发布预设：

- `x86_64` 架构；
- Release 模板；
- 不显示控制台窗口；
- PCK 嵌入 EXE；
- 包含 ICU 数据以支持中日文排版；
- 排除测试、文档、临时构建目录和设计源文档。

重新导出命令：

```powershell
& 'D:\develop_tool\godot\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe' `
  --headless `
  --path 'D:\games\godot-games\galgame' `
  --export-release 'Windows x64' `
  'D:\games\godot-games\galgame\dist\五十音异世界_Windows_x64\五十音异世界.exe'
```

## 验证

- Release 导出完成，无导出错误。
- 从 `dist` 目录直接启动 EXE，成功创建标题为“`五十音异世界：失落的声音`”的独立窗口。
- 在发布版窗口激活“开启新旅途”，成功进入首页。
- ZIP 文件可正常读取，包含 EXE、运行说明、Godot 许可和 EXE 校验文件。

## 校验值

- EXE SHA-256：`42C65E56A2798D03E613AE24F80B84A4880C32390D8FD1F5928BAF82C6D62DC6`
- ZIP SHA-256：`1B24F42FDD610182353108FCA4FCD8EC05785DFD790B82EE37E824A51A251B32`
