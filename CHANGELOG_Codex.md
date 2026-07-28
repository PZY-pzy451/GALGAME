# Codex Changelog

## Release — V7.0.0 完整可运行包（2026-07-28）

- 将客户端、内容、Windows 文件/产品版本和 Android versionName 统一升级为 7.0.0，Android versionCode 升级为 70000。
- 使用 Godot 4.7.1 Release 模板导出 Windows x64 嵌入式 PCK 单文件 EXE 和 Android arm64 APK。
- 生成 Windows、Android 与双平台统一三个 ZIP，并附运行/安装说明、Godot Engine 许可和 SHA-256 清单。
- 当前工作区已有的 Bootstrap 场景与主 Theme 修改进入实际导出，但继续保留为用户未提交修改。

### 验证

- Godot 4.7.1 headless 编辑器解析、`C03_BOOTSTRAP_OK` 与 `ALL_HEADLESS_SUITES_OK: 40 tests`。
- Windows 原始 EXE 与 ZIP 解包版均实际启动并以退出码 0 结束，文件/产品版本为 7.0.0.0。
- Android 包名 `com.zhenqing.gojuisekai`、versionCode 70000、versionName 7.0.0、API 24–36、仅 `arm64-v8a`。
- APK Signature Scheme v2/v3 均通过，签名者为 1；本验收包使用 Godot 本地测试证书。
- 三个 ZIP 重新解压后，EXE/APK 哈希与导出目录完全一致。
- 统一包 SHA-256：`934EF192E893A22B015517A8FAF20D0B29405A72AB1C2DFD827278DF7044C769`。

## N17 — V7.0 自动测试（2026-07-28）

- 新增 `tests/v7_test_manifest.json`，按固定顺序收录 N00–N17 共 18 个内容测试，并记录四条跨任务验收覆盖关系。
- 新增 N17 Godot 审计场景，直接验证 19 章唯一来源映射、36 件关键物品与 5 条失败记录不可交易、13 名角色的四类关系边界零扣减及六种答案唯一提交。
- 将原运行器升级为可执行任意清单，并要求每个 Godot 子进程同时满足零退出码与明确 `_OK` 成功标记，避免解析失败被帧上限误报成功。
- 新增 V7 独立入口和基础/V7 共 40 项统一入口；原有 V6.0 22 项默认命令保持兼容。
- 战斗对象仍统一为 `ActionItemViewModel`，未新增任何禁止系统或改变 V6.0 UI/UX 架构。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N17_AUTOMATED_ACCEPTANCE_OK: 19 mappings, 41 protected records, 4 boundaries, 6 single-submit modes`。
- `V7_N00_N17_SUITE_OK: 18 tests`。
- `HEADLESS_SUITE_OK: 22 tests`。
- `ALL_HEADLESS_SUITES_OK: 40 tests`。
- `APP_FULL_FLOW_OK: 136 verified steps` 与 `C18_VERTICAL_SLICE_OK: 136 verified steps`，首战只在第三回合敌人生命归零后结算。

## N16 — V7.0 结局与二周目（2026-07-28）

- 新增静态类型 `EndingFlowData`、`EndingState`、`EndingFlowLoader` 与独立 JSON，严格关联 C16、E00、五件失败记录及三件结局物品。
- `EndingState` 使用单调状态机保存众声录改名、空白标签、最终等待、尾声完成和三个永久解锁；未知字段、倒计时、提前解锁与回退状态均被拒绝。
- `ChapterSaveState` 升级到 schema v4，并新增二周目快照命令；只重建剧情运行区块，完整复制学习、关系、失败记录和结局元进度。
- 共用章节框架新增真实 C16/E00 控件、异步输入锁、错误重试、合书导航、回看/复习/二周目入口与二周目标签输入；View 只渲染 ViewModel 并发 Signal。
- 章节目录新增受存档验证的回看模式，复用全部 19 章入口；普通模式下 E00 会在 C16 完成以前保持锁定。
- 战斗对象仍统一为 `ActionItemViewModel`，没有新增卡牌、抽取、交易、支付、排行、评级或后端。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N16_SUITE_OK: 17 tests`。
- `N16_ENDING_NEW_GAME_PLUS_OK: codex, blank label, replay, mastery preserved`。
- N04、N06、C08、N08、N14、N15、C10 相关回归全部通过。
- `APP_FULL_FLOW_OK: 136 verified steps`，包含首战三回合胜利门禁。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N15 — V7.0 失败记录系统（2026-07-28）

- 新增静态类型 `FailureRecordData`、`FailureRecordState`、`FailureRecordLoader` 与独立 JSON，严格建模五件永久失败记录。
- Loader 校验稳定 ID、固定顺序、来源章节、正史标记、可选既有物品、C16 名称及不可交易规则，拒绝重复、乱序、杜撰来源和未知物品。
- `ChapterSaveState` 升级为 schema v3，新增独立 `failure_record_state`；v1/v2 自动迁移，记录只能单调追加，C16 读取只能为空或完整五条。
- `ChapterFrameworkController` 校验记录归属并异步调用 `SaveService`；写入期间发布输入锁，失败保留待重试快照，成功后重新读取持久状态。
- 共用 View 动态生成真实记录按钮、来源文字、保存进度、错误重试和 C16 读取入口；Screen 只负责连接 Signal，Autoload 不持有具体控件。
- 战斗对象仍统一为 `ActionItemViewModel`，没有新增 CardType、CardRole、EffectResolver、DeckBuilder、抽卡、支付、排名或后端。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N15_SUITE_OK: 16 tests`。
- `N15_FAILURE_RECORD_SYSTEM_OK: 5 permanent records, C16 read, schema v3`。
- N04、C05、N06、N08、N14 相关回归全部通过。
- `APP_FULL_FLOW_OK: 136 verified steps`，包含首战三回合胜利门禁。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N14 — V7.0 众声篇章节框架（2026-07-28）

- 新增静态类型 `GlobalDeletionState`、`VoicedChapterFrameworkData`、`VoicedChapterFrameworkLoader` 与六章独立 JSON 配置。
- C12–C16/E00 各自拥有 `PackedScene`，继续复用 ChapterFramework 的 ViewModel/Controller/View/Screen；UI 只渲染只读状态并发 Signal，Controller 负责跨数据校验。
- 清音篇 Loader 将 C11 的下一章扩展为 C12；框架 Controller 和章节目录 Controller 合并两套已验证数据，目录扩展为 19 条。
- View 使用真实 `Label` 显示众声阶段、目标假名及白钟五类删除状态；场景路径支持 `scenes/seion/` 与 `scenes/voiced/`，没有把具体控件放入 Autoload。
- 删除状态校验覆盖类别白名单、章节顺序、删除后不可提前恢复、C16 全删除、E00 全恢复，并拒绝 N15 的具体记录字段。
- 战斗对象仍统一为 `ActionItemViewModel`，没有新增 CardType、CardRole、EffectResolver、DeckBuilder、抽卡、支付、排名或后端。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N14_SUITE_OK: 15 tests`。
- `N14_VOICED_CHAPTER_FRAMEWORK_OK: 6 scenes, voiced data, deletion state`。
- `N08_SEION_CHAPTER_FRAMEWORK_OK: 11 scenes, 19 catalog entries`、`N09_LEARNING_UNIT_MAPPING_OK`、`N10_ENCOUNTER_DATA_FRAMEWORK_OK`、`N13_COMPLETE_SILENCE_OK`。
- `APP_FULL_FLOW_OK: 136 verified steps`，包含首战三回合胜利门禁。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N13 — V7.0 完全静音模式（2026-07-28）

- 新增静态类型 `SilentModeData`、`SilentSignatureData`、Loader 与 C11 独立数据配置，校验章节、遭遇、阶段、角色映射、四轮顺序及触觉序列。
- `SilentModeController` 实现 `LOADING/PLAYING_CUE/AWAITING_CHOICE/FEEDBACK/COMPLETED/ERROR` 状态机；特征播报与反馈期间锁定选择，错误选择安全重播。
- 四种同伴特征分别使用呼吸环、铠甲片、尾尖曲线和肚鸣涟漪，并配有不同振动长度与强度；完成需要四名同伴全部被辨认。
- `SilentModeOverlay` 内没有 `Label`、`RichTextLabel`、文本输入或 `AudioStreamPlayer`；所有按钮文字为空，关闭、重试和状态反馈由 `SilentSignatureGlyph` 绘制。
- C11 框架 Controller 只发布经过 Loader 校验的只读配置，View 发出入口 Signal，Screen 组合 Overlay；Autoload 不持有具体控件。
- 结果载荷不包含正确率、伤害、评级、排名、物品交易或永久关系变化，战斗行动对象仍只有 `ActionItemViewModel`。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N13_SUITE_OK: 14 tests`。
- `N13_COMPLETE_SILENCE_OK: 4 companions, haptic + visual only, C11 entry`。
- `N08_SEION_CHAPTER_FRAMEWORK_OK`、`N10_ENCOUNTER_DATA_FRAMEWORK_OK`、`N12_WAIT_CONSENT_OK`。
- `APP_FULL_FLOW_OK: 136 verified steps`，包含首战三回合胜利门禁。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N12 — V7.0 等待与同意交互（2026-07-28）

- 新增静态类型 `WaitConsentInteractionData`、Loader 与两条正史配置，覆盖 P00 未完成便签许可和 C07 白茧十次呼吸。
- `WaitConsentController` 实现 `LOADING/READY/INHALE/EXHALE/COMPLETED/ERROR` 状态机；一次呼吸只有完成吸气和呼气后才计数，阶段进行中锁定重复输入。
- C07 呼吸只显示已完成次数与十个真实 Godot 进度节点，不显示剩余秒数；催促会把已有呼吸清零并记录中断，不提交答案或修改关系。
- P00 许可的同意与拒绝均为有效唯一终态；拒绝结果明确保留 `refusal_valid`，结构化载荷不含评分、伤害、排名或永久关系变化。
- Loader 与 Controller 同时拒绝倒计时、截止时间和自动完成字段；非法配置进入 ERROR、显示真实错误文本并保留重试入口。
- 新增 `WaitConsentOverlay`，C07 清音篇框架页可通过真实按钮打开十次呼吸；暂时离开不会被视为失败。
- 未提前实现 N13 完全静音或 N16 尾声逻辑，战斗行动对象仍只有 `ActionItemViewModel`。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N12_SUITE_OK: 13 tests`。
- `N12_WAIT_CONSENT_OK: 10 breaths, valid refusal, no countdown`。
- `N02_PROLOGUE_STORY_OK`、`N08_SEION_CHAPTER_FRAMEWORK_OK`、`N10_ENCOUNTER_DATA_FRAMEWORK_OK`。
- `APP_FULL_FLOW_OK: 136 verified steps`，包含首战三回合胜利门禁。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N11 — V7.0 多模态表达接口（2026-07-28）

- 新增静态类型 `MultimodalExpressionData`、独立 Loader 与五条数据配置，统一支持音频选择、文本输入、排序、手势图标和证据组合。
- Loader 校验表达 ID、章节引用、模式白名单、音频键、选项/排序项唯一性、手势图标和证据最小/最大组合范围，并拒绝重复 ID 与错误字段类型。
- `QuestionController` 保留 V6 `SELECT` 兼容，同时统一验证五种 N11 模式；只发布包含表达/章节/模式/值/辅助状态的结构化提交，不生成正确率、伤害、评级或关系变化。
- `QuestionOverlay` 使用真实 Godot `Button`、`Label` 和文本输入节点呈现所有模式；手势提交稳定 ID，证据支持选择、取消、数量门控、上限禁用和唯一提交锁。
- 证据组合仅表达 C14 的声音、文字、手势、波形和同伴协作，不加入出售、分解、抽取、计分或排名系统；等待同意与完全静音分别留给 N12/N13。
- 旧选择、输入、排序与标准/慢速音频互斥行为保持兼容，战斗行动对象仍只有 `ActionItemViewModel`。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N11_SUITE_OK: 12 tests`。
- `N11_MULTIMODAL_EXPRESSION_OK: 5 modes, 5 structured submissions`。
- `C13_QUESTION_OVERLAY_OK`、`N03_CHAPTER_ONE_SLICE_OK`。
- `APP_FULL_FLOW_OK: 136 verified steps`，包含首战三回合胜利门禁。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N10 — V7.0 遭遇数据框架（2026-07-28）

- 新增静态类型 `EncounterPhaseData`，并扩展 `EncounterData` 为目标、机制、有序阶段、阶段演出请求、完成条件、结算规则和结算演出请求的完整数据框架。
- `encounters.json` 从五列摘要升级为 16 个对象、48 个阶段；覆盖 C01–C09、C10B、C11–C16，P00/C10A/E00 保持无独立遭遇。
- Loader 拒绝旧数组格式、空目标、空阶段、重复阶段 ID、空演出、空完成条件、空结算和同章多个独立遭遇，并将唯一有效实例挂接到章节。
- ENC-01 的 `listen/shape/recall` 与现有 C01 运行战斗配置保持一致；仍只使用 `ActionItemViewModel`，没有创建 CardType、CardRole、EffectResolver 或 DeckBuilder。
- 清音篇 Controller 将遭遇转换为只读 ViewModel，View 通过真实 Godot `Label` 展示目标、阶段、演出请求和结算；C10A 显示无独立遭遇。
- C02–C09、C10B、C11 的框架遭遇状态升级为 `CONFIGURED`，C10A 为 `NOT_APPLICABLE`；Loader 按章节实际挂接关系校验状态。
- 框架页面布局压缩并扩展内容面板，1280×720 的真实鼠标用例仍可点击 C02 下一章进入 C03。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N10_SUITE_OK: 11 tests`。
- `N10_ENCOUNTER_DATA_FRAMEWORK_OK: 16 encounters, 48 phases`。
- `N00_CONTENT_SCHEMA_OK`、`N08_SEION_CHAPTER_FRAMEWORK_OK`、`N09_LEARNING_UNIT_MAPPING_OK`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N09 — V7.0 学习单元映射（2026-07-28）

- 扩展静态类型 `LearningUnitData`，把目标假名、场景词汇、允许题型、复习方向、复习来源和情绪安全标签纳入统一 Schema。
- `learning_map.json` 的 P00–E00 共 19 章均配置完整学习单元；每章必须且只能关联一个单元，单元 ID 固定为 `<chapter_id>_LEARN`。
- 题型仅允许现有 `SELECT`、`INPUT`、`SORT`；拒绝空假名、空词汇、空题型、未知题型、重复值、自我复习、未知复习来源和指向当前/未来章节的复习依赖。
- C10 保持 C10A や行与 C10B ら行独立映射；C11 配置 わ・を・ん和清音篇九个复习来源，后续章节沿严格向前的复习图继续承接。
- 清音篇 Controller 将学习单元转换为只读 ViewModel，View 使用真实 Godot `Label` 展示假名、词汇、题型中文名、复习来源、复习方向和情绪安全；章节目录假名字形也改为同源映射。
- C02–C11 的框架学习状态从 `NOT_CONFIGURED` 升级为 `CONFIGURED`；未提前实现 N10 遭遇阶段、计分、奖励或新题型。
- 扩大框架内容面板以保持 1280×720 下下一章按钮可见可点，并把 headless 套件默认安全帧上限提高到 10000，避免完整流程被提前正常退出。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N09_SUITE_OK: 10 tests`。
- `N09_LEARNING_UNIT_MAPPING_OK: 19 units, 3 question modes`。
- `N00_CONTENT_SCHEMA_OK`、`C08_CHAPTER_SELECT_OK`、`N08_SEION_CHAPTER_FRAMEWORK_OK`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N08 — V7.0 清音篇章节框架（2026-07-28）

- 新增静态类型 `ChapterFrameworkData`、`ChapterFrameworkLoader` 与 `seion_chapter_framework.json`，严格配置 C02–C09、C10A、C10B、C11 共 11 个清音篇框架。
- 校验 11 个章节 ID、清音篇归属、前后顺序、Mock 起始状态和 `PackedScene`；C09→C10A→C10B→C11 必须连续，不能合并或跳过。
- 新增章节框架 ViewModel/Controller/View/Screen 分层和 11 个独立 `PackedScene`，以真实 Godot 文本节点展示章节核心、目标、学习方向、遭遇摘要、验收语义和 Mock 状态。
- 章节目录从 V6 旧 8 条 Mock 升级为 V7 的 13 条真实入口；P00/C01 保持可游玩，C02–C11 可进入框架预览。
- 相邻章节导航由 Controller 校验并立即锁定输入；SceneRouter 只对显式 `allow_same_route` 的框架替换开放同路由新载荷，普通重复请求继续拒绝。
- 框架页覆盖加载、错误、重试、返回目录、上一章、下一章和输入锁，且没有提前实现 N09 学习单元、N10 遭遇阶段或后续玩法。
- 完整真实点击流新增“章节目录 → C02 → C03 → 恢复目录 → P00”，验证步骤由 128 增至 136。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N08_SUITE_OK: 9 tests`。
- `N08_SEION_CHAPTER_FRAMEWORK_OK: 11 scenes, 13 catalog entries`。
- `C06_SCENE_ROUTER_OK`、`C08_CHAPTER_SELECT_OK`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N07 — V7.0 地点与章节地图（2026-07-28）

- 从交付包导入 `locations.json` 的 16 个地点，新增 `LocationData`，由 `NovelContentLoader` 统一校验地点 ID、章节引用和占位场景路径。
- 建立地点与 19 个章节的双向关联；支持 `C16投影` 等带说明的章节引用，现实教室解析为 P00/C07/C16，旧图书馆解析为 P00/C12/E00。
- 新增 `LocationMapViewModel`、`LocationMapController` 和 `LocationMapView`，首页“地点地图”可浏览 16 个地点，并按源数据生成多个章节入口。
- 新增地点占位页的 ViewModel/Controller/View/Screen 分层，以及 16 个可独立加载的 `PackedScene`；占位页只建立数据与导航骨架，没有提前实现 N08 正式章节内容。
- 地图章节入口由 Controller 校验，非法地点和地点外章节会被拒绝；合法入口通过 CommonOverlay 发出载荷，并由 SceneRouter 进入对应地点场景。
- 完整真实点击流新增“首页 → 地点地图 → 旧图书馆 → E00 占位场景 → 返回首页”，验证步骤由 121 增至 128。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK: 19 chapters, 13 characters, 36 items, 19 learning units, 16 encounters, 16 locations`。
- `N07_LOCATION_CHAPTER_MAP_OK: 16 locations, 19 chapters, 16 scenes`。
- `C07_HOME_SCREEN_OK`。
- `APP_FULL_FLOW_OK: 128 verified steps`。
- `C18_VERTICAL_SLICE_OK: 128 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N06 — V7.0 关键物品与众声录（2026-07-28）

- 扩展 `ItemData.related_chapter_ids`，由 `NovelContentLoader` 根据来源规则和章节物品表装配关联场景并拒绝无场景物品。
- 支持 `序章`、`尾声`、`全篇`、`C02起` 和多章节来源；白书→众声录关联 19 章，圆糖关联 C01/C05/E00，声音结晶从 C02 延续至尾声。
- 新增 `ItemCodexEntryViewModel`、`ItemArchiveViewModel`、`ItemArchiveController` 与 `ItemArchiveView`，从 `items.json` 生成 36 件物品档案。
- 众声录使用真实 Godot 标签与可聚焦滚动按钮展示来源、叙事/玩法功能、持久性和关联场景，并明确显示“不可出售 · 不可分解 · 不可抽取”。
- 首页底部导航新增众声录入口，通用覆盖层负责组合 Controller/View、模态输入阻断、错误重试和关闭恢复；没有添加交易、分解、抽取、货币或抽卡系统。
- 完整真实点击流新增“首页→众声录→手机发声软件→关闭”链路，步骤从 116 增至 121。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK` 至 `N06_KEY_ITEMS_CODEX_OK` 全部通过。
- `N06_KEY_ITEMS_CODEX_OK: 36 non-tradable items with related scenes`。
- `C07_HOME_SCREEN_OK`。
- `APP_FULL_FLOW_OK: 121 verified steps`。
- `C18_VERTICAL_SLICE_OK: 121 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N05 — V7.0 角色档案与关系事件（2026-07-28）

- 新增角色档案 ViewModel、Controller 与 View，从 `characters.json` 生成 13 人目录及角色弧、视觉母题、玩法/Godot 接口、关系说明和创作护栏。
- 首页阿芽陪伴信息改为内容源数据，点击后打开可滚动角色档案覆盖层；档案功能文字全部由真实 Godot `Label` 渲染。
- 新增静态类型 `RelationshipEventData` 与纯数据 `RelationshipState`，事件按 `event_id` 幂等，未知角色和非法命令被拒绝。
- 拒绝、休息、暂不原谅和答错被定义为受保护边界事件；即使收到负向变化，持久化前也会钳制为 `0`，同时保留事件记录。
- schema v2 向后兼容地增加独立 `relationship_state`；旧 v1/v2 存档自动补空区块，不与剧情旗标、学习进度或安全检查点混写。
- C01 火堆圆糖三分支生成阿芽关系事件：分享/表达喜欢为支持 `+1`，拒绝为边界事件 `0`；关系不影响战力或主线。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK` 至 `N05_CHARACTER_RELATIONSHIP_OK` 全部通过。
- `N05_CHARACTER_RELATIONSHIP_OK: 13 profiles, protected boundaries, persisted events`。
- `C05_SAVE_SERVICE_OK`、`C07_HOME_SCREEN_OK`、`N03_CHAPTER_ONE_SLICE_OK`、`N04_CHAPTER_STATE_SAVE_OK`。
- `APP_FULL_FLOW_OK: 116 verified steps`，包含 C01 支持事件的真实落盘断言。
- `C18_VERTICAL_SLICE_OK: 116 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N04 — V7.0 章节状态与安全存档（2026-07-28）

- 新增静态类型 `ChapterSaveState`，将 schema v2 规范化、增量合并、旧版迁移、摘要和恢复目标从磁盘 IO 中分离。
- `SaveService` 继续使用临时文件校验、原子替换、`.bak` 回退和完整快照重试；四块章节状态不会部分落盘。
- P00、C01 战后和 C01 完成三个生产流程均提交结构化 `chapter_state_update`，Bootstrap 在保存成功前保持局部与全局输入锁。
- 主菜单不再把“继续聆听”固定导航到首页，而是使用受白名单约束的安全检查点恢复到首页、P00→C01 起点或 C01 战后节点。
- schema v1 在读取时迁移到运行时 schema v2，回写后移除旧扁平字段；非法安全路由和未知 schema 版本会被拒绝。
- 完整流程新增断言，验证 P00/C01 的剧情节点、选择旗标、学习进度和安全节点互不覆盖。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N04_CHAPTER_STATE_SAVE_OK: schema v2, separated state, safe resume, migration`。
- `C04_MAIN_MENU_OK`、`C05_SAVE_SERVICE_OK`。
- `N02_PROLOGUE_STORY_OK`、`N03_CHAPTER_ONE_SLICE_OK`。
- `APP_FULL_FLOW_OK: 116 verified steps`、`C18_VERTICAL_SLICE_OK: 116 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N03 — V7.0 第一章纵向切片（2026-07-28）

- 抽取可复用 `StoryGraphLoader` 与 `ChapterStoryController`，P00/C01 共享图校验、打字机、选择、问答、重试和输入锁，章节子控制器只负责转场。
- 新增 C01 剧情与战斗 JSON；Screen 不嵌入第一章剧情文字或题目答案。
- C01 战斗继续统一使用 `ActionItemViewModel`，按听音、字形、无提示输入三回合处理「あ」，敌方生命按 `100 → 66 → 33 → 0` 结算。
- 题目没有标准音时隐藏播放控件；错误反馈新增真实“无害的错位魔法”标题、正确字形和数据化纠音。
- 战斗结果保留保存失败重试门控，并恢复到 `C01_AFTER_BATTLE`；姓名框和火堆使用真实 Godot 文本节点显示。
- 修复 QuestionOverlay 同帧重建按钮时的名称占用问题，保证第二阶段 `AnswerAButton` 仍可被真实鼠标命中。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK`、`N01_SOURCE_TRACEABILITY_OK`、`N02_PROLOGUE_STORY_OK`、`N03_CHAPTER_ONE_SLICE_OK`。
- `C09_NARRATIVE_OK`、`C11_BATTLE_STATIC_OK`、`C12_ACTION_ITEM_OK`、`C13_QUESTION_OVERLAY_OK`、`C14_FEEDBACK_OVERLAY_OK`、`C15_PAUSE_RESULT_OK`。
- `APP_FULL_FLOW_OK: 116 verified steps`、`C18_VERTICAL_SLICE_OK: 116 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N02 — V7.0 序章数据化（2026-07-28）

- 新增静态类型 `ChoiceData`、扩展 `StoryNodeData`，并用 JSON 驱动 P00 的 15 个剧情、选择、敲击、检查、问答和转场节点。
- 新增 `PrologueStoryLoader` 与独立 `PrologueController`，校验节点唯一性、引用可达性及必需节点，同时保留 V6 战后剧情控制器。
- 序章界面使用真实 Godot 文本节点渲染场景标题、选择提示和交互状态；动态选择按钮重建后保持稳定名称与真实鼠标可达性。
- 完整实现课堂三种等价朗读、两下敲击“我在”、便签阅读许可、手机消息/声音笔记本/波形、白书无惩罚问答、现实物品复查和进入言界。
- 进入言界时锁定输入，经 Bootstrap 保存进度到第一章安全节点后进入战斗；端到端用例继续验证敌人生命归零前不得结算。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK`、`N01_SOURCE_TRACEABILITY_OK`、`N02_PROLOGUE_STORY_OK`。
- `C08_CHAPTER_SELECT_OK`、`C09_NARRATIVE_OK`。
- `APP_FULL_FLOW_OK: 89 verified steps`、`C18_VERTICAL_SLICE_OK: 89 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。

## N01 — V7.0 源内容追踪（2026-07-28）

- 导入 19 条小说章节来源映射，并增加静态类型追踪模型与 CSV 加载校验器。
- 逐条校验 `P00`、`C01-C09`、`C10A/C10B`、`C11-C16`、`E00` 与章节标题、页码和篇章的一致性。
- 剧情页通过 ViewModel 在开发构建显示来源标签，发行模式隐藏；V6 `prologue` 路由兼容到 V7 `P00`。
- 将追踪 CSV 设置为原样保留，避免 Godot 翻译导入器改写内容或让原始文件缺失于导出包。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N01_SOURCE_TRACEABILITY_OK: 19 unique chapter mappings`。
- `C09_NARRATIVE_OK`。
- `HEADLESS_SUITE_OK: 22 tests`，现有 UI、战斗、存档与导航无回归。

## N00 — V7.0 内容 Schema 与加载器（2026-07-28）

- 导入小说改编 V7.0 的章节、角色、物品、学习和遭遇 JSON。
- 新增六类静态类型内容 Resource 与统一 `NovelContentLoader`，覆盖解析错误、必填字段、唯一 ID 和跨表引用校验。
- 将 19 章的流程数据转换为 189 个稳定节点 ID 的 `StoryNodeData`，保持 V6.0 UI/UX 页面架构不变。
- 增加 `tests/n00_content_schema_test.tscn`，同时验证内容数量、节点链、C10A/C10B 拆分和物品不可交易规则。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK: 19 chapters, 13 characters, 36 items, 19 learning units, 16 encounters`。
- `HEADLESS_SUITE_OK: 22 tests`，现有 UI、战斗、存档与导航无回归。

## FIX-001 — 战斗胜利条件门控（2026-07-28）

- 修复第一章首场战斗在敌人仍有生命时点击“结束回合”便提前进入结算的问题。
- 将回合结束校验收敛到 `BattleScreenController.complete_turn()`；仅当敌人生命小于等于 0 时进入 `RESULT` 并锁定输入。
- 敌人仍存活时递增回合、返回 `PLANNING`、清空行动队列并恢复行动资源，UI 只渲染控制器返回的阶段。
- 专项战斗流和完整真实点击流均改为三回合覆盖 `100 → 60 → 20 → 0`，明确断言前两回合不能请求结算。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 69 verified steps`。
- `C18_VERTICAL_SLICE_OK: 69 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。
- Windows 修复版 EXE 启动退出码：0。
- Android 修复版 APK：v2/v3 签名有效、仅 `arm64-v8a`。
- Windows EXE SHA-256：`C54B8C4F65167A32CCB9F35F6F64475A43AE5B6AE2D4D0FE44A80A55E54F5320`。
- Android APK SHA-256：`07FB33DFC053DB052E1006C8A902E29E25EA92DBB413B59B3E4E313AC60AB4A2`。

## C18 — 纵向切片联调与跨平台交付（2026-07-28）

- 将启动、菜单、首页、单词书、章节、剧情、战斗、题目、反馈、结算和战后剧情串为 69 步真实 Viewport 输入用例。
- 在结算阶段制造真实磁盘写入失败，验证页面保持、ERROR 状态、待重试快照、CommonOverlay 重试和保存成功后继续剧情的完整恢复链。
- 测试清单升级为 22 项并增加独立 `C18_VERTICAL_SLICE_OK` 入口；全套测试最终以 `HEADLESS_SUITE_OK: 22 tests` 和退出码 0 完成。
- Windows 导出版本更新为 6.0.0；导出的单文件 EXE 已实际 headless 启动并以退出码 0 结束。
- 新增 Android arm64 预设和 ETC2/ASTC 导入，导出 API 24–36、arm64-v8a 的签名 APK；官方 `apksigner` 验证 v2/v3 签名通过。
- 生成 Windows、Android 和双平台统一 V6.0.0 压缩包，并通过重新解压和 EXE/APK SHA-256 对比完成完整性验证。

### 验证

- `C18_VERTICAL_SLICE_OK: 69 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。
- Windows EXE 启动退出码：0。
- Android：包名 `com.zhenqing.gojuisekai`、versionCode `60000`、仅 `arm64-v8a`、v2/v3 签名有效。
- Windows EXE SHA-256：`C54B8C4F65167A32CCB9F35F6F64475A43AE5B6AE2D4D0FE44A80A55E54F5320`。
- Android APK SHA-256：`07FB33DFC053DB052E1006C8A902E29E25EA92DBB413B59B3E4E313AC60AB4A2`。

## C17 — 测试与快照（2026-07-27）

- 新增机器可读 `tests/test_manifest.json`，登记 21 个 headless 测试、7 个主要场景的专项/集成测试映射和 12 张 UI 状态快照。
- 新增 `tools/run_headless_tests.ps1`，检查 Godot 4.7.1 后按清单执行全套测试；任一测试非零退出时立即让总套件非零退出。
- 新增 C17 覆盖测试，验证测试场景可加载、主要场景均有多层测试、快照可读取且为 1920×1080。
- 对战斗题目、反馈、暂停、确认和回合结束等关键 Signal 做精确连接数检查，并连续创建/释放 AppRoot 验证 autoload Signal 不残留、不重复。
- 快照生成器现在会校验渲染图尺寸与保存结果并正确返回退出码；已用真实 Compatibility 渲染器刷新 12 张快照。

### 验证

- `HEADLESS_SUITE_OK: 21 tests`，总进程退出码为 0。
- `C17_TEST_COVERAGE_OK: 21 tests, 7 scenes, 12 snapshots`。
- `UI_SNAPSHOTS_OK: 12 images at 1920x1080`。
- 12 状态拼图目视检查通过，无明显裁切、重叠或缺失覆盖层。

## C16 — 输入与响应式（2026-07-27）

- 新增统一 `InputFocusPolicy`，集中处理鼠标、触摸、键盘/手柄确认与 Android 返回键语义。
- 页面默认焦点和 CommonOverlay 焦点环统一跳过隐藏、禁用及不可聚焦控件，关闭模态时也只恢复到仍然有效的焦点目标。
- ActionItem 点击、长按详情与 ActionSlot 点击支持 `InputEventMouseButton` 和 `InputEventScreenTouch` 同语义，并用触点 ID 阻止交叉释放。
- 新增 `ResponsiveLayout`，明确 1920×1080、`canvas_items + expand` 与 48/32 SafeArea 的窗口映射契约。
- 增加 `tests/c16_input_responsive_test.tscn`，覆盖 1920×1080、2160×1080、2400×1080、1920×1200、1440×1080、1280×720 六种画幅。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- 六种实际启动画幅均输出 `C16_INPUT_RESPONSIVE_OK: 6 aspect ratios`。
- `C15_PAUSE_RESULT_OK`、`BATTLE_FLOW_OK`、`UI_SMOKE_OK: 7 scenes`。
- `APP_FULL_FLOW_OK: 49 verified steps`。

## C15 — Pause 与 Result（2026-07-27）

- 暂停层按 BP-01/BP-02 固定为全屏遮罩和 720×740 面板，并显式维护暂停状态。
- 打开声音与设置只叠加 CommonOverlay，不关闭暂停层；只有继续、重开或放弃流程能改变暂停状态。
- 新增 `BattleResultViewModel` 与 `BattleResultController`，统一学习摘要、战斗摘要、重点词和保存门控。
- 结算页按 BR-01–BR-08 校准背景、剧情化标题、双摘要、重点词、复习、继续剧情和保存状态。
- 继续剧情请求必带 `save_result`；点击后显示保存中并锁定，失败留在结算、显示非纯颜色错误状态并允许重试。
- 结算文案不包含 S/A/B/C 等评级，仅提供学习与剧情反馈。
- 增加 `tests/c15_pause_result_test.tscn`，验证设置后仍暂停、结果坐标、无评级和保存成功前的继续门控。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C15_PAUSE_RESULT_OK`、`C14_FEEDBACK_OVERLAY_OK`。
- `BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 49 verified steps`。

## C14 — FeedbackOverlay（2026-07-27）

- 新增 `FeedbackViewState` 与 `FeedbackController`，统一管理正误结果、纠音信息、资源变化、重播、动画和完成锁。
- 按 FB-01–FB-07 实现世界特效层、正确结果条、纠音面板、重播/继续、资源浮字和全屏底层输入锁。
- 错误反馈固定显示“你的选择”“正确答案”“区分提示”三段信息，不使用负面评级。
- 正确反馈显示正确答案与简短鼓励；两类反馈都以资源浮字表达战斗变化。
- 全屏锁始终阻断底层战场，重播与继续作为白名单按钮保持可用；完成后所有重复操作被拒绝。
- 增加 `tests/c14_feedback_overlay_test.tscn`，真实验证底层阻断、正误分支、三段纠音、重播和唯一完成 Signal。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C14_FEEDBACK_OVERLAY_OK`、`C13_QUESTION_OVERLAY_OK`。
- `BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 49 verified steps`。

## C13 — QuestionOverlay（2026-07-27）

- 新增 `QuestionViewState` 与 `QuestionController`，把题型、题干、目标、音频、答案、辅助和提交锁统一为状态。
- 按 QS-01–QS-08 校准遮罩、主面板、双音频入口、目标区、答案区、辅助状态和面板级输入锁。
- 支持选择、文本输入和 Token 排序三种题型模板，并为后两者提供显式提交按钮。
- 默认选择题保留 `AnswerA/I/U/EButton` 和旧 `answer_submitted` Signal，同时增加结构化答案 Signal。
- 标准音与慢速音共用 `AudioService` 单实例状态；慢速播放记录 `assist_used` 并使用鼓励性提示。
- 任一题型提交后立即锁定且只发出一次答案；重置题目会安全清空选择、输入、排序辅助和提交状态。
- 增加 `tests/c13_question_overlay_test.tscn`，以真实鼠标覆盖三题型、语音互斥、辅助状态和唯一提交。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C13_QUESTION_OVERLAY_OK`、`C12_ACTION_ITEM_OK`。
- `BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 49 verified steps`。

## C12 — ActionItem 与 HandLayout（2026-07-27）

- 扩展 `BattleScreenController`，由 Controller 统一验证三槽队列、行动资源、移动、移除、撤回、未知项和阶段锁。
- 行动区按 BT-11–BT-18 校准队列、资源、抽取区、0–8 项 HandLayout、历史区和三个操作按钮。
- `HandLayout` 支持明确的 0 项空态和最多 8 个可见行动项；边缘留白与轻微扇形旋转不会越出容器。
- `ActionItemView` 只持有 `ActionItemViewModel`，支持点击选择、键盘确认、原生拖放 Payload、480ms 长按详情和取消拖拽回位。
- 无效或资源超限的放置不会破坏原队列；同一行动项移动到新槽会从旧槽移除。
- 增加 `tests/c12_action_item_test.tscn`，覆盖八个关键矩形、0/8 项、三槽校验、拖拽取消、长按详情和输入一致性。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C12_ACTION_ITEM_OK`、`C11_BATTLE_STATIC_OK`。
- `BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 49 verified steps`。

## C11 — Battle 静态框架（2026-07-27）

- 新增 `BattleViewModel` 与 `BattleScreenController`，统一提供玩家、状态、共鸣、敌人、意图、伙伴、阶段和通用行动资源 Mock。
- 按 1920×1080 契约校准玩家 HUD/状态列、共鸣、顶部功能、玩家/伙伴/敌人表现区、敌人 HUD/意图和行动资源。
- 玩家状态列限制最多五项；共鸣只显示 0–5 层通用资源，不绑定具体行动效果。
- 战斗阶段、敌方生命和行动资源通过 Controller 发布 ViewModel 同源刷新，安全重开恢复初始 Mock。
- 保留现有行动项、题目、反馈、暂停和结算状态机，未在 C11 提前改动 C12–C15 范围。
- 增加 `tests/c11_battle_static_test.tscn`，验证十个核心矩形、完整 Mock、动态 HUD 刷新和暂停系统按钮。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C11_BATTLE_STATIC_OK`、`BATTLE_FLOW_OK`。
- `UI_SMOKE_OK: 7 scenes`。
- `APP_FULL_FLOW_OK: 49 verified steps`。

## C10 — VocabularyScreen（2026-07-27）

- 将单词书拆分为 `VocabularyViewModel`、`VocabularyView` 与 `VocabularyController`，筛选、搜索、选择、详情和语音状态使用同一 ViewModel。
- 按 1920×1080 契约实现顶部导航/搜索、筛选栏、滚动词表、词条详情、标准音、慢速音和今日复习摘要。
- 完整提供 10 条词汇 Mock 与六类筛选；搜索同时匹配假名、汉字和释义，列表选择会同步刷新详情。
- 返回 Payload 保存筛选、搜索和词条选择，新 Controller 可恢复相同浏览状态。
- 标准音与慢速音统一接入单实例 `AudioService`；播放期间显示文字状态并禁用第二路入口，重叠请求被拒绝。
- 词表加载与无结果使用统一 Loading/Empty 组件；开始复习后立即锁定并唯一进入 Mock 战斗。
- 增加 `tests/c10_vocabulary_test.tscn`，以真实鼠标覆盖筛选、搜索、详情、音频互斥、状态恢复和复习导航。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C10_VOCABULARY_OK`。
- `C09_NARRATIVE_OK`、`UI_SMOKE_OK: 7 scenes`。
- `APP_FULL_FLOW_OK: 49 verified steps`。

## C09 — NarrativeScreen（2026-07-27）

- 将剧情页拆分为 `NarrativeViewModel`、`NarrativeView` 与 `NarrativeController`，View 只渲染对话/角色/选择并发出 Signal。
- 按 1920×1080 契约实现全屏背景、左/中/右三角色位、顶部控制、对话框、继续提示、剧情选择与全屏输入锁。
- 对话采用真实 Godot 文本逐字显示；打字期间第一次确认只完整显示当前行，下一次确认才推进节点。
- 剧情选择由 Controller 按标签路由；battle 标签进入 Mock 战斗并携带当前节点及恢复节点，提交后立即锁定且只发送一次。
- 返回请求携带当前 `narrative_index`，相同 Payload 可恢复到原剧情节点；战后剧情同样执行打字机并唯一返回首页。
- 增加 `tests/c09_narrative_test.tscn`，使用真实 Viewport 鼠标覆盖打字机、选择、锁、恢复节点和战后分支。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C09_NARRATIVE_OK`。
- `C08_CHAPTER_SELECT_OK`、`UI_SMOKE_OK: 7 scenes`。
- `APP_FULL_FLOW_OK: 49 verified steps`。

## C08 — ChapterSelect（2026-07-27）

- 将章节选择拆分为 `ChapterSelectViewModel`、`ChapterSelectView` 与 `ChapterSelectController`，以同一份章节数据刷新列表、预览、信息与解锁原因。
- 完整提供 8 个章节 Mock；左侧列表可滚动，锁定章节仍可选中查看，但不能进入。
- 按 1920×1080 契约还原顶部导航、章节列表、章节预览、章节信息和主操作，所有关键矩形误差不超过 8px。
- 解锁状态使用“◆/◇ + 文字”冗余表达；锁定进入请求复用同一解锁原因，开放章节只发出一次带章节 Payload 的 Narrative 导航。
- 主操作、章节列表与顶部导航建立键盘/手柄焦点路径；导航发出后立即启用局部输入锁。
- 增加 `tests/c08_chapter_select_test.tscn`，以真实 Viewport 鼠标输入验证滚动、锁定选中、同源刷新、进入与重复请求保护。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C08_CHAPTER_SELECT_OK`。
- `C06_SCENE_ROUTER_OK`、`C07_HOME_SCREEN_OK`、`UI_SMOKE_OK: 7 scenes`。
- `APP_FULL_FLOW_OK: 44 verified steps`。

## C07 — HomeScreen（2026-07-27）

- 将首页拆分为 `HomeViewModel`、`HomeView` 与 `HomeController`；View 只渲染状态并发出 Signal，Controller 负责导航、覆盖层和重复请求校验。
- 按 1920×1080 契约还原玩家摘要、系统按钮、主线主卡、今日复习、单词书、角色陪伴、系统状态、保存状态和底部导航。
- 首页使用完整 Mock 数据，同时用 `SaveService` 摘要统一章节进度、已学习词数和同步状态。
- “继续主线”作为唯一主 CTA，默认获得焦点；主要入口建立键盘/手柄方向导航，所有交互目标满足最小触控区。
- 保存状态使用图标与文字冗余表达；失败时显示可聚焦重试入口，导航请求后立即启用局部输入锁。
- 增加 `tests/c07_home_screen_test.tscn`，验证九个关键矩形、完整 Mock、主 CTA、保存状态、真实鼠标、焦点路径和重复导航锁。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C07_HOME_SCREEN_OK`。
- `C06_SCENE_ROUTER_OK`、`UI_SMOKE_OK: 7 scenes`。
- `APP_FULL_FLOW_OK: 44 verified steps`。

## C06 — SceneRouter（2026-07-27）

- `SceneRouter` 增加已注册路由、当前 Payload、待处理请求、事务状态和包含 Payload 的返回栈；所有对外查询均返回深拷贝。
- `go()`/`back()` 在请求发出时即占用路由事务，切换中拒绝第二次前进或返回；未知路由和当前路由重复切换会发布明确拒绝原因。
- 路由只在淡出目标页面完成后提交；取消或保存失败不会污染当前路由与返回栈。
- AppRoot 改为由 SceneRouter 提供返回目标并在切换成功后提交状态，仍只负责 PackedScene 实例化、Signal 连接和 CommonOverlay 过渡。
- 每个历史项同时保存路由与深拷贝 Payload；返回时恢复原 Payload，替换到已有历史路由时压缩循环历史。
- 场景过渡使用令牌式全局输入锁叠加淡入淡出遮罩，鼠标、键盘和手柄确认输入在整个事务期间均被阻断。
- 增加 `tests/c06_scene_router_test.tscn`，覆盖 Payload 隔离、重复请求、真实输入阻断、两级返回、替换压栈、根页面返回和非法路由。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C06_SCENE_ROUTER_OK`。
- `C00_PROJECT_SETUP_OK` 至 `C05_SAVE_SERVICE_OK`。
- `UI_SMOKE_OK: 7 scenes`、`BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 44 verified steps`。

## C05 — SaveService（2026-07-27）

- `SaveService` 增加 `IDLE/LOADING/SAVING/SUCCESS/ERROR/RECOVERED` 状态、错误信息、恢复来源和待重试快照。
- 保存流程改为临时文件写入与校验、现有主文件轮换为 `.bak`、临时文件替换主文件；任一步失败都会保留或尝试恢复原主文件。
- 主 JSON 损坏或字段无效时自动读取 `.bak`，并用已验证的备份修复主文件；解析损坏 JSON 不再污染 Godot 错误日志。
- 存档增加 schema 版本和安全节点，兼容旧格式并拒绝非法字段、越界进度及逃逸 `user://` 的存储路径。
- 新旅途和战斗结算导航会等待保存成功；保存期间同时启用页面局部锁和令牌式全局锁，失败停留原页并显示可重试错误模态。
- 保存失败保留待写快照；真实鼠标点击重试成功后才继续原导航，重复保存请求被锁定。
- 完整流程测试改用隔离的 `user://app_full_flow_test.json`，不会覆盖玩家主存档或 `.bak`。
- 增加 `tests/c05_save_service_test.tscn`，真实制造备份冲突、损坏 JSON 和缺失目录，验证原子性、恢复、状态流、输入锁和重试导航。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C05_SAVE_SERVICE_OK`。
- `C00_PROJECT_SETUP_OK`、`C01_DESIGN_SYSTEM_OK`、`C02_COMMON_OVERLAY_OK`、`C03_BOOTSTRAP_OK`、`C04_MAIN_MENU_OK`。
- `UI_SMOKE_OK: 7 scenes`、`BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 44 verified steps`。

## C04 — MainMenu（2026-07-27）

- 按 V6.0 1920×1080 坐标规范重建标题主菜单，品牌区、四个主操作、主题预览、系统按钮、最近回声和版本信息均落在 Safe Area 内。
- 新增独立的 `MainMenuViewModel`、`MainMenuView` 与 `MainMenuController`；View 只渲染 ViewModel 并发送 Signal，Controller 验证继续、重复导航和预览选择。
- “继续聆听”的启用状态与“最近的回声”卡片共用同一份存档快照；存档变化时同步刷新，0–1 Mock 进度统一转为百分比。
- 假名预览支持真实鼠标、键盘和手柄焦点选择；系统按钮提供延迟 Tooltip，主操作建立明确的循环焦点路径。
- 最近回声整卡可点击和聚焦，并由 Controller 打开同源详情；新旅途或继续请求发出后启用局部输入锁，避免重复提交。
- 增加 `tests/c04_main_menu_test.tscn`，自动验证关键坐标误差不超过 8px、触控区、存档联动、Controller 校验、预览选择和局部锁。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C04_MAIN_MENU_OK`。
- `C00_PROJECT_SETUP_OK`、`C01_DESIGN_SYSTEM_OK`、`C02_COMMON_OVERLAY_OK`、`C03_BOOTSTRAP_OK`。
- `UI_SMOKE_OK: 7 scenes`、`BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 44 verified steps`。
- 1920×1080 无存档/有存档实际渲染人工检查通过；1280×720、2400×1080 无错误运行。

## C03 — Bootstrap（2026-07-27）

- 新增独立的 `BootstrapViewModel`、`BootstrapView`、`BootstrapController` 与可注入失败次数的异步 Mock Loader。
- 启动页完整呈现加载进度、当前步骤、尝试次数、客户端版本和内容版本；加载期间使用全屏输入锁。
- 失败后停留在 Bootstrap，展示非纯颜色错误提示、恢复说明和至少 64×64 的重试按钮，并自动把焦点交给重试操作。
- 重试会重新进入加载态；成功后经统一淡入淡出进入 MainMenu，返回操作无法绕过启动错误。
- 客户端/内容版本统一由 `AppVersionInfo` 和项目设置提供，Bootstrap、MainMenu 与公告共用同一版本来源。
- 增加 `tests/c03_bootstrap_test.tscn`，通过真实 Viewport 鼠标输入覆盖 Mock 失败、错误、重试、输入锁和成功转场。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C03_BOOTSTRAP_OK`。
- `C00_PROJECT_SETUP_OK`、`C01_DESIGN_SYSTEM_OK`、`C02_COMMON_OVERLAY_OK`。
- `UI_SMOKE_OK: 7 scenes`、`BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 44 verified steps`。
- 1920×1080 加载态和错误态实际渲染人工检查通过。

## C02 — CommonOverlayLayer（2026-07-27）

- 新增非 Autoload 的 `OverlayController`，集中验证模态栈、Toast 队列和全局输入锁令牌。
- `CommonOverlayLayer` 支持嵌套模态、关闭栈顶恢复上一层、关闭末层恢复原焦点，以及模态内循环焦点导航。
- 模态遮罩、场景过渡和全局锁均阻止底层输入；全局锁支持多个异步操作安全叠加与逐一释放。
- Toast 队列最多显示三条，第四条自动淘汰最早项；支持点击/焦点关闭，并使用符号、文字和边框共同表达状态。
- 场景过渡改用 V6.0 动效 Token；设置、错误、状态和公告内容复用 C01 Token 与基础组件。
- 增加 `tests/c02_common_overlay_test.tscn`，用真实 Viewport 输入验证模态、Toast、过渡和全局锁。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `C02_COMMON_OVERLAY_OK`。
- `C00_PROJECT_SETUP_OK`、`C01_DESIGN_SYSTEM_OK`。
- `UI_SMOKE_OK: 7 scenes`、`BATTLE_FLOW_OK`。
- `APP_FULL_FLOW_OK: 44 verified steps`。
- 1920×1080 实际渲染人工检查通过。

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
