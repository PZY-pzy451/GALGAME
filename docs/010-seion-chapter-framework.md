# 010 清音篇章节框架

## 范围

N08 为清音篇尚未制作的 C02–C11 建立可运行骨架。C10 按交付包拆为
C10A 与 C10B，因此本任务共交付 11 个独立 `PackedScene`。

本任务包含：

- 11 条静态类型章节框架数据；
- 11 个可独立加载的章节 `PackedScene`；
- C02 → C03 → … → C10A → C10B → C11 的顺序导航；
- V7 章节目录入口；
- 加载、错误、重试和导航输入锁；
- 展示真实章节核心、目标、学习方向、遭遇摘要和验收语义的 Godot 文本节点。

本任务不提前实现 N09 学习单元配置、N10 遭遇阶段、N11 多模态表达、
N12 等待交互或 N13 完全静音玩法。

## 数据结构

`ChapterFrameworkData` 负责保存：

- `chapter_id` 与独立 `scene_path`；
- 严格顺序的 `previous_chapter_id`、`next_chapter_id`；
- 框架 Mock 状态、起始检查点、剧情进度、遭遇状态和学习状态。

`ChapterFrameworkLoader` 同时读取框架 JSON 与 `NovelContentLoader` 的真实章节
数据，并校验：

- 章节集合必须严格等于 C02–C11 的 11 个 ID；
- C10A 与 C10B 必须分别存在并相邻；
- 前后导航必须与规范顺序一致；
- 每条框架必须引用清音篇真实章节；
- 每条 `scene_path` 必须能加载为 `PackedScene`。

## 分层

- `ChapterFrameworkViewModel`：只携带页面渲染状态。
- `ChapterFrameworkView`：只渲染 ViewModel 并发出按钮 Signal。
- `ChapterFrameworkController`：加载和验证数据，拒绝非法 ID、场景不匹配、
  越界导航及重复提交。
- `ChapterFrameworkScreen`：组合 View 与 Controller，并把已验证导航转发给
  `SceneRouter`。

11 个章节场景只导出自己的 `chapter_id`，共用同一套 View、Controller 和
ViewModel，避免复制业务逻辑。

## 导航

- 章节目录中 P00 进入序章，C01 进入第一章纵向切片。
- C02–C11 进入 `seion_chapter` 路由，并携带已验证的章节 ID 与场景路径。
- 相邻章节导航替换当前预览，避免返回栈被 11 个占位页污染。
- “返回章节目录”替换当前预览并恢复对应目录索引。

## 验收

- 11 个章节场景均能加载、实例化且根节点章节 ID 正确。
- C02 没有上一章；N14 完成后 C11 的下一章为 C12，中间章节导航无断点。
- C09 → C10A → C10B → C11 顺序不可合并或跳过。
- 非法章节、场景 ID 不匹配、重复导航均被 Controller 拒绝。
- 页面功能文字均为真实 `Label`/`Button` 节点。
- 完整点击流覆盖“首页 → 章节目录 → C02 → C03 → 章节目录 → P00”。
