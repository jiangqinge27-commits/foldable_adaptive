# foldable_adaptive

一个 federated Flutter plugin，为普通的窗口响应式布局增加可折叠设备事实。它在 Android（Jetpack WindowManager）和 HarmonyOS 上报告真实的铰链与姿态信息，并在其他平台通过 Flutter 的显示特性 API 优雅降级。

## 特性

- **federated plugin**：默认附带 Android 实现，HarmonyOS 实现为可选引入。
- **无状态管理依赖**：纯 Flutter widget 与基于 `ChangeNotifier` 的控制器。
- **不猜测数值**：没有铰链角度、没有设备型号分类、没有合成中心铰链、没有基于宽高比的姿态推断。
- **坐标安全**：每个公开的折痕矩形都是相对于当前应用窗口的逻辑像素。
- **布局状态保持**：非活跃的紧凑区域保持离屏挂载，选择、滚动位置和表单状态在布局变化后得以保留。
- **自定义策略**：用你自己的纯决策函数替换默认的宽度/折叠策略。

## 仓库结构

```text
foldable_adaptive/
├── packages/
│   ├── foldable_adaptive_platform_interface   # native contract + codec
│   ├── foldable_adaptive                       # 面向应用的 API 与 widget
│   ├── foldable_adaptive_android               # Android 实现
│   └── foldable_adaptive_ohos                  # HarmonyOS 实现
└── example/                                    # 示例应用
```

面向应用的包只默认附带 Android。HarmonyOS 使用者需要显式添加 `foldable_adaptive_ohos`。

## 使用手册

首次接入、组件选型、平台能力、测试与故障排查请参见[中文使用手册](doc/user-guide.zh.md)。

## 安装

当前源码中的包未发布到 pub.dev。请使用本地路径依赖，并根据你的应用仓库调整路径。

### Android

```yaml
dependencies:
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
```

Android 实现会自动附带。

### HarmonyOS

同时添加面向应用的包与可选的 HarmonyOS 实现：

```yaml
dependencies:
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
  foldable_adaptive_ohos:
    path: ../foldable_adaptive/packages/foldable_adaptive_ohos
```

使用 OpenHarmony Flutter 构建 HarmonyOS 目标。

### 其他平台

在 iOS、桌面、Web 或没有原生实现时，本包会回退到 `MediaQuery.displayFeatures` 与响应式宽度类。能力标志会如实反映可用功能。

## 根节点集成

一次性包裹你的应用，建议放在 `MaterialApp.builder` 中：

```dart
MaterialApp(
  builder: (context, child) => FoldableScope(child: child!),
  home: const HomePage(),
)
```

`FoldableScope` 监听生命周期与窗口尺寸，在前台时启动原生监听，进入后台时暂停，并在恢复时刷新。

## 读取折叠事实

```dart
final snapshot = FoldableScope.of(context);
```

或使用 `FoldableBuilder` 自动重建：

```dart
FoldableBuilder(
  builder: (context, snapshot) {
    return Text('Posture: ${snapshot.posture.name}');
  },
)
```

## Widget

### AdaptiveRegionLayout

由窗口宽度和折叠区域驱动的主/辅/导航布局。非活跃的紧凑子节点保持挂载以保留状态。

```dart
AdaptiveRegionLayout(
  primary: const FeedList(),
  secondary: const DetailPane(),
  navigation: const BottomNav(),
  activeRegion: 0,
)
```

### AdaptiveGrid

基于本地宽度和最小条目宽度的响应式网格。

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

居中、限制最大宽度，并按尺寸类自适应内边距的内容。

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

根据窗口尺寸类将辅助面板放在底部、侧边或中央。

```dart
AdaptivePanel(
  content: const MainContent(),
  panel: isVisible ? const AuxiliaryPanel() : null,
)
```

### AdaptiveNavigation

将调用方提供的导航放在底部或逻辑起始边缘。

```dart
AdaptiveNavigation(
  content: const Body(),
  navigation: const AppNavigation(),
)
```

### FoldableSubScreens 与 HingeAvoider

访问可用的子屏幕几何信息，并让重要内容避开铰链或折痕区域。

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

## 自定义布局策略

实现 `AdaptiveLayoutPolicy` 以替换默认的宽度/折叠决策。完整示例见 [doc/custom-policy.zh.md](doc/custom-policy.zh.md)。

## 能力语义

`FoldableCapabilities` 报告当前平台哪些事实是可信的：

- `foldability`：是否可报告可折叠性。
- `posture`：是否可报告姿态。
- `featureBounds`：是否可报告折痕边界。
- `occlusion`：是否可报告遮挡模式。
- `separation`：是否可报告折叠分隔行为。
- `liveUpdates`：是否支持实时更新。

当某项能力为 `false` 时，对应的快照字段为 `unknown`、空或 `false`。缺失的原生插件与通道错误会降级为能力缺失，而不是抛出异常。

## 无角度保证

0.1.0 版本有意不提供铰链角度 API，因为 Android WindowManager 与所选的 HarmonyOS 显示 API 均不提供可信的角度值。请勿从姿态、宽高比或设备型号推断角度。

## 测试

在 widget 测试中使用 `tester.binding.setSurfaceSize` 模拟宽度：

```dart
await tester.binding.setSurfaceSize(const Size(900, 800));
await tester.pumpAndSettle();
```

完整冒烟测试见 `example/test/example_smoke_test.dart`。

最新工具链、构建与设备验证结果记录在 [doc/verification-results.zh.md](doc/verification-results.zh.md)。

## 迁移

如果你正在从项目内旧的 `FoldablePlugin` 或基于 Riverpod/Provider 的集成迁移，参见 [doc/migration-from-project-plugin.zh.md](doc/migration-from-project-plugin.zh.md)。

## 兼容性

- Dart SDK: `^3.9.0`
- Flutter: `>=3.35.0`
- AndroidX WindowManager: `1.5.1`
- HarmonyOS 显示 API: API 10+

## 许可

BSD-3-Clause。详见 [LICENSE](LICENSE)。
