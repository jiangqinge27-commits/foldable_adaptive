import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// A responsive grid that fills rows with fixed-size children based on a local
/// [LayoutBuilder] width.
///
/// The grid does not own scrolling or selection state. It computes a column
/// count from the available width, then sizes every child to the same item
/// width and height so rows fill the available width exactly.
class AdaptiveGrid extends StatelessWidget {
  /// Creates an adaptive grid.
  ///
  /// [minItemWidth] must be finite and positive. [horizontalSpacing] and
  /// [verticalSpacing] must be finite and non-negative. [childAspectRatio]
  /// must be finite and positive.
  const AdaptiveGrid({
    super.key,
    required this.minItemWidth,
    required this.children,
    this.horizontalSpacing = 0.0,
    this.verticalSpacing = 0.0,
    this.childAspectRatio = 1.0,
  });

  /// Minimum width of each grid item. The column count is chosen so that the
  /// computed item width is at least this large when possible.
  final double minItemWidth;

  /// Children to lay out. Each child is wrapped in a stable keyed subtree and
  /// sized to the computed item extent.
  final List<Widget> children;

  /// Horizontal gap between columns. Must be non-negative.
  final double horizontalSpacing;

  /// Vertical gap between rows. Must be non-negative.
  final double verticalSpacing;

  /// Ratio of item width to item height. Must be positive.
  final double childAspectRatio;

  @override
  Widget build(BuildContext context) {
    _validate();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isUnbounded = width.isInfinite;
        final columns = _columnCount(width);
        final totalHorizontalSpacing = (columns - 1) * horizontalSpacing;
        final itemWidth = isUnbounded
            ? minItemWidth
            : (width - totalHorizontalSpacing) / columns;
        final itemHeight = itemWidth / childAspectRatio;

        return Wrap(
          spacing: horizontalSpacing,
          runSpacing: verticalSpacing,
          alignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.start,
          textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
          children: [
            for (var i = 0; i < children.length; i++)
              KeyedSubtree(
                key: _GridItemKey(children[i].key ?? i),
                child: SizedBox(
                  width: itemWidth,
                  height: itemHeight,
                  child: children[i],
                ),
              ),
          ],
        );
      },
    );
  }

  void _validate() {
    if (!minItemWidth.isFinite || minItemWidth <= 0) {
      throw ArgumentError.value(
        minItemWidth,
        'minItemWidth',
        'must be finite and positive',
      );
    }
    if (!horizontalSpacing.isFinite || horizontalSpacing < 0) {
      throw ArgumentError.value(
        horizontalSpacing,
        'horizontalSpacing',
        'must be finite and non-negative',
      );
    }
    if (!verticalSpacing.isFinite || verticalSpacing < 0) {
      throw ArgumentError.value(
        verticalSpacing,
        'verticalSpacing',
        'must be finite and non-negative',
      );
    }
    if (!childAspectRatio.isFinite || childAspectRatio <= 0) {
      throw ArgumentError.value(
        childAspectRatio,
        'childAspectRatio',
        'must be finite and positive',
      );
    }
  }

  int _columnCount(double width) {
    if (width.isInfinite || width <= 0) return 1;
    final denominator = minItemWidth + horizontalSpacing;
    if (denominator <= 0) return 1;
    final count = ((width + horizontalSpacing) / denominator).floor();
    return math.max(1, count);
  }
}

/// Stable key for a grid child that is derived from the caller-provided child
/// key when available, but uses a distinct type so finders for the caller key
/// still resolve to the wrapped child rather than the wrapper.
class _GridItemKey extends LocalKey {
  const _GridItemKey(this.value);

  final Object? value;

  @override
  bool operator ==(Object other) =>
      other is _GridItemKey && other.value == value;

  @override
  int get hashCode => Object.hash(runtimeType, value);

  @override
  String toString() => '[$runtimeType $value]';
}
