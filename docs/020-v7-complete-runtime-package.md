# V7.0 完整可运行包

## 交付目标

从当前 Godot 4.7.1 Standard 工程导出 V7.0.0 完整发行包：

- Windows 10/11 x64 单文件 EXE，可直接双击运行，不要求安装 Godot。
- Android arm64 签名 APK，可在允许侧载的 arm64 Android 设备上安装。
- Windows 独立 ZIP、Android 独立 ZIP 与双平台统一 ZIP。
- 每个平台目录包含运行/安装说明、Godot Engine 许可与 SHA-256 清单。

当前工作区中用户已有的 Bootstrap 场景与主 Theme 修改属于当前工程状态，应进入导出产物；它们不随发行配置提交。

## 版本与导出约束

- 项目版本、Windows 文件/产品版本与 Android versionName 统一为 `7.0.0`。
- Android versionCode 使用 `70000`，包名保持 `com.zhenqing.gojuisekai`。
- Windows 使用 x86_64 Release 模板、Compatibility 渲染器、嵌入式 PCK 和 ICU 数据。
- Android 仅包含 `arm64-v8a`，使用 Compatibility/OpenGL ES 3、edge-to-edge 与横屏沉浸模式。
- Android 验收包使用 Godot 本地测试证书；应用商店发布必须换用持有方正式证书。

## 验证流程

1. 运行 Godot 4.7.1 headless 编辑器解析。
2. 执行 `tools/run_all_tests.ps1`，要求 40 项全部输出明确成功标记。
3. 分别执行 Windows 与 Android `--export-release`。
4. 启动导出的 Windows EXE，确认主窗口出现、进程保持运行后再正常结束测试进程。
5. 使用 `apksigner` 校验 APK v2/v3 签名，使用 `aapt` 校验包名、版本、SDK、应用名和 ABI。
6. 重新解压三个 ZIP，核对 EXE/APK 与平台目录 SHA-256 完全一致。

## 交付路径

- `dist/五十音异世界_Windows_x64_V7.0.0.zip`
- `dist/五十音异世界_Android_arm64_V7.0.0.zip`
- `dist/五十音异世界_V7.0.0_完整可运行包.zip`

## 导出结果

| 文件 | 大小 | SHA-256 |
|---|---:|---|
| Windows EXE | 110,060,776 字节 | `C264A349143BA5943DD70B48DF3DD5F5B3A3823F345CA691E48DF475481BDB06` |
| Android APK | 27,421,305 字节 | `8E09EB1CA52AC7B9A04ABE6AF78BC9C715E2AA9E9C3B81345E36A27ED14CC177` |
| Windows ZIP | 38,726,418 字节 | `9285C0010A2FC98333F985E554922D60AFA9820A48C36AD6F8142346BCF7430A` |
| Android ZIP | 27,308,755 字节 | `BD51DAA43F330EE56150F1ACE1AB246956D30155CAD81BC7008A79EE6154BCD8` |
| 双平台统一 ZIP | 66,036,460 字节 | `934EF192E893A22B015517A8FAF20D0B29405A72AB1C2DFD827278DF7044C769` |

完整清单位于 `dist/五十音异世界_V7.0.0_SHA256SUMS.txt`。

## 验证结果

- Godot 4.7.1 headless 编辑器解析通过。
- `C03_BOOTSTRAP_OK`，客户端与内容版本均为 7.0.0。
- `HEADLESS_SUITE_OK: 22 tests`。
- `V7_N00_N17_SUITE_OK: 18 tests`。
- `ALL_HEADLESS_SUITES_OK: 40 tests`。
- Windows EXE 文件版本、产品版本均为 7.0.0.0；原始导出和 ZIP 解包版分别运行 240/120 帧，退出码均为 0。
- Android APK 包名为 `com.zhenqing.gojuisekai`，versionCode 为 70000，versionName 为 7.0.0，minSdk 24、targetSdk 36，仅含 `arm64-v8a`。
- `apksigner` 验证 APK Signature Scheme v2/v3 均为 `true`，签名者为 1。
- 三个 ZIP 全部重新解压，必需说明/许可/校验文件无缺失，EXE/APK 哈希与导出目录完全一致。
- 当前没有连接 Android 设备，因此未执行真机安装；APK 的签名、Manifest、SDK、ABI 和项目资源均已静态验证。
