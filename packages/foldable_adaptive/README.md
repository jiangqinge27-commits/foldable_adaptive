# foldable_adaptive

[中文](https://github.com/jiangqinge27-commits/foldable_adaptive/blob/develop/packages/foldable_adaptive/README.zh.md)

The app-facing Flutter package for window-responsive and fold-aware layouts.
It combines trustworthy platform facts with adaptive widgets and degrades to
Flutter display features when a native implementation is unavailable.

## Getting started

Add `foldable_adaptive` to the app, then install a root scope:

```dart
MaterialApp(
  builder: (context, child) => FoldableScope(child: child!),
  home: const HomePage(),
)
```

Android is endorsed automatically. HarmonyOS apps also add
`foldable_adaptive_ohos` explicitly.

## Usage

Read a snapshot with `FoldableScope.of(context)` or rebuild through
`FoldableBuilder`. The widget library includes `AdaptiveRegionLayout`,
`AdaptiveGrid`, `AdaptiveContent`, `AdaptivePanel`, `AdaptiveNavigation`,
`FoldableSubScreens`, and `HingeAvoider`.

```dart
AdaptiveRegionLayout(
  primary: const FeedList(),
  secondary: const DetailPane(),
  navigation: const AppNavigation(),
  activeRegion: 0,
)
```

The repository-level guide, custom-policy guide, and example app provide
complete integration details.
