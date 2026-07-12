# foldable_adaptive_android

`foldable_adaptive` 的默认附带 Android 实现。应用通常依赖面向应用的包，而不是直接使用本包。

本插件使用 AndroidX WindowManager 1.5.1 观察折叠特性，并通过 federated platform contract 报告姿态、遮挡、分隔以及逻辑应用窗口边界。监听注册遵循 Flutter 引擎与 Activity 生命周期，并支持多个 Dart 监听器。

仓库级指南涵盖了安装、能力语义和示例。
