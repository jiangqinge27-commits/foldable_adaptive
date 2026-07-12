import 'package:flutter/material.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

const _primaryId = ValueKey('custom.primary');
const _secondaryId = ValueKey('custom.secondary');

/// Example that replaces the default layout policy with a custom one.
class CustomPolicyDemo extends StatelessWidget {
  /// Creates the custom policy demo.
  const CustomPolicyDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Custom Policy Demo')),
      body: AdaptiveRegionLayout(
        policy: const _CustomPolicy(),
        primary: Container(
          color: Colors.green.shade50,
          alignment: Alignment.center,
          child: const Text('Primary'),
        ),
        secondary: Container(
          color: Colors.orange.shade50,
          alignment: Alignment.center,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [Text('Custom Layout'), Text('Secondary')],
          ),
        ),
        builder: (context, decision, primary, secondary, navigation) {
          return CustomMultiChildLayout(
            delegate: _CustomPolicyDelegate(decision: decision),
            children: [
              LayoutId(id: _primaryId, child: primary),
              if (secondary != null)
                LayoutId(
                  id: _secondaryId,
                  child: Offstage(
                    offstage: decision.mode == AdaptiveLayoutMode.compact,
                    child: secondary,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CustomPolicy extends AdaptiveLayoutPolicy {
  const _CustomPolicy();

  @override
  LayoutDecision decide({
    required BoxConstraints constraints,
    required FoldableSnapshot snapshot,
    required List<Rect> declaredRegions,
    required int activeCompactRegion,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 0.0;
    final sizeClass = WindowSizeClass.fromWidth(width);
    final mode = sizeClass == WindowSizeClass.compact
        ? AdaptiveLayoutMode.compact
        : AdaptiveLayoutMode.expanded;

    return LayoutDecision(
      sizeClass: sizeClass,
      mode: mode,
      navigationPlacement: NavigationPlacement.bottom,
      panelPlacement: PanelPlacement.bottom,
      regions: declaredRegions,
      regionsAreAuthoritative: false,
    );
  }
}

class _CustomPolicyDelegate extends MultiChildLayoutDelegate {
  _CustomPolicyDelegate({required this.decision});

  final LayoutDecision decision;

  @override
  void performLayout(Size size) {
    if (decision.mode == AdaptiveLayoutMode.compact ||
        !hasChild(_secondaryId)) {
      if (hasChild(_secondaryId)) {
        layoutChild(_secondaryId, BoxConstraints.tight(size));
        positionChild(_secondaryId, Offset.zero);
      }
      layoutChild(_primaryId, BoxConstraints.tight(size));
      positionChild(_primaryId, Offset.zero);
      return;
    }

    final primaryWidth = size.width * 0.35;
    final secondaryWidth = size.width - primaryWidth;

    layoutChild(
      _primaryId,
      BoxConstraints.tightFor(width: primaryWidth, height: size.height),
    );
    positionChild(_primaryId, Offset.zero);

    layoutChild(
      _secondaryId,
      BoxConstraints.tightFor(width: secondaryWidth, height: size.height),
    );
    positionChild(_secondaryId, Offset(primaryWidth, 0));
  }

  @override
  bool shouldRelayout(covariant _CustomPolicyDelegate oldDelegate) =>
      decision != oldDelegate.decision;
}
