# N13 完全静音模式

## 目标

为 C11 / ENC-11 的 `complete_silence` 阶段提供可运行的可访问交互：关闭文字与标准音，同时保留振动节奏和角色视觉特征，玩家必须辨认全部四名同伴后才完成。

## 正史映射

| 特征 ID | 角色 | 视觉模式 | 触觉节奏 |
| --- | --- | --- | --- |
| `breath` | `CHR-MIO` | 呼吸环 | 短—间隔—长 |
| `armor` | `CHR-REN` | 铠甲片 | 强—间隔—强 |
| `tail_tip` | `CHR-KITSUNE` | 尾尖曲线 | 三次短振 |
| `stomach` | `CHR-MARU` | 肚鸣涟漪 | 一次长振 |

映射来自既有角色和 C11 遭遇数据，不增加新角色事实。配置固定关闭 `text_enabled` 与 `standard_audio_enabled`。

## 分层与状态

- `SilentModeData` / `SilentSignatureData`：静态类型配置与字段校验。
- `SilentModeLoader`：校验 C11、ENC-11、阶段、角色引用、四轮顺序，以及无文字/无标准音约束。
- `SilentModeController`：运行 `LOADING → PLAYING_CUE → AWAITING_CHOICE → FEEDBACK → COMPLETED` 状态机；非法配置进入 `ERROR` 并允许重试。
- `SilentModeViewState`：向 UI 发布只读状态。
- `SilentModeOverlay`：只绘制图形并转发振动请求，不创建文本节点或音频播放器。

错误选择只重播当前特征并记录尝试次数，不造成伤害、评分、排名、物品损失或永久关系变化。完成载荷只包含稳定引用、四名已辨认角色、可访问通道和尝试次数。

## 输入与可访问性

- 特征播报和反馈期间禁用选择，防止重复提交。
- 等待选择时可主动重播当前图形与触觉节奏。
- 关闭、重试、选择和完成状态均使用矢量绘制图形，不依赖文字字符或图标字体。
- 移动设备调用 `Input.vibrate_handheld`；无振动设备仍可通过四种不同的角色视觉特征完成。
- C11 框架页的“体验完全静音”是进入静音段之前的普通功能文字；进入覆盖层后不再保留文字。

## 验收

- Godot 4.7.1 headless 编辑器解析无脚本错误。
- `N13_COMPLETE_SILENCE_OK: 4 companions, haptic + visual only, C11 entry`。
- `V7_N00_N13_SUITE_OK: 14 tests`。
- `APP_FULL_FLOW_OK: 136 verified steps` 与 `C18_VERTICAL_SLICE_OK: 136 verified steps`。
- `HEADLESS_SUITE_OK: 22 tests`。
- 首战继续要求敌人生命 `100 → 66 → 33 → 0`，前两回合不得提前结算。
