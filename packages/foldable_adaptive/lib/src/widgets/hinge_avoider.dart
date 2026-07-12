import 'package:flutter/widgets.dart';

import '../layout/foldable_region_calculator.dart';
import '../model/fold_enums.dart';

/// Positions an important child wholly inside a selected safe subregion.
///
/// [geometry] must be in logical pixels relative to the same coordinate space
/// that this widget occupies (typically the application window). Separating
/// features are already reflected in [FoldableGeometry.regions].
/// Non-separating creases returned as [FoldableGeometry.avoidanceGuides] are
/// honored for important content: a guide that fully crosses a usable region
/// splits it into safe subregions, and the child is placed in the subregion
/// selected by [regionIndex]. Backgrounds that do not need this protection can
/// be drawn outside [HingeAvoider] and may cross the guide.
class HingeAvoider extends StatelessWidget {
  /// Creates a hinge avoider.
  ///
  /// [regionIndex] selects which safe subregion the child is placed in. It
  /// falls back to the logical-start subregion when out of range.
  /// [alignment] positions the child inside that subregion.
  const HingeAvoider({
    super.key,
    required this.geometry,
    required this.child,
    this.regionIndex = 0,
    this.alignment = Alignment.center,
  });

  /// Geometry describing usable regions and avoidance guides.
  ///
  /// All rectangles are in logical pixels relative to the application window.
  final FoldableGeometry geometry;

  /// Child that must remain wholly inside the selected safe subregion.
  final Widget child;

  /// Index in the globally ordered safe-subregion list produced by splitting
  /// every physical region around its avoidance guides. Ordering follows the
  /// ambient text direction and falls back to logical start when out of range.
  final int regionIndex;

  /// Alignment of [child] within the selected safe subregion.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final safeRegion = _safeRegion(textDirection);
    if (safeRegion == Rect.zero) {
      return Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: [
          Positioned(left: 0, top: 0, width: 0, height: 0, child: child),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.center,
      children: [
        Positioned.fromRect(
          rect: safeRegion,
          child: Align(alignment: alignment, child: child),
        ),
      ],
    );
  }

  Rect _safeRegion(TextDirection textDirection) {
    final regions = geometry.regions;
    if (regions.isEmpty) return Rect.zero;

    final allSubregions = <Rect>[
      for (final region in regions)
        ..._deriveSafeSubregions(
          region,
          geometry.avoidanceGuides,
          textDirection,
        ),
    ];
    final ordered = _orderSafeSubregions(allSubregions, textDirection);
    if (ordered.isEmpty) return Rect.zero;
    final safeIndex = regionIndex < 0 || regionIndex >= ordered.length
        ? 0
        : regionIndex;
    return ordered[safeIndex];
  }

  static List<Rect> _deriveSafeSubregions(
    Rect region,
    List<Rect> guides,
    TextDirection textDirection,
  ) {
    var result = <Rect>[region];
    var pending = <Rect>[];
    for (final guide in guides) {
      if (_axisFromGeometry(guide) == FoldAxis.unknown) continue;
      pending.add(guide);
    }

    while (pending.isNotEmpty) {
      var progress = false;
      final remaining = <Rect>[];
      for (final guide in pending) {
        final axis = _axisFromGeometry(guide);
        final next = <Rect>[];
        var didSplit = false;
        for (final current in result) {
          final split = _splitRegionByGuide(current, guide, axis);
          if (split.length == 2) didSplit = true;
          next.addAll(split);
        }
        if (didSplit) {
          result = next;
          progress = true;
        } else {
          remaining.add(guide);
        }
      }
      if (!progress) break;
      pending = remaining;
    }

    result = _orderSafeSubregions(result, textDirection);
    return result.isEmpty ? <Rect>[region] : result;
  }

  static FoldAxis _axisFromGeometry(Rect guide) {
    if (guide.height > guide.width) return FoldAxis.vertical;
    if (guide.width > guide.height) return FoldAxis.horizontal;
    // Square or degenerate: the axis is ambiguous. Skip these guides rather
    // than guessing, so point features never split a usable region.
    return FoldAxis.unknown;
  }

  static List<Rect> _splitRegionByGuide(
    Rect region,
    Rect guide,
    FoldAxis axis,
  ) {
    if (axis == FoldAxis.vertical) {
      // A vertical guide runs top-to-bottom and splits left/right. It must
      // span the full height of the region and be strictly internal
      // horizontally.
      if (guide.top > region.top || guide.bottom < region.bottom) {
        return <Rect>[region];
      }
      if (guide.left <= region.left || guide.right >= region.right) {
        return <Rect>[region];
      }
      final left = Rect.fromLTRB(
        region.left,
        region.top,
        guide.left,
        region.bottom,
      );
      final right = Rect.fromLTRB(
        guide.right,
        region.top,
        region.right,
        region.bottom,
      );
      return _filterEmpty(<Rect>[left, right], region);
    }

    // A horizontal guide runs left-to-right and splits top/bottom. It must
    // span the full width of the region and be strictly internal vertically.
    if (guide.left > region.left || guide.right < region.right) {
      return <Rect>[region];
    }
    if (guide.top <= region.top || guide.bottom >= region.bottom) {
      return <Rect>[region];
    }
    final top = Rect.fromLTRB(region.left, region.top, region.right, guide.top);
    final bottom = Rect.fromLTRB(
      region.left,
      guide.bottom,
      region.right,
      region.bottom,
    );
    return _filterEmpty(<Rect>[top, bottom], region);
  }

  static List<Rect> _filterEmpty(List<Rect> rects, Rect fallback) {
    final valid = rects.where((r) => r.width > 0 && r.height > 0).toList();
    return valid.isEmpty ? <Rect>[fallback] : valid;
  }

  static List<Rect> _orderSafeSubregions(
    List<Rect> regions,
    TextDirection textDirection,
  ) {
    final rtl = textDirection == TextDirection.rtl;
    final ordered = List<Rect>.of(regions);
    ordered.sort((a, b) {
      final topCompare = a.top.compareTo(b.top);
      if (topCompare != 0) return topCompare;
      if (rtl) {
        return b.right.compareTo(a.right);
      }
      return a.left.compareTo(b.left);
    });
    return ordered;
  }
}
