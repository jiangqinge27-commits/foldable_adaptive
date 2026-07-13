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

## 示例原则

- 所有类型名、构造参数和枚举必须来自当前公开导出 API。
- 示例优先使用 `package:flutter/widgets.dart` 与插件本身；需要完整应用外壳时可使用 Material。
- 安装示例明确说明当前包尚未发布到 pub.dev，并使用可替换的本地路径。
- HarmonyOS 示例必须同时声明面向应用包和 `foldable_adaptive_ohos`。
- 不承诺铰链角度、设备型号识别或插件无法可靠提供的事实。
- 重要示例给出完整上下文，短 API 说明避免复制大量相似代码。

## 准确性与验收

- 对照 `packages/foldable_adaptive/lib/foldable_adaptive.dart` 及各公开类构造函数核验示例。
- 对照各 `pubspec.yaml` 核验 SDK、Flutter、默认 Android 实现和可选 HarmonyOS 依赖。
- 检查文档中的本地链接均存在。
- 对 Markdown 代码块进行格式检查，并运行仓库现有验证脚本或与文档变更相称的测试。
- 使用者能够仅凭手册完成：添加依赖、包裹 `FoldableScope`、构建双区域页面、读取折叠状态、理解降级结果和编写基础 widget 测试。
