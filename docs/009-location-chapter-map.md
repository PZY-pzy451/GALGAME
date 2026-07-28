# N07 地点与章节地图

## 目标

将 V7 交付包 `locations.json` 的 16 个地点纳入统一内容加载器，并提供：

- 地点档案与章节双向关联；
- 首页可访问的多入口地图；
- 每个地点对应的 Godot `PackedScene` 占位场景；
- 从地图章节入口进入对应地点占位场景的完整导航；
- 加载、错误、重试与输入锁状态。

N07 只建立地点和章节导航骨架，不提前实现 N08 的 C02-C11 正式章节内容。

## 数据结构

`LocationData` 负责保存：

- `location_id`
- `display_name`
- `chapter_reference`
- `chapter_ids`
- `narrative_role`
- `placeholder_scene_path`

`NovelContentLoader` 负责解析地点、验证唯一 ID、解析章节引用、验证章节存在，并把地点 ID 回写到 `ChapterContentData.location_ids`。

## UI 架构

- `LocationMapViewModel`：只包含地图渲染状态和地点条目。
- `LocationMapController`：加载并验证地点数据，处理地点和章节入口选择。
- `LocationMapView`：只渲染 ViewModel，并发出地点/章节入口 Signal。
- `LocationPlaceholderController`：验证指定地点和章节是否匹配。
- `LocationPlaceholderView`：渲染地点占位页，并发出返回、地图和章节入口 Signal。
- `CommonOverlayLayer`：只负责组合地图 Controller/View，不持有业务数据。

## 导航

首页底部“地点地图”入口打开地图覆盖层。地点可以关联多个章节，章节按钮由 `locations.json` 生成。控制器验证入口后，覆盖层发出经过验证的导航载荷，应用进入该地点对应的 `PackedScene` 占位页。

## 验收

- 16 个地点全部成功加载且 ID 唯一。
- 19 个章节全部至少关联一个地点。
- 每个地点至少关联一个有效章节。
- 每个地点的占位 `PackedScene` 可加载、实例化并显示真实 Godot 文本节点。
- 地图包含 16 个地点按钮，并为所选地点生成全部章节入口。
- `现实教室`关联 P00、C07、C16；`旧图书馆`关联 P00、C12、E00。
- 首页真实点击可打开地图，选择地点和章节入口，并进入对应占位场景。
- 未知地点或不属于该地点的章节入口会被 Controller 拒绝。
