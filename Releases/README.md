# Windows 0.2 可执行发布

`GojuonIsekai_Prototype_0.2_Windows.zip` 是从当前 Task 9 源码实际重建的 Windows x64 分发包。解压后从包根运行 `GojuonIsekai_Prototype_0.2.exe`；不要只复制 EXE，旁边的 `_Data`、`MonoBleedingEdge` 和 Unity DLL 均为运行所需。

使用 PowerShell 校验：

```powershell
Get-FileHash .\GojuonIsekai_Prototype_0.2_Windows.zip -Algorithm SHA256
```

期望值见 `GojuonIsekai_Prototype_0.2_Windows_SHA256.txt`。该 ZIP 由 Git 跟踪，干净检出源码后无需本机 Unity 即可取得 Windows 交付。

Android 未在当前 runtime 修复后重建，也未纳入本次发布。
