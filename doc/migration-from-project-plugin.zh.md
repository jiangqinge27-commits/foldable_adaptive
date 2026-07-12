# 从项目内可折叠插件迁移

本指南展示如何用独立的 `foldable_adaptive` federated plugin 替换自定义的 `FoldablePlugin` 或基于 Riverpod/Provider 的可折叠集成。

## 为什么迁移

独立插件提供：

- 在 Android 与 HarmonyOS 之间共享的、经过测试的 federated native contract。
- 纯 widget，无状态管理依赖。
- 真实的折叠事实，不猜测铰链角度或设备分类。
- 在不支持的平台上安全降级的能力标志。

## 第一步：添加依赖

### Android

```yaml
dependencies:
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
```

### HarmonyOS

```yaml
dependencies:
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
  foldable_adaptive_ohos:
    path: ../foldable_adaptive/packages/foldable_adaptive_ohos
```

这些包目前没有发布到 pub.dev。请根据你的检出路径调整本地路径。

删除任何重复处理可折叠事件的项目内插件或平台通道代码。

## 第二步：用 FoldableScope 包裹应用

替换任何拥有可折叠状态的自定义 `InheritedWidget`、Provider 或 Riverpod `StateNotifier`：

```dart
// 之前 (Riverpod)
ProviderScope(
  child: MyApp(),
)

// 之后
MaterialApp(
  builder: (context, child) => FoldableScope(child: child!),
  home: const MyApp(),
)
```

`FoldableScope` 会管理原生控制器生命周期，包括暂停/恢复处理与原生更新合并。

## 第三步：读取快照

将 provider/notifier 读取替换为 `FoldableScope.of` 或 `FoldableBuilder`：

```dart
// 之前 (Riverpod)
final foldable = ref.watch(foldableProvider);

// 之后
final snapshot = FoldableScope.of(context);
```

自动重建：

```dart
FoldableBuilder(
  builder: (context, snapshot) {
    return Text('${snapshot.posture}');
  },
)
```

## 第四步：用 widget 替换自定义布局逻辑

如果你项目中有手写的 `LayoutBuilder` + `displayFeatures` 逻辑，请替换为提供的 widget：

| 旧做法                              | 替代方案                           |
| ----------------------------------- | ---------------------------------- |
| 自定义双栏布局                      | `AdaptiveRegionLayout`             |
| 自定义网格列数计算                  | `AdaptiveGrid`                     |
| 手动最大宽度 + 内边距               | `AdaptiveContent`                  |
| 手动底部/侧边面板切换               | `AdaptivePanel`                    |
| 手动导航放置                        | `AdaptiveNavigation`               |
| 原始子屏幕几何                      | `FoldableSubScreens` + `HingeAvoider` |

### 示例：带离屏保持的 feed/detail

旧的自定义代码通常只挂载一个窗格：

```dart
// 之前
if (isCompact) {
  return isFeedVisible ? FeedList() : DetailPane();
}
return Row(children: [FeedList(), DetailPane()]);
```

这会在切换时重置滚动位置与选择。改用 `AdaptiveRegionLayout`：

```dart
AdaptiveRegionLayout(
  primary: const FeedList(),
  secondary: const DetailPane(),
  activeRegion: selectedIndex == null ? 0 : 1,
)
```

两个子节点都会保持挂载；只有可见性变化。

## 第五步：移除推断的姿态/角度逻辑

删除任何从以下来源推导姿态的代码：

- 宽高比
- 设备型号名
- 合成中心铰链
- 猜测的铰链角度

`FoldableScope.of(context).posture` 只报告平台真实提供的内容。未知值保持为 `FoldPosture.unknown`。

## 第六步：更新测试

将 mock notifier 测试替换为设置 surface size 的 widget 测试：

```dart
await tester.binding.setSurfaceSize(const Size(900, 800));
await tester.pumpAndSettle();
```

可运行的冒烟测试见 `example/test/example_smoke_test.dart`。

## 常见陷阱

- 不要把 `FoldableScope` 放在频繁重建的 widget 内部；应放在靠近根节点的位置。
- 在 scope 进入树之前不要依赖 `FoldableScope.of`。
- 在 HarmonyOS 上，记得显式添加 `foldable_adaptive_ohos`；面向应用的包不会默认附带它。

## 迁移期间保留旧代码

你不需要立即删除现有项目插件。可以：

1. 将 `foldable_adaptive` 与旧代码并存。
2. 一次迁移一个页面。
3. 所有页面都使用新 API 后再移除旧插件。

这种增量方式避免大爆炸式重写，并让你能在迁移下一页前用测试验证当前页面。
