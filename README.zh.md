# foldable_adaptive 本地 SDK

[English](README.md)

此分支仅保留通过本地路径依赖使用 `foldable_adaptive` 联邦 Flutter
插件所需的运行时代码。完整的开发文档、示例、测试和验证工具保留在
`develop` 分支。

## 克隆后使用

将本分支克隆到使用该插件的 Flutter 项目同级目录：

```bash
git clone --branch release/local-sdk \
  https://github.com/jiangqinge27-commits/foldable_adaptive.git
```

在业务项目的 `pubspec.yaml` 中添加主包：

```yaml
dependencies:
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
```

Android 实现会随主包自动引入。使用 OpenHarmony Flutter 构建
HarmonyOS 目标时，还应显式添加：

```yaml
dependencies:
  foldable_adaptive_ohos:
    path: ../foldable_adaptive/packages/foldable_adaptive_ohos
```

随后在业务项目根目录执行：

```bash
flutter pub get
```

主包依赖同级的 `platform_interface` 和 Android 实现包，因此请保持
克隆仓库中 `packages/` 的目录结构不变。

## 包组成

- `foldable_adaptive_platform_interface`：平台数据契约与通道编解码。
- `foldable_adaptive`：面向应用的 Dart API 与自适应组件。
- `foldable_adaptive_android`：Android 原生实现。
- `foldable_adaptive_ohos`：HarmonyOS 原生实现。

## 许可证

BSD-3-Clause，详见 [LICENSE](LICENSE)。
