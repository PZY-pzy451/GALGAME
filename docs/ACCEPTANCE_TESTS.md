# Acceptance Tests

## End-to-end
1. Bootstrap → MainMenu。
2. New Journey创建存档并进入Narrative。
3. Narrative通过battle标签进入Mock Battle。
4. Battle可将通用ActionItem放入3槽。
5. Confirm打开Question。
6. 答案只提交一次并进入Feedback。
7. Feedback推进到Result。
8. Result保存后Continue Story恢复Narrative。

## Critical
- 模态阻止底层输入。
- Continue与Recent Echo使用同一SaveSummary。
- Voice单实例。
- Result Continue等待保存成功。
- 隐藏/禁用控件不进入焦点。
- 项目中不存在CardType、EffectResolver、DeckBuilder、抽卡或后端。

## Snapshot
1920×1080、1280×720、2160×1080、2400×1080、1920×1200、1440×1080。

## Automated suite

```powershell
$env:GODOT_BIN = "D:\path\to\Godot_v4.7.1-stable_win64_console.exe"
.\tools\run_headless_tests.ps1
```

测试清单位于 `tests/test_manifest.json`。任一子测试失败时脚本立即返回非零；全部通过时输出 `HEADLESS_SUITE_OK: 21 tests`。
