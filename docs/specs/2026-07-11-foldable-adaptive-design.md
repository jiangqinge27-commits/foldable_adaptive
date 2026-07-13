# Foldable Adaptive Design Specification

[中文](2026-07-11-foldable-adaptive-design.zh.md)

## Goal

Build a reusable, federated Flutter plugin that makes ordinary window-responsive layouts available on every Flutter platform and adds truthful fold/hinge information on Android and HarmonyOS. The package must not depend on Material, Cupertino, GetX, Riverpod, Provider, or an application DI container.

## Repository layout

This directory is the standalone repository root, so the previously approved package layout is normalized to:

```text
foldable_adaptive/
├── packages/
│   ├── foldable_adaptive/
│   ├── foldable_adaptive_platform_interface/
│   ├── foldable_adaptive_android/
│   └── foldable_adaptive_ohos/
└── example/
```

The Android implementation is endorsed by the app-facing package. The HarmonyOS implementation is deliberately unendorsed: a HarmonyOS application adds `foldable_adaptive_ohos` explicitly so an Android-only consumer is not forced to carry HarmonyOS implementation metadata.

## Architecture

```text
Flutter application
  -> foldable_adaptive (public models, controller, scope, policy, widgets)
       -> foldable_adaptive_platform_interface (native contract + method channel)
            -> foldable_adaptive_android (Jetpack WindowManager)
            -> foldable_adaptive_ohos (HarmonyOS display/window APIs)
       -> Flutter fallback (MediaQuery, displayFeatures, LayoutBuilder)
```

Native implementations report only facts. Dart normalizes and merges native facts with Flutter display features. Layout policy consumes the merged snapshot and makes UI decisions. No layer infers a hinge, posture, device model, or hinge angle from aspect ratio or model names.

## Public fact model

```dart
class FoldableSnapshot {
  final Size windowSize;
  final double devicePixelRatio;
  final bool isFoldable;
  final FoldPosture posture;
  final List<FoldFeature> features;
  final FoldableCapabilities capabilities;
}

class FoldFeature {
  final Rect bounds;
  final FoldAxis axis;
  final FoldFeatureState state;
  final FoldOcclusion occlusion;
  final bool isSeparating;
  final FoldDataSource source;
}
```

Enumerations:

- `FoldPosture`: `unknown`, `folded`, `halfOpened`, `flat`.
- `FoldAxis`: `vertical`, `horizontal`, `unknown` (axis is the direction in which the fold line runs).
- `FoldFeatureState`: `unknown`, `folded`, `halfOpened`, `flat`.
- `FoldOcclusion`: `unknown`, `none`, `full`.
- `FoldDataSource`: `native`, `flutterDisplayFeature`.

`FoldableCapabilities` independently declares whether the active platform can report foldability, posture, feature bounds, occlusion, separation, and live changes. Unsupported values stay `unknown`, `false`, or empty. There is no public hinge-angle field in version 0.1.0 because neither selected native API provides a trustworthy angle.

All public feature coordinates are finite Flutter logical pixels relative to the current application window. Native snapshots include enough window and density information for deterministic conversion. Invalid, negative, inverted, non-finite, or completely out-of-window rectangles are discarded individually.

### Version 1 channel payload

Both native implementations send the same map on method channel `dev.foldable_adaptive/methods` (`getSnapshot`) and event channel `dev.foldable_adaptive/events`:

```json
{
  "schemaVersion": 1,
  "available": true,
  "isFoldable": true,
  "posture": "halfOpened",
  "windowWidth": 900.0,
  "windowHeight": 800.0,
  "devicePixelRatio": 2.5,
  "capabilities": {
    "foldability": true,
    "posture": true,
    "featureBounds": true,
    "occlusion": true,
    "separation": true,
    "liveUpdates": true
  },
  "features": [
    {
      "left": 440.0,
      "top": 0.0,
      "width": 20.0,
      "height": 800.0,
      "axis": "vertical",
      "state": "halfOpened",
      "occlusion": "full",
      "isSeparating": true
    }
  ]
}
```

String values are limited to the public enum spellings in this specification; unknown future values decode to `unknown`. Every window/feature number in the payload is already a Flutter logical pixel relative to the current application window. Android divides WindowManager pixels by activity density before encoding. HarmonyOS subtracts the active `windowRect.left/top`, intersects in pixels, then divides by `densityPixels` before encoding. Dart never divides channel bounds by DPR again; it only validates, clips, merges, and tags them with `FoldDataSource.native`. `devicePixelRatio` is descriptive and is retained for the snapshot/window consistency check.

## Merge rules

1. Native facts have highest priority.
2. Flutter `MediaQuery.displayFeatures` can fill facts or features missing from native data.
3. With no fold information, the snapshot still tracks window size and uses responsive layout only.

Feature deduplication uses overlapping/equivalent fold geometry and axis. A lower-priority feature never replaces a higher-priority non-unknown field. The overall posture uses the native posture when known, otherwise the strongest Flutter posture (`halfOpened` before `flat`, otherwise `unknown`). `isFoldable` is true only when the platform explicitly reports it or a genuine fold/hinge feature exists.

## Root integration and lifecycle

Applications integrate once:

```dart
MaterialApp(
  builder: (context, child) => FoldableScope(child: child!),
)
```

Descendants use `FoldableScope.of(context)` or `FoldableBuilder`.

`FoldableScope` observes Flutter window metrics, starts native listening while resumed, cancels listening while paused/detached, and refreshes once on resume. Bursty native updates are coalesced to at most one visible update per Flutter frame. Missing plugins and platform/channel errors become a diagnosable capability downgrade and never break layout.

## Layout policy

The default breakpoints are based on current window width, not device type:

- compact: `< 600` logical pixels;
- medium: `600..<840` logical pixels;
- expanded: `>= 840` logical pixels.

`AdaptiveLayoutPolicy` receives constraints, the snapshot, declared regions, and the requested active compact region, and returns a `LayoutDecision` without touching routes or business state.

Default behavior:

- Compact shows the active region while retaining inactive region state offstage.
- Medium/expanded shows primary and secondary together when both exist.
- A vertical separating/fully occluding feature places regions left/right.
- A horizontal half-opened or separating feature places primary above secondary.
- A flexible, non-occluding, non-separating crease may be crossed by backgrounds but is avoided by important content.
- Navigation is at the bottom below 840 and at the logical start edge at 840 or wider, unless policy overrides it.
- Grid columns use container width, minimum item width, and spacing.
- Content has adaptive padding and an optional maximum width.
- Panels use bottom placement on compact windows and side/center placement on wider windows.
- Window/fold changes only relayout widgets. They do not modify navigation, selection, scrolling, or application state.

## Public widgets

- `AdaptiveRegionLayout`: primary/secondary/navigation regions, default policy, optional custom policy and builder.
- `FoldableSubScreens`: exposes computed usable regions to a builder.
- `HingeAvoider`: places important content in the selected usable sub-screen.
- `AdaptiveGrid`: responsive grid without Material dependencies.
- `AdaptiveContent`: maximum-width, centered content with adaptive padding.
- `AdaptivePanel`: content/panel arrangement selected by policy.
- `AdaptiveNavigation`: positions a caller-provided navigation widget.

All composed layout widgets use stable keys and keep inactive regions mounted where necessary so a layout mode switch does not reset child state.

## Android implementation

- Kotlin plugin with `FlutterPlugin`, `ActivityAware`, method channel, and event channel.
- `androidx.window:window:1.5.1` stable, as listed by AndroidX on 2026-07-11.
- Collect `WindowInfoTracker.getOrCreate(activity).windowLayoutInfo(activity)` only while an activity is started and Dart is listening.
- Map each `FoldingFeature` bounds, state, orientation, occlusion type, and `isSeparating` to the channel contract.
- Bounds are relative to the application window and converted using the activity density.
- No model or aspect-ratio classification and no synthetic hinge angle.

## HarmonyOS implementation

- ArkTS HAR plugin with `FlutterPlugin` and `AbilityAware` so it can access the active application window and lifecycle safely.
- Use `display.isFoldable()`, `display.getFoldStatus()`, `display.getCurrentFoldCreaseRegion()`, `display.on/off('foldStatusChange')`, and display/window change listeners.
- `FoldStatus` values from API 10+ map to `unknown`, `folded`, `halfOpened`, or `flat`; all double-hinge states are collapsed only to the strongest truthful common posture.
- Exact mapping: `0 -> unknown`, `2 -> folded`, `3/21/22/13/23 -> halfOpened`, `11 -> flat`, `12 -> folded`. Value `1` is `flat` for a one-crease device but `folded` when two crease rectangles prove the double-hinge interpretation (first hinge expanded, second folded). A half-folded hinge takes precedence over a simultaneously folded hinge because `halfOpened` is the most specific actionable common posture; otherwise any folded hinge yields `folded`, and only every hinge expanded yields `flat`.
- Crease rectangles are screen pixels. Subtract the active window origin, intersect with the active window, then divide by `densityPixels` before sending logical bounds.
- Register and unregister the exact same callback objects. Stop listeners on cancellation/detach and refresh after reattachment.
- No permissions are required by the selected display/window APIs. `oh-package.json5` depends only on `@ohos/flutter_ohos` through the generated plugin HAR convention.

## Compatibility and release

- Initial version: `0.1.0`.
- Dart SDK: `^3.9.0`; Flutter: `>=3.35.0`.
- Official Flutter SDK validates Dart, widgets, Android, and non-native fallbacks.
- OpenHarmony Flutter validates Dart plus the HarmonyOS example and HAR.
- The example demonstrates feed/detail, grids, forms/content, panels, and navigation rather than reproducing all 176 reference pages.

## Acceptance criteria

- No state-management, Material, Cupertino, or business DI dependency in any package library.
- Native capability absence degrades safely.
- No guessed crease, posture, device class, or hinge angle.
- Unit tests cover parsing, normalization, merge priority, invalid coordinates, capability downgrade, sub-screen calculation, and policy.
- Widget tests cover widths 390, 600, 720, 840, 900, and 1200; vertical/horizontal folds; occluding/separating combinations; and retained child state.
- Android native tests cover mapping of simulated folding features and listener cleanup.
- HarmonyOS source passes ArkTS constraints and plugin build.
- `flutter analyze`, all Dart/widget tests, Android example build, and HarmonyOS example build pass where the installed toolchain supports them.
- README, API docs, migration example, default usage, and custom policy example are complete.
