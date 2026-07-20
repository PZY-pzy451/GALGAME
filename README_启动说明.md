# 《五十音异世界：失落的声音》0.2 原型启动说明

本仓库是 Unity 2022.3 LTS 横屏教学剧情原型。当前版本提供“主菜单 → 教室与旧图书馆剧情 → 无声森林 → 安全聆听 → 两题「あ」教学战斗 → 声音恢复 → 完成页 → 自动保存/继续”的单场景垂直切片。美术与音频均为明确标记的 `PLACEHOLDER`，不可作为正式教学发行素材。

公司名称：`沧州旅者教育科技有限公司`。

## 环境要求

- Unity Editor：`2022.3.62f3c1`（必须使用同版本或同一 2022.3 LTS 补丁线验证，不要升级到 Unity 6）。
- 项目渲染：URP 14.0.12，2D Renderer。
- Windows 构建：Windows Standalone Build Support。
- Android 构建：本轮按 Windows-first 范围未重建 Android。历史实验 APK 早于当前 runtime 修复且不纳入发布；若后续重建，需要 Android Build Support、SDK、NDK、OpenJDK，并重新完成 shader 与真机验证。
- 不需要网络、Ink、付费插件、麦克风、定位、通讯录或额外存储权限。

## 在 Unity 中启动

1. 用 Unity Hub 或 Unity Editor `2022.3.62f3c1` 打开本仓库根目录。
2. 等待首次导入与脚本编译结束。
3. 打开 `Assets/Scenes/Bootstrap.unity`。
4. 确认 Build Settings 中 `Bootstrap` 是第一个启用场景。
5. 点击 Play。运行时会自动创建并去重应用控制器与全部 UI，无需手工布置业务 GameObject。

若工程或场景设置被改动，可依次使用：

- `Tools/Gojuon Isekai/Initialize or Repair Prototype`
- `Tools/Gojuon Isekai/Validate Prototype Data`
- `Tools/Gojuon Isekai/Run Prototype Checks`

验证器报告写入 `BuildReports/PrototypeValidation.log`。不要把“静态检查通过”视为“真机试玩通过”。

## 正式资源替换位置

- 发音：放入 `Assets/Audio/Vocabulary/`，分别提供标准「あ」与独立录制的慢速「あ」，再把 `Assets/Scripts/Audio/ProceduralAudioService.cs` 的 Key 映射从合成 Clip 改为正式 AudioClip；保留 `vocab_emergency` 的可靠可听故障回退。
- 音效：放入 `Assets/Audio/SFX/`，替换正确、两类错误、敌人命中与声音恢复 Key。
- BGM/环境音：放入 `Assets/Audio/BGM/`、`Assets/Audio/Ambience/`，替换教室、图书馆与无声森林音频。
- 背景、角色、敌人与特效：放入 `Assets/Art/Backgrounds/`、`Assets/Art/Characters/`、`Assets/Art/Enemies/`、`Assets/Art/Effects/`；可复用对象放入 `Assets/Prefabs/`。同步更新 `Assets/Resources/Data/PrototypeAssetCatalog.json`，并在 `RuntimeUiFactory` / `PrototypeViews` 接入正式资源，不要覆盖用户已经替换的资源。
- 字体/UI：将有明确授权且覆盖中日文字形的字体和 UI 资源放入 `Assets/Fonts/`、`Assets/Art/UI/`，更新 `PrototypeTheme` 的选择与字形验证。

当前必须映射的完整 11 个音频 Key：

```text
vocab_a_normal
vocab_a_slow
vocab_emergency
sfx_correct
sfx_wrong_circle
sfx_wrong_board
sfx_enemy_hit
sfx_sound_restored
bgm_classroom
bgm_library
ambience_silent_forest
```

包内「あ」发音若为合成音，仅用于原型运行。正式教学发布前应替换为经过日语母语者审核的录音。

当前 BGM、环境音、SFX、角色、背景、敌人与特效同样是程序化 `PLACEHOLDER`；不得当作正式商用资源。

## 操作说明

- 主菜单：新游戏、继续游戏、设置、清除存档。
- 剧情：点击对话区域完成打字，再次点击推进；选择项会记录表达倾向但不会改变正确答案或结局。
- 安全聆听：先播放“标准音”或“慢速音”；真实播放结束后“我听见了”才可点击。
- 战斗：选择听到的假名。答错不会惩罚玩家；首次错误显示教学视觉提示，连续错误会移除一个错误选项并允许重听。
- 完成页：可再次播放标准音、继续剧情或返回主菜单。

## 设置与本地数据

设置包括主音量、音乐、音效、语音、文字速度、触感和首次单词自动播放。以下文件保存在 `Application.persistentDataPath`；Unity 菜单 `Tools/Gojuon Isekai/Open Save Folder` 可打开实际目录。

- `prototype_save.json`：剧情、表达倾向、学习记录与完成状态。
- `prototype_save.json.backup`：上一个有效主存档备份；主存档损坏时用于恢复。
- `prototype_settings.json`：独立设置存档。
- `prototype_events.jsonl`：本地、白名单字段的隐私安全事件日志。

主菜单“清除存档”或 Unity 菜单 `Tools/Gojuon Isekai/Clear Local Save` 会清除剧情存档；设置文件与事件日志不会被当作剧情存档覆盖。

## 自动测试与验证

项目包含 EditMode 与 PlayMode 测试程序集。在 Unity 中打开 `Window > General > Test Runner`，分别选择 `EditMode` 与 `PlayMode` 页签，点击 `Run All`。运行前关闭指向同一路径的其他 Unity 实例，或使用干净隔离副本。

- EditMode 覆盖题目验证/洗牌、学习去重、战斗状态、剧情可达性、存档恢复/迁移、设置隔离、音频回退、验证器和构建发布流水线。
- PlayMode 使用真实按钮覆盖主菜单、打字、剧情选择、安全聆听、答题锁、辅助、三种完成总结、返回/继续、设置即时应用、Safe Area 和 bootstrap 去重。

Task 9 在最新源码的全新隔离副本实际得到 EditMode `89/89`、PlayMode `21/21`、验证器 `0 Error / 0 Warning / 12 Passed`。规范化且脱敏的证据位于 `BuildReports/EditModeResults.xml`、`EditModeTests.log`、`PlayModeResults.xml`、`PlayModeTests.log` 和 `PrototypeValidation.log`；原始 Unity 日志因包含宿主标识符与绝对路径而不进入源码或交付包。

PowerShell 命令行入口（把路径改为本机实际 Unity 与工程路径）：

```powershell
$UnityExe = '<path-to-Unity.exe>'
$ProjectRoot = '<path-to-project>'

# 初始化/修复
& $UnityExe -batchmode -nographics -quit -projectPath $ProjectRoot `
  -executeMethod GojuonIsekai.Editor.PrototypeInitializer.InitializeOrRepair `
  -logFile "$ProjectRoot\BuildReports\Initialize.log"

# EditMode
& $UnityExe -batchmode -nographics -projectPath $ProjectRoot `
  -runTests -testPlatform EditMode `
  -testResults "$ProjectRoot\BuildReports\EditModeResults.xml" `
  -logFile "$ProjectRoot\BuildReports\EditModeTests.log"

# PlayMode
& $UnityExe -batchmode -nographics -projectPath $ProjectRoot `
  -runTests -testPlatform PlayMode `
  -testResults "$ProjectRoot\BuildReports\PlayModeResults.xml" `
  -logFile "$ProjectRoot\BuildReports\PlayModeTests.log"

# 数据/工程验证
& $UnityExe -batchmode -nographics -quit -projectPath $ProjectRoot `
  -executeMethod GojuonIsekai.Editor.PrototypeValidator.ValidateFromCommandLine `
  -logFile "$ProjectRoot\BuildReports\PrototypeValidationUnity.log"

# Windows / Android 构建
& $UnityExe -batchmode -nographics -quit -projectPath $ProjectRoot `
  -executeMethod GojuonIsekai.Editor.PrototypeBuildMenu.BuildWindows `
  -logFile "$ProjectRoot\BuildReports\WindowsBuildUnity.log"
& $UnityExe -batchmode -nographics -quit -projectPath $ProjectRoot `
  -executeMethod GojuonIsekai.Editor.PrototypeBuildMenu.BuildAndroid `
  -logFile "$ProjectRoot\BuildReports\AndroidBuildUnity.log"
```

## 构建

- Windows：`Tools/Gojuon Isekai/Build Windows Prototype`
- Android：`Tools/Gojuon Isekai/Build Android Prototype`

Windows 是本次主要可执行交付：`Builds/Windows/GojuonIsekai_Prototype_0.2/GojuonIsekai_Prototype_0.2.exe`，另有分发 ZIP 与 SHA-256 清单。Task 9 已从最新源码实际重建，移除包含宿主绝对路径的 `BurstDebugInformation_DoNotShip` 调试目录，并验证 156 项 ZIP 结构、根 EXE、哈希及无 staging；见 `BuildReports/WindowsBuild.log`。无需 Unity 的仓库发布副本为 `Releases/GojuonIsekai_Prototype_0.2_Windows.zip`。

Android 未在 Task 8 runtime 修复后重建，历史实验 APK 已过期并从当前总包、manifest 和校验清单排除。Android 真机安装、启动、视觉、音频与持久化均未验证，不得把历史“APK 曾生成”表述为当前版本可用。

完整交付 ZIP 同时包含源码、脱敏验证证据、Windows 构建、`Releases/` 发布副本与 `Tools/Verify-ReleasePrivacy.ps1`。包内 `PACKAGE_CONTENT_SHA256SUMS.txt` 只校验选定包成员；总 ZIP 自身的 SHA-256 仅放在包外的 `GojuonIsekai_UnityPrototype_0.2_Optimized_SHA256.txt` 与 `SHA256SUMS.txt`，避免自引用循环。

构建流水线先在 staging 中构建，成功且产物非空后才发布；失败或不可用时清理本次 staging/最终目标，避免把旧产物误认作新构建。

## 已知限制

详见 `KNOWN_ISSUES.md`。最重要的限制是：角色、背景、特效与读音是程序化占位内容；尚未完成日语母语者录音审核、目标 Android 真机验证、人工视觉/音频可用性试玩和多设备 Safe Area/触感检查。
