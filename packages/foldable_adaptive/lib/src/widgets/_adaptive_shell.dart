import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';

/// Computes a finite local window size from layout constraints.
///
/// Prefers bounded max axes, then finite nonnegative min axes, then zero.
Size localWindowSizeFromConstraints(BoxConstraints constraints) {
  double pick(double max, double min) {
    if (max.isFinite && max >= 0) return max;
    if (min.isFinite && min >= 0) return min;
    return 0.0;
  }

  return Size(
    pick(constraints.maxWidth, constraints.minWidth),
    pick(constraints.maxHeight, constraints.minHeight),
  );
}

/// Placement variants supported by [AdaptiveShell].
@internal
enum ShellPlacement {
  /// Auxiliary is placed below the content.
  bottom,

  /// Auxiliary is placed at the logical start edge.
  start,

  /// Auxiliary is centered over the content.
  center,
}

/// A stable parent that keeps [content] and [auxiliary] mounted across layout
/// placement changes.
///
/// Unlike switching between [Column] and [Row], this widget always builds a
/// [CustomMultiChildLayout] with the same [LayoutId] children, so state in the
/// subtrees is preserved when the placement changes.
@internal
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.placement,
    required this.textDirection,
    required this.content,
    this.auxiliary,
  });

  final ShellPlacement placement;
  final TextDirection textDirection;
  final Widget content;
  final Widget? auxiliary;

  static const _contentId = ValueKey('foldable_adaptive.shell.content');
  static const _auxiliaryId = ValueKey('foldable_adaptive.shell.auxiliary');

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = localWindowSizeFromConstraints(constraints);
        return SizedBox.fromSize(
          size: size,
          child: CustomMultiChildLayout(
            delegate: AdaptiveShellDelegate(
              placement: placement,
              textDirection: textDirection,
              hasAuxiliary: auxiliary != null,
            ),
            children: [
              LayoutId(id: _contentId, child: content),
              if (auxiliary != null)
                LayoutId(id: _auxiliaryId, child: auxiliary!),
            ],
          ),
        );
      },
    );
  }
}

@internal
class AdaptiveShellDelegate extends MultiChildLayoutDelegate {
  AdaptiveShellDelegate({
    required this.placement,
    required this.textDirection,
    required this.hasAuxiliary,
  });

  final ShellPlacement placement;
  final TextDirection textDirection;
  final bool hasAuxiliary;

  @override
  void performLayout(Size size) {
    if (!hasAuxiliary) {
      layoutChild(AdaptiveShell._contentId, BoxConstraints.tight(size));
      positionChild(AdaptiveShell._contentId, Offset.zero);
      return;
    }

    switch (placement) {
      case ShellPlacement.bottom:
        _layoutBottom(size);
      case ShellPlacement.start:
        _layoutStart(size);
      case ShellPlacement.center:
        _layoutCenter(size);
    }
  }

  void _layoutBottom(Size size) {
    final navSize = layoutChild(
      AdaptiveShell._auxiliaryId,
      BoxConstraints(
        minWidth: size.width,
        maxWidth: size.width,
        maxHeight: size.height,
      ),
    );
    final contentHeight = math.max(0.0, size.height - navSize.height);
    layoutChild(
      AdaptiveShell._contentId,
      BoxConstraints.tightFor(width: size.width, height: contentHeight),
    );
    positionChild(AdaptiveShell._contentId, Offset.zero);
    positionChild(AdaptiveShell._auxiliaryId, Offset(0, contentHeight));
  }

  void _layoutStart(Size size) {
    final navSize = layoutChild(
      AdaptiveShell._auxiliaryId,
      BoxConstraints(
        minHeight: size.height,
        maxHeight: size.height,
        maxWidth: size.width,
      ),
    );
    final contentWidth = math.max(0.0, size.width - navSize.width);
    layoutChild(
      AdaptiveShell._contentId,
      BoxConstraints.tightFor(width: contentWidth, height: size.height),
    );
    if (textDirection == TextDirection.rtl) {
      positionChild(AdaptiveShell._contentId, Offset.zero);
      positionChild(AdaptiveShell._auxiliaryId, Offset(contentWidth, 0));
    } else {
      positionChild(AdaptiveShell._contentId, Offset(navSize.width, 0));
      positionChild(AdaptiveShell._auxiliaryId, Offset.zero);
    }
  }

  void _layoutCenter(Size size) {
    layoutChild(
      AdaptiveShell._contentId,
      BoxConstraints.tightFor(width: size.width, height: size.height),
    );
    positionChild(AdaptiveShell._contentId, Offset.zero);

    final auxSize = layoutChild(
      AdaptiveShell._auxiliaryId,
      BoxConstraints(maxWidth: size.width, maxHeight: size.height),
    );
    positionChild(
      AdaptiveShell._auxiliaryId,
      Offset(
        (size.width - auxSize.width) / 2,
        (size.height - auxSize.height) / 2,
      ),
    );
  }

  @override
  bool shouldRelayout(covariant AdaptiveShellDelegate oldDelegate) {
    return placement != oldDelegate.placement ||
        textDirection != oldDelegate.textDirection ||
        hasAuxiliary != oldDelegate.hasAuxiliary;
  }
}
