# Foldable Adaptive federated plugin 实现计划

> **给智能体工作者：** 必需子技能：使用 superpowers:subagent-driven-development（推荐）或 superpowers:executing-plans 逐步实现本计划。步骤使用复选框（`- [ ]`）语法进行跟踪。

**目标：** 交付一个经过测试的 0.1.0 版本 federated Flutter plugin，具备响应式回退布局、真实的 Android 与 HarmonyOS 折叠数据、可复用 widget 以及一个有代表性的示例。

**架构：** `foldable_adaptive_platform_interface` 拥有 native contract 与方法通道编解码。面向应用的 `foldable_adaptive` 包将原生事实与 `MediaQuery.displayFeatures` 合并，暴露 scope/controller API，并应用可替换的布局策略。Android 与 HarmonyOS 是独立原生实现；Android 被默认附带，HarmonyOS 保持显式可选依赖。

**技术栈：** Dart 3.9、Flutter 3.35、仅 Flutter widgets/services/foundation、`plugin_platform_interface`、Kotlin、AndroidX WindowManager 1.5.1、ArkTS、HarmonyOS 显示/窗口 API。

**规范：** `docs/specs/2026-07-11-foldable-adaptive-design.md`

**环境说明：** 目标目录为空且不是 Git 仓库。除非用户单独请求仓库初始化，否则不要初始化 Git 或创建提交；下面所有“提交”检查点都作为本工作空间的审查检查点。

---

### 任务 1：搭建独立包工作空间

**文件：**
- 创建：`.gitignore`
- 创建：`analysis_options.yaml`
- 创建：`LICENSE`
- 创建：`README.md`
- 创建：`CHANGELOG.md`
- 创建：`packages/foldable_adaptive/pubspec.yaml`
- 创建：`packages/foldable_adaptive_platform_interface/pubspec.yaml`
- 创建：`packages/foldable_adaptive_android/pubspec.yaml`
- 创建：`packages/foldable_adaptive_ohos/pubspec.yaml`
- 创建：`example/pubspec.yaml`
- 在 `packages/foldable_adaptive_android/android`、`packages/foldable_adaptive_ohos/ohos`、`example/android` 和 `example/ohos` 下创建生成的平台脚手架

- [x] **步骤 1：生成仅含配置的脚手架**

从仓库根目录精确运行：

```bash
/Users/taibai/flutter-official-3.35.7/bin/flutter create --template=package --project-name=foldable_adaptive_platform_interface packages/foldable_adaptive_platform_interface
/Users/taibai/flutter-official-3.35.7/bin/flutter create --template=package --project-name=foldable_adaptive packages/foldable_adaptive
/Users/taibai/flutter-official-3.35.7/bin/flutter create --template=plugin --platforms=android --org=dev.foldable_adaptive --project-name=foldable_adaptive_android packages/foldable_adaptive_android
/Users/taibai/flutter_flutter/bin/flutter create --template=plugin --platforms=ohos --org=dev.foldable_adaptive --project-name=foldable_adaptive_ohos packages/foldable_adaptive_ohos
/Users/taibai/flutter-official-3.35.7/bin/flutter create --template=app --platforms=android --org=dev.foldable_adaptive --project-name=foldable_adaptive_example example
cd example
/Users/taibai/flutter_flutter/bin/flutter create --template=app --platforms=ohos --org=dev.foldable_adaptive --project-name=foldable_adaptive_example .
```

生成的占位符只是脚手架，不是可接受的实现。不要创建根 Pub workspace：包隔离是有意为之，这样官方 Flutter 消费者无需解析或解析 HarmonyOS 实现元数据。

- [x] **步骤 2：用 federated 依赖图替换生成的元数据**

使用版本 `0.1.0`、SDK `^3.9.0`、Flutter `>=3.35.0` 以及本地开发时的路径依赖。面向应用包的元数据仅默认附带 Android：

```yaml
flutter:
  plugin:
    platforms:
      android:
        default_package: foldable_adaptive_android
```

Android 与 HarmonyOS 包各自声明 `implements: foldable_adaptive`；只有 HarmonyOS 包声明 `ohos` 插件类。

- [x] **步骤 3：使用对应 SDK 拉取每个包**

在平台接口、面向应用包、Android 包与示例中运行官方 `flutter pub get`。在 HarmonyOS 包与示例中运行 OpenHarmony `flutter pub get`。预期：依赖解析成功，且面向应用的包不依赖 `foldable_adaptive_ohos`。

- [x] **步骤 4：审查检查点**

使用 `flutter pub deps` 验证包图方向：面向应用 -> 平台接口 + Android；Android/OHOS -> 平台接口；没有反向依赖，且面向应用不依赖 OHOS。

### 任务 2：定义并测试 platform contract

**文件：**
- 创建：`packages/foldable_adaptive_platform_interface/lib/foldable_adaptive_platform_interface.dart`
- 创建：`packages/foldable_adaptive_platform_interface/lib/src/models/platform_capabilities.dart`
- 创建：`packages/foldable_adaptive_platform_interface/lib/src/models/platform_feature.dart`
- 创建：`packages/foldable_adaptive_platform_interface/lib/src/models/platform_snapshot.dart`
- 创建：`packages/foldable_adaptive_platform_interface/lib/src/method_channel_foldable_adaptive.dart`
- 创建：`packages/foldable_adaptive_platform_interface/lib/src/foldable_adaptive_platform.dart`
- 创建：`packages/foldable_adaptive_platform_interface/test/platform_snapshot_test.dart`
- 创建：`packages/foldable_adaptive_platform_interface/test/method_channel_foldable_adaptive_test.dart`

- [x] **步骤 1：编写失败的编解码/模型测试**

覆盖规范中的精确版本 1 负载、缺失可选字段、枚举回退、格式错误的折痕条目、非列表 features 以及通道异常。每个负载坐标已经是相对于应用窗口的逻辑像素；`devicePixelRatio` 是描述性的，解析时不应缩放边界。期望的 API 是：

```dart
final snapshot = PlatformFoldableSnapshot.fromMap(payload);
expect(snapshot.features.single.bounds, const Rect.fromLTWH(400, 0, 20, 800));
expect(snapshot.posture, PlatformFoldPosture.halfOpened);
```

- [x] **步骤 2：运行测试并验证 RED**

从 `packages/foldable_adaptive_platform_interface` 运行：

```bash
/Users/taibai/flutter-official-3.35.7/bin/flutter test
```

预期：编译失败，因为 contract 不存在。

- [x] **步骤 3：实现最小平台模型与单例**

定义类型化枚举、不可变/按值相等的对象、防御性 `fromMap` 解析，以及 `FoldableAdaptivePlatform.instance` token 验证。接口暴露 `Future<PlatformFoldableSnapshot> getSnapshot()` 与 `Stream<PlatformFoldableSnapshot> get snapshots`。

- [x] **步骤 4：实现默认方法/事件通道**

使用通道 `dev.foldable_adaptive/methods` 与 `dev.foldable_adaptive/events`，方法 `getSnapshot`，并将 `MissingPluginException`、`PlatformException`、格式错误事件与流错误转换为 `PlatformFoldableSnapshot.unavailable()` 而非应用错误。

编解码 key 精确为 `schemaVersion`、`available`、`isFoldable`、`posture`、`windowWidth`、`windowHeight`、`devicePixelRatio`、`capabilities` 与 `features`；能力 key 与折痕 key 与规范完全一致。拒绝/标记不支持的 schema 版本。0.1.0 不要在共享 map 中添加平台特定 key。

- [x] **步骤 5：运行测试并验证 GREEN**

运行包测试与 `flutter analyze`。预期：全部通过，无诊断信息。

- [x] **步骤 6：审查检查点**

确保平台接口只导入 Flutter foundation/services 与 `plugin_platform_interface`，不暴露布局策略。

### 任务 3：构建事实模型、归一化、合并引擎、控制器与 scope

**文件：**
- 创建：`packages/foldable_adaptive/lib/foldable_adaptive.dart`
- 创建：`packages/foldable_adaptive/lib/src/model/foldable_capabilities.dart`
- 创建：`packages/foldable_adaptive/lib/src/model/fold_feature.dart`
- 创建：`packages/foldable_adaptive/lib/src/model/foldable_snapshot.dart`
- 创建：`packages/foldable_adaptive/lib/src/core/feature_normalizer.dart`
- 创建：`packages/foldable_adaptive/lib/src/core/snapshot_merger.dart`
- 创建：`packages/foldable_adaptive/lib/src/core/foldable_controller.dart`
- 创建：`packages/foldable_adaptive/lib/src/widgets/foldable_scope.dart`
- 创建：`packages/foldable_adaptive/lib/src/widgets/foldable_builder.dart`
- 创建：`packages/foldable_adaptive/test/core/feature_normalizer_test.dart`
- 创建：`packages/foldable_adaptive/test/core/snapshot_merger_test.dart`
- 创建：`packages/foldable_adaptive/test/core/foldable_controller_test.dart`
- 创建：`packages/foldable_adaptive/test/widgets/foldable_scope_test.dart`

- [x] **步骤 1：编写失败的归一化测试**

使用窗口 `Size(900, 800)`，断言已是逻辑像素的通道矩形不再除以 DPR，Flutter 显示特性逻辑矩形共享同一坐标空间，部分超出窗口的矩形被相交，负值/翻转/非有限/完全在外的矩形被独立丢弃。

- [x] **步骤 2：验证缺失 API 导致归一化测试失败**

仅运行 `test/core/feature_normalizer_test.dart`。预期：编译失败。

- [x] **步骤 3：实现最小公共事实与归一化**

公共模型严格保持在规范范围内。不要添加设备类别或铰链角度。

- [x] **步骤 4：编写失败的合并优先级测试**

覆盖原生优先于 Flutter、Flutter 填充、几何去重、多铰链、原生未知姿态且 Flutter half-opened 回退，以及全空响应式回退。

- [x] **步骤 5：验证 RED、实现合并、验证 GREEN**

在实现前后运行合并测试。低优先级事实只能填充未知字段。

- [x] **步骤 6：编写失败的控制器/scope 生命周期测试**

注入假平台。断言初始刷新、事件更新、错误降级、暂停取消监听、恢复刷新/重新订阅，以及 pump 前多个事件只产生一次通知。同时断言 `FoldableScope.of` 与 `FoldableBuilder` 会随 `MediaQuery` 尺寸/显示特性变化更新。

- [x] **步骤 7：实现控制器与 scope，然后验证 GREEN**

仅使用 `ChangeNotifier`、`StreamSubscription`、`WidgetsBindingObserver`、`InheritedNotifier` 与帧调度。不使用任何状态管理包。

- [x] **步骤 8：运行所有面向应用的测试与分析**

预期：所有面向应用与平台接口测试通过，包库代码中无 Material 导入。

### 任务 4：实现布局决策与子屏幕几何

**文件：**
- 创建：`packages/foldable_adaptive/lib/src/layout/window_size_class.dart`
- 创建：`packages/foldable_adaptive/lib/src/layout/layout_decision.dart`
- 创建：`packages/foldable_adaptive/lib/src/layout/adaptive_layout_policy.dart`
- 创建：`packages/foldable_adaptive/lib/src/layout/default_adaptive_layout_policy.dart`
- 创建：`packages/foldable_adaptive/lib/src/layout/foldable_region_calculator.dart`
- 创建：`packages/foldable_adaptive/test/layout/default_adaptive_layout_policy_test.dart`
- 创建：`packages/foldable_adaptive/test/layout/foldable_region_calculator_test.dart`

- [x] **步骤 1：编写失败的宽度矩阵策略测试**

断言 390、600、720、840、900、1200 处的分类；compact 单区域决策；medium/expanded 双区域决策；底部/起始导航；策略覆盖行为；垂直分割；水平半开分割；以及 flat 非分隔柔性折痕不造成虚假分割。

- [x] **步骤 2：验证 RED、实现最小策略、验证 GREEN**

`AdaptiveLayoutPolicy` 是抽象类，`DefaultAdaptiveLayoutPolicy` 是 const/可配置的。决策只包含布局事实（`mode`、`navigationPlacement`、`panelPlacement`、regions/gap），从不包含 widget 或路由。

- [x] **步骤 3：编写失败的区域计算测试**

覆盖零宽度折叠、全宽铰链、水平/垂直轴向、完全遮挡、分隔折叠、双折痕（三区域）、无序折痕、RTL 锚点选择以及不可用碎片。

- [x] **步骤 4：验证 RED、实现确定性区域拆分、验证 GREEN**

按轴向/位置排序折痕，仅在分隔或完全遮挡特性穿过区域时拆分，将非分隔折痕保留为避让引导，并返回稳定的逻辑矩形。

- [x] **步骤 5：审查检查点**

运行所有布局/核心测试，检查是否基于型号名、方向或整个显示尺寸做了假设。

### 任务 5：实现并测试带状态保持的可复用 widget

**文件：**
- 创建：`packages/foldable_adaptive/lib/src/widgets/foldable_sub_screens.dart`
- 创建：`packages/foldable_adaptive/lib/src/widgets/hinge_avoider.dart`
- 创建：`packages/foldable_adaptive/lib/src/widgets/adaptive_region_layout.dart`
- 创建：`packages/foldable_adaptive/lib/src/widgets/adaptive_grid.dart`
- 创建：`packages/foldable_adaptive/lib/src/widgets/adaptive_content.dart`
- 创建：`packages/foldable_adaptive/lib/src/widgets/adaptive_panel.dart`
- 创建：`packages/foldable_adaptive/lib/src/widgets/adaptive_navigation.dart`
- 创建：`packages/foldable_adaptive/test/widgets/adaptive_region_layout_test.dart`
- 创建：`packages/foldable_adaptive/test/widgets/adaptive_grid_test.dart`
- 创建：`packages/foldable_adaptive/test/widgets/adaptive_content_panel_navigation_test.dart`
- 创建：`packages/foldable_adaptive/test/widgets/state_preservation_test.dart`

- [x] **步骤 1：编写失败的几何/widget 测试**

为每个目标宽度与合成折痕特性 pump。断言 primary/secondary 矩形、铰链避让、网格列数、内容最大宽度/内边距、面板位置以及调用方提供的导航位置。在逻辑起始重要的地方同时测试 LTR 与 RTL。

- [x] **步骤 2：验证 RED、逐个实现 widget、每次验证 GREEN**

仅使用 `package:flutter/widgets.dart`。`AdaptiveRegionLayout` 支持 `primary`、可选 `secondary`、可选 `navigation`、`activeRegion`、可选 `policy` 与可选自定义 builder。

- [x] **步骤 3：编写失败的状态保持测试**

使用有状态计数器和可滚动子节点。在 390 -> 900 -> 合成折叠 -> 390 之间切换，断言计数器、活跃区域与 `ScrollController.offset` 保持不变。

- [x] **步骤 4：验证 RED、添加稳定 key/离屏保持、验证 GREEN**

在模式变化时保持 primary/secondary/navigation 身份稳定；compact 非活跃内容保持挂载离屏。

- [x] **步骤 5：运行完整 Dart/widget 套件**

预期：所有面向应用与平台接口测试通过，包库代码中无 Material 导入。

### 任务 6：实现并测试 Android WindowManager 集成

**文件：**
- 创建/修改：`packages/foldable_adaptive_android/android/build.gradle`
- 创建：`packages/foldable_adaptive_android/android/src/main/kotlin/dev/foldable_adaptive/android/FoldableAdaptiveAndroidPlugin.kt`
- 创建：`packages/foldable_adaptive_android/android/src/main/kotlin/dev/foldable_adaptive/android/WindowLayoutMapper.kt`
- 创建：`packages/foldable_adaptive_android/android/src/test/kotlin/dev/foldable_adaptive/android/WindowLayoutMapperTest.kt`
- 创建：`packages/foldable_adaptive_android/lib/foldable_adaptive_android.dart`
- 创建：`packages/foldable_adaptive_android/test/registration_test.dart`

- [x] **步骤 1：编写失败的 Kotlin mapper 测试**

为垂直/水平、flat/half-opened、none/full 遮挡、分隔/非分隔、多个特性以及当前窗口边界表示模拟的 `FoldingFeature` 输入。断言精确的通道 map 与逻辑坐标。

- [x] **步骤 2：运行 Gradle 单元测试并验证 RED**

在 `packages/foldable_adaptive_android/android` 中运行 `./gradlew testDebugUnitTest`。预期：失败，因为 mapper/plugin 不存在。

- [x] **步骤 3：实现 mapper 与生命周期感知插件**

依赖稳定版本 `androidx.window:window:1.5.1`。实现 `FlutterPlugin`、`ActivityAware`、`MethodCallHandler` 与 `StreamHandler`。观察 `LifecycleOwner`；仅在 started 且存在 Dart sink 时收集；为 `getSnapshot` 刷新；在 pause、cancel、config detach、activity detach 与 engine detach 时取消 scope/监听器。

Android 转换边界是 `WindowLayoutMapper`：如 API 表面要求，先减去当前窗口原点，在物理像素下求交，边界与窗口尺寸恰好除以一次 Activity 密度，然后编码版本 1 逻辑像素负载。Dart 不做第二次缩放。

- [x] **步骤 4：运行原生与 Dart 测试，验证 GREEN**

同时在 Android 包中运行 `flutter analyze`。

- [x] **步骤 5：构建 Android 示例**

运行：

```bash
cd example
/Users/taibai/flutter-official-3.35.7/bin/flutter build apk --debug
```

预期：debug APK 构建成功，生成的插件注册表包含 `FoldableAdaptiveAndroidPlugin`。

### 任务 7：实现并验证 HarmonyOS 显示集成

**文件：**
- 创建/修改：`packages/foldable_adaptive_ohos/ohos/oh-package.json5`
- 创建/修改：`packages/foldable_adaptive_ohos/ohos/src/main/module.json5`
- 创建：`packages/foldable_adaptive_ohos/ohos/index.ets`
- 创建：`packages/foldable_adaptive_ohos/ohos/src/main/ets/foldable_adaptive/FoldableAdaptiveOhosPlugin.ets`
- 创建：`packages/foldable_adaptive_ohos/ohos/src/main/ets/foldable_adaptive/FoldStatusMapper.ets`
- 创建：`packages/foldable_adaptive_ohos/ohos/src/test/FoldStatusMapper.test.ets`
- 创建：`packages/foldable_adaptive_ohos/lib/foldable_adaptive_ohos.dart`
- 创建：`packages/foldable_adaptive_ohos/test/registration_test.dart`

- [x] **步骤 1：编写失败的 Dart 注册/channel contract 测试**

断言 `FoldableAdaptiveOhos.registerWith()` 安装平台实现并共享相同的 method/event channel contract。在实现前验证测试失败。

- [x] **步骤 2：在 harmony-dev 约束下实现 ArkTS 插件**

使用显式类型、文件顶部导入、无 `any`/`unknown`、无解构、无动态属性访问以及命名字段回调。实现 `FlutterPlugin` 与 `AbilityAware`。映射官方 `FoldStatus` 数值、获取折痕区域、将屏幕像素转换为活动窗口逻辑像素并发送能力。监听折叠状态、显示变化与窗口矩形变化的精确命名回调，并成对清理。

`FoldStatusMapper.ets` 必须编码规范中的完整表格：`0 -> unknown`、`2 -> folded`、`3/21/22/13/23 -> halfOpened`、`11 -> flat`、`12 -> folded`，单折时 `1 -> flat`、双折时 `1 -> folded`。表驱动 ArkTS 测试必须断言每个值，包括 `1` 的两种解释。不要从宽高比推断折痕数量。

- [x] **步骤 3：验证配置门控**

确认 `module.json5` 是面向 `default`/`tablet`/手机类设备的 HAR，未添加权限，`oh-package.json5` 只包含生成的 `@ohos/flutter_ohos` 依赖，`index.ets` 导出插件类。

- [x] **步骤 4：运行 ArkTS/静态检查与 Dart 测试**

使用 DevEco 可用的 `hvigorw`/`ohpm` 路径，因为未安装 `devecocli`。为 `FoldStatusMapper.test.ets` 运行生成的 HarmonyOS 本地单元测试 hvigor 任务，然后运行 OpenHarmony `flutter analyze` 与包测试。如果生成模板暴露的测试任务名不同，请枚举 hvigor 任务并使用其本地单元等效任务。缺少测试运行器是记录的工具链限制，但不允许省略 mapper 测试源或 HAR/示例构建。

- [x] **步骤 5：构建 HarmonyOS 示例**

运行 OpenHarmony Flutter 构建（优先 `flutter build hap --debug`；仅当该 SDK 命令不可用时使用生成的 hvigor 任务）。预期：HAR/插件注册与示例 HAP 构建成功。

### 任务 8：构建示例、文档、迁移指南与发布检查

**文件：**
- 创建/修改：`example/lib/main.dart`
- 创建：`example/lib/pages/region_demo.dart`
- 创建：`example/lib/pages/grid_demo.dart`
- 创建：`example/lib/pages/panel_demo.dart`
- 创建：`example/test/example_smoke_test.dart`
- 修改：`README.md`
- 修改：`CHANGELOG.md`
- 创建：`doc/migration-from-project-plugin.md`
- 创建：`doc/custom-policy.md`
- 创建：`tool/verify.sh`

- [x] **步骤 1：编写失败的示例冒烟测试**

断言示例启动、切换代表性页面、响应宽度变化且无异常。在编写示例 UI 前验证 RED。

- [x] **步骤 2：实现代表性示例并验证 GREEN**

展示根节点 `FoldableScope`、feed/detail、基于宽度的网格、最大宽度表单/内容、底部/侧边面板、调用方提供的导航、`FoldableBuilder` 事实以及自定义策略。示例中允许使用 Material。

- [x] **步骤 3：完成公共文档**

README 涵盖 Android 与 HarmonyOS 安装、回退平台、根节点集成、每个 widget、能力语义、无角度保证、自定义策略、测试与兼容性。迁移指南在不删除旧项目代码的前提下替换旧的 `FoldablePlugin`/Riverpod 耦合。

为四个包中的每个公共库、类型、枚举、构造函数、成员与顶层 API 添加 `///` 文档。公共文档必须描述坐标空间、未知/能力语义、生命周期、布局状态保持与自定义策略扩展点。

- [x] **步骤 4：添加非变异的验证脚本**

`tool/verify.sh` 使用 `--output=none --set-exit-if-changed` 进行格式化，用对应 SDK 分析/测试每个 Dart 包，运行 Android 单元/构建检查，并在工具/设备缺失时以明确诊断信息条件运行 HarmonyOS 检查。

- [x] **步骤 5：运行格式化、分析器、所有测试与两个构建**

捕获精确命令与结果。此外，对每个 Dart 包运行 `dart doc --validate-links`（如果该 Dart 版本没有 `--validate-links`，则运行 `dart doc` 加显式断链扫描），并在公共 API 未文档化时失败。先用新的失败回归测试修复每个代码相关错误。

- [x] **步骤 6：在可用时进行设备/模拟器验证**

列出 Android 与 HarmonyOS 设备。如果有可折叠模拟器，启动示例并在每个平台上各执行一次 flat/half-opened/窗口缩放。如果没有，明确区分“构建/测试已验证”与“物理姿态过渡未执行”。

- [x] **步骤 7：最终审查检查点**

审计依赖/导入中是否有禁止的耦合，搜索猜测值（`hingeAngle`、型号/设备分类、合成中心铰链、基于宽高比的姿态），验证回调清理，并将所有输出与规范中的验收标准对比。
