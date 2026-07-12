import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../layout/window_size_class.dart';

/// Centers a child inside optional [maxWidth] and applies configurable padding
/// based on the local window size class.
///
/// The widget never owns child state. It uses a local [LayoutBuilder] width to
/// choose between [compactInsets], [mediumInsets], and [expandedInsets].
class AdaptiveContent extends StatelessWidget {
  /// Creates an adaptive content wrapper.
  ///
  /// [maxWidth], when provided, must be finite and positive. All inset values
  /// default to [EdgeInsets.zero].
  const AdaptiveContent({
    super.key,
    required this.child,
    this.maxWidth,
    this.compactInsets = EdgeInsets.zero,
    this.mediumInsets = EdgeInsets.zero,
    this.expandedInsets = EdgeInsets.zero,
  });

  /// Child that is centered and optionally width-limited.
  final Widget child;

  /// Optional maximum width of the child. If the padded width is smaller, the
  /// child fills the padded width instead.
  ///
  /// Must be finite and positive when provided.
  final double? maxWidth;

  /// Padding applied when the local width is in the compact size class.
  final EdgeInsets compactInsets;

  /// Padding applied when the local width is in the medium size class.
  final EdgeInsets mediumInsets;

  /// Padding applied when the local width is in the expanded size class.
  final EdgeInsets expandedInsets;

  static const _childKey = ValueKey('foldable_adaptive.content.child');

  @override
  Widget build(BuildContext context) {
    _validate();
    return LayoutBuilder(
      builder: (context, constraints) {
        final localWidth = _localWidth(constraints);
        final sizeClass = WindowSizeClass.fromWidth(localWidth);
        final insets = _insetsFor(sizeClass);
        final effectiveWidth = math.max(0.0, localWidth - insets.horizontal);
        final cappedWidth = maxWidth == null
            ? effectiveWidth
            : math.min(maxWidth!, effectiveWidth);

        return Padding(
          padding: insets,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: cappedWidth),
              child: KeyedSubtree(key: _childKey, child: child),
            ),
          ),
        );
      },
    );
  }

  /// Returns a finite local width derived from [constraints] and [maxWidth].
  ///
  /// Prefers bounded maxWidth, then widget [maxWidth], then finite nonnegative
  /// minWidth, then 0.
  double _localWidth(BoxConstraints constraints) {
    final maxConstraint = constraints.maxWidth;
    if (maxConstraint.isFinite && maxConstraint >= 0) return maxConstraint;
    if (maxWidth != null && maxWidth!.isFinite && maxWidth! >= 0) {
      return maxWidth!;
    }
    final minConstraint = constraints.minWidth;
    if (minConstraint.isFinite && minConstraint >= 0) return minConstraint;
    return 0.0;
  }

  void _validate() {
    if (maxWidth != null && (!maxWidth!.isFinite || maxWidth! <= 0)) {
      throw ArgumentError.value(
        maxWidth,
        'maxWidth',
        'must be finite and positive',
      );
    }
    _validateInsets(compactInsets, 'compactInsets');
    _validateInsets(mediumInsets, 'mediumInsets');
    _validateInsets(expandedInsets, 'expandedInsets');
  }

  void _validateInsets(EdgeInsets insets, String name) {
    if (!insets.left.isFinite ||
        insets.left < 0 ||
        !insets.top.isFinite ||
        insets.top < 0 ||
        !insets.right.isFinite ||
        insets.right < 0 ||
        !insets.bottom.isFinite ||
        insets.bottom < 0) {
      throw ArgumentError.value(
        insets,
        name,
        'insets must be finite and non-negative',
      );
    }
  }

  EdgeInsets _insetsFor(WindowSizeClass sizeClass) {
    switch (sizeClass) {
      case WindowSizeClass.compact:
        return compactInsets;
      case WindowSizeClass.medium:
        return mediumInsets;
      case WindowSizeClass.expanded:
        return expandedInsets;
    }
  }
}
