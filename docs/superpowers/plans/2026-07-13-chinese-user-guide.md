# Foldable Adaptive Chinese User Guide Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deliver a standalone Chinese integration guide that lets Flutter application developers install, configure, use, test, and troubleshoot `foldable_adaptive` without reading repository internals.

**Architecture:** Add one task-oriented guide at `doc/user-guide.zh.md` and keep `README.zh.md` as the short entry point. Derive every example and capability claim from the app-facing package's public exports, constructors, pubspec metadata, and existing tests; distinguish width-responsive widgets from fold-aware widgets explicitly.

**Tech Stack:** Markdown, Dart 3.9, Flutter 3.35, Flutter widget tests, repository verification shell script.

**Specification:** `docs/superpowers/specs/2026-07-13-user-guide-design.md`

---

### Task 1: Write the task-oriented Chinese user guide

**Files:**
- Create: `doc/user-guide.zh.md`
- Reference: `packages/foldable_adaptive/lib/foldable_adaptive.dart`
- Reference: `packages/foldable_adaptive/lib/src/model/*.dart`
- Reference: `packages/foldable_adaptive/lib/src/widgets/*.dart`
- Reference: `packages/foldable_adaptive/lib/src/layout/*.dart`
- Reference: `packages/foldable_adaptive/pubspec.yaml`
- Reference: `packages/foldable_adaptive_ohos/pubspec.yaml`

- [ ] **Step 1: Record the public API facts used by the guide**

Run:

```bash
rg -n "^export |^class |^enum |^  const [A-Z]|^  final " packages/foldable_adaptive/lib
rg -n "sdk:|flutter:|foldable_adaptive_android|default_package" packages/foldable_adaptive/pubspec.yaml
rg -n "sdk:|flutter:|foldable_adaptive_platform_interface|implements:|ohos:" packages/foldable_adaptive_ohos/pubspec.yaml
rg -n "foldable_adaptive:|foldable_adaptive_ohos:" example/pubspec.yaml
```

Expected: exports and constructor fields for all documented models, policies, and widgets are visible; Android is the default implementation and HarmonyOS is an explicit dependency.

- [ ] **Step 2: Create the guide outline and installation path**

Create `doc/user-guide.zh.md` with these top-level sections in order:

```markdown
# foldable_adaptive 中文使用手册
## 1. 适用范围
## 2. 环境与平台支持
## 3. 安装
## 4. 五分钟快速接入
## 5. 核心概念
## 6. 组件选择
## 7. 常用组件
## 8. 自定义布局策略
## 9. 平台能力与降级
## 10. 测试
## 11. 集成检查清单
## 12. 常见问题与排障
## 13. 延伸阅读
```

Document local path dependencies for Android, the additional `foldable_adaptive_ohos` dependency for HarmonyOS, `FoldableScope` integration through `MaterialApp.builder`, and the fact that these packages are not yet published to pub.dev.

- [ ] **Step 3: Add a complete first-page example**

The example must import `package:foldable_adaptive/foldable_adaptive.dart`, wrap the application once with `FoldableScope`, and use `AdaptiveRegionLayout` with stable primary and secondary children. Explain `activeRegion` and state preservation in compact mode.

- [ ] **Step 4: Document facts and capability semantics**

Document `FoldableSnapshot`, `FoldFeature`, `FoldPosture`, `FoldFeatureState`, `FoldAxis`, `FoldOcclusion`, `FoldDataSource`, and `FoldableCapabilities`. State that feature bounds are already logical pixels relative to the current application window and must not be divided by DPR again. State that `unknown`/a false capability means “not reportable,” not “definitely not foldable.”

- [ ] **Step 5: Add the component selection table and usage examples**

The table must separate:

| Purpose | API | Reads fold facts |
|---|---|---|
| Main/secondary fold layout | `AdaptiveRegionLayout` | Yes |
| Geometry and hinge avoidance | `FoldableSubScreens`, `HingeAvoider` | Yes |
| Reactive fact reading | `FoldableBuilder`, `FoldableScope.of` | Yes |
| Local responsive grid/content | `AdaptiveGrid`, `AdaptiveContent` | No |
| Local panel/navigation placement | `AdaptivePanel`, `AdaptiveNavigation` | No; not automatically hinge-safe |

Add concise, constructor-accurate examples for each row. Point advanced users to `doc/custom-policy.zh.md` instead of duplicating its full policy implementation.

- [ ] **Step 6: Add platform matrix, checklist, and troubleshooting**

For Android native, optional HarmonyOS native, and Flutter `displayFeatures` fallback, describe the source and unknown-value behavior of `foldability`, `posture`, `featureBounds`, `occlusion`, `separation`, and `liveUpdates`. Keep the table conservative where Flutter does not expose a fact. Add troubleshooting for missing native facts, `FoldableScope` lookup failures, incorrect coordinate scaling, unexpected single-region layouts, HarmonyOS dependency/build selection, and state reset caused by changing child identity/keys.

- [ ] **Step 7: Check Markdown structure**

Run:

```bash
rg -n '^## ' doc/user-guide.zh.md
git diff --check
```

Expected: all 13 sections exist in the intended order and no whitespace errors are reported.

### Task 2: Validate the documented Dart examples

**Files:**
- Create temporarily: `packages/foldable_adaptive/test/documentation_examples_test.dart`
- Delete after validation: `packages/foldable_adaptive/test/documentation_examples_test.dart`
- Verify: `doc/user-guide.zh.md`

- [ ] **Step 1: Add a compile-and-pump test for the quick-start example**

Create a temporary widget test that imports the public package, calls `tester.binding.setSurfaceSize(const Size(900, 800))`, registers `addTearDown(() => tester.binding.setSurfaceSize(null))`, and pumps the documented `FoldableScope` plus `AdaptiveRegionLayout` tree under `Directionality` and `MediaQuery`. Assert that both documented child labels can be found under the resulting 900-pixel bounded layout.

- [ ] **Step 2: Run the quick-start test**

Run:

```bash
cd packages/foldable_adaptive
/Users/taibai/flutter-official-3.35.7/bin/flutter test test/documentation_examples_test.dart
```

Expected: PASS. If it fails to compile or pump, correct the documentation example before continuing.

- [ ] **Step 3: Add the width-fallback test**

Use `tester.binding.setSurfaceSize(const Size(390, 800))`, pump the documented layout, assert compact behavior, and register cleanup with:

```dart
addTearDown(() => tester.binding.setSurfaceSize(null));
```

- [ ] **Step 4: Add the synthetic-fold and remaining API example tests**

Construct a public `FoldableSnapshot` containing a separating vertical `FoldFeature` and pass it through `AdaptiveRegionLayout.snapshot`. Assert that primary and secondary content occupy separate regions.

Add compile-and-pump cases for every other complete Dart code block in the guide, including `FoldableSubScreens`/`HingeAvoider`, `AdaptiveGrid`, `AdaptiveContent`, `AdaptivePanel`, `AdaptiveNavigation`, `FoldableBuilder`, `FoldableScope.of`, and the custom-policy entry example. Constructor fragments that are intentionally not standalone must either be wrapped in a minimal widget test or clearly marked as fragments in the guide.

- [ ] **Step 5: Run all documentation example tests**

Run the same Flutter test command. Expected: all documentation scenarios PASS.

- [ ] **Step 6: Remove the temporary validation test, check the diff, and commit the validated guide**

Delete `packages/foldable_adaptive/test/documentation_examples_test.dart` with `apply_patch`, then run:

```bash
git status --short
git diff --check
```

Expected: only intended permanent documentation changes remain; no temporary test file is present.

Commit the guide, including any corrections discovered during example validation:

```bash
git add doc/user-guide.zh.md
git commit -m "docs: add Chinese user guide"
```

### Task 3: Add the guide entry point to the Chinese README

**Files:**
- Modify: `README.zh.md:28`
- Verify: `doc/user-guide.zh.md`

- [ ] **Step 1: Add a visible guide link**

Immediately before `## 安装`, add:

```markdown
## 使用手册

首次接入、组件选型、平台能力、测试与故障排查请参见[中文使用手册](doc/user-guide.zh.md)。
```

- [ ] **Step 2: Verify all new local Markdown links**

Extract every local Markdown link from both changed documents, resolve it relative to the source document, remove any anchor, and verify the target exists:

```bash
for source in README.zh.md doc/user-guide.zh.md; do
  base=${source%/*}
  [ "$base" = "$source" ] && base=.
  while IFS= read -r target; do
    case "$target" in
      http://*|https://*|mailto:*|'') continue ;;
    esac
    target=${target%%#*}
    test -e "$base/$target" || {
      echo "Missing link target: $source -> $target"
      exit 1
    }
  done < <(rg -o '\]\([^)]+\)' "$source" | sed -E 's/^\]\(([^)]+)\)$/\1/')
done
```

Expected: exit status 0.

- [ ] **Step 3: Commit the README entry point**

```bash
git add README.zh.md
git commit -m "docs: link Chinese user guide"
```

### Task 4: Run final repository verification

**Files:**
- Verify: `doc/user-guide.zh.md`
- Verify: `README.zh.md`
- Verify: repository source and tests

- [ ] **Step 1: Run documentation-focused checks**

```bash
git diff --check HEAD~2..HEAD
rg -n "铰链角度|devicePixelRatio|unknown|FoldableCapabilities" doc/user-guide.zh.md
```

Expected: no diff errors; the guide explicitly describes unsupported angle data, logical-pixel handling, unknown values, and capabilities.

- [ ] **Step 2: Run the workspace verification script**

```bash
./tool/verify.sh
```

Expected: exit status 0 and `All verification steps passed.` If a platform toolchain is unavailable, run and report at minimum `flutter analyze --no-pub` and `flutter test --no-pub` in `packages/foldable_adaptive_platform_interface`, `packages/foldable_adaptive`, and `packages/foldable_adaptive_android`.

- [ ] **Step 3: Review the six acceptance scenarios**

Confirm from the guide and test evidence that a reader can: resolve dependencies; add `FoldableScope`; build a dual-region layout; read fold facts; understand responsive fallback; and write width/synthetic-fold widget tests with cleanup.

- [ ] **Step 4: Record final state**

Run:

```bash
git status --short
git log -5 --oneline
```

Expected: a clean worktree and separate documentation commits visible in history.
