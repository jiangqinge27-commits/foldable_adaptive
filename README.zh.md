# foldable_adaptive 本地 SDK

[English](README.md)

此分支仅保留通过本地路径依赖使用 `foldable_adaptive` 联邦 Flutter
插件所需的运行时代码。完整的开发文档、示例、测试和验证工具保留在
`develop` 分支。

## 克隆后使用

将本分支克隆到使用该插件的 Flutter 项目同级目录：

```bash
git clone --branch release/local-sdk \
  https://github.com/jiangqinge27-commits/foldable_adaptive.git
```

在业务项目的 `pubspec.yaml` 中添加主包：

```yaml
dependencies:
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
```

随后在业务项目根目录执行：

```bash
flutter pub get
```

HarmonyOS（OHOS）实现通过主包默认接入的 `foldable_adaptive_ohos`
自动引入，无需额外添加依赖。主包依赖同级的 `platform_interface` 和
OHOS 实现包，因此请保持克隆仓库中 `packages/` 的目录结构不变。

## 使用

在应用根节点包裹 `FoldableScope`，随后在任意子 Widget 中通过
`FoldableScope.isExpandedOf` 监听当前是否处于展开（大屏）状态：

```dart
import 'package:foldable_adaptive/foldable_adaptive.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isExpanded = FoldableScope.isExpandedOf(context);
    return isExpanded ? const TwoPaneLayout() : const SinglePaneLayout();
  }
}
```

`isExpandedOf` 会为调用方注册依赖，展开状态变化时自动重建该 Widget
子树，适合只刷新局部 UI。没有 `FoldableScope` 祖先时会抛出断言错误；
需要可空语义时改用 `FoldableScope.maybeIsExpandedOf`。

展开状态由插件内部根据合并后的折叠姿态判定，外部无需关心细节：

- 完全展开（`flat`）→ `true`
- 半折叠（`halfOpened`，仍使用内屏大屏）→ `true`
- 折起（`folded`，使用外屏小屏）→ `false`
- 姿态未知或非折叠屏设备 → `false`

非 Widget 代码可改用 `FoldableController`（`ChangeNotifier`）监听同一状态：

```dart
final controller = FoldableController();
controller.addListener(() {
  final isExpanded = controller.isExpanded;
  // 处理展开状态变化
});
await controller.start();
```

需要完整快照（窗口尺寸、折痕区域等）时，使用 `FoldableScope.of(context)`。

## 包组成

- `foldable_adaptive_platform_interface`：平台数据契约与通道编解码。
- `foldable_adaptive`：面向应用的 Dart API 与自适应组件。
- `foldable_adaptive_ohos`：HarmonyOS 原生实现。

## 许可证

BSD-3-Clause，详见 [LICENSE](LICENSE)。
