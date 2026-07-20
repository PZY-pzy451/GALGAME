# 0.2 文件变更清单

比较基线：`main` 初始 Unity 模板 → `codex/prototype-0.2-optimized` 当前实现与交付。

## 根目录交付文档

- 新增 `README_启动说明.md`、`CHANGELOG_0.2.md`、`KNOWN_ISSUES.md`、`PACKAGE_MANIFEST.json`。
- 新增包内 `PACKAGE_CONTENT_SHA256SUMS.txt`、包外 `SHA256SUMS.txt`、完整工程 ZIP 与独立 ZIP SHA-256 文件；总 ZIP 自身校验只置于 ZIP 外，避免自引用哈希循环。

## 运行时源码

- `Assets/Scripts/Audio/`：音频接口与程序化占位音服务。
- `Assets/Scripts/Battle/`：题目模型、验证、洗牌与教学战斗状态机。
- `Assets/Scripts/Core/`：应用控制器、bootstrap、会话协调、完成总结、播放策略、事件日志和 Feature Flags。
- `Assets/Scripts/Dialogue/`：剧情模型、表达倾向、数据服务与结果流程。
- `Assets/Scripts/Feedback/`：正确/错误反馈编排与平台触感保护。
- `Assets/Scripts/Learning/`：答案记录和学习聚合。
- `Assets/Scripts/Save/`：版本化 JSON 存档、备份/恢复/迁移。
- `Assets/Scripts/Settings/`：独立设置模型与持久化。
- `Assets/Scripts/UI/`：主题、运行时 UI 工厂、五种视图和 Safe Area。
- 新增 `Assets/Scripts/GojuonIsekai.Runtime.asmdef` 及所有 Unity `.meta`。

## Editor 与构建

- `Assets/Scripts/Editor/PrototypeInitializer.cs`：幂等初始化/修复场景、Player 和 Build Settings。
- `Assets/Scripts/Editor/PrototypeValidator.cs`：12 项项目与运行时能力验证。
- `Assets/Scripts/Editor/PrototypeBuildMenu.cs`：Windows/Android 构建入口、日志和 batch 状态。
- `Assets/Scripts/Editor/PrototypeBuildPipeline.cs`：staging、发布、陈旧产物清理、哈希和诊断抽象。
- 新增 `Assets/Scripts/Editor/GojuonIsekai.Editor.asmdef` 及 `.meta`。

## 场景、数据与配置

- 新增并启用 `Assets/Scenes/Bootstrap.unity`；保留原模板 `SampleScene.unity` 但不作为首个构建入口。
- 新增 `PrototypeStory.json`、`PrototypeQuestions.json`、`PrototypeConfig.json`、`PrototypeAssetCatalog.json` 及 `.meta`。
- 修改 `ProjectSettings/ProjectSettings.asset`：公司/产品/版本、横屏、Android 包名等。
- 修改 `ProjectSettings/EditorBuildSettings.asset`：Bootstrap 首场景。

## 自动测试

- `Assets/Tests/EditMode/`：9 组测试文件与 EditMode asmdef，覆盖领域、持久化、数据、音频、运行时协调、验证与构建流水线。
- `Assets/Tests/PlayMode/`：流程冒烟和真实 UI 交互测试与 PlayMode asmdef。

## 验证证据

- `BuildReports/` 保存 TDD RED/GREEN、阶段评审、初始化、Unity Test Framework XML、验证器与构建日志。
- Task 9 canonical 脱敏证据：`EditModeResults.xml`、`EditModeTests.log`、`PlayModeResults.xml`、`PlayModeTests.log`、`PrototypeValidation.log`、`WindowsBuild.log` 和 Android 未纳入摘要；所有原始 Unity 日志均排除。
- `Builds/Windows/` 包含最新主要 EXE、分发 ZIP 和平台 SHA 清单；`Releases/` 包含 Git 跟踪的 Windows 分发 ZIP。当前发布不含 Android。
- `Tools/Verify-ReleasePrivacy.ps1` 可扫描跟踪文本与交付 ZIP 的宿主标识符、许可/会话字段和绝对路径。

## 文档

- 新增初始诊断、设计规格、实施计划、当前进度、每日记忆、实现报告、验证报告、设计透镜复盘、试玩指南和文件变更清单。
- `.superpowers/sdd/` 保存任务实现/评审台账；是否进入最终交付包由最终打包清单决定。

## 不应进入交付 ZIP

`Library/`、`Temp/`、`Logs/`、`obj/`、`.vs/`、`.idea/`、`BuildCache/`、`UserSettings/`、`.git/`、`.superpowers/`、staging、临时文件与不完整构建产物。
