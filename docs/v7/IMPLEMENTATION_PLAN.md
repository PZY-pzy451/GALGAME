# Implementation Plan

## N00 内容Schema与加载器
实现ChapterContentData、StoryNodeData、CharacterData、ItemData、LearningUnitData、EncounterData和JSON校验。

Commit: `N00: <summary>`

## N01 源内容追踪
导入source_traceability.csv，开发模式显示源章节映射。

Commit: `N01: <summary>`

## N02 序章数据化
实现P00节点、手机消息、两下敲击、白书问答和进入言界。

Commit: `N02: <summary>`

## N03 第一章纵向切片
实现C01剧情、通用行动项、あ题目、反馈、姓名框和火堆。

Commit: `N03: <summary>`

## N04 章节状态与安全存档
分离保存剧情节点、选择旗标、学习进度和安全节点。

Commit: `N04: <summary>`

## N05 角色档案与关系事件
按characters.json生成档案；拒绝和休息不得扣永久关系。

Commit: `N05: <summary>`

## N06 关键物品与众声录
按items.json生成不可出售关键物、来源与关联场景。

Commit: `N06: <summary>`

## N07 地点与章节地图
按locations.json创建占位场景和多入口地图。

Commit: `N07: <summary>`

## N08 清音篇章节框架
建立C02-C11 PackedScene占位、导航和Mock数据。

Commit: `N08: <summary>`

## N09 学习单元映射
把每章假名、词汇、题型和复习方向配置为数据。

Commit: `N09: <summary>`

## N10 遭遇数据框架
按encounters.json实现阶段、目标、演出请求和结算，不创建CardType。

Commit: `N10: <summary>`

## N11 多模态表达接口
支持音频选择、文本、排序、手势图标和证据组合。

Commit: `N11: <summary>`

## N12 等待与同意交互
实现十次呼吸、请求许可、拒绝有效、无倒计时等待。

Commit: `N12: <summary>`

## N13 完全静音模式
为C11实现无标准音/无文字但保留振动和角色特征的可访问版本。

Commit: `N13: <summary>`

## N14 众声篇章节框架
建立C12-C16和E00占位、浊音数据及白钟删除状态。

Commit: `N14: <summary>`

## N15 失败记录系统
保存失败计划、错误歌词、零分笑话、画反地图和失败照片供C16读取。

Commit: `N15: <summary>`

## N16 结局与二周目
实现众声录、空白标签、章节回看；学习掌握不重置。

Commit: `N16: <summary>`

## N17 自动测试
验证章节映射、不可出售、拒绝不扣好感、答案只提交一次。

Commit: `N17: <summary>`