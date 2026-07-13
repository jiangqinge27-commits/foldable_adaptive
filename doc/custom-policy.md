# Writing a custom layout policy

[中文](custom-policy.zh.md)

`AdaptiveLayoutPolicy` is the extension point for changing how window size and
foldable facts turn into layout geometry. Policies are pure functions: they take
constraints, a snapshot, declared regions, and the active compact region, and
return a `LayoutDecision` containing only placement facts.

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

A decision must not contain widgets, routes, or business state. It describes:

- `sizeClass`: the current width class.
- `mode`: compact, medium, or expanded.
- `navigationPlacement`: bottom or start.
- `panelPlacement`: bottom, side, or center.
- `regions`: authoritative usable rectangles for the current mode.
- `gaps`: separating or fully occluding features to avoid.
- `avoidanceGuides`: non-separating creases that important content should avoid.

## Example: always-split rail layout

The following policy forces a fixed-width rail on the start edge for medium and
expanded windows, and keeps the content in the remaining space.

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

Use it with `AdaptiveRegionLayout`:

```dart
AdaptiveRegionLayout(
  policy: const RailPolicy(),
  primary: const Body(),
  navigation: const AppNavigation(),
)
```

## When to provide a custom builder

The default `AdaptiveRegionLayout` positions primary, secondary, and navigation
for you. If your policy produces a different arrangement, provide a `builder`:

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

The `primary`, `secondary`, and `navigation` arguments are wrapped in stable
keyed subtrees. Keep each argument at a stable location in the custom builder's
tree across layout changes to preserve its state; ordinary local keys cannot
preserve state across arbitrary reparenting.

## Respecting fold regions

For fold-aware custom policies, use `FoldableRegionCalculator` to compute usable
sub-screens and gaps:

```dart
final geometry = const FoldableRegionCalculator().calculate(
  windowSize: snapshot.windowSize,
  features: snapshot.features,
  textDirection: textDirection,
);
```

Only separating or fully occluding features split regions; non-separating
creases are returned as `avoidanceGuides`.

## State preservation rules

Custom policies must not change `activeRegion`, navigation selection, scroll
position, or any application state. Layout changes should only relayout widgets.
`AdaptiveRegionLayout` keeps inactive compact children mounted offstage when
using the default builder. A custom builder owns visibility and placement, and
must keep each supplied keyed widget in a stable tree location when its state
must survive layout changes.

## Testing a policy

Test policies directly with fake snapshots:

```dart
test('RailPolicy keeps rail width at 900 logical pixels', () {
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

See `example/lib/pages/custom_policy_demo.dart` for a runnable custom policy
and builder.
