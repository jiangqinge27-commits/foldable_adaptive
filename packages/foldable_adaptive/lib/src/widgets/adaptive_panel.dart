import 'package:flutter/widgets.dart';

import '../layout/adaptive_layout_policy.dart';
import '../layout/default_adaptive_layout_policy.dart';
import '../layout/layout_decision.dart';
import '../model/foldable_snapshot.dart';
import '_adaptive_shell.dart';

/// Lays out primary [content] with an optional auxiliary [panel] according to
/// the chosen layout policy's panel placement.
///
/// This widget is a pure placement/composition helper. It does not read
/// [FoldableScope] and is not hinge-safe; callers that need fold-aware region
/// geometry should use [AdaptiveRegionLayout] or [HingeAvoider] instead.
///
/// The panel is placed at the bottom in compact mode, at the side in medium
/// mode, and centered over the content in expanded mode by default. The caller
/// controls the panel's intrinsic extent; content fills the remaining space.
/// When no panel is provided, the content passes through unchanged.
class AdaptivePanel extends StatelessWidget {
  /// Creates an adaptive panel layout.
  ///
  /// [content] is always required. [panel] is optional and may be null to hide
  /// the auxiliary surface.
  const AdaptivePanel({
    super.key,
    required this.content,
    this.panel,
    this.policy,
  });

  /// Primary content. Always required.
  final Widget content;

  /// Optional auxiliary panel.
  final Widget? panel;

  /// Optional layout policy. Defaults to [DefaultAdaptiveLayoutPolicy].
  final AdaptiveLayoutPolicy? policy;

  static const _contentKey = ValueKey('foldable_adaptive.panel.content');
  static const _panelKey = ValueKey('foldable_adaptive.panel.panel');

  @override
  Widget build(BuildContext context) {
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    return LayoutBuilder(
      builder: (context, constraints) {
        final decision = _decide(constraints, textDirection);
        final contentWrapped = KeyedSubtree(key: _contentKey, child: content);

        final panelWrapped = panel != null
            ? KeyedSubtree(key: _panelKey, child: panel!)
            : null;

        return AdaptiveShell(
          placement: _shellPlacementFor(decision.panelPlacement),
          textDirection: textDirection,
          content: contentWrapped,
          auxiliary: panelWrapped,
        );
      },
    );
  }

  static ShellPlacement _shellPlacementFor(PanelPlacement placement) {
    switch (placement) {
      case PanelPlacement.bottom:
        return ShellPlacement.bottom;
      case PanelPlacement.side:
        return ShellPlacement.start;
      case PanelPlacement.center:
        return ShellPlacement.center;
    }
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
