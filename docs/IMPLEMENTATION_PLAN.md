# Implementation Plan

## C00 工程初始化

**Scope:** 创建Godot工程、目录、project.godot、Theme和测试入口。

**Acceptance:**
- 项目无错误启动
- 1920×1080与Compatibility生效
- 无第三方插件

**Commit:** `C00: <summary>`

## C01 设计Token与基础组件

**Scope:** 实现颜色、字体、Panel、按钮、Tooltip、Loading、Empty、Error。

**Acceptance:**
- 组件有完整状态
- 触控区≥64×64
- 可独立预览

**Commit:** `C01: <summary>`

## C02 CommonOverlayLayer

**Scope:** 实现模态栈、Toast、过渡和全局输入锁。

**Acceptance:**
- 模态阻止底层
- 关闭恢复焦点
- Toast≤3

**Commit:** `C02: <summary>`

## C03 Bootstrap

**Scope:** 加载进度、错误、重试和版本显示。

**Acceptance:**
- Mock成功/失败
- 成功进MainMenu
- 失败可重试

**Commit:** `C03: <summary>`

## C04 MainMenu

**Scope:** 按参考图与坐标实现标题主菜单。

**Acceptance:**
- 误差≤8px
- 继续随存档变化
- 最近回声同源

**Commit:** `C04: <summary>`

## C05 SaveService

**Scope:** 创建、读取、备份和恢复本地存档。

**Acceptance:**
- 原子写
- .bak回退
- 创建时输入锁

**Commit:** `C05: <summary>`

## C06 SceneRouter

**Scope:** Payload、返回栈和淡入淡出。

**Acceptance:**
- 拒绝重复切换
- 过渡阻止输入
- 返回栈测试

**Commit:** `C06: <summary>`

## C07 HomeScreen

**Scope:** 首页主线、复习、单词书、陪伴和导航。

**Acceptance:**
- Mock完整渲染
- 主CTA清晰
- 保存状态可见

**Commit:** `C07: <summary>`

## C08 ChapterSelect

**Scope:** 章节列表、预览、锁定和进入。

**Acceptance:**
- 列表滚动
- 选中刷新
- 锁定原因可见

**Commit:** `C08: <summary>`

## C09 NarrativeScreen

**Scope:** 背景、三角色位、打字机、选择和输入锁。

**Acceptance:**
- 选择只提交一次
- battle标签进入Mock战斗
- 返回保留节点

**Commit:** `C09: <summary>`

## C10 VocabularyScreen

**Scope:** 筛选、列表、详情、音频和复习入口。

**Acceptance:**
- 音频不叠加
- 空态/加载态
- 筛选可恢复

**Commit:** `C10: <summary>`

## C11 Battle静态框架

**Scope:** HUD、角色区、意图、资源和按钮。

**Acceptance:**
- 坐标一致
- Mock驱动
- 无卡牌类型

**Commit:** `C11: <summary>`

## C12 ActionItem与HandLayout

**Scope:** 0-8行动项、拖拽、长按详情和3槽队列。

**Acceptance:**
- 无CardType
- Controller验证
- 取消拖拽回位

**Commit:** `C12: <summary>`

## C13 QuestionOverlay

**Scope:** 选择、输入、排序、音频和提交锁。

**Acceptance:**
- 提交一次
- 音频互斥
- 辅助状态可见

**Commit:** `C13: <summary>`

## C14 FeedbackOverlay

**Scope:** 正确、错误、重播、浮字和反馈锁。

**Acceptance:**
- 错误三段信息
- 底层锁定
- 完成Signal唯一

**Commit:** `C14: <summary>`

## C15 Pause与Result

**Scope:** 暂停、设置叠层、重开/放弃和学习结算。

**Acceptance:**
- 设置后仍暂停
- 继续需保存成功
- 无评级

**Commit:** `C15: <summary>`

## C16 输入与响应式

**Scope:** 鼠标、触摸、焦点、Android返回键和多画幅。

**Acceptance:**
- 多画幅不裁切
- 焦点跳过隐藏
- SafeArea通过

**Commit:** `C16: <summary>`

## C17 测试与快照

**Scope:** headless、UI状态和快照。

**Acceptance:**
- 主要场景有测试
- Signal无重复
- CI返回0

**Commit:** `C17: <summary>`

## C18 纵向切片联调

**Scope:** 启动→菜单→首页→剧情→战斗→题目→反馈→结算→剧情。

**Acceptance:**
- 无阻塞
- 保存恢复安全
- Windows/Android导出

**Commit:** `C18: <summary>`
