import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../model/fold_enums.dart';
import '../model/fold_feature.dart';

/// Geometry produced by [FoldableRegionCalculator].
///
/// All rectangles are in logical pixels relative to the application window.
@immutable
class FoldableGeometry {
  /// Creates foldable geometry.
  ///
  /// [regions], [gaps], and [avoidanceGuides] are defensively copied and made
  /// unmodifiable.
  FoldableGeometry({
    required List<Rect> regions,
    List<Rect> gaps = const <Rect>[],
    List<Rect> avoidanceGuides = const <Rect>[],
  }) : regions = List<Rect>.unmodifiable(regions),
       gaps = List<Rect>.unmodifiable(gaps),
       avoidanceGuides = List<Rect>.unmodifiable(avoidanceGuides);

  /// Usable sub-screen regions.
  ///
  /// These rectangles exclude separating or fully occluding features. They are
  /// ordered by top edge, then by logical-start edge (respecting
  /// [TextDirection]).
  final List<Rect> regions;

  /// Exact bounds of each separating or fully occluding feature. Content that
  /// must remain visible should be kept out of these rectangles.
  final List<Rect> gaps;

  /// Convenience accessor that returns the single gap when exactly one exists,
  /// otherwise `null`.
  Rect? get gap => gaps.length == 1 ? gaps.single : null;

  /// Bounds of non-separating, non-occluding features that important content
  /// should avoid but that backgrounds may cross.
  final List<Rect> avoidanceGuides;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FoldableGeometry &&
          listEquals(regions, other.regions) &&
          listEquals(gaps, other.gaps) &&
          listEquals(avoidanceGuides, other.avoidanceGuides);

  @override
  int get hashCode => Object.hashAll([...regions, ...gaps, ...avoidanceGuides]);

  @override
  String toString() =>
      'FoldableGeometry(regions: $regions, gaps: $gaps, '
      'avoidanceGuides: $avoidanceGuides)';
}

/// Splits the application window into usable sub-screen regions based on
/// folding features.
///
/// Only separating or fully occluding features split regions. Non-separating,
/// non-occluding features are returned as [FoldableGeometry.avoidanceGuides].
/// All rectangles are in logical pixels relative to the current application
/// window; the calculator never assumes whole-display coordinates.
class FoldableRegionCalculator {
  /// Creates a region calculator.
  ///
  /// [minUsableExtent] is the smallest extent a region may have on either axis
  /// and still be considered usable. Slivers smaller than this are filtered
  /// out. Defaults to 0.0, meaning no filtering.
  const FoldableRegionCalculator({this.minUsableExtent = 0.0});

  /// Minimum width or height a usable region must have.
  final double minUsableExtent;

  /// Computes regions, gaps, and avoidance guides for [windowSize] and [features].
  ///
  /// [textDirection] controls horizontal region ordering: in [TextDirection.rtl]
  /// the logical-start region is placed first so that index 0 corresponds to
  /// the start edge.
  ///
  /// All returned rectangles are in logical pixels relative to the application
  /// window.
  FoldableGeometry calculate({
    required Size windowSize,
    required List<FoldFeature> features,
    TextDirection? textDirection,
  }) {
    if (!minUsableExtent.isFinite || minUsableExtent < 0) {
      throw ArgumentError.value(
        minUsableExtent,
        'minUsableExtent',
        'must be finite and non-negative',
      );
    }
    if (!windowSize.isFinite || windowSize.width < 0 || windowSize.height < 0) {
      throw ArgumentError.value(
        windowSize,
        'windowSize',
        'must be finite and non-negative',
      );
    }
    if (windowSize.width == 0 || windowSize.height == 0) {
      return FoldableGeometry(regions: const <Rect>[]);
    }

    final window = Rect.fromLTWH(0, 0, windowSize.width, windowSize.height);
    final splitting = <FoldFeature>[];
    final avoidance = <Rect>[];

    var candidates = <FoldFeature>[];
    for (final feature in features) {
      if (!_isValid(feature.bounds)) continue;
      final clipped = feature.bounds.intersect(window);
      if (!_isValid(clipped)) continue;

      if (!_shouldSplit(feature)) {
        avoidance.add(clipped);
      } else {
        candidates.add(feature.copyWith(bounds: clipped));
      }
    }

    candidates.sort(_compareFeatures);

    var regions = <Rect>[window];
    var progress = true;
    while (progress && candidates.isNotEmpty) {
      progress = false;
      final remaining = <FoldFeature>[];
      for (final feature in candidates) {
        final newRegions = <Rect>[];
        var didSplit = false;
        for (final region in regions) {
          final split = _splitRegion(region, feature);
          if (split.length == 2) didSplit = true;
          newRegions.addAll(split);
        }
        if (didSplit) {
          splitting.add(feature);
          regions = newRegions;
          progress = true;
        } else {
          remaining.add(feature);
        }
      }
      candidates = remaining;
    }
    avoidance.addAll(candidates.map((f) => f.bounds));

    regions = _orderRegions(regions, textDirection);
    regions = _filterSlivers(regions);

    return FoldableGeometry(
      regions: regions,
      gaps: splitting.map((f) => f.bounds).toList(),
      avoidanceGuides: avoidance,
    );
  }

  static bool _shouldSplit(FoldFeature feature) {
    if (feature.axis == FoldAxis.unknown) return false;
    if (feature.state == FoldFeatureState.halfOpened &&
        feature.axis == FoldAxis.horizontal) {
      return true;
    }
    return feature.isSeparating || feature.occlusion == FoldOcclusion.full;
  }

  static int _compareFeatures(FoldFeature a, FoldFeature b) {
    final axisCompare = a.axis.index.compareTo(b.axis.index);
    if (axisCompare != 0) return axisCompare;

    final aCenter = a.bounds.center;
    final bCenter = b.bounds.center;
    if (a.axis == FoldAxis.horizontal) {
      return aCenter.dy.compareTo(bCenter.dy);
    }
    return aCenter.dx.compareTo(bCenter.dx);
  }

  List<Rect> _splitRegion(Rect region, FoldFeature feature) {
    assert(region.width > 0 && region.height > 0);
    final bounds = feature.bounds;
    if (feature.axis == FoldAxis.horizontal) {
      // A horizontal feature splits top/bottom; it must span the region
      // left-to-right and be strictly internal vertically.
      if (bounds.width <= 0 ||
          bounds.left > region.left ||
          bounds.right < region.right ||
          bounds.top <= region.top ||
          bounds.bottom >= region.bottom) {
        return <Rect>[region];
      }
      final result = <Rect>[
        Rect.fromLTRB(region.left, region.top, region.right, bounds.top),
        Rect.fromLTRB(region.left, bounds.bottom, region.right, region.bottom),
      ];
      assert(result.every((r) => r.width > 0 && r.height > 0));
      return result;
    }

    // A vertical feature splits left/right; it must span the region
    // top-to-bottom and be strictly internal horizontally.
    if (bounds.height <= 0 ||
        bounds.top > region.top ||
        bounds.bottom < region.bottom ||
        bounds.left <= region.left ||
        bounds.right >= region.right) {
      return <Rect>[region];
    }
    final result = <Rect>[
      Rect.fromLTRB(region.left, region.top, bounds.left, region.bottom),
      Rect.fromLTRB(bounds.right, region.top, region.right, region.bottom),
    ];
    assert(result.every((r) => r.width > 0 && r.height > 0));
    return result;
  }

  List<Rect> _orderRegions(List<Rect> regions, TextDirection? textDirection) {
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

  List<Rect> _filterSlivers(List<Rect> regions) {
    if (minUsableExtent <= 0) return regions;
    final usable = regions
        .where((r) => r.width >= minUsableExtent && r.height >= minUsableExtent)
        .toList();
    if (usable.isNotEmpty) return usable;
    if (regions.isEmpty) return regions;
    // All regions are below the threshold; keep the largest one deterministically.
    // Ties keep the earlier input order so RTL/LTR ordering is preserved.
    var largest = regions.first;
    var largestArea = largest.width * largest.height;
    for (var i = 1; i < regions.length; i++) {
      final region = regions[i];
      final area = region.width * region.height;
      if (area > largestArea) {
        largest = region;
        largestArea = area;
      }
    }
    return <Rect>[largest];
  }

  static bool _isValid(Rect rect) {
    if (!rect.isFinite) return false;
    if (rect.width < 0 || rect.height < 0) return false;
    // A line feature has zero width or zero height, but not both.
    return rect.width > 0 || rect.height > 0;
  }
}
