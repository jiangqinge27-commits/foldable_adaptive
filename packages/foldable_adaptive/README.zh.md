# foldable_adaptive

面向应用的 Flutter 包，用于窗口响应式和折叠感知布局。它将可信的平台事实与自适应 widget 结合，并在没有原生实现时回退到 Flutter 显示特性。

## 快速开始

将 `foldable_adaptive` 添加到应用中，然后在根节点安装 scope：

```dart
MaterialApp(
  builder: (context, child) => FoldableScope(child: child!),
  home: const HomePage(),
)
```

Android 会自动默认附带。HarmonyOS 应用还需要显式添加 `foldable_adaptive_ohos`。

## 用法

通过 `FoldableScope.of(context)` 读取快照，或通过 `FoldableBuilder` 自动重建。widget 库包括 `AdaptiveRegionLayout`、`AdaptiveGrid`、`AdaptiveContent`、`AdaptivePanel`、`AdaptiveNavigation`、`FoldableSubScreens` 和 `HingeAvoider`。

```dart
AdaptiveRegionLayout(
  primary: const FeedList(),
  secondary: const DetailPane(),
  navigation: const AppNavigation(),
  activeRegion: 0,
)
```

仓库级指南、自定义策略指南和示例应用提供了完整的集成细节。
