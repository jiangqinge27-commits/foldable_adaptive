# foldable_adaptive

[中文](README.zh.md)

A federated Flutter plugin that adds foldable device facts to ordinary
window-responsive layouts. It reports truthful hinge and posture information on
Android (Jetpack WindowManager) and HarmonyOS, and falls back gracefully on
other platforms using Flutter's display-feature APIs.

## Features

- **Federated plugin** with an endorsed Android implementation and an opt-in
  HarmonyOS implementation.
- **No state-management dependency**: pure Flutter widgets and a
  `ChangeNotifier`-based controller.
- **No guessed values**: no hinge angle, no device model classification, no
  synthetic center hinge, no aspect-ratio posture inference.
- **Coordinate safety**: every public feature rectangle is in logical pixels
  relative to the current application window.
- **Layout state preservation**: inactive compact regions stay mounted offstage
  so selection, scroll position, and form state survive layout changes.
- **Custom policies**: replace the default width/fold policy with your own pure
  decision function.

## Repository layout

```text
foldable_adaptive/
├── packages/
│   ├── foldable_adaptive_platform_interface   # Native contract + codec
│   ├── foldable_adaptive                       # App-facing API and widgets
│   ├── foldable_adaptive_android               # Android implementation
│   └── foldable_adaptive_ohos                  # HarmonyOS implementation
└── example/                                    # Demo app
```

The app-facing package endorses only Android. HarmonyOS consumers add
`foldable_adaptive_ohos` explicitly.

## Installation

The packages in this source checkout are not published to pub.dev. Use local
path dependencies and adjust the paths for your application checkout.

### Android

```yaml
dependencies:
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
```

The Android implementation is endorsed automatically.

### HarmonyOS

Add both the app-facing package and the opt-in HarmonyOS implementation:

```yaml
dependencies:
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
  foldable_adaptive_ohos:
    path: ../foldable_adaptive/packages/foldable_adaptive_ohos
```

Use OpenHarmony Flutter to build the HarmonyOS target.

### Other platforms

On iOS, desktop, web, or when the native implementation is absent, the package
falls back to `MediaQuery.displayFeatures` and responsive width classes.
Capability flags accurately reflect what is available.

## Root integration

Wrap your app once, ideally in `MaterialApp.builder`:

```dart
MaterialApp(
  builder: (context, child) => FoldableScope(child: child!),
  home: const HomePage(),
)
```

`FoldableScope` observes lifecycle and window metrics, starts native listening
while resumed, pauses it while backgrounded, and refreshes on resume.

## Reading foldable facts

```dart
final snapshot = FoldableScope.of(context);
```

Or use `FoldableBuilder` for automatic rebuilds:

```dart
FoldableBuilder(
  builder: (context, snapshot) {
    return Text('Posture: ${snapshot.posture.name}');
  },
)
```

## Widgets

### AdaptiveRegionLayout

Primary/secondary/navigation layout driven by window width and fold regions.
Inactive compact children stay mounted offstage to preserve state.

```dart
AdaptiveRegionLayout(
  primary: const FeedList(),
  secondary: const DetailPane(),
  navigation: const BottomNav(),
  activeRegion: 0,
)
```

### AdaptiveGrid

Responsive grid based on local width and a minimum item width.

```dart
AdaptiveGrid(
  minItemWidth: 160,
  horizontalSpacing: 12,
  verticalSpacing: 12,
  childAspectRatio: 1.2,
  children: [...],
)
```

### AdaptiveContent

Centered, max-width content with adaptive padding per size class.

```dart
AdaptiveContent(
  maxWidth: 560,
  compactInsets: const EdgeInsets.all(16),
  mediumInsets: const EdgeInsets.all(24),
  expandedInsets: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
  child: const ContactForm(),
)
```

### AdaptivePanel

Places an auxiliary panel at the bottom, side, or center depending on the
window size class.

```dart
AdaptivePanel(
  content: const MainContent(),
  panel: isVisible ? const AuxiliaryPanel() : null,
)
```

### AdaptiveNavigation

Positions caller-provided navigation at the bottom or logical start edge.

```dart
AdaptiveNavigation(
  content: const Body(),
  navigation: const AppNavigation(),
)
```

### FoldableSubScreens and HingeAvoider

Access raw usable sub-screen geometry and keep important content out of the
hinge or crease area.

```dart
FoldableSubScreens(
  builder: (context, geometry) {
    return HingeAvoider(
      geometry: geometry,
      regionIndex: 0,
      child: const ImportantWidget(),
    );
  },
)
```

## Custom layout policy

Implement `AdaptiveLayoutPolicy` to replace the default width/fold decisions.
See [doc/custom-policy.md](doc/custom-policy.md) for a complete example.

## Capability semantics

`FoldableCapabilities` reports which facts are trustworthy for the current
platform:

- `foldability`: whether foldability can be reported.
- `posture`: whether posture is reported.
- `featureBounds`: whether feature bounds are reported.
- `occlusion`: whether occlusion mode is reported.
- `separation`: whether separating fold behavior is reported.
- `liveUpdates`: whether live updates are available.

When a capability is `false`, the corresponding snapshot field is `unknown`,
empty, or `false`. Missing native plugins and channel errors degrade to a
capability downgrade rather than an exception.

## No-angle guarantee

Version 0.1.0 intentionally exposes no hinge-angle API because neither Android
WindowManager nor the selected HarmonyOS display APIs provide a trustworthy
angle value. Do not infer angle from posture, aspect ratio, or device model.

## Testing

Use `tester.binding.setSurfaceSize` to simulate widths in widget tests:

```dart
await tester.binding.setSurfaceSize(const Size(900, 800));
await tester.pumpAndSettle();
```

See `example/test/example_smoke_test.dart` for a complete smoke test.

The latest toolchain, build, and device-validation results are recorded in
[doc/verification-results.md](doc/verification-results.md).

## Migration

If you are migrating from an older project-specific `FoldablePlugin` or a
Riverpod/Provider-based integration, see
[doc/migration-from-project-plugin.md](doc/migration-from-project-plugin.md).

## Compatibility

- Dart SDK: `^3.9.0`
- Flutter: `>=3.35.0`
- AndroidX WindowManager: `1.5.1`
- HarmonyOS display APIs: API 10+

## License

BSD-3-Clause. See [LICENSE](LICENSE) for details.
