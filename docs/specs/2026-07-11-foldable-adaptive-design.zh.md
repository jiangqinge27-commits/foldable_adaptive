# Foldable Adaptive 设计规范

## 目标

构建一个可复用的 federated Flutter plugin，使普通的窗口响应式布局可在每个 Flutter 平台上使用，并在 Android 与 HarmonyOS 上提供真实的折叠/铰链信息。该包不能依赖 Material、Cupertino、GetX、Riverpod、Provider 或应用级 DI 容器。

## 仓库结构

本目录是独立的仓库根目录，因此此前已批准的包布局规范化为：

```text
foldable_adaptive/
├── packages/
│   ├── foldable_adaptive/
│   ├── foldable_adaptive_platform_interface/
│   ├── foldable_adaptive_android/
│   └── foldable_adaptive_ohos/
└── example/
```

Android 实现由面向应用的包默认附带。HarmonyOS 实现被刻意设为非背书：HarmonyOS 应用显式添加 `foldable_adaptive_ohos`，这样纯 Android 使用者不会被强制携带 HarmonyOS 实现的元数据。

## 架构

```text
Flutter 应用
  -> foldable_adaptive（公共模型、控制器、scope、策略、widget）
       -> foldable_adaptive_platform_interface（native contract + method channel）
            -> foldable_adaptive_android（Jetpack WindowManager）
            -> foldable_adaptive_ohos（HarmonyOS 显示/窗口 API）
       -> Flutter 回退（MediaQuery、displayFeatures、LayoutBuilder）
```

原生实现只报告事实。Dart 对原生事实与 Flutter 显示特性进行归一化与合并。布局策略消费合并后的快照并做出 UI 决策。任何一层都不会从宽高比或机型名推断铰链、姿态、设备类别或铰链角度。

## 公共事实模型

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

枚举：

- `FoldPosture`：`unknown`、`folded`、`halfOpened`、`flat`。
- `FoldAxis`：`vertical`、`horizontal`、`unknown`（axis 是折痕线延伸的方向）。
- `FoldFeatureState`：`unknown`、`folded`、`halfOpened`、`flat`。
- `FoldOcclusion`：`unknown`、`none`、`full`。
- `FoldDataSource`：`native`、`flutterDisplayFeature`。

`FoldableCapabilities` 独立声明当前平台是否能报告可折叠性、姿态、折痕边界、遮挡、分隔与实时变化。不支持的值保持为 `unknown`、`false` 或空。0.1.0 版本没有公共铰链角度字段，因为所选原生 API 均未提供可信角度。

所有公共折痕坐标都是相对于当前应用窗口的有限 Flutter 逻辑像素。原生快照包含足够的窗口与密度信息以进行确定性转换。无效、负值、翻转、非有限或完全超出窗口的矩形会被单独丢弃。

### 版本 1 通道负载

两个原生实现都在方法通道 `dev.foldable_adaptive/methods`（`getSnapshot`）和事件通道 `dev.foldable_adaptive/events` 上发送相同的 map：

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

字符串值仅限本规范中的公共枚举拼写；未知的未来值解码为 `unknown`。负载中的每个窗口/折痕数字已经是相对于当前应用窗口的 Flutter 逻辑像素。Android 在编码前将 WindowManager 像素除以 Activity 密度。HarmonyOS 先减去活动 `windowRect.left/top`，在像素坐标下求交，再除以 `densityPixels`。Dart 不再将通道边界除以 DPR；它只进行验证、裁剪、合并，并打上 `FoldDataSource.native` 标签。`devicePixelRatio` 是描述性字段，用于快照/窗口一致性检查。

## 合并规则

1. 原生事实具有最高优先级。
2. 当原生数据缺少事实或折痕时，Flutter `MediaQuery.displayFeatures` 可以补充。
3. 没有折叠信息时，快照仍会跟踪窗口尺寸，并仅使用响应式布局。

折痕去重使用重叠/等效几何与轴向。低优先级折痕永远不会替换高优先级非未知字段。整体姿态在已知时使用原生姿态，否则使用最强的 Flutter 姿态（`halfOpened` 优先于 `flat`，否则为 `unknown`）。`isFoldable` 仅在平台明确报告或存在真实折叠/铰链特性时为 true。

## 根节点集成与生命周期

应用一次性集成：

```dart
MaterialApp(
  builder: (context, child) => FoldableScope(child: child!),
)
```

子节点使用 `FoldableScope.of(context)` 或 `FoldableBuilder`。

`FoldableScope` 观察 Flutter 窗口指标，在 resumed 时启动原生监听，在 paused/detached 时取消监听，并在恢复时刷新一次。突发的原生更新会被合并，每 Flutter 帧最多一次可见更新。缺失的插件与平台/通道错误会变成可诊断的能力降级，而不会破坏布局。

## 布局策略

默认断点基于当前窗口宽度，而非设备类型：

- compact：`< 600` 逻辑像素；
- medium：`600..<840` 逻辑像素；
- expanded：`>= 840` 逻辑像素。

`AdaptiveLayoutPolicy` 接收约束、快照、声明区域与请求的活跃 compact 区域，并返回不触碰路由或业务状态的 `LayoutDecision`。

默认行为：

- Compact 显示活跃区域，同时离屏保持非活跃区域状态。
- Medium/expanded 在两者都存在时同时显示 primary 与 secondary。
- 垂直分隔/完全遮挡的特性将区域分左右放置。
- 水平半开或分隔特性将 primary 放在 secondary 上方。
- 柔性、非遮挡、非分隔的折痕可被背景穿越，但重要内容应避开。
- 导航在宽度低于 840 时位于底部，在 840 或更宽时位于逻辑起始边缘，除非策略覆盖。
- 网格列数使用容器宽度、最小条目宽度与间距。
- 内容具有自适应内边距与可选最大宽度。
- 面板在 compact 窗口位于底部，在更宽窗口位于侧边/中央。
- 窗口/折叠变化只重新布局 widget，不修改导航、选择、滚动或应用状态。

## 公共 widget

- `AdaptiveRegionLayout`：primary/secondary/navigation 区域，默认策略，可选自定义策略与 builder。
- `FoldableSubScreens`：将计算出的可用区域暴露给 builder。
- `HingeAvoider`：将重要内容放在选定的可用子屏幕中。
- `AdaptiveGrid`：不依赖 Material 的响应式网格。
- `AdaptiveContent`：带最大宽度、居中、自适应内边距的内容。
- `AdaptivePanel`：由策略选择的内容/面板排布。
- `AdaptiveNavigation`：放置调用方提供的导航 widget。

所有组合布局 widget 使用稳定的 key，并在需要时保持非活跃区域挂载，以便布局模式切换不会重置子状态。

## Android 实现

- Kotlin 插件，实现 `FlutterPlugin`、`ActivityAware`、方法通道与事件通道。
- 使用稳定的 `androidx.window:window:1.5.1`（2026-07-11 AndroidX 所列版本）。
- 仅在 Activity 处于 started 且 Dart 正在监听时，收集 `WindowInfoTracker.getOrCreate(activity).windowLayoutInfo(activity)`。
- 将每个 `FoldingFeature` 的边界、状态、方向、遮挡类型与 `isSeparating` 映射到 channel contract。
- 边界相对于应用窗口，使用 Activity 密度转换。
- 不进行型号或宽高比分类，也不合成铰链角度。

## HarmonyOS 实现

- ArkTS HAR 插件，实现 `FlutterPlugin` 与 `AbilityAware`，以便安全访问活动应用窗口与生命周期。
- 使用 `display.isFoldable()`、`display.getFoldStatus()`、`display.getCurrentFoldCreaseRegion()`、`display.on/off('foldStatusChange')` 以及显示/窗口变化监听器。
- API 10+ 的 `FoldStatus` 值映射为 `unknown`、`folded`、`halfOpened` 或 `flat`；所有双铰链状态仅坍缩为最具体的真实公共姿态。
- 精确映射：`0 -> unknown`，`2 -> folded`，`3/21/22/13/23 -> halfOpened`，`11 -> flat`，`12 -> folded`。值 `1` 在单折设备为 `flat`，但当两个折痕矩形证明是双铰链解释时（第一铰链展开、第二铰链折叠）为 `folded`。半折铰链优先于同时折叠的铰链，因为 `halfOpened` 是最具体的可行动公共姿态；否则任何折叠铰链产生 `folded`，仅当所有铰链都展开时才为 `flat`。
- 折痕矩形为屏幕像素。减去活动窗口原点，与活动窗口求交，再除以 `densityPixels` 后发送逻辑边界。
- 使用完全相同的回调对象进行注册与反注册。在取消/detach 时停止监听器，并在重新附着后刷新。
- 所选显示/窗口 API 不需要权限。`oh-package.json5` 仅通过生成的插件 HAR 约定依赖 `@ohos/flutter_ohos`。

## 兼容性与发布

- 初始版本：`0.1.0`。
- Dart SDK：`^3.9.0`；Flutter：`>=3.35.0`。
- 官方 Flutter SDK 验证 Dart、widget、Android 与非原生回退。
- OpenHarmony Flutter 验证 Dart 以及 HarmonyOS 示例与 HAR。
- 示例展示 feed/detail、网格、表单/内容、面板与导航，而非复现全部 176 页参考页面。

## 验收标准

- 任何包库中都没有状态管理、Material、Cupertino 或业务 DI 依赖。
- 原生能力缺失时安全降级。
- 不猜测折痕、姿态、设备类别或铰链角度。
- 单元测试覆盖解析、归一化、合并优先级、无效坐标、能力降级、子屏幕计算与策略。
- Widget 测试覆盖宽度 390、600、720、840、900、1200；垂直/水平折叠；遮挡/分隔组合；以及子状态保持。
- Android 原生测试覆盖模拟折叠特性的映射与监听器清理。
- HarmonyOS 源码通过 ArkTS 约束与插件构建。
- 在已安装工具链支持的情况下，`flutter analyze`、所有 Dart/widget 测试、Android 示例构建与 HarmonyOS 示例构建均通过。
- README、API 文档、迁移示例、默认用法与自定义策略示例均完整。
