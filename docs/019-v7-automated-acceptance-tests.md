# N17 V7.0 自动验收

## 目标

N17 将 N00–N16 已有专项测试收拢为可重复执行的 V7.0 内容套件，并新增跨任务自动审计，固定验证以下四条交付边界：

1. P00、C01–C09、C10A、C10B、C11–C16、E00 共 19 章均有且只有一条小说来源映射。
2. 36 件关键物品及 5 条失败记录均不可出售、不可分解、不可抽取。
3. `refusal`、`rest`、`not_forgiven`、`wrong_answer` 不会降低任何已登记角色的永久关系。
4. `SELECT`、`AUDIO_SELECT`、`INPUT`、`SORT`、`GESTURE`、`EVIDENCE` 六种答题模式每次呈现最多提交一次结构化答案。

## 测试分层

- `tests/v7_test_manifest.json`：固定 N00–N17 的顺序、场景和四条验收规则的覆盖关系。
- `tests/n17_automated_acceptance_test.tscn`：读取真实内容 Loader 和 Controller，执行跨章节、物品、关系和答案提交审计。
- `tools/run_headless_tests.ps1`：通用清单执行器；默认仍执行 V6.0 的 22 项基础套件。
- `tools/run_v7_headless_tests.ps1`：执行 N00–N17 共 18 项 V7.0 内容套件。
- `tools/run_all_tests.ps1`：顺序执行基础与 V7.0 套件，共 40 个 Godot headless 场景。

## 失败传播

- 所有入口先验证 Godot 版本必须为 4.7.1。
- 清单缺失、JSON 无效、测试 ID/场景重复、场景不存在或任一 Godot 进程非零退出时，脚本立即失败。
- N17 对每种答题模式先完成一次有效提交，再重复调用提交与输入接口；第二次提交必须返回 `false`，Signal 计数必须保持为 1，ViewState 必须保持锁定。

## 验证命令

```powershell
.\tools\run_v7_headless_tests.ps1 -GodotExecutable <Godot 4.7.1 console 路径>
.\tools\run_all_tests.ps1 -GodotExecutable <Godot 4.7.1 console 路径>
```

成功标记：

- `N17_AUTOMATED_ACCEPTANCE_OK: 19 mappings, 41 protected records, 4 boundaries, 6 single-submit modes`
- `V7_N00_N17_SUITE_OK: 18 tests`
- `HEADLESS_SUITE_OK: 22 tests`
- `ALL_HEADLESS_SUITES_OK: 40 tests`
