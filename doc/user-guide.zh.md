# foldable_adaptive 中文使用手册

本文面向在 Flutter 应用中接入 `foldable_adaptive` 的开发者。按照本文操作，你可以让同一套页面在普通窗口上按宽度响应式布局，并在 Android 与 HarmonyOS 折叠设备上利用真实的姿态和折痕信息调整内容区域。

## 1. 适用范围

`foldable_adaptive` 适合以下场景：

- 同一套 Flutter UI 需要覆盖手机、平板、桌面窗口和折叠设备。
- 页面包含主列表与详情、导航与内容、内容与辅助面板等多区域结构。
- 重要内容需要避开物理铰链、遮挡区域或非分隔折痕。
- 应用需要读取真实折叠事实，同时在没有原生能力时安全降级。

本插件只报告平台能够可靠提供的事实，不会根据设备型号、宽高比或屏幕中央位置猜测折叠状态。当前版本不提供铰链角度 API。如果业务必须依赖精确角度，需要另外选择具有可信角度数据源的方案。

## 2. 环境与平台支持

当前仓库版本为 `0.1.0`，要求：

- Dart SDK：`^3.9.0`
- Flutter：`>=3.35.0`
- Android 原生实现：AndroidX WindowManager `1.5.1`
- HarmonyOS 原生实现：API 10+

平台行为如下：

| 平台 | 接入方式 | 折叠数据来源 | 无原生数据时 |
|---|---|---|---|
| Android | `foldable_adaptive` 默认附带 | Jetpack WindowManager | 使用 Flutter `displayFeatures` 和窗口宽度 |
| HarmonyOS | 额外依赖 `foldable_adaptive_ohos` | HarmonyOS 显示与窗口 API | 使用 Flutter `displayFeatures` 和窗口宽度 |
| iOS、桌面、Web 等 | 仅使用应用侧包 | Flutter `MediaQuery.displayFeatures` | 仅按窗口宽度响应式布局 |

即使平台没有折叠能力，`AdaptiveGrid`、`AdaptiveContent` 等宽度响应式组件仍可正常工作。

## 3. 安装

当前源码包尚未发布到 pub.dev，需要使用本地路径依赖。以下路径是假设应用仓库与本仓库位于相邻目录，请根据实际目录调整。

### Android

在应用的 `pubspec.yaml` 中添加：

```yaml
dependencies:
  flutter:
    sdk: flutter
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
```

应用侧包会自动带入 Android 实现，无需单独添加 `foldable_adaptive_android`。

然后使用官方 Flutter SDK 解析依赖：

```bash
flutter pub get
```

### HarmonyOS

HarmonyOS 应用需要同时添加应用侧包和 HarmonyOS 实现：

```yaml
dependencies:
  flutter:
    sdk: flutter
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
  foldable_adaptive_ohos:
    path: ../foldable_adaptive/packages/foldable_adaptive_ohos
```

使用项目对应的 OpenHarmony Flutter SDK 执行：

```bash
flutter pub get
```

如果只添加 `foldable_adaptive` 而未添加 `foldable_adaptive_ohos`，HarmonyOS 原生实现不会注册，页面仍能按宽度和 Flutter 显示特性降级，但无法保证取得 HarmonyOS 原生折叠事实。

### 其他平台

只添加 `foldable_adaptive` 即可。插件不会伪造原生能力；应根据运行时 `FoldableCapabilities` 判断事实是否可用。

## 4. 五分钟快速接入

在应用根节点包裹一次 `FoldableScope`。推荐放在 `MaterialApp.builder` 中，使所有页面都能读取同一份窗口折叠快照。

下面是可直接运行的最小示例：

```dart
import 'package:flutter/material.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder: (context, child) => FoldableScope(child: child!),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AdaptiveRegionLayout(
          activeRegion: 0,
          primary: const ColoredBox(
            color: Color(0xFFE3F2FD),
            child: Center(child: Text('主列表')),
          ),
          secondary: const ColoredBox(
            color: Color(0xFFF3E5F5),
            child: Center(child: Text('详情')),
          ),
          navigation: const SizedBox(
            height: 64,
            width: 88,
            child: Center(child: Text('导航')),
          ),
        ),
      ),
    );
  }
}
```

默认宽度规则是：

- `< 600`：compact，只显示 `activeRegion` 指定的内容。
- `600..<840`：medium，有主、辅内容时同时显示。
- `>= 840`：expanded，有主、辅内容时同时显示，导航默认移到逻辑起始边。

`activeRegion: 0` 表示 compact 模式显示 `primary`，`activeRegion: 1` 表示显示 `secondary`。未显示的 compact 子节点会保持离屏挂载，因此常规的表单、选择和滚动状态不会因为窗口变宽或折叠状态变化而自动销毁。`activeRegion` 是应用状态，插件不会替你修改它。

## 5. 核心概念

### FoldableSnapshot

`FoldableSnapshot` 是当前应用窗口的合并事实快照，主要字段包括：

| 字段 | 含义 |
|---|---|
| `windowSize` | 当前应用窗口的逻辑像素尺寸 |
| `devicePixelRatio` | 设备像素比，仅用于描述窗口 |
| `isFoldable` | 平台明确报告可折叠，或当前存在真实折叠/铰链特性 |
| `posture` | 当前整体姿态 |
| `features` | 当前窗口内经过验证和裁剪的折痕/铰链列表 |
| `capabilities` | 当前运行时可可靠报告哪些事实 |

所有公开 `Rect` 坐标都已经是相对于当前应用窗口的 Flutter 逻辑像素。不要再除以 `devicePixelRatio`，否则折痕位置会被错误缩小。

### 姿态与折痕

整体姿态 `FoldPosture` 可能为：

- `unknown`：事实不可得或含义不明确。
- `folded`：设备处于完全折叠状态。
- `halfOpened`：设备部分展开。
- `flat`：设备完全展开。

每个 `FoldFeature` 包含：

- `bounds`：窗口内逻辑像素矩形。
- `axis`：`vertical`、`horizontal` 或 `unknown`。垂直折痕将窗口分为左右区域，水平折痕将窗口分为上下区域。
- `state`：单个折痕的 `folded`、`halfOpened`、`flat` 或 `unknown` 状态。
- `occlusion`：`full` 表示物理遮挡，`none` 表示不遮挡，`unknown` 表示平台不能报告。
- `isSeparating`：布局是否应把该特性视为区域分隔。
- `source`：`native` 或 `flutterDisplayFeature`。

### 能力与当前事实不是一回事

`FoldableCapabilities` 的六个布尔值表示“当前数据源是否能报告该事实”：

- `foldability`
- `posture`
- `featureBounds`
- `occlusion`
- `separation`
- `liveUpdates`

能力为 `false` 表示事实不可得，不表示设备一定不支持折叠。同理，`posture == FoldPosture.unknown` 不能直接解释成“设备是普通直板设备”。只有在 `capabilities.foldability == true` 时，`isFoldable == false` 才是平台明确给出的不可折叠结论；否则应把它当作安全降级状态。

## 6. 组件选择

并非所有名字中带 `Adaptive` 的组件都会读取折叠事实。请按需求选用：

| 目的 | API | 是否读取折叠事实 |
|---|---|---|
| 主区域/辅助区域折叠布局 | `AdaptiveRegionLayout` | 是；显式 `snapshot`、最近的 `FoldableScope`，或宽度降级 |
| 取得子屏幕几何并避开折痕 | `FoldableSubScreens`、`HingeAvoider` | 是 |
| 响应式读取事实 | `FoldableBuilder`、`FoldableScope.of` | 是 |
| 本地响应式网格和内容宽度 | `AdaptiveGrid`、`AdaptiveContent` | 否，只读取自身布局约束 |
| 本地面板和导航位置 | `AdaptivePanel`、`AdaptiveNavigation` | 否，不读取 `FoldableScope`，也不会自动避开铰链 |

需要同时响应宽度与折痕时，通常以 `AdaptiveRegionLayout` 负责外层区域，再在每个区域内部使用 `AdaptiveGrid`、`AdaptiveContent`、`AdaptivePanel` 或 `AdaptiveNavigation`。

## 7. 常用组件

以下短示例都是 widget 树片段，需要放入具有有限尺寸和 `Directionality` 的 Flutter 页面中。

### 7.1 读取当前折叠事实

需要自动随快照重建时，使用 `FoldableBuilder`：

```dart
FoldableBuilder(
  builder: (context, snapshot) {
    final posture = snapshot.posture.name;
    final featureCount = snapshot.features.length;
    return Text('姿态：$posture，折痕数：$featureCount');
  },
)
```

在现有 `build` 方法中也可以直接读取：

```dart
final snapshot = FoldableScope.of(context);
final canReadPosture = snapshot.capabilities.posture;
```

调用 `FoldableScope.of(context)` 的 `context` 必须位于 `FoldableScope` 之下。可选读取可使用 `FoldableScope.maybeOf(context)`。

### 7.2 主/辅区域布局

```dart
AdaptiveRegionLayout(
  primary: const Text('会话列表'),
  secondary: const Text('当前会话'),
  navigation: const SizedBox(
    width: 80,
    height: 56,
    child: Text('导航'),
  ),
  activeRegion: 0,
)
```

如果页面已经有一份业务层提供的快照，可以通过 `snapshot` 显式传入；显式值优先于 `FoldableScope`。

### 7.3 子屏幕与铰链避让

`FoldableSubScreens` 会计算可用区域、需要完全避开的 `gaps`，以及背景可跨越但重要内容应避开的 `avoidanceGuides`：

```dart
FoldableSubScreens(
  builder: (context, geometry) {
    return HingeAvoider(
      geometry: geometry,
      regionIndex: 0,
      alignment: Alignment.center,
      child: const Text('重要操作'),
    );
  },
)
```

`regionIndex` 越界时会回退到逻辑起始区域。`HingeAvoider` 的坐标空间应与 `geometry` 相同，通常应放在覆盖应用窗口或对应区域的布局中。

### 7.4 响应式网格

```dart
AdaptiveGrid(
  minItemWidth: 160,
  horizontalSpacing: 12,
  verticalSpacing: 12,
  childAspectRatio: 1.2,
  children: const [
    ColoredBox(color: Color(0xFFE3F2FD)),
    ColoredBox(color: Color(0xFFE8F5E9)),
    ColoredBox(color: Color(0xFFFFF3E0)),
  ],
)
```

网格根据自身 `LayoutBuilder` 的可用宽度计算列数，不读取折痕。若网格不能跨越铰链，请先用 `AdaptiveRegionLayout` 或 `HingeAvoider` 限制它所在的区域。

### 7.5 内容宽度与内边距

```dart
AdaptiveContent(
  maxWidth: 560,
  compactInsets: const EdgeInsets.all(16),
  mediumInsets: const EdgeInsets.all(24),
  expandedInsets: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
  child: const Text('表单或正文'),
)
```

`AdaptiveContent` 使用本地宽度选择 compact、medium 或 expanded 内边距，并将内容居中限制到 `maxWidth`。

### 7.6 辅助面板

```dart
AdaptivePanel(
  content: const Text('主内容'),
  panel: const SizedBox(
    width: 280,
    height: 180,
    child: Text('筛选面板'),
  ),
)
```

默认情况下，面板在 compact 窗口位于底部，在 medium 窗口位于侧边，在 expanded 窗口居中覆盖。它只根据局部宽度放置，不自动避开折痕。

### 7.7 自适应导航

```dart
AdaptiveNavigation(
  content: const Text('页面内容'),
  navigation: const SizedBox(
    width: 88,
    height: 64,
    child: Text('应用导航'),
  ),
)
```

导航在宽度小于 `840` 时默认位于底部，在 `840` 或更宽时位于逻辑起始边。RTL 环境中的“起始边”是右侧。该组件同样只进行局部宽度布局，不自动避开铰链。

## 8. 自定义布局策略

默认策略可以直接调整断点和默认位置。以下是构造参数片段：

```dart
const DefaultAdaptiveLayoutPolicy(
  compactBreakpoint: 560,
  mediumBreakpoint: 960,
  navigationPlacement: NavigationPlacement.start,
)
```

将策略传给支持 `policy` 的组件：

```dart
AdaptiveRegionLayout(
  policy: const DefaultAdaptiveLayoutPolicy(
    compactBreakpoint: 560,
    mediumBreakpoint: 960,
  ),
  primary: const Text('主内容'),
  secondary: const Text('辅助内容'),
)
```

如果默认决策模型无法表达业务布局，可继承 `AdaptiveLayoutPolicy`。自定义策略必须是纯函数：只根据约束、快照、声明区域、活跃区域和文字方向返回 `LayoutDecision`，不能修改路由、选择、滚动或其他业务状态。完整实现参见[自定义布局策略](custom-policy.zh.md)。

## 9. 平台能力与降级

### 能力来源矩阵

下表描述原生实现能够提供的事实。最终值必须以运行时 `snapshot.capabilities` 为准，因为插件未附着、Activity/Ability 不可用或通道异常时，能力会降级为 `false`。

| 能力 | Android 原生实现 | HarmonyOS 原生实现 | Flutter `displayFeatures` 降级 |
|---|---|---|---|
| `foldability` | 可报告 | 可报告 | 仅在存在有效 fold/hinge 特性时可推知 |
| `posture` | 可报告 | 可报告 | 仅在特性状态已知时可推知 |
| `featureBounds` | 可报告 | 可报告 | 仅在存在有效 fold/hinge 特性时可报告 |
| `occlusion` | 可报告 | 不报告，值保持 `unknown` | hinge 可推知为 `full`，fold 可推知为 `none` |
| `separation` | 可报告 | 不报告，值保持 `false` | 根据 hinge 或已知 fold 状态推知 |
| `liveUpdates` | Activity 与监听生命周期可用时支持 | Ability、窗口和监听器可用时支持 | `FoldableScope` 会响应 Flutter 窗口/`MediaQuery` 变化；以合并快照为准 |

原生事实优先于 Flutter `displayFeatures`。Flutter 数据只会补充原生数据中未知或缺失的字段，不会覆盖已知的原生值。通道缺失、插件未注册、负载无效或原生异常会被转换为能力缺失，而不是让布局抛出异常。

### 生命周期

`FoldableScope` 在应用前台时启动监听，进入后台时停止，在恢复时重新刷新并订阅。窗口尺寸或 `MediaQuery.displayFeatures` 变化也会更新快照。短时间内连续到达的原生事件会合并到 Flutter 帧中，避免同一帧反复重建。

### 安全降级顺序

1. 使用可用的原生事实。
2. 用 Flutter `MediaQuery.displayFeatures` 补充未知事实。
3. 如果两者都没有，只根据当前窗口宽度选择 compact、medium 或 expanded 布局。

因此，不应在能力缺失时自行合成“屏幕中央铰链”，也不应通过机型名单或宽高比猜测姿态。

## 10. 测试

### 10.1 验证普通窗口宽度降级

下面是完整的 Widget 测试。`setSurfaceSize(null)` 必须在清理阶段执行，避免影响同一测试进程中的其他用例。

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

void main() {
  testWidgets('compact 窗口只显示活跃区域', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 800));

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AdaptiveRegionLayout(
          primary: Text('主区域'),
          secondary: Text('辅助区域'),
          activeRegion: 0,
        ),
      ),
    );

    expect(find.text('主区域'), findsOneWidget);
    expect(
      tester.widget<Offstage>(
        find.ancestor(
          of: find.text('辅助区域', skipOffstage: false),
          matching: find.byType(Offstage, skipOffstage: false),
        ),
      ).offstage,
      isTrue,
    );
  });
}
```

### 10.2 注入合成折痕验证双区域

`AdaptiveRegionLayout.snapshot` 和 `FoldableSubScreens.snapshot` 允许测试显式注入事实，无需依赖模拟器或真实设备：

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

void main() {
  testWidgets('垂直铰链把主辅内容分到两侧', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(900, 800));

    final snapshot = FoldableSnapshot(
      windowSize: const Size(900, 800),
      isFoldable: true,
      posture: FoldPosture.halfOpened,
      capabilities: const FoldableCapabilities(
        foldability: true,
        posture: true,
        featureBounds: true,
        occlusion: true,
        separation: true,
      ),
      features: const [
        FoldFeature(
          bounds: Rect.fromLTWH(440, 0, 20, 800),
          axis: FoldAxis.vertical,
          state: FoldFeatureState.halfOpened,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
      ],
    );

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: AdaptiveRegionLayout(
          snapshot: snapshot,
          primary: const ColoredBox(
            key: ValueKey('primary'),
            color: Color(0xFFE3F2FD),
          ),
          secondary: const ColoredBox(
            key: ValueKey('secondary'),
            color: Color(0xFFF3E5F5),
          ),
        ),
      ),
    );

    expect(tester.getRect(find.byKey(const ValueKey('primary'))).right, 440);
    expect(tester.getRect(find.byKey(const ValueKey('secondary'))).left, 460);
  });
}
```

实际项目还应至少覆盖：390、600、840、900 等关键宽度；水平折痕；RTL；全遮挡与非分隔折痕；以及窗口模式变化后的表单、选择和滚动状态。

## 11. 集成检查清单

交付应用前逐项确认：

- [ ] 应用使用 Dart `^3.9.0`、Flutter `>=3.35.0` 或兼容的新版本。
- [ ] Android 只依赖应用侧包；HarmonyOS 同时依赖应用侧包与 `foldable_adaptive_ohos`。
- [ ] 应用根节点只包裹一次 `FoldableScope`。
- [ ] 读取折叠事实的 `BuildContext` 位于 `FoldableScope` 之下。
- [ ] 业务使用 `capabilities` 判断事实能否报告，没有把 `unknown` 当成确定结论。
- [ ] 没有对 `FoldFeature.bounds` 再次执行 DPR 缩放。
- [ ] 需要避开铰链的内容使用了 `AdaptiveRegionLayout` 或 `HingeAvoider`。
- [ ] 没有误以为 `AdaptivePanel`、`AdaptiveNavigation`、`AdaptiveGrid` 或 `AdaptiveContent` 会自动读取折痕。
- [ ] compact 模式的 `activeRegion` 与导航/选择状态由应用管理。
- [ ] Widget 测试在修改 surface size 后使用 `setSurfaceSize(null)` 清理。
- [ ] 至少在普通窗口、目标 Android 折叠设备和目标 HarmonyOS 折叠设备上做过关键页面验证。

## 12. 常见问题与排障

### 姿态始终是 unknown

先检查 `snapshot.capabilities.posture`。如果为 `false`，表示当前数据源不能报告姿态，而不是设备一定没有折叠能力。Android 应确认插件随应用侧包注册且页面已有 Activity；HarmonyOS 应确认已显式依赖 `foldable_adaptive_ohos` 并使用 OpenHarmony Flutter 构建。

### `FoldableScope.of(context)` 报找不到 Scope

当前 `context` 不在 `FoldableScope` 子树中。将 scope 放到 `MaterialApp.builder`，并在其后代 widget 的 `build` 方法或 `Builder` 中读取。不能用创建 `FoldableScope` 的同一个父级 `context` 立即读取它。

### 铰链位置明显偏小

不要把 `feature.bounds` 再除以 `devicePixelRatio`。插件暴露的窗口尺寸和折痕边界已经是逻辑像素。

### 宽屏仍然只显示一个区域

检查以下条件：

- `secondary` 是否为非空。
- 外层是否给了有限且足够的宽度；组件按本地约束而不是整块物理屏幕分类。
- 自定义策略是否返回了足够的 `regions`。
- 注入的折痕是否有效、位于当前 `snapshot.windowSize` 内。

### `AdaptivePanel` 或 `AdaptiveNavigation` 跨过了铰链

这是预期行为：二者只按本地宽度放置，不读取 `FoldableScope`。用 `AdaptiveRegionLayout` 先划分折叠区域，或通过 `FoldableSubScreens` 与 `HingeAvoider` 把组件限制在安全区域。

### HarmonyOS 上只有宽度响应式效果

确认应用的 `pubspec.yaml` 同时声明 `foldable_adaptive` 和 `foldable_adaptive_ohos`，并使用支持 HarmonyOS 的 Flutter SDK 执行 `pub get` 和构建。随后打印运行时 `snapshot.capabilities`，不要仅根据 `isFoldable` 猜测插件是否注册。

### 布局变化后子页面状态被重置

默认 `AdaptiveRegionLayout` 会为主、辅和导航内容提供稳定包装，并在 compact 模式保持非活跃内容挂载。仍然重置时，检查调用方是否在每次构建时改变子树类型或 key，或者自定义 `builder` 是否把带 key 的子节点移动到了不稳定的父级位置。

### 没有原生插件时会不会崩溃

不会。缺失插件、通道异常和无效事件会降级为不可用能力，布局继续使用 Flutter 显示特性或窗口宽度。业务仍应避免强制解读未知值。

## 13. 延伸阅读

- [项目中文 README](../README.zh.md)
- [示例应用说明](../example/README.zh.md)
- [自定义布局策略](custom-policy.zh.md)
- [从项目内旧插件迁移](migration-from-project-plugin.zh.md)
- [工具链、构建与设备验证结果](verification-results.zh.md)
- [公共 API 入口](../packages/foldable_adaptive/lib/foldable_adaptive.dart)
