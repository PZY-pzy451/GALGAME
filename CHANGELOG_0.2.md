# 0.2

交付日期：2026-07-20。

## 新增

- 新增主菜单、教室/旧图书馆/无声森林剧情、安全聆听、两题「あ」战斗、声音恢复、完成页与继续游戏流程。
- 新增勇气、共情、回避三种表达倾向；只影响叙事评价，不改变答案或结局。
- 新增本地学习记录、自动保存、备份恢复、版本迁移、独立设置和隐私安全 JSONL 事件。

## 优化

- 1920×1080 参考 Canvas、横屏 Safe Area、动态 CJK 字体回退和最小 64px 控件。
- 标准音、慢速音、主动重听、安全聆听门限、首次错误提示与连续错误移除选项。
- 音频播放门限按 `clip.length / abs(pitch)` 计算，避免截断未来正式录音。

## 修复

- 修复重复完成、跨题辅助泄漏、重复答案提交、静默音频成功和存档备份被无效主档覆盖。
- 修复设置临时文件残留、事件自由文本风险和 Windows Player 引用移动平台触感 API 的编译错误。
- 修复失败构建可能保留旧产物的问题；staging 发布失败会回滚并清理。

## 重构

- 将题目、战斗、学习、剧情、存档和设置规则拆为可测试的普通 C# 服务/会话。
- 由 `RuntimeBootstrap` 创建并去重应用控制器；视图只发回调，不持有业务答案。
- 构建流程拆为预检、staging、后端执行、校验、发布、诊断与哈希阶段。

## 测试

- 最新独立 EditMode：89/89 passed；保留脱敏 XML 与紧凑摘要。
- 最新独立 PlayMode：21/21 passed；保留脱敏 XML 与紧凑摘要。
- 命令行验证器：0 Error / 0 Warning / 12 Passed。
- 覆盖领域逻辑、Unicode/损坏存档、音频回退、真实 UI 按钮、输入锁、Safe Area、构建清理和发布。

## Editor 工具

- `Initialize or Repair Prototype` 幂等创建/修复 Bootstrap、数据、Player 与 Build Settings。
- `Validate Prototype Data` / `Run Prototype Checks` 检查场景、类型、题目、音频、CJK、存档版本、资源目录、Feature Flags 与公司名。
- 提供打开存档目录和清除本地剧情存档菜单。

## 构建

- Windows 为主要可执行交付；EXE、分发 ZIP、大小、SHA-256 与 156 项 ZIP 结构已独立复核。
- Windows 已从最新源码实际重建，脱敏分发 ZIP 为 156 项且无 staging；仓库内提供 Git 跟踪发布副本。
- Android 未在 runtime 修复后重建，历史 APK 从当前 release/manifest/总包排除。

## 资源替换入口

- 发音、SFX、BGM 与环境音：`Assets/Audio/`，并更新 `ProceduralAudioService` 的 Key 映射/回退。
- 背景、角色、敌人、特效和 UI：`Assets/Art/`、`Assets/Prefabs/`，并更新 `PrototypeAssetCatalog.json` 与运行时视图加载。
- 正式发布前必须用日语母语者审核录音替换合成「あ」标准音和慢速音。

## 已知限制

- 美术、字体呈现与 11 个音频 Key 当前均为程序化/合成 `PLACEHOLDER` 路径。
- 尚未完成 Android 真机、Windows 人工全流程、多设备 Safe Area/触感/音频和目标用户无引导试玩。
- 完整五十音、抽卡、排行榜、云存档、麦克风发音评分与多结局不在 0.2 范围。
