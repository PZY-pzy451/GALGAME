# Windows 发布包

## 交付物

- 目录版：`dist/五十音异世界_Windows_x64/`
- 压缩包：`dist/五十音异世界_Windows_x64_V6.0.0.zip`
- 主程序：`五十音异世界.exe`
- 目标平台：64 位 Windows 10/11
- 游戏版本：6.0.0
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
- 从 `dist` 目录以发布版 EXE 启动完整项目，240 帧后正常退出，退出码为 0。
- 51 步真实输入纵向切片已覆盖“开启新旅途”到战后剧情。
- ZIP 可重新解压，包含 EXE、运行说明、Godot 许可和 EXE 校验文件；解压后的 EXE 哈希与发布目录一致。

## 校验值

- EXE SHA-256：`61E6EAD8D3858615C2D86FAE2392B4A40A3B182E13FFBC816B8B652908BAB5AD`
- ZIP SHA-256：`B59AC7062365C143F2D5922F3C61440BC4A33227D2BD592D1182710E7983523F`
