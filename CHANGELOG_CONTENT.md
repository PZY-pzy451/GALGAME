# Content Changelog

## Release — V7.0.0 运行包（2026-07-28）

- 客户端与内容版本统一为 7.0.0；本次发行不新增或改写小说正史内容。
- Windows/Android 包包含 N00–N17 已完成的全部数据、场景、关系、物品、失败记录、结局与二周目实现。
- P00/C01 为完整纵向切片，C02–E00 保持交付计划定义的章节、学习与遭遇框架，不在发行说明中虚构未实现正文。
- 完整 40 项自动验收、Windows 启动、Android 签名/版本/ABI 校验和 ZIP 解包哈希检查全部通过。
- 内容阻塞：无新增项。

## N17 — 自动测试（2026-07-28）

- 新增 V7.0 N00–N17 独立测试清单和一键入口，不新增或改写小说正史内容。
- 跨任务审计确认 P00–E00 共 19 章均有唯一来源映射，36 件关键物品及 5 条失败记录均不可出售、分解或抽取。
- 13 名角色逐一验证 `refusal`、`rest`、`not_forgiven`、`wrong_answer` 四类事件不会降低永久关系。
- SELECT、音频选择、文本输入、排序、手势和证据组合六种模式均只发出一次结构化答案。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N17_AUTOMATED_ACCEPTANCE_OK: 19 mappings, 41 protected records, 4 boundaries, 6 single-submit modes`。
- `V7_N00_N17_SUITE_OK: 18 tests`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 完整验收：`ALL_HEADLESS_SUITES_OK: 40 tests`。
- APP/C18 136 步首战三回合胜利门禁继续通过。
- 内容阻塞：无。

## N16 — 结局与二周目（2026-07-28）

- C16 现在只有在五件失败记录已按原貌读取后，才能交还空白标签并把白书永久改名为众声录。
- E00 提供没有倒计时的双向门微光等待；最终按钮严格为“暂时合上书”，完成后开放章节回看、自由复习和二周目。
- 章节回看复用 P00–E00 共 19 章的既有目录；自由复习复用单词书，不产生评分或修改学习答案。
- 空白标签在二周目允许玩家写入自己的标签，但标签状态与 `learning_progress` 完全分离。
- 二周目只重置剧情位置、选择旗标、安全检查点和显示摘要；学习掌握、永久关系、失败记录与结局解锁逐字段保留。
- 存档升级为 schema v4；旧 schema v3 自动补充空结局状态，v1/v2 仍可沿既有迁移链安全升级。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N16_SUITE_OK: 17 tests`。
- `N16_ENDING_NEW_GAME_PLUS_OK: codex, blank label, replay, mastery preserved`。
- `N04_CHAPTER_STATE_SAVE_OK: schema v4, separated state, safe resume, migration`。
- `N15_FAILURE_RECORD_SYSTEM_OK: 5 permanent records, C16 read, schema v4`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N15 — 失败记录系统（2026-07-28）

- 新增五件正史失败记录：C04 失败计划、C10B 错误歌词、C14 零分笑话、C08 画反地图和 C14 失败照片。
- “失败照片”保留 C14/C16 数据中的“失败合照”来源名称；五件记录均通过来源章节、剧情标记、既有物品和 C16 列表交叉验证。
- C04、C08、C10B、C14 框架页可永久保存各自记录；C16 只有集齐五件后才能按固定顺序完整读取。
- 记录保存采用单调追加语义，不得出售、分解、抽取、删除或消耗，也不会改写成正确答案、评分、伤害或关系变化。
- 存档升级为 schema v3；旧 v1/v2 存档补充空失败记录状态，原剧情、学习、关系和安全检查点保持不变。
- N15 不提前实现 N16 的空白标签、章节回看、二周目或学习继承。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N15_SUITE_OK: 16 tests`。
- `N15_FAILURE_RECORD_SYSTEM_OK: 5 permanent records, C16 read, schema v3`。
- `N04_CHAPTER_STATE_SAVE_OK: schema v3, separated state, safe resume, migration`。
- `N06_KEY_ITEMS_CODEX_OK: 36 non-tradable items with related scenes`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N14 — 众声篇章节框架（2026-07-28）

- C12–C16 与 E00 现在各有独立可加载场景，并通过共用 ChapterFramework 页面按 C11 → C12 → C13 → C14 → C15 → C16 → E00 连续导航。
- 六章的浊音、半浊音、拗音和句子复习目标严格复用 `learning_map.json`，没有在 Screen 脚本嵌入剧情文字或杜撰正史事实。
- 新增白钟五类删除状态：浊音、拒绝、低频声音、失败记录和第二种答案；C16 五类全部删除，E00 五类全部恢复。
- N14 只交付删除类别与章节状态快照，明确拒绝具体失败记录 ID；记录内容、查询与恢复流程留给 N15。
- 章节目录由 13 条扩展到 P00–E00 共 19 条；C11 可进入 C12，E00 保持无独立遭遇和无下一章。
- 拒绝、休息、延迟原谅和无障碍辅助不会降低永久关系；姓名、声音结晶、证据和关系物品仍不可出售、分解或抽取。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N14_SUITE_OK: 15 tests`。
- `N14_VOICED_CHAPTER_FRAMEWORK_OK: 6 scenes, voiced data, deletion state`。
- `N08_SEION_CHAPTER_FRAMEWORK_OK: 11 scenes, 19 catalog entries`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N13 — 完全静音模式（2026-07-28）

- C11 / ENC-11 的 `complete_silence` 阶段现在具备可运行交互，严格关闭文字与标准音，只保留振动和角色视觉特征。
- 四种既有同伴特征按源数据映射：米欧的吸气、莲的铠甲、狐妖的尾尖和丸丸的肚鸣；没有增加交付包外的正史事实。
- 玩家必须依次辨认全部四名同伴后才完成；错误选择只重播当前特征，不产生评分、伤害、物品损失或永久关系变化。
- 静音段的关闭、重播、选择、错误和完成状态全部由绘制图形表达，不创建文字节点、文本输入节点或标准音频播放器。
- 无振动设备仍可使用四种不同图形完成；移动设备同时接收数据配置的触觉节奏。
- C11 框架页新增真实入口，其他清音篇章节不会虚构完全静音事件；N13 不提前实现 N14–N16。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N13_SUITE_OK: 14 tests`。
- `N13_COMPLETE_SILENCE_OK: 4 companions, haptic + visual only, C11 entry`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N12 — 等待与同意交互（2026-07-28）

- P00 未完成便签许可复用既有源内容：小遥先请求许可；允许阅读与暂时保留未完成表达都是有效结果。
- C07 白茧配置十次完整呼吸；玩家必须逐次经历吸气与呼气，不能由一句“十次呼吸后”或自动倒计时替代。
- 父亲沉默期间的催促只会重置已经完成的呼吸记录，不生成惩罚、评分或永久关系扣减。
- 所有等待界面只显示已完成进度，不显示剩余秒数、截止时间或自动完成；对应字段会被数据校验拒绝。
- C07 框架页现在可真实打开十次呼吸交互，其他清音篇章节不虚构等待事件。
- N12 不添加战斗数值、卡牌、奖励、排名、出售/分解/抽取，也不提前实现 N13/N16。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N12_SUITE_OK: 13 tests`。
- `N12_WAIT_CONSENT_OK: 10 breaths, valid refusal, no countdown`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N11 — 多模态表达接口（2026-07-28）

- 新增五条严格取自现有章节事实的表达配置：C02 河畔元音音频选择、C09 姓名文本、C10B 歌词排序、C01 救援手势、C14 五类证据组合。
- 五种模式共用一份数据 Schema 和结构化提交格式；选项、手势与证据均提交稳定 ID，排序提交有序文字，文本提交原始输入。
- C14 证据组合允许声音、文字、手势、波形和同伴协作中选择 3–5 项，并明确不生成流利度总分、战斗伤害、排名或关系变化。
- 手势图标和功能文字均由数据提供并通过真实 Godot 文本节点显示；没有在 Screen 脚本内嵌剧情事实。
- N11 不实现等待/同意倒计时或完全静音终局，这两项继续留给 N12/N13；不新增卡牌、抽取、出售、分解或后端。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N11_SUITE_OK: 12 tests`。
- `N11_MULTIMODAL_EXPRESSION_OK: 5 modes, 5 structured submissions`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N10 — 遭遇数据框架（2026-07-28）

- C01–C09、C10B、C11–C16 共 16 条遭遇均配置目标、三个有序阶段、演出请求、完成条件和结算呈现，共 48 个阶段。
- C01 听音、字形、无提示回应与现有三回合运行配置保持一致；第三阶段完成且敌方生命归零后才允许结算。
- C02 将恢复声音、过量声浪和修缮承担分为三个阶段，结算并列正确造字与错误时机，不显示击杀结果。
- C08 结算同时显示救下一人和失去结晶；C09 为平局且不排名；C14 不显示战斗伤害或流利度总分。
- C11 完全静音阶段只记录关闭文字/标准音与保留角色特征的演出请求，实际可访问玩法仍留给 N13。
- C10A 没有独立 `encounters.json` 条目，框架明确显示不适用；不从章节摘要杜撰额外遭遇 ID。
- N10 只建立数据和展示框架，没有新增卡牌系统、战斗数值、评分、奖励、多模态提交或等待逻辑。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N10_SUITE_OK: 11 tests`。
- `N10_ENCOUNTER_DATA_FRAMEWORK_OK: 16 encounters, 48 phases`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N09 — 学习单元映射（2026-07-28）

- P00–E00 的 19 章均配置一条且仅一条学习单元，包含目标假名、场景词汇、允许题型、复习方向、复习来源与情绪安全标签。
- 允许题型只复用现有选择、输入和排序，不新增语音识别、评分、奖励或惩罚；P00 和 E00 明确保持不计分。
- C02 把 C01 的「あ」并入五元音复习；C10A 独立学习や行，C10B 独立学习ら行；C11 以わ・を・ん和句子级提取收束清音篇。
- 所有复习来源必须存在且来自更早章节，禁止自我引用、未来章节引用和重复引用，形成可验证的有向复习路径。
- 清音篇框架页现在显示实际学习单元 ID、目标假名、词汇、题型、复习来源、复习方向和安全标签，Mock 学习状态升级为已配置。
- 章节目录的假名字形直接读取同一份学习映射，避免目录、章节页与后续题目配置产生两套事实。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `V7_N00_N09_SUITE_OK: 10 tests`。
- `N09_LEARNING_UNIT_MAPPING_OK: 19 units, 3 question modes`。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N08 — 清音篇章节框架（2026-07-28）

- C02–C11 共 11 个清音篇章节均建立独立场景；C10 按交付包保留 C10A 祠堂段与 C10B 龙宫段。
- 每个框架直接读取 `chapters.json` 的标题、地点、情节核心、目标、学习方向、遭遇摘要与验收语义，不再显示 V6 虚构章节。
- 章节目录共 13 条：P00/C01 为现有可玩内容，C02–C11 为框架预览；框架预览不会写入完成度、奖励、关系或安全存档。
- 前后导航严格为 C02→C03→C04→C05→C06→C07→C08→C09→C10A→C10B→C11。
- N08 只提供 Mock 起始检查点和待配置状态，没有提前实现学习题、遭遇阶段、多模态表达、等待交互或完全静音终局。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK` 至 `N08_SEION_CHAPTER_FRAMEWORK_OK` 全部通过。
- `APP_FULL_FLOW_OK: 136 verified steps`。
- `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N07 — 地点与章节地图（2026-07-28）

- 导入交付包 `locations.json` 的 16 个地点，保留地点名称、章节引用和叙事作用原文。
- 19 个章节全部至少关联一个地点；地点与章节关系可双向读取，不改写章节剧情、学习进度或安全存档。
- 现实教室保留 P00/C07/C16 投影三入口，旧图书馆保留 P00/C12/E00 三入口，起音村与静默森林保留 C01/C02/C12 三入口。
- 地图与 16 个占位场景只提供地点浏览和章节入口骨架，不提前添加 C02-C11 正式剧情、战斗或奖励。
- 地图进入地点占位页不会把章节入口视为剧情完成，也不会解锁、覆盖或重置任何内容状态。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK` 至 `N07_LOCATION_CHAPTER_MAP_OK` 全部通过。
- `APP_FULL_FLOW_OK: 128 verified steps`。
- `C18_VERTICAL_SLICE_OK: 128 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N06 — 关键物品与众声录（2026-07-28）

- `items.json` 的 36 件关键物品全部生成众声录档案，保留来源、叙事功能、玩法功能和持久性原文。
- 来源规则转换为真实章节关联：白书→众声录覆盖全篇 19 章，圆糖关联 C01/C05/E00，声音结晶从 C02 持续到尾声。
- 首页新增众声录入口，可浏览物品与关联场景；档案不新增交易、货币、抽卡或战斗数值。
- 所有关键物品继续强制不可出售、不可分解、不可抽取，界面只展示规则且没有对应操作入口。
- 完整真实点击用例新增众声录浏览路径，不改变 P00、C01、关系事件或安全存档结果。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK` 至 `N06_KEY_ITEMS_CODEX_OK` 全部通过。
- `APP_FULL_FLOW_OK: 121 verified steps`。
- `C18_VERTICAL_SLICE_OK: 121 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N05 — 角色档案与关系事件（2026-07-28）

- `characters.json` 的 13 名角色全部生成可浏览档案，展示角色弧、视觉母题、玩法接口、Godot 接口、关系说明和创作护栏。
- 首页陪伴卡改为阿芽源数据，并打开完整角色目录；未新增交付包之外的角色事实。
- 关系事件成为独立持久化内容：同一事件只记录一次，不改变剧情选择、学习进度或安全节点。
- 拒绝、休息、暂不原谅和答错均视为需要被尊重的边界事件，永久关系变化最低为 `0`。
- C01 分享圆糖与表达喜欢记录支持事件 `+1`；拒绝圆糖记录拒绝事件 `0`，三者都不影响战力、题目或主线。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK` 至 `N05_CHARACTER_RELATIONSHIP_OK` 全部通过。
- `APP_FULL_FLOW_OK: 116 verified steps`。
- `C18_VERTICAL_SLICE_OK: 116 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N04 — 章节状态与安全存档（2026-07-28）

- 本地存档升级为 schema v2，分别保存剧情位置、选择旗标、学习进度和安全检查点，显示摘要不再承担恢复逻辑。
- P00 最终确认记录 `P00_ENTER_WORD_WORLD`，安全检查点独立指向 `C01_FOREST_LANDING`。
- C01 三阶段战斗完成后记录 `C01_LEARN` 的 `3 / 3` 学习进度，并恢复到 `C01_AFTER_BATTLE`。
- C01 火堆结束保存 `c01_completed`，保留既有学习单元并把安全入口切回首页。
- “继续聆听”从安全检查点恢复路由和剧情节点，同时重新注入独立保存的选择旗标。
- schema v1 存档可迁移；未知版本、非法字段和战斗中间态不会成为可恢复安全节点。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N04_CHAPTER_STATE_SAVE_OK: schema v2, separated state, safe resume, migration`。
- `C05_SAVE_SERVICE_OK`。
- `APP_FULL_FLOW_OK: 116 verified steps`。
- `C18_VERTICAL_SLICE_OK: 116 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N03 — 第一章纵向切片（2026-07-28）

- 新增 C01 的 11 个数据剧情节点，从静默森林、阿芽的口型与手势连续推进到战后姓名框和起音村火堆。
- 新增 `ENC-01` 战斗配置：四个 `ActionItemViewModel` 通用行动项，以及听音、字形、无提示输入「あ」三阶段。
- 错误答案形成无害错位魔法并显示正确字形与纠音；不会中断主线、扣除永久关系或产生排名。
- 战斗后依次呈现阿芽让母亲回头、澪的第一声、白书盆栽误译、姓名确认伦理、圆糖互动和无音王影子。
- 姓名框只提供留空、画图和明确暂称；确认题要求把最终姓名留给阿芽本人。
- 圆糖评价只改变当前剧情旗标，不影响战力；拒绝圆糖不会扣除永久关系。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N03_CHAPTER_ONE_SLICE_OK: 11 story nodes, 3 battle phases, name frame and campfire`。
- `APP_FULL_FLOW_OK: 116 verified steps`。
- `C18_VERTICAL_SLICE_OK: 116 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N02 — 序章数据化（2026-07-28）

- 将 P00 拆分为 15 个稳定剧情节点，覆盖镜前练习、课堂朗读、两下敲击、便签阅读许可、旧图书馆线索、白书问答与进入言界。
- 课堂三种朗读方式均不设置优劣或惩罚；便签许可只记录玩家决定，不扣除永久关系。
- 手机消息、声音笔记本与波形作为三项可检查的现实线索；完成检查后才能继续白书问答。
- 白书错误回答保留当前节点并允许无惩罚重试；正确回答明确要求等待澪本人作答，玩家不能替她按下播放。
- 进入言界前可返回检查现实物品；最终确认后锁定重复输入，写入 `C01_FOREST_LANDING` 并进入第一章流程。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N02_PROLOGUE_STORY_OK: 15 nodes, complete P00 interaction flow`。
- `APP_FULL_FLOW_OK: 89 verified steps`。
- `C18_VERTICAL_SLICE_OK: 89 verified steps`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N01 — 源内容追踪（2026-07-28）

- 导入 `source_traceability.csv`，保留小说序章、十六章与尾声共 19 条来源记录。
- 新增 `SourceTraceData` 与 `SourceTraceabilityLoader`，校验 CSV 表头、字段数量、唯一游戏章节 ID 及其与 N00 章节标题、页码和篇章的一致性。
- 为剧情 ViewModel 增加开发来源信息；开发构建显示真实 Godot `Label`，发行模式完全隐藏。
- 兼容 V6 的 `prologue` 路由 ID，并在进入战斗或返回时继续传递规范化章节 ID。
- 将 CSV 设置为 Godot `keep` 导入方式，确保开发版导出仍可通过 `FileAccess` 读取原始追踪表。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N01_SOURCE_TRACEABILITY_OK: 19 unique chapter mappings`。
- `C09_NARRATIVE_OK`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。

## N00 — 内容 Schema 与加载器（2026-07-28）

- 导入 V7.0 的 19 个章节、13 个角色、36 件物品、19 个学习单元和 16 个遭遇 JSON。
- 新增 `ChapterContentData`、`StoryNodeData`、`CharacterData`、`ItemData`、`LearningUnitData` 与 `EncounterData` 静态类型 Resource。
- 新增 `NovelContentLoader`，统一处理 JSON 解析、必填字段、唯一 ID、跨表章节引用与章节关系装配。
- 将章节 `flow` 转换为 189 个稳定 ID 的数据驱动 `StoryNodeData`，Screen 脚本无需嵌入剧情文字。
- 所有物品模型默认且强制保持不可出售、不可分解、不可抽取。
- 增加 N00 Schema 测试，覆盖完整加载以及损坏 JSON、缺字段和字段数量错误的拒绝路径。

### 验证

- Godot 4.7.1 headless 编辑器解析：通过。
- `N00_CONTENT_SCHEMA_OK: 19 chapters, 13 characters, 36 items, 19 learning units, 16 encounters`。
- V6.0 回归：`HEADLESS_SUITE_OK: 22 tests`。
- 内容阻塞：无。
