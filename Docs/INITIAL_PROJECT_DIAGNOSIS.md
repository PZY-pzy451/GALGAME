# 初始工程诊断

生成时间：2026-07-20（Asia/Shanghai）  
工程根目录：`<project-root>`
Git 分支：`codex/prototype-0.2-optimized`（基于 `main` 的 `8ce8e82`）

## 工程版本与工具链

- Unity：`2022.3.62f3c1`，与验证所用编辑器版本一致。
- 渲染管线：Universal Render Pipeline `14.0.12`，项目使用 2D Renderer。
- UI：已安装 uGUI 和 TextMeshPro `3.0.7`；工程尚无业务 UI。
- 测试：Unity Test Framework `1.1.33` 已安装；工程尚无测试程序集。
- Ink：未安装，亦无现成剧情系统；不为十分钟原型新增第三方剧情框架。
- Windows Standalone Support：已安装。
- Android Build Support：未安装。
- Git、dotnet、PowerShell、tar 可用；未发现 7-Zip。

## 当前目录结构

- `Assets/Scenes/SampleScene.unity`：唯一启用的启动场景。
- `Assets/Settings/`：URP 2D 模板、Renderer2D 和管线配置。
- `Packages/`：Unity 官方包配置。
- `ProjectSettings/`：空模板项目设置。
- `Library/`、`Temp/`、`Logs/`、`UserSettings/`：本机生成内容，已由 `.gitignore` 排除。

## 现有主要模块与可复用内容

- 可复用：Unity 2022.3 工程壳、URP 2D 配置、官方 uGUI/TextMeshPro/Test Framework 包、示例场景中的相机与 2D 光照配置。
- 不存在：自定义 C#、asmdef、Prefab、剧情数据、存档、战斗、音频映射、Editor 工具、EditMode/PlayMode 测试。
- 当前 Build Settings 仅包含 `Assets/Scenes/SampleScene.unity`。

## 损坏或缺失内容

- Assets 中所有非 `.meta` 文件均有对应 Meta；未检测到重复 GUID。
- 场景/Asset 中出现的脚本 GUID 指向 Unity 官方包，不是缺失的自定义脚本。
- 未发现现有编译错误。当前打开的 Unity Editor 日志显示模板脚本编译阶段完成，没有 `error CSxxxx`。
- 批处理基线打开被当前已打开的 Unity 实例阻止，日志记录于 `BuildReports/BaselineOpen.log`；这不是工程编译失败。
- Android 构建模块缺失，最终不得宣称生成 APK。
- 正式角色、美术、日语母语者审核录音均缺失，需使用明确标记的程序化占位资源。

## 潜在编译与运行风险

- 空工程没有任何业务代码，必须从零建立清晰模块边界，避免单体 `GameManager`。
- 中日文字体需要动态系统字体回退或生成的 TMP 字体资产；不能依赖默认 Arial 覆盖 CJK。
- 当前 Unity Editor 正打开此项目，独立 BatchMode 不能同时访问同一路径；真实验证将使用隔离副本。
- 合成「あ」只能作为原型占位音，必须在 README 与 UI/配置中标记。

## 计划保留

- Unity 2022.3.62f3c1、URP 14.0.12、2D Renderer、uGUI、TextMeshPro、Test Framework。
- 单场景架构：以 `Bootstrap.unity` 作为唯一启动场景，减少跨场景引用和交付风险。

## 计划重构

- 用自动初始化工具创建/修复 `Bootstrap.unity` 并替换 SampleScene 的启动入口。
- Player Settings 调整为产品名、公司名、版本 0.2、横屏与 Android 包名。

## 计划新增

- 纯 C# 题目验证、打乱、学习记录、战斗状态机、剧情流程与存档服务。
- 数据化剧情/问题配置、运行时服务注册与本地 JSONL 事件日志。
- 程序化 UI、背景、剪影、敌人、反馈动画和合成占位音频。
- 主菜单、设置、剧情、教学战斗、完成页的完整单场景流程。
- Editor 初始化、数据验证、Windows/Android 构建菜单。
- EditMode/PlayMode 测试、交付文档、ZIP 与 SHA-256。
