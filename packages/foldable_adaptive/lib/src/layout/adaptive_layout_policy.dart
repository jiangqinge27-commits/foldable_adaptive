import 'package:flutter/rendering.dart';

import '../model/foldable_snapshot.dart';
import 'layout_decision.dart';

/// Strategy that turns window constraints, foldable facts, and declared
/// regions into a [LayoutDecision].
///
/// Implementations must be pure functions: the same inputs always produce the
/// same decision, and decisions must not contain widgets, routes, or business
/// state. All rectangles in the decision are in logical pixels relative to the
/// current application window.
///
/// Custom policies are the primary extension point for application-specific
/// layout behavior. See `doc/custom-policy.md` for examples.
abstract class AdaptiveLayoutPolicy {
  /// Creates a layout policy.
  const AdaptiveLayoutPolicy();

  /// Decides how to lay out the available regions.
  ///
  /// [constraints] are the current layout constraints.
  /// [snapshot] contains the current foldable facts.
  /// [declaredRegions] lists the region rectangles the caller has content for,
  /// in logical pixels relative to the current window.
  /// [activeCompactRegion] selects which physical region/content slot is active
  /// in compact mode or when fewer than two regions are declared. It is an
  /// index into the effective source regions, clamped to the available range.
  /// [textDirection] determines the logical ordering of horizontal regions.
  LayoutDecision decide({
    required BoxConstraints constraints,
    required FoldableSnapshot snapshot,
    required List<Rect> declaredRegions,
    required int activeCompactRegion,
    TextDirection textDirection = TextDirection.ltr,
  });
}
