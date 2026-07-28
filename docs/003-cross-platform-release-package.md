# V6.0 跨平台运行包

## 交付物

- Windows 目录：`dist/五十音异世界_Windows_x64/`
- Android 目录：`dist/五十音异世界_Android_arm64/`
- Windows ZIP：`dist/五十音异世界_Windows_x64_V6.0.0.zip`
- Android ZIP：`dist/五十音异世界_Android_arm64_V6.0.0.zip`
- 双平台统一包：`dist/五十音异世界_V6.0.0_可运行包.zip`

Windows 使用嵌入式 PCK 的 x86_64 单文件 EXE。Android 为 API 24–36、`arm64-v8a`、Compatibility/OpenGL ES 3.0 的签名 APK。

## Android 导出

项目的 `Android arm64` 预设使用：

- 包名 `com.zhenqing.gojuisekai`；
- versionCode `60000`、versionName `6.0.0`；
- 仅 `arm64-v8a`；
- ETC2/ASTC 移动纹理导入；
- edge-to-edge 和横屏沉浸模式；
- APK v2/v3 签名。

本次交付 APK 使用 Godot 本地测试证书，可直接侧载验收。发布应用商店前必须以持有方的正式发布证书重新导出；正式私钥不得提交到仓库。

```powershell
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = "D:\secure\release.keystore"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "release_alias"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = "release_password"

& 'D:\develop_tool\godot\Godot_v4.7.1-stable_win64.exe\Godot_v4.7.1-stable_win64_console.exe' `
  --headless `
  --path 'D:\games\godot-games\galgame' `
  --export-release 'Android arm64' `
  'D:\games\godot-games\galgame\dist\五十音异世界_Android_arm64\五十音异世界.apk'
```

## 验证

- Windows EXE 实际启动并以退出码 0 结束。
- Android APK 通过官方 `apksigner` 校验，v2/v3 均为 `true`，签名者为 1。
- `aapt` 校验包名、版本、API 范围、中文应用名和 `arm64-v8a` ABI。
- APK 内含 `lib/arm64-v8a/libgodot_android.so` 与项目资源。
- 双平台统一包重新解压后，EXE 与 APK 哈希分别和发布目录一致。
- 当前无连接的 Android 设备，因此没有执行真机安装；包结构、ABI、签名和内容完整性均已完成静态验证。

## SHA-256

- Windows EXE：`61E6EAD8D3858615C2D86FAE2392B4A40A3B182E13FFBC816B8B652908BAB5AD`
- Android APK：`E9A86AF0EAA591868833443722164391D4946C0C12B84035D8FAEBF9D448FBD9`
- Windows ZIP：`B59AC7062365C143F2D5922F3C61440BC4A33227D2BD592D1182710E7983523F`
- Android ZIP：`34C1CDB0A688A440508EBE8301B9C8D2AC4CEFBB462DA57382244503FF3E9521`
- 双平台统一包：`E0F45F81CB2BEA5B3BBBB3B6282306045ED001BF63ED4A5F51AF345AC0539526`
