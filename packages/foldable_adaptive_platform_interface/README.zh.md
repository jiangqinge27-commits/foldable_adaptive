# foldable_adaptive_platform_interface

`foldable_adaptive` federated Flutter plugin 的 common contract。应用代码通常直接依赖 `foldable_adaptive` 而非本包。

平台实现使用本包提供的不可变能力、姿态、折痕与快照模型，以及版本化的方法/事件通道编解码。版本 1 的坐标为相对于当前应用窗口的逻辑像素；格式错误的原生 payload 会被防御性地拒绝。

仓库级指南涵盖了公共 API 与平台集成细节。
