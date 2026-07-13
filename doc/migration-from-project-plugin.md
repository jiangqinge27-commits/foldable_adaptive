# Migration from a project-specific foldable plugin

[中文](migration-from-project-plugin.zh.md)

This guide shows how to replace a custom `FoldablePlugin` or a
Riverpod/Provider-based foldable integration with the standalone
`foldable_adaptive` federated plugin.

## Why migrate?

The standalone plugin gives you:

- A tested, federated native contract shared between Android and HarmonyOS.
- Pure widgets with no state-management dependency.
- Truthful fold facts without guessed hinge angles or device classification.
- Capability flags that degrade safely on unsupported platforms.

## Step 1: Add dependencies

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

These packages are not currently published to pub.dev. Adjust the local paths
for your checkout.

Remove any project-specific plugin or platform-channel code that duplicated
foldable event handling.

## Step 2: Wrap your app with FoldableScope

Replace any custom `InheritedWidget`, provider, or Riverpod `StateNotifier` that
owned foldable state:

```dart
// Before (Riverpod)
ProviderScope(
  child: MyApp(),
)

// After
MaterialApp(
  builder: (context, child) => FoldableScope(child: child!),
  home: const MyApp(),
)
```

`FoldableScope` manages the native controller lifecycle for you, including
pause/resume handling and coalescing of native updates.

## Step 3: Read the snapshot

Replace provider/notifier reads with `FoldableScope.of` or `FoldableBuilder`:

```dart
// Before (Riverpod)
final foldable = ref.watch(foldableProvider);

// After
final snapshot = FoldableScope.of(context);
```

For automatic rebuilds:

```dart
FoldableBuilder(
  builder: (context, snapshot) {
    return Text('${snapshot.posture}');
  },
)
```

## Step 4: Replace custom layout logic with widgets

If your project had hand-rolled `LayoutBuilder` + `displayFeatures` logic, swap
it for the provided widgets:

| Old approach                              | Replacement                        |
| ----------------------------------------- | ---------------------------------- |
| Custom two-pane layout                    | `AdaptiveRegionLayout`             |
| Custom grid column math                   | `AdaptiveGrid`                     |
| Manual max-width + padding                | `AdaptiveContent`                  |
| Manual bottom/side panel switching        | `AdaptivePanel`                    |
| Manual navigation placement               | `AdaptiveNavigation`               |
| Raw sub-screen geometry                   | `FoldableSubScreens` + `HingeAvoider` |

### Example: feed/detail with offstage preservation

Old custom code often kept only one pane mounted:

```dart
// Before
if (isCompact) {
  return isFeedVisible ? FeedList() : DetailPane();
}
return Row(children: [FeedList(), DetailPane()]);
```

This resets scroll position and selection when switching. Use
`AdaptiveRegionLayout` instead:

```dart
AdaptiveRegionLayout(
  primary: const FeedList(),
  secondary: const DetailPane(),
  activeRegion: selectedIndex == null ? 0 : 1,
)
```

Both children stay mounted; only visibility changes.

## Step 5: Remove inferred posture/angle logic

Delete any code that derives posture from:

- Aspect ratio
- Device model name
- A synthetic center hinge
- A guessed hinge angle

`FoldableScope.of(context).posture` reports only what the platform truthfully
provides. Unknown values remain `FoldPosture.unknown`.

## Step 6: Update tests

Replace mocked notifier tests with widget tests that set the surface size:

```dart
await tester.binding.setSurfaceSize(const Size(900, 800));
await tester.pumpAndSettle();
```

See `example/test/example_smoke_test.dart` for a runnable smoke test.

## Common pitfalls

- Do not wrap `FoldableScope` inside a widget that rebuilds frequently; place it
  near the root.
- Do not depend on `FoldableScope.of` before the scope is in the tree.
- On HarmonyOS, remember to add `foldable_adaptive_ohos` explicitly; the
  app-facing package does not endorse it.

## Keeping old code during migration

You do not need to delete your existing project plugin immediately. You can:

1. Add `foldable_adaptive` alongside the old code.
2. Migrate one screen at a time.
3. Remove the old plugin once every screen uses the new API.

This incremental approach avoids a big-bang rewrite and lets you validate each
screen with tests before moving to the next.
