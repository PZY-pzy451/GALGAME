# 五十音异世界 0.2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把 Unity 空模板实现为可自动初始化、可测试、可构建和可打包的「あ」教学剧情垂直切片。

**Architecture:** 单一 Bootstrap 场景承载由运行时工厂创建的响应式 UI；纯 C# 领域服务负责题目、战斗、学习、剧情与存档。Editor 工具生成/修复场景与 Player Settings，所有验证可从命令行执行。

**Tech Stack:** Unity 2022.3.62f3c1、C#、uGUI/TextMeshPro、URP 2D、Unity Test Framework、JSON/JSONL。

## Global Constraints

- 保持 Unity `2022.3.62f3c1`，不得升级 Unity 6。
- 原型版本 `0.2`；公司名 `沧州旅者教育科技有限公司`。
- 横屏、离线可完成、无麦克风/定位/联系人/额外存储权限。
- 所有占位美术/音频明确标记 `PLACEHOLDER`。
- 正式发音发布前必须替换为日语母语者审核录音。
- 不开放抽卡、养成、排行、商店、付费、云存档或实时发音评分。

---

### Task 1: 领域模型与测试程序集

**Files:**
- Create: `Assets/Scripts/GojuonIsekai.Runtime.asmdef`
- Create: `Assets/Tests/EditMode/GojuonIsekai.EditModeTests.asmdef`
- Create: `Assets/Tests/EditMode/QuestionDataTests.cs`
- Create: `Assets/Tests/EditMode/LearningServiceTests.cs`
- Create: `Assets/Tests/EditMode/BattleStateTests.cs`
- Create: `Assets/Tests/EditMode/StoryResultTests.cs`
- Create: `Assets/Scripts/Battle/QuestionData.cs`
- Create: `Assets/Scripts/Battle/QuestionValidator.cs`
- Create: `Assets/Scripts/Battle/QuestionShuffler.cs`
- Create: `Assets/Scripts/Battle/TutorialBattleMachine.cs`
- Create: `Assets/Scripts/Learning/AnswerResult.cs`
- Create: `Assets/Scripts/Learning/LearningService.cs`
- Create: `Assets/Scripts/Dialogue/StoryFlow.cs`

**Interfaces:** Produces `QuestionValidationResult Validate(QuestionData)`, `IReadOnlyList<string> ShuffleOptions(QuestionData, Random)`, `BattleTransition SubmitAnswer(string)`, `void RecordAnswer(AnswerResult)`, and deterministic story reachability.

- [ ] Write tests for invalid IDs/options/audio, shuffle immutability, learning deduplication, battle state/assist/completion-once, and all expression paths.
- [ ] Run EditMode tests in an isolated copy and verify RED because runtime types do not exist.
- [ ] Implement the minimal serializable models and pure services.
- [ ] Run tests and verify GREEN with zero failures.
- [ ] Commit `feat: add tested prototype domain systems`.

### Task 2: 安全存档、设置与事件日志

**Files:**
- Create: `Assets/Tests/EditMode/SaveServiceTests.cs`
- Create: `Assets/Scripts/Save/PrototypeSaveData.cs`
- Create: `Assets/Scripts/Save/JsonFileSaveService.cs`
- Create: `Assets/Scripts/Settings/PrototypeSettings.cs`
- Create: `Assets/Scripts/Settings/SettingsService.cs`
- Create: `Assets/Scripts/Core/LocalEventLogger.cs`

**Interfaces:** `ISaveService` exposes `HasValidSave/Load/Save/DeleteSave`; file paths are injectable for tests. Settings use a distinct file and event logging appends privacy-safe UTF-8 JSON Lines.

- [ ] Write tests for Unicode, null-list migration, backup recovery, corrupt-both fallback, delete, and save/settings isolation.
- [ ] Verify RED, implement temp-validate-backup-replace flow, then verify GREEN.
- [ ] Commit `feat: add resilient local persistence`.

### Task 3: 数据化剧情、问题与音频服务

**Files:**
- Create: `Assets/Resources/Data/PrototypeStory.json`
- Create: `Assets/Resources/Data/PrototypeQuestions.json`
- Create: `Assets/Scripts/Dialogue/StoryModels.cs`
- Create: `Assets/Scripts/Dialogue/StoryService.cs`
- Create: `Assets/Scripts/Audio/IAudioService.cs`
- Create: `Assets/Scripts/Audio/ProceduralAudioService.cs`
- Create: `Assets/Scripts/Core/PrototypeFeatures.cs`

**Interfaces:** Story nodes carry speaker/text/background/character/trigger/choices. Audio keys include all ten required keys and safely synthesize placeholder vocabulary/SFX clips once at startup.

- [ ] Add data parsing/reachability tests and verify RED.
- [ ] Add the complete classroom→library→forest→battle→completion node graph and two question records.
- [ ] Implement story/audio loading with explicit ID/key diagnostics and safe fallback.
- [ ] Verify tests and commit `feat: add data-driven story and placeholder audio`.

### Task 4: 运行时 UI 与完整流程

**Files:**
- Create: `Assets/Scripts/UI/PrototypeTheme.cs`
- Create: `Assets/Scripts/UI/RuntimeUiFactory.cs`
- Create: `Assets/Scripts/UI/SafeAreaFitter.cs`
- Create: `Assets/Scripts/UI/PrototypeViews.cs`
- Create: `Assets/Scripts/Feedback/FeedbackController.cs`
- Create: `Assets/Scripts/Feedback/HapticService.cs`
- Create: `Assets/Scripts/Core/PrototypeAppController.cs`
- Create: `Assets/Scripts/Core/RuntimeBootstrap.cs`

**Interfaces:** `PrototypeAppController` switches MainMenu/Story/Battle/Settings/Completion views; views emit typed callbacks and never own business answers. Feedback coroutines always restore input locks.

- [ ] Add PlayMode smoke test hooks and verify the initial missing-flow failure.
- [ ] Build responsive 1920×1080 reference Canvas with safe area and dynamic CJK font fallback.
- [ ] Implement typewriter two-click behavior, choices, safe listening, shuffled answer buttons, two error spells, assist and completion page.
- [ ] Add autosave/event calls at required nodes and verify smoke path.
- [ ] Commit `feat: deliver playable kana prototype flow`.

### Task 5: Editor 初始化、验证与构建

**Files:**
- Create: `Assets/Scripts/Editor/GojuonIsekai.Editor.asmdef`
- Create: `Assets/Scripts/Editor/PrototypeInitializer.cs`
- Create: `Assets/Scripts/Editor/PrototypeValidator.cs`
- Create: `Assets/Scripts/Editor/PrototypeBuildMenu.cs`
- Create: `Assets/Tests/EditMode/ValidatorTests.cs`
- Generate: `Assets/Scenes/Bootstrap.unity`
- Modify: `ProjectSettings/ProjectSettings.asset`
- Modify: `ProjectSettings/EditorBuildSettings.asset`

**Interfaces:** Menu methods are idempotent and expose command-line-callable `InitializeOrRepair`, `ValidateFromCommandLine`, `BuildWindows`, and `BuildAndroid`.

- [ ] Write validator tests for missing scene, duplicate IDs, feature flags and company footer; verify RED.
- [ ] Implement idempotent initializer and structured Errors/Warnings/Passed report.
- [ ] Configure product/company/version/orientation/application ID and Bootstrap scene.
- [ ] Implement build preflight, logs, build outputs and hashes; verify tests.
- [ ] Commit `feat: add prototype editor and build pipeline`.

### Task 6: 真实 Unity 验证与构建

**Files:**
- Create/update: `BuildReports/EditModeResults.xml`
- Create/update: `BuildReports/EditModeTests.log`
- Create/update: `BuildReports/PrototypeValidation.log`
- Create/update: `BuildReports/WindowsBuild.log`
- Create/update: `BuildReports/AndroidBuild.log`

- [ ] Create a clean isolated verification copy so the open Editor is not interrupted.
- [ ] Run BatchMode initialization and compile; expected exit code 0 and no `error CS`.
- [ ] Run EditMode tests; expected all tests pass.
- [ ] Run data validation; expected zero Errors.
- [ ] Run Windows build; expected executable at `Builds/Windows/GojuonIsekai_Prototype_0.2/`.
- [ ] Record Android as unavailable if `AndroidPlayer` is absent; do not claim APK generation.

### Task 7: 文档与交付包

**Files:**
- Create: `README_启动说明.md`, `CHANGELOG_0.2.md`, `KNOWN_ISSUES.md`, `PACKAGE_MANIFEST.json`, `SHA256SUMS.txt`
- Create: `Docs/IMPLEMENTATION_REPORT.md`, `Docs/VALIDATION_REPORT.md`, `Docs/DESIGN_LENS_REVIEW.md`, `Docs/PLAYTEST_GUIDE.md`, `Docs/FILE_CHANGE_LIST.md`
- Create: `GojuonIsekai_UnityPrototype_0.2_Optimized.zip`
- Create: `GojuonIsekai_UnityPrototype_0.2_Optimized_SHA256.txt`

- [ ] Write reports from actual command evidence, clearly separating implemented/static/compiled/tested/built/unverified.
- [ ] Package full project without Library/Temp/Logs/obj/.vs/.idea/BuildCache or incomplete builds.
- [ ] Calculate and cross-check SHA-256 for ZIP and key files.
- [ ] Run archive listing and JSON/UTF-8/static consistency checks.
- [ ] Commit `docs: add prototype delivery package metadata` and push the feature branch.

