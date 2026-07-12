# 编写自定义布局策略

`AdaptiveLayoutPolicy` 是改变窗口尺寸与折叠事实如何转换为布局几何的扩展点。策略是纯函数：它接收约束、快照、声明区域与当前活跃的紧凑区域，并返回仅包含放置事实的 `LayoutDecision`。

## Policy contract

```dart
abstract class AdaptiveLayoutPolicy {
  LayoutDecision decide({
    required BoxConstraints constraints,
    required FoldableSnapshot snapshot,
    required List<Rect> declaredRegions,
    required int activeCompactRegion,
    TextDirection textDirection = TextDirection.ltr,
  });
}
```

决策中不能包含 widget、路由或业务状态。它描述：

- `sizeClass`：当前宽度类。
- `mode`：compact、medium 或 expanded。
- `navigationPlacement`：bottom 或 start。
- `panelPlacement`：bottom、side 或 center。
- `regions`：当前模式下的权威可用矩形。
- `gaps`：需要避开的分隔或完全遮挡特性。
- `avoidanceGuides`：重要内容应避开但背景可穿越的非分隔折痕。

## 示例：始终分割的侧边栏布局

以下策略强制在中等和 expanded 窗口的起始边缘放置固定宽度的侧边栏，其余空间放置内容。

```dart
import 'dart:math' as math;

class RailPolicy extends AdaptiveLayoutPolicy {
  const RailPolicy({this.railWidth = 240.0});

  final double railWidth;

  @override
  LayoutDecision decide({
    required BoxConstraints constraints,
    required FoldableSnapshot snapshot,
    required List<Rect> declaredRegions,
    required int activeCompactRegion,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 0.0;
    final sizeClass = WindowSizeClass.fromWidth(width);
    final compact = sizeClass == WindowSizeClass.compact;

    final contentWidth = math.max(0.0, width - railWidth);
    final regions = compact
        ? declaredRegions
        : [
            if (textDirection == TextDirection.rtl)
              Rect.fromLTWH(0, 0, contentWidth, snapshot.windowSize.height)
            else
              Rect.fromLTWH(railWidth, 0, contentWidth, snapshot.windowSize.height),
          ];

    return LayoutDecision(
      sizeClass: sizeClass,
      mode: compact ? AdaptiveLayoutMode.compact : AdaptiveLayoutMode.expanded,
      navigationPlacement:
          compact ? NavigationPlacement.bottom : NavigationPlacement.start,
      panelPlacement: PanelPlacement.bottom,
      regions: regions,
      regionsAreAuthoritative: !compact,
    );
  }
}
```

与 `AdaptiveRegionLayout` 一起使用：

```dart
AdaptiveRegionLayout(
  policy: const RailPolicy(),
  primary: const Body(),
  navigation: const AppNavigation(),
)
```

## 何时提供自定义 builder

默认的 `AdaptiveRegionLayout` 会为你放置 primary、secondary 和 navigation。如果你的策略产生不同的排布，请提供 `builder`：

```dart
AdaptiveRegionLayout(
  policy: const RailPolicy(),
  primary: const Body(),
  navigation: const AppNavigation(),
  builder: (context, decision, primary, secondary, navigation) {
    return Row(
      children: [
        if (navigation != null) SizedBox(width: 240, child: navigation),
        Expanded(child: primary),
      ],
    );
  },
)
```

`primary`、`secondary` 和 `navigation` 参数都包裹在稳定的 keyed subtree 中。在布局变化时，把每个参数放在自定义 builder 树中的稳定位置以保留其状态；普通局部 key 无法在任意重定父节点时保留状态。

## 尊重折叠区域

对于折叠感知的自定义策略，使用 `FoldableRegionCalculator` 计算可用子屏幕与间隙：

```dart
final geometry = const FoldableRegionCalculator().calculate(
  windowSize: snapshot.windowSize,
  features: snapshot.features,
  textDirection: textDirection,
);
```

只有分隔或完全遮挡的特性才会分割区域；非分隔折痕会作为 `avoidanceGuides` 返回。

## 状态保持规则

自定义策略不能修改 `activeRegion`、导航选择、滚动位置或任何应用状态。布局变化应只重新布局 widget。使用默认 builder 时，`AdaptiveRegionLayout` 会保持非活跃紧凑子节点离屏挂载。自定义 builder 负责可见性与放置，并且必须在状态需要跨布局变化保留时，把每个提供的带 key widget 保持在稳定的树位置。

## 测试策略

直接用假快照测试策略：

```dart
test('RailPolicy 在 900 逻辑像素处保持侧边栏宽度', () {
  const policy = RailPolicy();
  final decision = policy.decide(
    constraints: const BoxConstraints.tightFor(width: 900),
    snapshot: FoldableSnapshot.fallback(const Size(900, 800)),
    declaredRegions: [Rect.fromLTWH(0, 0, 900, 800)],
    activeCompactRegion: 0,
  );
  expect(decision.regions.single.left, 240.0);
});
```

可运行的自定义策略与 builder 示例见 `example/lib/pages/custom_policy_demo.dart`。
