# 五十音异世界 UI/UX 实现进度

## 当前目标

依据 `五十音异世界_小说改编Codex交付包_V7.0.zip`，在已完成的 V6.0 UI/UX 纵向切片上，严格按照 `docs/v7/IMPLEMENTATION_PLAN.md` 的 N00-N17 顺序实现小说数据与场景骨架。

## V7.0 小说改编状态

- [x] N00 内容 Schema 与加载器：19 章、13 角色、36 物品、19 学习单元、16 遭遇及 JSON 校验。
- [x] N01 源内容追踪：19 条唯一映射、跨表一致性校验及剧情页开发模式来源标签。
- [x] N02 序章数据化：15 个 P00 节点、三种等价朗读、两下敲击、阅读许可、现实线索、白书问答与 C01 安全转场。
- [x] N03 第一章纵向切片：11 个 C01 剧情节点、四个通用行动项、三阶段「あ」战、姓名框、圆糖与火堆。
- [x] N04 章节状态与安全存档：当前 schema v4 分离剧情、选择、学习、关系、失败记录、结局状态和安全检查点，支持 v1/v2/v3 迁移与安全恢复。
- [x] N05 角色档案与关系事件：13 人数据档案、独立关系事件、边界零扣减、C01 圆糖分支与独立持久化。
- [x] N06 关键物品与众声录：36 件不可交易物品档案、来源规则、关联场景和首页众声录入口。
- [x] N07 地点与章节地图：16 个地点、19 章双向关联、16 个占位 PackedScene、多入口地图与完整导航。
- [x] N08 清音篇章节框架：C02–C11 共 11 个独立 PackedScene、严格相邻导航与 Mock 起始状态；N14 已把目录扩展为 19 条。
- [x] N09 学习单元映射：19 章假名/词汇/题型/复习方向配置、严格向前复习图、清音篇真实文本展示。
- [x] N10 遭遇数据框架：16 条遭遇、48 个有序阶段、目标/演出请求/完成条件/结算配置及框架展示。
- [x] N11 多模态表达接口：音频选择、文本、排序、手势图标与证据组合共用数据 Schema、Controller 校验和结构化无评分提交。
- [x] N12 等待与同意交互：C07 十次吸气/呼气、催促归零、P00 请求许可、有效拒绝、无倒计时与 C07 框架真实入口。
- [x] N13 完全静音模式：C11 关闭文字与标准音，以四种角色图形和触觉节奏完成同伴辨认。
- [x] N14 众声篇章节框架：C12–C16/E00 共 6 个独立 PackedScene、浊音数据、C11 跨篇导航及白钟五类删除状态骨架。
- [x] N15 失败记录系统：五件正史记录、永久单调保存、当前 schema v4、写入错误重试及 C16 完整读取。
- [x] N16 结局与二周目：众声录改名、空白标签、无倒计时尾声、19 章回看、自由复习和学习掌握继承。
- [x] N17 自动测试：独立 N00–N17 清单、四条跨任务审计、显式成功标记门控及 40 项完整运行入口。

## V6.0 实施状态

- [x] C00 工程初始化：规范入库、Godot 4.7.1、Compatibility、1920×1080、Theme、测试入口和无插件验收。
- [x] C01 设计 Token 与基础组件：唯一运行时 Token、Panel、按钮五态、Tooltip、Loading/Empty/Error、独立预览和自动验收。
- [x] C02 CommonOverlayLayer：模态栈、焦点恢复、Toast 三条上限、场景过渡、令牌式全局输入锁和自动验收。
- [x] C03 Bootstrap：异步加载进度、Mock 成功/失败、错误恢复、重试、输入锁和统一版本显示。
- [x] C04 MainMenu：参考图坐标还原、ViewModel/View/Controller、存档联动、最近回声、假名预览、焦点导航和局部输入锁。
- [x] C05 SaveService：原子写入、`.bak` 回退、主文件恢复、安全节点、状态流、失败重试和保存输入锁。
- [x] C06 SceneRouter：事务式 Payload、深拷贝返回栈、重复请求拒绝、替换历史压缩和全程过渡输入锁。
- [x] C07 HomeScreen：ViewModel/View/Controller、完整 Mock、主 CTA、保存状态、焦点导航和局部输入锁。
- [x] C08 ChapterSelect：升级为 19 条 V7 章节目录、同源预览/信息、可玩/框架状态、进入校验、焦点导航和局部输入锁。
- [x] C09 Narrative：三角色位、打字机、选择标签路由、提交锁、节点恢复和战后分支。
- [x] C10 Vocabulary：筛选、搜索、滚动词表、同源详情、互斥语音、状态恢复和复习入口。
- [x] C11 Battle 静态框架：HUD、状态、角色区、伙伴、敌人意图、阶段与通用行动资源 Mock。
- [x] C12 ActionItem 与 HandLayout：0–8 项、三槽 Controller 校验、点击/拖放、长按详情和取消回位。
- [x] C13 QuestionOverlay：选择/输入/排序、互斥双音频、辅助提示、结构化答案和唯一提交锁。
- [x] C14 FeedbackOverlay：正确条、三段纠音、资源浮字、底层锁、重播白名单和唯一完成。
- [x] C15 Pause 与 Result：设置后仍暂停、学习/战斗结算、无评级、保存状态和继续门控。
- [x] C16 输入与响应式：鼠标/触摸同语义、统一返回、有效焦点环、SafeArea 与六种画幅验证。
- [x] C17 测试与快照：22 项一键 headless 套件、7 场景覆盖映射、Signal 去重和 12 张状态快照。
- [x] C18 纵向切片联调：136 步真实输入、众声录、地点地图、C02/C03 框架预览、P00/C01 数据剧情、三阶段胜利门控、保存失败恢复、Windows/Android 导出与双平台交付包。

## 当前状态

- [x] 定位设计文档与 Godot 项目。
- [x] 完整提取并逐页检查设计文档。
- [x] 建立界面架构、主题与数据模型。
- [x] 实现设计稿包含的主要页面和交互。
- [x] 运行 Godot 静态检查与场景测试。
- [x] 启动项目并进行视觉验收。
- [x] 修复主菜单与战斗卡片的鼠标输入拦截问题。
- [x] 修复首场战斗敌人未击败便提前结算的问题。
- [x] 使用真实 Viewport 鼠标事件完成全流程端到端验证。
- [x] 导出并验证 Windows x64 单文件独立运行包。
- [x] 导出并验证 Android arm64 签名 APK。
- [x] 导出 V7.0.0 Windows/Android 完整运行包，完成启动、签名、版本、ABI、解包与 SHA-256 验证。
- [x] C00–C18 全部完成，22 项 headless 套件退出码为 0。
- [x] V7.0 N00–N17 全部完成，可从 P00 连续游玩到 C01 火堆结束，从安全节点恢复，浏览 13 人档案、36 件关键物品、16 个地点地图，预览 C02–E00 的章节框架、学习配置、遭遇流程和白钟删除状态，永久保存五件失败记录供 C16 读取，完成众声录、空白标签、章节回看、自由复习与保留学习掌握的二周目，并用 18 项 V7/40 项完整套件自动验收。

## 验收口径

- 项目可从 `project.godot` 直接运行。
- 设计稿中的主要页面均可通过真实交互到达。
- 界面在目标分辨率及常见窗口尺寸下无明显裁切或重叠。
- 无 GDScript 解析错误、无启动期错误。
- Windows/Android 产物可解包且与发布目录 SHA-256 一致。

## 完成摘要

- 主流程：启动 → 主菜单 → 首页 → 章节 → 剧情 → 战斗 → 结算 → 剧情/首页。
- P00 序章：镜前练习 → 课堂朗读 → 两下敲击 → 便签许可 → 旧图书馆三项现实线索 → 白书问答 → 进入言界。
- C01 第一章：静默森林 → 阿芽手势 → 听音/字形/无提示「あ」战 → 母亲回头 → 姓名框 → 火堆与圆糖。
- 辅助流程：单词书、复习入口、众声录、公告、帮助、设置、玩家档案、13 人角色档案、状态详情。
- 学习映射：P00–E00 共 19 单元，统一配置假名、词汇、选择/输入/排序题型、复习方向、向前复习来源与情绪安全标签。
- 遭遇框架：16 条遭遇、48 个阶段统一配置目标、演出请求、完成条件与结算；C10A 无独立遭遇，C01 三阶段与运行战斗一致。
- 多模态表达：音频选择、文本、排序、手势图标和证据组合统一由数据配置、Controller 验证并提交结构化结果，不生成总分、评级、伤害或关系变化。
- 等待与同意：C07 每次呼吸经过吸气/呼气并锁定重复输入，十次后才完成；催促清零；P00 同意/拒绝均为有效唯一结果且不扣永久关系。
- 完全静音：C11 关闭文字和标准音，以吸气、铠甲、尾尖、肚鸣的图形及振动节奏辨认四名同伴；错误选择只重播，不计分或扣关系。
- 失败记录：C04、C08、C10B、C14 保存失败计划、错误歌词、零分笑话、画反地图和失败照片；五件齐全后 C16 才能按原貌读取。
- 战斗流程：行动项选择/拖放 → 三槽队列 → 题目提交锁 → 正误反馈 → 敌人存活时重置下一回合 → 敌人生命归零后安全结算。
- 通用状态：`LOADING`、`EMPTY`、`NORMAL`、`ERROR`、`LOCKED`，以及控件级禁用/焦点/按下样式。
- 持久化：`SaveService` 使用 `user://shion_save.json`；schema v4 分离剧情位置、选择旗标、学习进度、关系状态、失败记录、结局元进度和安全检查点，经临时文件校验后原子替换，保留 `.bak`、迁移 v1/v2/v3 并在主文件损坏时自动恢复。
- 导航：`SceneRouter` 在淡入淡出完成后提交路由，返回栈保存页面 Payload；忙碌、普通重复和未知请求不会修改已提交状态，只有 Controller 验证并显式授权的章节框架可用新 Payload 替换同一路由。
- 视觉基线：`tests/snapshots/` 中保存 12 张 1920×1080 实际运行快照。
- 输入修复：透明通用覆盖层不再拦截底层控件；行动卡片的展示子节点不再吞掉卡片点击、长按或拖放。
- 跨平台交付：V6 历史包保留；最新为 `dist/五十音异世界_V7.0.0_完整可运行包.zip`，包含 Windows x64 单文件 EXE 与 Android arm64 签名 APK。

## 验证结果

- `tests/c00_project_setup_test.tscn`：`C00_PROJECT_SETUP_OK`。
- `tests/c01_design_system_test.tscn`：`C01_DESIGN_SYSTEM_OK`。
- `tests/c02_common_overlay_test.tscn`：`C02_COMMON_OVERLAY_OK`。
- `tests/c03_bootstrap_test.tscn`：`C03_BOOTSTRAP_OK`，覆盖真实加载进度、Mock 失败、错误焦点、返回保护、真实鼠标重试、输入锁和成功进入主菜单。
- `tests/c04_main_menu_test.tscn`：`C04_MAIN_MENU_OK`，覆盖关键控件 ≤8px 坐标误差、无/有存档同源联动、最近回声详情、假名选择、触控区、焦点和局部输入锁。
- `tests/c05_save_service_test.tscn`：`C05_SAVE_SERVICE_OK`，覆盖临时文件校验、原子失败保持主文件、`.bak` 轮换/回退、损坏主文件恢复、完整状态流、创建输入锁和真实鼠标重试。
- `tests/c06_scene_router_test.tscn`：`C06_SCENE_ROUTER_OK`，覆盖 Payload 深拷贝、重复切换拒绝、真实鼠标/确认键输入阻断、两级返回与 Payload 恢复、替换历史压缩、根页面返回和非法路由。
- `tests/c07_home_screen_test.tscn`：`C07_HOME_SCREEN_OK`，覆盖九个关键矩形、完整首页 Mock、主 CTA、保存成功/失败状态、重试、真实鼠标、焦点路径和重复导航锁。
- `tests/c08_chapter_select_test.tscn`：`C08_CHAPTER_SELECT_OK`，覆盖五个关键矩形、19 条 V7 目录滚动、真实 C02 框架预览、真实鼠标、焦点路径及唯一 P00/框架导航。
- `tests/c09_narrative_test.tscn`：`C09_NARRATIVE_OK`，覆盖九个关键矩形、三角色位、真实文本打字机、选择唯一提交、battle 标签、输入锁、节点恢复和战后分支。
- `tests/c10_vocabulary_test.tscn`：`C10_VOCABULARY_OK`，覆盖七个关键矩形、筛选搜索、滚动词表、同源详情、标准/慢速音互斥、Loading/Empty、筛选恢复和唯一复习导航。
- `tests/c11_battle_static_test.tscn`：`C11_BATTLE_STATIC_OK`，覆盖十个战斗核心矩形、完整静态 Mock、最多五个状态、阶段/生命/资源同源刷新和暂停入口。
- `tests/c12_action_item_test.tscn`：`C12_ACTION_ITEM_OK`，覆盖八个行动区矩形、0/8 项布局、三槽资源校验、未知项拒绝、拖拽取消回位和长按详情。
- `tests/c13_question_overlay_test.tscn`：`C13_QUESTION_OVERLAY_OK`，覆盖八个题目矩形、选择/输入/排序三题型、标准/慢速音互斥、辅助状态和唯一提交锁。
- `tests/c14_feedback_overlay_test.tscn`：`C14_FEEDBACK_OVERLAY_OK`，覆盖七个反馈矩形、底层输入阻断、正确反馈、错误三段信息、资源浮字、重播与唯一完成。
- `tests/c15_pause_result_test.tscn`：`C15_PAUSE_RESULT_OK`，覆盖暂停遮罩/面板、设置后保持暂停、八个结算矩形、学习/战斗摘要、无评级和保存失败重试门控。
- `tests/c16_input_responsive_test.tscn`：`C16_INPUT_RESPONSIVE_OK: 6 aspect ratios`，覆盖鼠标/触摸、Android 返回、焦点过滤、SafeArea 与六种画幅。
- `tests/c17_test_coverage_test.tscn`：`C17_TEST_COVERAGE_OK: 22 tests, 7 scenes, 12 snapshots`，覆盖测试映射、快照完整性和 Signal 生命周期。
- `tests/c18_vertical_slice_test.tscn`：`C18_VERTICAL_SLICE_OK: 136 verified steps`，包含众声录、地点多入口地图、C02→C03 框架导航、目录恢复、P00/C01 完整流程、三阶段胜利门控、结算真实写入失败和重试恢复。
- `tests/n00_content_schema_test.tscn`：`N00_CONTENT_SCHEMA_OK: 19 chapters, 13 characters, 36 items, 19 learning units, 16 encounters, 16 locations`。
- `tests/n01_source_traceability_test.tscn`：`N01_SOURCE_TRACEABILITY_OK: 19 unique chapter mappings`。
- `tests/n02_prologue_story_test.tscn`：`N02_PROLOGUE_STORY_OK: 15 nodes, complete P00 interaction flow`。
- `tests/n03_chapter_one_slice_test.tscn`：`N03_CHAPTER_ONE_SLICE_OK: 11 story nodes, 3 battle phases, name frame and campfire`。
- `tests/n04_chapter_state_save_test.tscn`：`N04_CHAPTER_STATE_SAVE_OK: schema v4, separated state, safe resume, migration`，覆盖独立状态更新、非法安全路由拒绝、真实继续恢复和 v1 迁移回写。
- `tests/n05_character_relationship_test.tscn`：`N05_CHARACTER_RELATIONSHIP_OK: 13 profiles, protected boundaries, persisted events`，覆盖 13 人档案、真实文本渲染、四类边界零扣减、事件幂等、C01 分支和真实存档。
- `tests/n06_key_items_codex_test.tscn`：`N06_KEY_ITEMS_CODEX_OK: 36 non-tradable items with related scenes`，覆盖 36 件物品、来源解析、关联场景、不可交易规则和众声录真实文本。
- `tests/n07_location_chapter_map_test.tscn`：`N07_LOCATION_CHAPTER_MAP_OK: 16 locations, 19 chapters, 16 scenes`，覆盖地点/章节双向关联、16 个 PackedScene、多入口地图、Controller 拒绝非法入口与真实文本渲染。
- `tests/n08_seion_chapter_framework_test.tscn`：`N08_SEION_CHAPTER_FRAMEWORK_OK: 11 scenes, 19 catalog entries`，覆盖 11 个 PackedScene、严格前后顺序、C10A/C10B 拆分、Controller 非法请求拒绝、输入锁与真实文本渲染。
- `tests/n09_learning_unit_mapping_test.tscn`：`N09_LEARNING_UNIT_MAPPING_OK: 19 units, 3 question modes`，覆盖一章一单元、字段完整性、题型白名单、严格向前复习引用、C02/C10A/C10B/C11 精确映射、异常数据拒绝与真实 Label 渲染。
- `tests/n10_encounter_data_framework_test.tscn`：`N10_ENCOUNTER_DATA_FRAMEWORK_OK: 16 encounters, 48 phases`，覆盖唯一章节挂接、阶段完整性、C01 运行阶段对齐、关键结算护栏、异常数据拒绝、C10A 不适用与真实 Label 渲染。
- `tests/n11_multimodal_expression_test.tscn`：`N11_MULTIMODAL_EXPRESSION_OK: 5 modes, 5 structured submissions`，覆盖五种模式、真实鼠标、音频互斥、手势图标、证据组合门控、唯一提交、非法数据拒绝与无评分载荷。
- `tests/n12_wait_consent_interaction_test.tscn`：`N12_WAIT_CONSENT_OK: 10 breaths, valid refusal, no countdown`，覆盖十次真实呼吸、阶段输入锁、催促归零、许可双有效、无关系扣减、倒计时字段拒绝、错误重试和 C07 真实入口。
- `tests/n13_complete_silence_mode_test.tscn`：`N13_COMPLETE_SILENCE_OK: 4 companions, haptic + visual only, C11 entry`，覆盖四种角色特征和触觉节奏、无文字/无标准音节点、错误重播、输入锁、唯一完成、非法数据拒绝与 C11 真实入口。
- `tests/n14_voiced_chapter_framework_test.tscn`：`N14_VOICED_CHAPTER_FRAMEWORK_OK: 6 scenes, voiced data, deletion state`，覆盖六个 PackedScene、浊音映射、C11 跨篇导航、19 条目录、五类删除状态、非法恢复/字段拒绝与真实 Label 渲染。
- `tests/n15_failure_record_system_test.tscn`：`N15_FAILURE_RECORD_SYSTEM_OK: 5 permanent records, C16 read, schema v4`，覆盖五条正史映射、永久不可交易状态、v2→v4 迁移、真实磁盘写入/重试、C16 完整读取和真实控件渲染。
- `tests/n16_ending_new_game_plus_test.tscn`：`N16_ENDING_NEW_GAME_PLUS_OK: codex, blank label, replay, mastery preserved`，覆盖结局数据拒绝、schema v3→v4、C16 写入故障重试、E00 无倒计时等待、三个解锁、二周目继承及真实控件。
- `tests/n17_automated_acceptance_test.tscn`：`N17_AUTOMATED_ACCEPTANCE_OK: 19 mappings, 41 protected records, 4 boundaries, 6 single-submit modes`，覆盖 19 章唯一来源映射、36 件物品与 5 条失败记录不可交易、13 人关系边界零扣减及六种答案唯一提交。
- `tools/run_v7_headless_tests.ps1`：`V7_N00_N17_SUITE_OK: 18 tests`。
- `tools/run_all_tests.ps1`：`ALL_HEADLESS_SUITES_OK: 40 tests`。
- V7.0.0 Windows EXE：原始导出运行 240 帧退出码 0，ZIP 解包版运行 120 帧退出码 0，文件/产品版本均为 7.0.0.0。
- V7.0.0 Android APK：versionCode 70000、versionName 7.0.0、API 24–36、`arm64-v8a`，v2/v3 签名验证通过。
- V7.0.0 统一包：66,036,460 字节，SHA-256 `934EF192E893A22B015517A8FAF20D0B29405A72AB1C2DFD827278DF7044C769`。
- Godot 4.7.1 编辑器解析：通过。
- `tests/ui_smoke.tscn`：`UI_SMOKE_OK: 7 scenes`。
- `tests/battle_flow_test.tscn`：`BATTLE_FLOW_OK`。
- `tests/app_full_flow_test.tscn`：`APP_FULL_FLOW_OK: 136 verified steps`，覆盖新旅途、众声录、地点地图、旧图书馆 E00 占位场景、C02/C03 框架及学习/遭遇数据、目录恢复、P00、C01 战前剧情、三阶段「あ」战、保存失败恢复、姓名框、火堆与返回首页。
- 主场景无交互启动 240 帧：通过。
- `tests/ui_snapshot_runner.tscn`：`UI_SNAPSHOTS_OK: 12 images at 1920x1080`。
- Windows V6 Release EXE 独立启动退出码 0：通过。
- Android V6 arm64 APK v2/v3 签名、Manifest、ABI 和项目资源校验：通过。
- 三个 V6.0.0 ZIP 重新解包及 SHA-256 对比：通过。
- 实际渲染：1920×1080、2160×1080、2400×1080、1920×1200、1440×1080、1280×720 均完成，无核心操作裁切。
- C01 独立预览：1920×1080 实际渲染通过；1280×720、2400×1080 无错误运行。
- C02 覆盖层：1920×1080 模态与三条 Toast 实际渲染通过；真实输入阻断、模态焦点恢复和重叠全局锁通过。
- C03 启动页：1920×1080 加载态与错误态实际渲染通过；重试焦点、安全区版本信息和恢复说明均已人工检查。
- C04 主菜单：1920×1080 无存档/有存档实际渲染通过；1280×720、2400×1080 无错误运行，关键控件自动测量误差均不超过 8px。

## V7.0 N13 完全静音模式

- 新增 `SilentModeData`、`SilentSignatureData`、Loader 和独立 JSON，将 C11 / ENC-11 / `complete_silence` 与四种同伴特征建立严格引用。
- 米欧吸气、莲的铠甲、狐妖尾尖和丸丸肚鸣分别配置不同的矢量图形、振动长度与振动强度；不添加交付包外角色事实。
- `SilentModeController` 采用有限状态机，特征播报与反馈期间锁定选择；错误选择只记录并重播当前特征，四轮正确后唯一完成。
- `SilentModeOverlay` 不含任何文本或标准音频节点；按钮文字为空，关闭、重试、错误和完成均由绘制图形表达。
- C11 框架提供进入静音体验的真实文本按钮；覆盖层打开后只保留图形与振动，无振动设备仍可通过视觉特征完成。
- 完成载荷只包含稳定引用、已辨认角色、错误次数和可访问通道，不包含评分、伤害、排名、交易或永久关系变化。
- `V7_N00_N13_SUITE_OK: 14 tests`、`N13_COMPLETE_SILENCE_OK: 4 companions, haptic + visual only, C11 entry`、`APP_FULL_FLOW_OK: 136 verified steps`、`C18_VERTICAL_SLICE_OK: 136 verified steps` 与 `HEADLESS_SUITE_OK: 22 tests` 全部通过。
- 完整流程继续验证首战前两回合不会结算，敌人第三回合生命归零后才进入结果页。
- `game-developer` 技能的数据驱动、有限状态机、Command 输入和 Observer Signal 原则用于 N13。
- 用户已有的 `app/bootstrap/bootstrap.tscn` 与 `assets/themes/main_theme.tres` 修改继续保留，不纳入 N13。
- 下一项严格按计划进入 N14 众声篇章节框架。

## V7.0 N14 众声篇章节框架

- 新增 `GlobalDeletionState`、`VoicedChapterFrameworkData`、Loader 和独立 JSON，为 C12–C16/E00 建立六条静态类型框架数据。
- 六章各自拥有独立 `PackedScene`，继续复用 ChapterFramework 的 ViewModel/Controller/View/Screen；Controller 合并清音与众声数据，View 只渲染只读状态并发出 Signal。
- C11 的下一章现在为 C12，完整链路延伸至 E00；章节目录同步从 13 条扩展为 P00–E00 共 19 条。
- 众声阶段和假名严格对齐现有学习映射：G、Z、D、B/P、综合与句子复习；E00 保持无独立遭遇。
- 白钟状态只定义浊音、拒绝、低频声音、失败记录和第二种答案五类；C16 全删除、E00 全恢复，E00 前禁止已删除类别恢复。
- Loader 主动拒绝具体失败记录 ID，避免提前实现 N15；没有新增卡牌、抽取、支付、排行、物品交易或永久关系扣减。
- `V7_N00_N14_SUITE_OK: 15 tests`、`N14_VOICED_CHAPTER_FRAMEWORK_OK: 6 scenes, voiced data, deletion state`、`APP_FULL_FLOW_OK: 136 verified steps`、`C18_VERTICAL_SLICE_OK: 136 verified steps` 与 `HEADLESS_SUITE_OK: 22 tests` 全部通过。
- 完整流程继续验证首战敌人在前两回合存活时不会结算，第三回合生命归零后才进入结果页。
- `game-developer` 技能的数据驱动模型、共享 UI、类型化状态和 Observer Signal 原则用于 N14。
- 用户已有的 `app/bootstrap/bootstrap.tscn` 与 `assets/themes/main_theme.tres` 修改继续保留，不纳入 N14。
- 下一项严格按计划进入 N15 失败记录系统。

## V7.0 N15 失败记录系统

- 新增 `FailureRecordData`、`FailureRecordState`、Loader 和独立 JSON，严格保存失败计划、错误歌词、零分笑话、画反地图与失败照片五件记录。
- 每条记录交叉校验来源章节、正史剧情标记、可选的既有物品以及 C16 名称；“失败照片”保留来源中的“失败合照”别名。
- 存档升级为 schema v3，新增独立 `failure_record_state`；v1/v2 自动迁移并补空记录状态，剧情、学习、关系和安全节点不被覆盖。
- 状态只允许单调追加，不允许出售、分解、抽取、删除或消耗；C16 读取只能为空或一次完整五件。
- C04、C08、C10B、C14 框架提供真实保存入口，保存期间锁定输入；原子写入失败后留在当前页并可重试。
- C16 未集齐时显示等待数量，集齐后读取五件并持久化完成状态；View 只渲染 ViewModel 并发 Signal。
- `V7_N00_N15_SUITE_OK: 16 tests`、`N15_FAILURE_RECORD_SYSTEM_OK: 5 permanent records, C16 read, schema v3`、`APP_FULL_FLOW_OK: 136 verified steps`、`C18_VERTICAL_SLICE_OK: 136 verified steps` 与 `HEADLESS_SUITE_OK: 22 tests` 全部通过。
- 完整流程继续验证首战前两回合敌人存活时不会结算，第三回合生命归零后才进入结果页。
- `game-developer` 技能的数据驱动、状态机、Command 输入锁和 Observer Signal 原则用于 N15。
- 用户已有的 `app/bootstrap/bootstrap.tscn` 与 `assets/themes/main_theme.tres` 修改继续保留，不纳入 N15。
- 下一项严格按计划进入 N16 结局与二周目。

## V7.0 N16 结局与二周目

- 新增 `EndingFlowData`、`EndingState`、Loader 和独立 JSON，将 C16/E00、五件失败记录、众声录、空白标签及给下次来的糖建立严格引用。
- C16 必须先读取完整五件失败记录，才能交还空白标签、把白书改名为众声录并开放 E00；保存期间锁定输入，故障后可重试。
- E00 的双向门等待没有倒计时；最终按钮严格显示“暂时合上书”，成功后永久解锁章节回看、自由复习和二周目。
- 章节回看复用 P00–E00 共 19 章的现有目录；普通目录会在 C16 完成前锁定 E00，回看模式由结局存档授权。
- 存档升级为 schema v4。二周目回到 P00 并清空本周目选择，但逐字段保留学习掌握、永久关系、五件失败记录和结局解锁。
- 二周目 C16 可保存玩家自定义空白标签，标签与学习答案完全分离；第三周目和提前标签写入均由状态机拒绝。
- `V7_N00_N16_SUITE_OK: 17 tests`、N16 专项、N04/N06/C08/N08/N14/N15/C10 相关回归、APP/C18 136 步和 `HEADLESS_SUITE_OK: 22 tests` 全部通过。
- 完整流程继续验证首战前两回合敌人存活时不会结算，第三回合生命归零后才进入结果页。
- `game-developer` 技能的数据驱动、单调状态机、Command 输入锁和 Observer Signal 原则用于 N16。
- 用户已有的 `app/bootstrap/bootstrap.tscn` 与 `assets/themes/main_theme.tres` 修改继续保留，不纳入 N16。
- 下一项严格按计划进入 N17 自动测试。

## V7.0 N17 自动测试

- 新增 `tests/v7_test_manifest.json`，固定 N00–N17 的 18 个场景、顺序与四条验收规则覆盖关系。
- N17 专项直接读取真实 Loader 与 Controller，验证 19 章唯一映射、41 条不可交易记录、13 名角色的四类关系保护，以及 SELECT/音频/输入/排序/手势/证据六种答案的单次 Signal 提交。
- `run_headless_tests.ps1` 继续默认执行 V6.0 的 22 项清单，并新增清单完整性、场景存在性和 `_OK` 成功标记门控，杜绝解析失败后仅靠退出码产生假通过。
- 新增 V7 独立入口及基础+V7 的 40 项统一入口；三次实跑分别得到 `V7_N00_N17_SUITE_OK: 18 tests`、`HEADLESS_SUITE_OK: 22 tests` 和 `ALL_HEADLESS_SUITES_OK: 40 tests`。
- APP/C18 均完成 136 步；首战前两回合敌人继续存活，第三回合生命归零后才进入结算。
- `game-developer` 技能的数据驱动、确定性断言、Controller 输入锁与 Signal 生命周期原则用于 N17；`self-improving` 技能要求的 PRPM 搜索因本机未安装 CLI 无法执行，不影响本地实现和验证。
- 用户已有的 `app/bootstrap/bootstrap.tscn` 与 `assets/themes/main_theme.tres` 修改继续保留，不纳入 N17。
