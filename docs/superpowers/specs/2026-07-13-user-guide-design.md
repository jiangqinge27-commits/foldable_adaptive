# Foldable Adaptive 中文使用手册设计

## 目标

为在 Flutter 应用中接入 `foldable_adaptive` 的开发者提供一份可独立交付的中文使用手册。读者无需了解本仓库的实现过程，也能完成依赖配置、根节点接入、常用布局实现、折叠事实读取、平台适配、测试和故障排查。

## 交付物

- 新增 `doc/user-guide.zh.md`，作为完整中文使用手册。
- 更新根目录 `README.zh.md`，在安装或使用入口附近增加手册链接。
- 保留现有 README 的快速入门定位，不在两处重复全部内容。

## 读者与前置知识

主要读者是负责 Flutter 应用集成的开发者。假定读者熟悉 Flutter widget、`pubspec.yaml` 和基础的 Android/HarmonyOS 构建流程，但不要求了解 federated plugin、Jetpack WindowManager 或 HarmonyOS 折叠 API 的内部实现。

## 内容结构

手册按“先完成最小接入，再按需深入”的顺序组织：

1. 插件用途、适用场景与明确限制。
2. 版本、工具链和支持平台。
3. Android、HarmonyOS 与其他平台的依赖配置。
4. `FoldableScope` 根节点接入和第一个自适应页面。
5. 快照、姿态、折痕、能力标志和逻辑像素坐标等核心概念。
6. `AdaptiveRegionLayout`、`AdaptiveGrid`、`AdaptiveContent`、`AdaptivePanel`、`AdaptiveNavigation`、`FoldableSubScreens`、`HingeAvoider` 与 `FoldableBuilder` 的使用方式。
7. 自定义 `AdaptiveLayoutPolicy` 的入口和适用条件。
8. Android/HarmonyOS 平台行为、非原生平台降级语义和生命周期。
9. Widget 测试方法、集成检查清单、常见问题与排障建议。
10. 指向示例应用、迁移文档、自定义策略和验证结果的延伸阅读。

组件章节必须包含选择表并明确能力边界：

- `AdaptiveRegionLayout` 消费折叠快照并负责双区域/紧凑区域布局。
- `FoldableSubScreens` 与 `HingeAvoider` 用于读取安全区域和避开折痕。
- `FoldableBuilder` 与 `FoldableScope.of` 用于读取折叠事实。
- `AdaptiveGrid`、`AdaptiveContent`、`AdaptivePanel` 和 `AdaptiveNavigation` 只根据本地宽度或约束响应式布局；尤其后两者不读取 `FoldableScope`，也不承诺自动避开铰链。需要折叠感知时，应与前三类组件组合使用。

## 示例原则

- 所有类型名、构造参数和枚举必须来自当前公开导出 API。
- 示例优先使用 `package:flutter/widgets.dart` 与插件本身；需要完整应用外壳时可使用 Material。
- 安装示例明确说明当前包尚未发布到 pub.dev，并使用可替换的本地路径。
- HarmonyOS 示例必须同时声明面向应用包和 `foldable_adaptive_ohos`。
- 不承诺铰链角度、设备型号识别或插件无法可靠提供的事实。
- 重要示例给出完整上下文，短 API 说明避免复制大量相似代码。
- 测试示例至少包含两类可运行场景：使用 `setSurfaceSize` 验证普通窗口宽度降级，以及构造 `FoldableSnapshot`/`FoldFeature` 并通过组件公开的 `snapshot` 参数验证折叠几何。前者必须在清理阶段调用 `setSurfaceSize(null)`，避免测试状态泄漏。

## 平台能力说明

手册必须用能力矩阵分别说明 Android 原生实现、HarmonyOS 可选实现和 Flutter `displayFeatures` 降级中 `foldability`、`posture`、`featureBounds`、`occlusion`、`separation`、`liveUpdates` 的来源及未知值语义。

能力矩阵必须区分：

- “平台具有报告能力”：由 `FoldableCapabilities` 的对应字段表示。
- “当前窗口存在折叠特征”：由 `isFoldable`、`posture` 和 `features` 表示。

能力为 `false` 或值为 `unknown` 表示事实不可得，不能据此断言设备一定不可折叠。平台实现或通道不可用时，插件继续提供基于窗口宽度的响应式布局。

## 准确性与验收

- 对照 `packages/foldable_adaptive/lib/foldable_adaptive.dart` 及各公开类构造函数核验示例；将完整 Dart 示例放入临时测试或示例文件，通过对应 Flutter SDK 的 `flutter analyze`/`flutter test` 后再移除临时文件。
- 对照各 `pubspec.yaml` 核验 SDK、Flutter、默认 Android 实现和可选 HarmonyOS 依赖。
- 使用 `rg` 提取 Markdown 本地链接，并逐个验证目标文件存在；运行 `git diff --check` 检查格式。
- 从仓库根目录运行 `./tool/verify.sh`；若环境导致某个平台步骤不可执行，必须在交付说明中记录具体未执行项。至少保证 `foldable_adaptive_platform_interface`、`foldable_adaptive`、`foldable_adaptive_android` 的 `flutter analyze` 与 `flutter test` 通过。
- 按六个场景验收手册：安装依赖后解析成功；`FoldableScope` 根节点接入可运行；`AdaptiveRegionLayout` 在宽屏/折叠快照下形成双区域；`FoldableBuilder` 能读取事实；无原生实现时保持宽度响应式降级；Widget 测试能覆盖宽度与合成折痕且完成尺寸清理。
