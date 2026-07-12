# Foldable Adaptive Federated Plugin Implementation Plan

[中文](2026-07-11-foldable-adaptive.zh.md)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deliver a tested version 0.1.0 federated Flutter plugin with responsive fallback layouts, truthful Android and HarmonyOS fold data, reusable widgets, and a representative example.

**Architecture:** `foldable_adaptive_platform_interface` owns the native contract and method-channel codec. The app-facing `foldable_adaptive` package merges native facts with `MediaQuery.displayFeatures`, exposes scope/controller APIs, and applies replaceable layout policies. Android and HarmonyOS are independent native implementations; Android is endorsed, while HarmonyOS remains an explicit opt-in dependency.

**Tech Stack:** Dart 3.9, Flutter 3.35, Flutter widgets/services/foundation only, `plugin_platform_interface`, Kotlin, AndroidX WindowManager 1.5.1, ArkTS, HarmonyOS display/window APIs.

**Specification:** `docs/specs/2026-07-11-foldable-adaptive-design.md`

**Environment note:** The target directory was empty and is not a Git repository. Do not initialize Git or create commits unless the user separately requests repository setup; all “commit” checkpoints below become review checkpoints in this workspace.

---

### Task 1: Scaffold the standalone package workspace

**Files:**
- Create: `.gitignore`
- Create: `analysis_options.yaml`
- Create: `LICENSE`
- Create: `README.md`
- Create: `CHANGELOG.md`
- Create: `packages/foldable_adaptive/pubspec.yaml`
- Create: `packages/foldable_adaptive_platform_interface/pubspec.yaml`
- Create: `packages/foldable_adaptive_android/pubspec.yaml`
- Create: `packages/foldable_adaptive_ohos/pubspec.yaml`
- Create: `example/pubspec.yaml`
- Create generated platform scaffolding under `packages/foldable_adaptive_android/android`, `packages/foldable_adaptive_ohos/ohos`, `example/android`, and `example/ohos`

- [x] **Step 1: Generate configuration-only scaffolds**

From the repository root run exactly:

```bash
/Users/taibai/flutter-official-3.35.7/bin/flutter create --template=package --project-name=foldable_adaptive_platform_interface packages/foldable_adaptive_platform_interface
/Users/taibai/flutter-official-3.35.7/bin/flutter create --template=package --project-name=foldable_adaptive packages/foldable_adaptive
/Users/taibai/flutter-official-3.35.7/bin/flutter create --template=plugin --platforms=android --org=dev.foldable_adaptive --project-name=foldable_adaptive_android packages/foldable_adaptive_android
/Users/taibai/flutter_flutter/bin/flutter create --template=plugin --platforms=ohos --org=dev.foldable_adaptive --project-name=foldable_adaptive_ohos packages/foldable_adaptive_ohos
/Users/taibai/flutter-official-3.35.7/bin/flutter create --template=app --platforms=android --org=dev.foldable_adaptive --project-name=foldable_adaptive_example example
cd example
/Users/taibai/flutter_flutter/bin/flutter create --template=app --platforms=ohos --org=dev.foldable_adaptive --project-name=foldable_adaptive_example .
```

Generated placeholders are scaffolding, not accepted implementation. Do not create a root Pub workspace: package isolation is intentional so official Flutter consumers do not need to parse or resolve HarmonyOS implementation metadata.

- [x] **Step 2: Replace generated metadata with the federated dependency graph**

Use version `0.1.0`, SDK `^3.9.0`, Flutter `>=3.35.0`, and path dependencies during local development. App-facing metadata endorses only Android:

```yaml
flutter:
  plugin:
    platforms:
      android:
        default_package: foldable_adaptive_android
```

Android and HarmonyOS packages each declare `implements: foldable_adaptive`; only the HarmonyOS package declares the `ohos` plugin class.

- [x] **Step 3: Fetch each package with the matching SDK**

Run official `flutter pub get` in the platform interface, app-facing package, Android package, and example. Run OpenHarmony `flutter pub get` in the HarmonyOS package and example. Expected: dependency resolution succeeds without making the app-facing package depend on `foldable_adaptive_ohos`.

- [x] **Step 4: Review checkpoint**

Verify package graph direction with `flutter pub deps`: app-facing -> platform interface + Android; Android/OHOS -> platform interface; no reverse dependency and no app-facing OHOS dependency.

### Task 2: Define and test the platform contract

**Files:**
- Create: `packages/foldable_adaptive_platform_interface/lib/foldable_adaptive_platform_interface.dart`
- Create: `packages/foldable_adaptive_platform_interface/lib/src/models/platform_capabilities.dart`
- Create: `packages/foldable_adaptive_platform_interface/lib/src/models/platform_feature.dart`
- Create: `packages/foldable_adaptive_platform_interface/lib/src/models/platform_snapshot.dart`
- Create: `packages/foldable_adaptive_platform_interface/lib/src/method_channel_foldable_adaptive.dart`
- Create: `packages/foldable_adaptive_platform_interface/lib/src/foldable_adaptive_platform.dart`
- Create: `packages/foldable_adaptive_platform_interface/test/platform_snapshot_test.dart`
- Create: `packages/foldable_adaptive_platform_interface/test/method_channel_foldable_adaptive_test.dart`

- [x] **Step 1: Write failing codec/model tests**

Cover the exact version 1 payload from the specification, missing optional fields, enum fallbacks, malformed feature entries, non-list features, and channel exceptions. Every payload coordinate is already a logical pixel relative to the application window; `devicePixelRatio` is descriptive and parsing must not scale bounds. The wished-for API is:

```dart
final snapshot = PlatformFoldableSnapshot.fromMap(payload);
expect(snapshot.features.single.bounds, const Rect.fromLTWH(400, 0, 20, 800));
expect(snapshot.posture, PlatformFoldPosture.halfOpened);
```

- [x] **Step 2: Run tests and verify RED**

Run:

```bash
/Users/taibai/flutter-official-3.35.7/bin/flutter test
```

from `packages/foldable_adaptive_platform_interface`. Expected: compile failure because the contract does not exist.

- [x] **Step 3: Implement the minimum platform model and singleton**

Define typed enums, immutable/equatable-by-value objects, defensive `fromMap` parsing, and `FoldableAdaptivePlatform.instance` token verification. The interface exposes `Future<PlatformFoldableSnapshot> getSnapshot()` and `Stream<PlatformFoldableSnapshot> get snapshots`.

- [x] **Step 4: Implement the default method/event channel**

Use channels `dev.foldable_adaptive/methods` and `dev.foldable_adaptive/events`, method `getSnapshot`, and turn `MissingPluginException`, `PlatformException`, malformed events, and stream errors into `PlatformFoldableSnapshot.unavailable()` rather than application errors.

The codec keys are exactly `schemaVersion`, `available`, `isFoldable`, `posture`, `windowWidth`, `windowHeight`, `devicePixelRatio`, `capabilities`, and `features`; capability keys and feature keys are exactly those in the specification. Reject/mark unavailable an unsupported schema version. Do not add platform-specific keys to the shared map in 0.1.0.

- [x] **Step 5: Run tests and verify GREEN**

Run the package tests and `flutter analyze`. Expected: all pass with no diagnostics.

- [x] **Step 6: Review checkpoint**

Ensure the platform interface imports only Flutter foundation/services plus `plugin_platform_interface`, and exposes no layout policy.

### Task 3: Build the fact model, normalization, merge engine, controller, and scope

**Files:**
- Create: `packages/foldable_adaptive/lib/foldable_adaptive.dart`
- Create: `packages/foldable_adaptive/lib/src/model/foldable_capabilities.dart`
- Create: `packages/foldable_adaptive/lib/src/model/fold_feature.dart`
- Create: `packages/foldable_adaptive/lib/src/model/foldable_snapshot.dart`
- Create: `packages/foldable_adaptive/lib/src/core/feature_normalizer.dart`
- Create: `packages/foldable_adaptive/lib/src/core/snapshot_merger.dart`
- Create: `packages/foldable_adaptive/lib/src/core/foldable_controller.dart`
- Create: `packages/foldable_adaptive/lib/src/widgets/foldable_scope.dart`
- Create: `packages/foldable_adaptive/lib/src/widgets/foldable_builder.dart`
- Create: `packages/foldable_adaptive/test/core/feature_normalizer_test.dart`
- Create: `packages/foldable_adaptive/test/core/snapshot_merger_test.dart`
- Create: `packages/foldable_adaptive/test/core/foldable_controller_test.dart`
- Create: `packages/foldable_adaptive/test/widgets/foldable_scope_test.dart`

- [x] **Step 1: Write failing normalization tests**

Use window `Size(900, 800)` and assert already-logical channel rectangles are not divided by DPR, Flutter display-feature logical rectangles share the same coordinate space, partially out-of-window rectangles intersect, and negative/inverted/non-finite/completely-outside rectangles are dropped independently.

- [x] **Step 2: Verify normalization tests fail for the missing API**

Run only `test/core/feature_normalizer_test.dart`. Expected: compile failure.

- [x] **Step 3: Implement minimal public facts and normalization**

Keep the public model exactly within the specification. Do not add device categories or hinge angle.

- [x] **Step 4: Write failing merge-priority tests**

Cover native-over-Flutter precedence, Flutter fill-in, geometry deduplication, multiple hinges, native unknown posture with Flutter half-opened fallback, and all-empty responsive fallback.

- [x] **Step 5: Verify RED, implement merger, verify GREEN**

Run the merger test before and after implementation. Lower-priority facts may fill only unknown fields.

- [x] **Step 6: Write failing controller/scope lifecycle tests**

Inject a fake platform. Assert initial refresh, event updates, errors degrade, pause cancels listening, resume refreshes/re-subscribes, and multiple events before a pump produce one notification. Also assert `FoldableScope.of` and `FoldableBuilder` update on `MediaQuery` size/display-feature changes.

- [x] **Step 7: Implement controller and scope, then verify GREEN**

Use `ChangeNotifier`, `StreamSubscription`, `WidgetsBindingObserver`, `InheritedNotifier`, and frame scheduling only. No state-management package.

- [x] **Step 8: Run all app-facing tests and analyze**

Expected: all tests pass and analyzer output is clean.

### Task 4: Implement layout decisions and sub-screen geometry

**Files:**
- Create: `packages/foldable_adaptive/lib/src/layout/window_size_class.dart`
- Create: `packages/foldable_adaptive/lib/src/layout/layout_decision.dart`
- Create: `packages/foldable_adaptive/lib/src/layout/adaptive_layout_policy.dart`
- Create: `packages/foldable_adaptive/lib/src/layout/default_adaptive_layout_policy.dart`
- Create: `packages/foldable_adaptive/lib/src/layout/foldable_region_calculator.dart`
- Create: `packages/foldable_adaptive/test/layout/default_adaptive_layout_policy_test.dart`
- Create: `packages/foldable_adaptive/test/layout/foldable_region_calculator_test.dart`

- [x] **Step 1: Write failing width-matrix policy tests**

Assert classifications at 390, 600, 720, 840, 900, and 1200; compact single-region decisions; medium/expanded dual decisions; bottom/start navigation; policy override behavior; vertical split; horizontal half-opened split; and no false split for flat non-separating flexible creases.

- [x] **Step 2: Verify RED, implement minimal policy, verify GREEN**

`AdaptiveLayoutPolicy` is abstract and `DefaultAdaptiveLayoutPolicy` is const/configurable. Decisions contain only layout facts (`mode`, `navigationPlacement`, `panelPlacement`, regions/gap), never widgets or routes.

- [x] **Step 3: Write failing region-calculation tests**

Cover zero-width folds, full-width hinges, horizontal/vertical axes, full occlusion, separating folds, two creases (three regions), out-of-order features, RTL anchor selection, and unusable slivers.

- [x] **Step 4: Verify RED, implement deterministic region splitting, verify GREEN**

Sort features by axis/location, split only where a separating or fully occluding feature crosses a region, preserve non-separating features as avoidance guides, and return stable logical rectangles.

- [x] **Step 5: Review checkpoint**

Run all layout/core tests and inspect for assumptions based on model names, orientation, or whole-display size.

### Task 5: Implement and test reusable widgets with state preservation

**Files:**
- Create: `packages/foldable_adaptive/lib/src/widgets/foldable_sub_screens.dart`
- Create: `packages/foldable_adaptive/lib/src/widgets/hinge_avoider.dart`
- Create: `packages/foldable_adaptive/lib/src/widgets/adaptive_region_layout.dart`
- Create: `packages/foldable_adaptive/lib/src/widgets/adaptive_grid.dart`
- Create: `packages/foldable_adaptive/lib/src/widgets/adaptive_content.dart`
- Create: `packages/foldable_adaptive/lib/src/widgets/adaptive_panel.dart`
- Create: `packages/foldable_adaptive/lib/src/widgets/adaptive_navigation.dart`
- Create: `packages/foldable_adaptive/test/widgets/adaptive_region_layout_test.dart`
- Create: `packages/foldable_adaptive/test/widgets/adaptive_grid_test.dart`
- Create: `packages/foldable_adaptive/test/widgets/adaptive_content_panel_navigation_test.dart`
- Create: `packages/foldable_adaptive/test/widgets/state_preservation_test.dart`

- [x] **Step 1: Write failing geometry/widget tests**

Pump each target width and synthetic fold feature. Assert primary/secondary rectangles, hinge avoidance, grid column counts, content maximum width/padding, panel placement, and caller-provided navigation placement. Test both LTR and RTL where logical start matters.

- [x] **Step 2: Verify RED, implement one widget at a time, verify GREEN after each**

Use only `package:flutter/widgets.dart`. `AdaptiveRegionLayout` supports `primary`, optional `secondary`, optional `navigation`, `activeRegion`, optional `policy`, and optional custom builder.

- [x] **Step 3: Write failing state-preservation tests**

Use stateful counter and scrollable children. Switch 390 -> 900 -> synthetic fold -> 390 and assert counter, active region, and `ScrollController.offset` remain unchanged.

- [x] **Step 4: Verify RED, add stable-key/offstage preservation, verify GREEN**

Keep primary/secondary/navigation identities stable across mode changes; compact inactive content remains mounted offstage.

- [x] **Step 5: Run the full Dart/widget suite**

Expected: all app-facing and platform-interface tests pass with no Material import in package library code.

### Task 6: Implement and test Android WindowManager integration

**Files:**
- Create/Modify: `packages/foldable_adaptive_android/android/build.gradle`
- Create: `packages/foldable_adaptive_android/android/src/main/kotlin/dev/foldable_adaptive/android/FoldableAdaptiveAndroidPlugin.kt`
- Create: `packages/foldable_adaptive_android/android/src/main/kotlin/dev/foldable_adaptive/android/WindowLayoutMapper.kt`
- Create: `packages/foldable_adaptive_android/android/src/test/kotlin/dev/foldable_adaptive/android/WindowLayoutMapperTest.kt`
- Create: `packages/foldable_adaptive_android/lib/foldable_adaptive_android.dart`
- Create: `packages/foldable_adaptive_android/test/registration_test.dart`

- [x] **Step 1: Write failing Kotlin mapper tests**

Represent simulated `FoldingFeature` inputs for vertical/horizontal, flat/half-opened, none/full occlusion, separating/non-separating, multiple features, and current-window bounds. Assert the exact channel map and logical coordinates.

- [x] **Step 2: Run Gradle unit test and verify RED**

Run `./gradlew testDebugUnitTest` in `packages/foldable_adaptive_android/android`. Expected: failure because mapper/plugin are absent.

- [x] **Step 3: Implement mapper and lifecycle-aware plugin**

Depend on stable `androidx.window:window:1.5.1`. Implement `FlutterPlugin`, `ActivityAware`, `MethodCallHandler`, and `StreamHandler`. Observe `LifecycleOwner`; collect only while started and a Dart sink exists; refresh for `getSnapshot`; cancel scope/listener on pause, cancel, config detach, activity detach, and engine detach.

The Android conversion boundary is `WindowLayoutMapper`: subtract current window origin if required by the API surface, intersect in physical pixels, divide bounds and window size exactly once by activity density, then encode the version 1 logical-pixel payload. Dart performs no second scaling.

- [x] **Step 4: Run native and Dart tests, verify GREEN**

Also run `flutter analyze` in the Android package.

- [x] **Step 5: Build the Android example**

Run:

```bash
cd example
/Users/taibai/flutter-official-3.35.7/bin/flutter build apk --debug
```

Expected: debug APK built successfully and generated plugin registrant includes `FoldableAdaptiveAndroidPlugin`.

### Task 7: Implement and validate HarmonyOS display integration

**Files:**
- Create/Modify: `packages/foldable_adaptive_ohos/ohos/oh-package.json5`
- Create/Modify: `packages/foldable_adaptive_ohos/ohos/src/main/module.json5`
- Create: `packages/foldable_adaptive_ohos/ohos/index.ets`
- Create: `packages/foldable_adaptive_ohos/ohos/src/main/ets/foldable_adaptive/FoldableAdaptiveOhosPlugin.ets`
- Create: `packages/foldable_adaptive_ohos/ohos/src/main/ets/foldable_adaptive/FoldStatusMapper.ets`
- Create: `packages/foldable_adaptive_ohos/ohos/src/test/FoldStatusMapper.test.ets`
- Create: `packages/foldable_adaptive_ohos/lib/foldable_adaptive_ohos.dart`
- Create: `packages/foldable_adaptive_ohos/test/registration_test.dart`

- [x] **Step 1: Write failing Dart registration/channel-contract tests**

Assert `FoldableAdaptiveOhos.registerWith()` installs the platform implementation and shares the same method/event channel contract. Verify before implementation that the test fails.

- [x] **Step 2: Implement the ArkTS plugin under `harmony-dev` constraints**

Use explicit types, imports at file top, no `any`/`unknown`, no destructuring, no dynamic property access, and named callback fields. Implement `FlutterPlugin` and `AbilityAware`. Map the official `FoldStatus` numeric values, retrieve crease regions, translate screen pixels into active-window logical pixels, and send capabilities. Listen to exact named callbacks for fold status, display changes, and window rectangle changes, with paired cleanup.

`FoldStatusMapper.ets` must encode the complete table from the specification: `0 -> unknown`, `2 -> folded`, `3/21/22/13/23 -> halfOpened`, `11 -> flat`, `12 -> folded`, and `1 -> flat` for one crease but `folded` for two creases. Table-driven ArkTS tests must assert every value including both interpretations of `1`. Do not infer crease count from aspect ratio.

- [x] **Step 3: Validate configuration gate**

Confirm `module.json5` is a HAR for `default`/`tablet`/phone-class devices, no permissions were added, `oh-package.json5` contains only the generated `@ohos/flutter_ohos` dependency, and `index.ets` exports the plugin class.

- [x] **Step 4: Run ArkTS/static checks and Dart tests**

Use DevEco's available `hvigorw`/`ohpm` paths because `devecocli` is not installed. Run the generated HarmonyOS local-unit-test hvigor task for `FoldStatusMapper.test.ets`, then OpenHarmony `flutter analyze` and package tests. If the generated template exposes a different test task name, enumerate hvigor tasks and use its local-unit equivalent. A missing test runner is a recorded toolchain limitation, but it does not permit omitting the mapper test source or the HAR/example build.

- [x] **Step 5: Build the HarmonyOS example**

Run OpenHarmony Flutter build (prefer `flutter build hap --debug`; use the generated hvigor task only if that SDK command is unavailable). Expected: HAR/plugin registration and example HAP build successfully.

### Task 8: Build the example, documentation, migration guide, and release checks

**Files:**
- Create/Modify: `example/lib/main.dart`
- Create: `example/lib/pages/region_demo.dart`
- Create: `example/lib/pages/grid_demo.dart`
- Create: `example/lib/pages/panel_demo.dart`
- Create: `example/test/example_smoke_test.dart`
- Modify: `README.md`
- Modify: `CHANGELOG.md`
- Create: `doc/migration-from-project-plugin.md`
- Create: `doc/custom-policy.md`
- Create: `tool/verify.sh`

- [x] **Step 1: Write a failing example smoke test**

Assert the example launches, switches representative pages, and responds to width changes without exceptions. Verify RED before writing the example UI.

- [x] **Step 2: Implement representative examples and verify GREEN**

Show root `FoldableScope`, feed/detail, width-based grid, maximum-width form/content, bottom/side panel, caller-provided navigation, `FoldableBuilder` facts, and a custom policy. Material is allowed only in the example.

- [x] **Step 3: Complete public docs**

README covers install for Android and HarmonyOS, fallback platforms, root integration, each widget, capability semantics, no-angle guarantee, custom policy, testing, and compatibility. Migration guide replaces the old `FoldablePlugin`/Riverpod coupling without deleting old project code.

Add `///` documentation to every public library, type, enum, constructor, member, and top-level API in all four packages. Public docs must describe coordinate space, unknown/capability semantics, lifecycle, layout state preservation, and custom policy extension points.

- [x] **Step 4: Add a non-mutating verification script**

`tool/verify.sh` formats with `--output=none --set-exit-if-changed`, analyzes/tests each Dart package with the appropriate SDK, runs Android unit/build checks, and conditionally runs HarmonyOS checks with explicit diagnostics when tooling/device is absent.

- [x] **Step 5: Run formatter, analyzer, all tests, and both builds**

Capture exact commands and results. In addition, run `dart doc --validate-links` for every Dart package (or `dart doc` plus an explicit broken-link scan if this Dart version lacks `--validate-links`) and fail on undocumented public API warnings. Fix every code-related error with a new failing regression test first.

- [x] **Step 6: Device/emulator validation where available**

List Android and HarmonyOS devices. If foldable emulators are available, launch the example and exercise flat/half-opened/window resize once per platform. If not available, explicitly distinguish “build/test verified” from “physical posture transition not executed.”

- [x] **Step 7: Final review checkpoint**

Audit dependencies/imports for forbidden coupling, search for guessed values (`hingeAngle`, model/device classification, synthetic center hinge, aspect-ratio posture), verify callback cleanup, and compare all outputs against the acceptance criteria in the specification.
