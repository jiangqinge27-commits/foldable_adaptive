import 'package:flutter/widgets.dart';

import '../layout/adaptive_layout_policy.dart';
import '../layout/default_adaptive_layout_policy.dart';
import '../layout/layout_decision.dart';
import '../model/foldable_snapshot.dart';
import '_adaptive_shell.dart';

/// Lays out primary [content] with optional caller-provided [navigation]
/// according to the chosen layout policy's navigation placement.
///
/// This widget is a pure placement/composition helper. It does not read
/// [FoldableScope] and is not hinge-safe; callers that need fold-aware region
/// geometry should use [AdaptiveRegionLayout] or [HingeAvoider] instead.
///
/// Navigation is placed below the content below the medium breakpoint and at
/// the logical start edge at or above it by default. The caller controls the
/// navigation's intrinsic extent; content fills the remaining area.
class AdaptiveNavigation extends StatelessWidget {
  /// Creates an adaptive navigation layout.
  ///
  /// [content] is always required. [navigation] is optional.
  const AdaptiveNavigation({
    super.key,
    required this.content,
    this.navigation,
    this.policy,
  });

  /// Primary content. Always required.
  final Widget content;

  /// Optional caller-provided navigation widget.
  final Widget? navigation;

  /// Optional layout policy. Defaults to [DefaultAdaptiveLayoutPolicy].
  final AdaptiveLayoutPolicy? policy;

  static const _contentKey = ValueKey('foldable_adaptive.navigation.content');
  static const _navigationKey = ValueKey(
    'foldable_adaptive.navigation.navigation',
  );

  @override
  Widget build(BuildContext context) {
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    return LayoutBuilder(
      builder: (context, constraints) {
        final decision = _decide(constraints, textDirection);
        final contentWrapped = KeyedSubtree(key: _contentKey, child: content);

        final navigationWrapped = navigation != null
            ? KeyedSubtree(key: _navigationKey, child: navigation!)
            : null;

        return AdaptiveShell(
          placement: decision.navigationPlacement == NavigationPlacement.bottom
              ? ShellPlacement.bottom
              : ShellPlacement.start,
          textDirection: textDirection,
          content: contentWrapped,
          auxiliary: navigationWrapped,
        );
      },
    );
  }

  LayoutDecision _decide(
    BoxConstraints constraints,
    TextDirection textDirection,
  ) {
    final effectivePolicy = policy ?? const DefaultAdaptiveLayoutPolicy();
    final size = localWindowSizeFromConstraints(constraints);
    final snapshot = FoldableSnapshot.fallback(size);
    final declaredRegions = size.isEmpty
        ? const <Rect>[]
        : [Rect.fromLTWH(0, 0, size.width, size.height)];
    return effectivePolicy.decide(
      constraints: constraints,
      snapshot: snapshot,
      declaredRegions: declaredRegions,
      activeCompactRegion: 0,
      textDirection: textDirection,
    );
  }
}
