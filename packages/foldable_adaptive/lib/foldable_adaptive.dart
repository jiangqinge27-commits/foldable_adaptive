/// The foldable_adaptive app-facing package.
///
/// This library provides foldable facts, layout policies, and widgets for
/// building window-responsive Flutter layouts that also adapt to foldable
/// devices. All feature coordinates are in logical pixels relative to the
/// current application window.
///
/// The entry point for most apps is [FoldableScope], followed by widgets such
/// as [AdaptiveRegionLayout], [AdaptiveGrid], [AdaptiveContent],
/// [AdaptivePanel], [AdaptiveNavigation], [FoldableSubScreens],
/// [HingeAvoider], and [FoldableBuilder].
library;

export 'src/core/foldable_controller.dart';
export 'src/layout/adaptive_layout_policy.dart';
export 'src/layout/default_adaptive_layout_policy.dart';
export 'src/layout/foldable_region_calculator.dart';
export 'src/layout/layout_decision.dart';
export 'src/layout/window_size_class.dart';
export 'src/model/fold_enums.dart';
export 'src/model/fold_feature.dart';
export 'src/model/foldable_capabilities.dart';
export 'src/model/foldable_snapshot.dart';
export 'src/widgets/adaptive_content.dart';
export 'src/widgets/adaptive_grid.dart';
export 'src/widgets/adaptive_navigation.dart';
export 'src/widgets/adaptive_panel.dart';
export 'src/widgets/adaptive_region_layout.dart';
export 'src/widgets/foldable_builder.dart';
export 'src/widgets/foldable_scope.dart';
export 'src/widgets/foldable_sub_screens.dart';
export 'src/widgets/hinge_avoider.dart';
