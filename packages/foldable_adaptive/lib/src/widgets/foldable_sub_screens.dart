import 'package:flutter/widgets.dart';

import '../layout/foldable_region_calculator.dart';
import '../model/foldable_snapshot.dart';
import 'foldable_scope.dart';

/// Signature for [FoldableSubScreens.builder].
///
/// Receives the computed [FoldableGeometry] for the current window.
typedef FoldableSubScreensBuilder =
    Widget Function(BuildContext context, FoldableGeometry geometry);

/// Exposes the window-local foldable geometry to a builder.
///
/// The snapshot is taken from [snapshot] when provided, otherwise from the
/// nearest [FoldableScope]. All rectangles in the produced [FoldableGeometry]
/// are in logical pixels relative to the current application window.
class FoldableSubScreens extends StatelessWidget {
  /// Creates a sub-screens widget.
  ///
  /// [minUsableExtent] must be finite and non-negative.
  const FoldableSubScreens({
    super.key,
    this.snapshot,
    this.minUsableExtent = 0.0,
    required this.builder,
  });

  /// Optional explicit snapshot. When omitted, [FoldableScope.maybeOf] is used,
  /// falling back to a responsive snapshot derived from [MediaQuery] size.
  final FoldableSnapshot? snapshot;

  /// Minimum extent a usable region must have. Passed to
  /// [FoldableRegionCalculator].
  final double minUsableExtent;

  /// Builds the child using the computed geometry.
  ///
  /// All rectangles in `geometry` are in logical pixels relative to the
  /// current application window.
  final FoldableSubScreensBuilder builder;

  @override
  Widget build(BuildContext context) {
    final effectiveSnapshot =
        snapshot ??
        FoldableScope.maybeOf(context) ??
        FoldableSnapshot.fallback(
          MediaQuery.maybeOf(context)?.size ?? Size.zero,
        );
    final textDirection = Directionality.maybeOf(context);
    final calculator = FoldableRegionCalculator(
      minUsableExtent: minUsableExtent,
    );
    final geometry = calculator.calculate(
      windowSize: effectiveSnapshot.windowSize,
      features: effectiveSnapshot.features,
      textDirection: textDirection,
    );
    return builder(context, geometry);
  }
}
