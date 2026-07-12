# 验证结果

结果于 2026-07-12 在本地 macOS 开发环境中记录。

## 自动化验证

`./tool/verify.sh` 以退出码 0 完成。它验证了：

- 56 个源文件与测试文件的只读 Dart 格式化；
- 四个包与示例的分析器无警告、Dart/widget 测试全部通过；
- 41 个 Android 原生单元测试通过，并成功构建 debug APK；
- HarmonyOS 本地单元测试通过，并成功构建未签名 debug HAP；
- 所有包与示例的 API 文档与链接验证零警告、零错误；
- 工作空间中没有遗留 JVM 堆转储。

生成产物：

- Android: `example/build/app/outputs/flutter-apk/app-debug.apk`
- HarmonyOS: `example/ohos/entry/build/default/outputs/default/entry-default-unsigned.hap`

## 设备与模拟器验证

官方 Flutter SDK 与 OpenHarmony Flutter SDK 都只报告了 macOS 桌面与 Chrome Web 设备。没有连接物理 Android 或 HarmonyOS 设备。

官方 SDK 的 `flutter emulators` 命令只列出了 `Pixel_9_Pro`，它不是可折叠模拟器。OpenHarmony SDK 的模拟器命令在该 SDK 内部终止，因为其 CLI 未注册 `--launch-ohos-emulator` 选项。

因此 Android 与 HarmonyOS 已通过**构建/测试验证**，但物理或模拟的 flat 到 half-opened 姿态过渡在该环境中**未执行**。在依赖实时姿态变化的生产发布前，请在支持的可折叠硬件上运行示例。
