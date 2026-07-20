# 0.2 原型验证报告

## Task 9 Windows-first 独立结果

验证在源码基线 `ce57f24` 加 Task 9 数据一致性修复的全新隔离 worktree 中使用 Unity `2022.3.62f3c1` 实际执行。用户主工程 Unity 进程未被触碰。原始 Unity 日志包含宿主标识符与绝对路径，故只保留脱敏 XML、紧凑摘要和构建流水线报告。

| 门禁 | 结果 | 证据 |
|---|---|---|
| EditMode | 89/89 passed，0 failed/skipped，1.2289621 秒 | `BuildReports/EditModeResults.xml`、`EditModeTests.log` |
| PlayMode | 21/21 passed，0 failed/skipped，67.0166522 秒 | `BuildReports/PlayModeResults.xml`、`PlayModeTests.log` |
| 验证器 | 0 Error / 0 Warning / 12 Passed | `BuildReports/PrototypeValidation.log` |
| Windows Player | 实际重建成功；移除 DoNotShip 调试映射后，EXE/ZIP 非空，ZIP 156 项、根 EXE 存在、无 staging | `BuildReports/WindowsBuild.log`、平台 SHA 清单 |
| 隐私门禁 | 跟踪文本与交付 ZIP 的禁止模式扫描 0 findings | `Tools/Verify-ReleasePrivacy.ps1` |
| Android | 本轮未重建；历史 APK 早于当前 runtime 修复且不纳入发布 | `BuildReports/AndroidBuild.log` |

完整交付包内含 `Releases/` 和 `Tools/`。`PACKAGE_CONTENT_SHA256SUMS.txt` 校验选定包成员但不包含总 ZIP 自身；总 ZIP 及其两份校验 companion 只存在于包外，从而不存在自引用哈希循环。

## Windows 主要交付

- EXE：`666,624` bytes；SHA-256 `059c313352892718258a120b87bdc6fc7c23ce67181084abe14f86f204f5dddb`。
- 分发 ZIP：`30,374,525` bytes；SHA-256 `2f6b7095724314ae0b63374ebf6c52394e9a560899f0f97abf45cf1f04086548`。
- Git 跟踪发布副本：`Releases/GojuonIsekai_Prototype_0.2_Windows.zip`，与分发 ZIP 哈希完全一致。生成的 DoNotShip Burst 调试映射因含宿主绝对路径被排除，运行文件与 EXE 未修改。
- `-nographics` 构建只记录 Ambient/Reflection Probe warning；本原型为程序化 2D UI，不据此宣称人工画面验证通过。

## 已覆盖实现

- 32 个数据驱动剧情节点；显式预算剧情约 420 秒、战斗约 180 秒，总计约 600 秒。
- `battle_result → sound_restored → prototype_complete` 的高潮顺序、完成后不倒退。
- save schema v3 迁移、按假名学习聚合、结果对象去重、每次提交即时持久化。
- 必需本地事件、白名单载荷和写入失败隔离。
- 重播/错题音频期间输入锁、音频失败重试、题目 Trim/2–4 唯一项/正辅助阈值。

## 尚未验证

- Windows Player 人工全流程、不同显示缩放、退出重启继续、耳机/扬声器音量。
- Android 当前源码构建、真机安装/启动、shader、Safe Area、触感、音频和持久化。
- 目标玩家无引导试玩、正式日语录音、美术、字体授权与内容审校。
- 当前开发分支早期历史仍有已删除的宿主原始日志；current tree/交付包扫描不遍历 `.git` 历史，远程发布必须使用从干净主线创建的最终树快照提交。
