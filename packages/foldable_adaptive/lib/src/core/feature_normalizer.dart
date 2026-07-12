import 'dart:ui';

import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

import '../model/fold_enums.dart';
import '../model/fold_feature.dart';

/// Converts platform and Flutter display features into normalized
/// [FoldFeature] facts clipped to the current Flutter window.
///
/// Bounds from both sources are already in logical pixels and must never be
/// divided by a device pixel ratio. Invalid, inverted, non-finite, or
/// completely out-of-window rectangles are dropped independently.
class FeatureNormalizer {
  const FeatureNormalizer._();

  /// Normalizes a list of native [PlatformFoldFeature] values.
  ///
  /// Returns an unmodifiable list of [FoldFeature] values clipped to [window]
  /// and tagged with [FoldDataSource.native].
  static List<FoldFeature> normalizePlatformFeatures(
    List<PlatformFoldFeature> platformFeatures,
    Size window,
  ) {
    if (!_windowValid(window)) return const <FoldFeature>[];

    final result = <FoldFeature>[];
    for (final feature in platformFeatures) {
      final normalized = _normalizePlatformFeature(feature, window);
      if (normalized != null) result.add(normalized);
    }
    return List<FoldFeature>.unmodifiable(result);
  }

  /// Normalizes a list of Flutter [DisplayFeature] values.
  ///
  /// Returns an unmodifiable list of [FoldFeature] values clipped to [window]
  /// and tagged with [FoldDataSource.flutterDisplayFeature]. Unknown or
  /// unsupported display feature types are dropped.
  static List<FoldFeature> normalizeDisplayFeatures(
    List<DisplayFeature> displayFeatures,
    Size window,
  ) {
    if (!_windowValid(window)) return const <FoldFeature>[];

    final result = <FoldFeature>[];
    for (final feature in displayFeatures) {
      final normalized = _normalizeDisplayFeature(feature, window);
      if (normalized != null) result.add(normalized);
    }
    return List<FoldFeature>.unmodifiable(result);
  }

  static FoldFeature? _normalizePlatformFeature(
    PlatformFoldFeature feature,
    Size window,
  ) {
    final clipped = _clip(feature.bounds, window);
    if (clipped == null) return null;

    return FoldFeature(
      bounds: clipped,
      axis: _mapAxis(feature.axis),
      state: _mapState(feature.state),
      occlusion: _mapOcclusion(feature.occlusion),
      isSeparating: feature.isSeparating,
      source: FoldDataSource.native,
    );
  }

  static FoldFeature? _normalizeDisplayFeature(
    DisplayFeature feature,
    Size window,
  ) {
    // Infer the axis from the original, validated bounds before clipping so
    // edge-clipped features keep their true orientation.
    if (!_rectValid(feature.bounds)) return null;
    final axis = _axisFromGeometry(feature.bounds);

    final clipped = _clip(feature.bounds, window);
    if (clipped == null) return null;

    final FoldOcclusion occlusion;
    final bool isSeparating;

    switch (feature.type) {
      case DisplayFeatureType.hinge:
        occlusion = FoldOcclusion.full;
        isSeparating = true;
      case DisplayFeatureType.fold:
        occlusion = FoldOcclusion.none;
        final state = _mapDisplayFeatureState(feature.state);
        isSeparating = state == FoldFeatureState.halfOpened;
      case DisplayFeatureType.cutout:
      case DisplayFeatureType.unknown:
        return null;
    }

    return FoldFeature(
      bounds: clipped,
      axis: axis,
      state: _mapDisplayFeatureState(feature.state),
      occlusion: occlusion,
      isSeparating: isSeparating,
      source: FoldDataSource.flutterDisplayFeature,
    );
  }

  /// Clips [bounds] to [window] and returns the result, or `null` if the
  /// feature is invalid or fully outside the window.
  ///
  /// Zero-width or zero-height crease lines are preserved when their line
  /// intersects the window.
  static Rect? _clip(Rect bounds, Size window) {
    if (!_rectValid(bounds)) return null;

    final left = bounds.left.clamp(0.0, window.width);
    final top = bounds.top.clamp(0.0, window.height);
    final right = bounds.right.clamp(0.0, window.width);
    final bottom = bounds.bottom.clamp(0.0, window.height);

    if (right < left || bottom < top) return null;

    final width = right - left;
    final height = bottom - top;
    final originalWidth = bounds.width;
    final originalHeight = bounds.height;

    // Drop zero-area points.
    if (width == 0 && height == 0) return null;

    // Keep genuine zero-width/zero-height crease lines that lie on the window
    // boundary, but drop positive-area rectangles that merely touch an edge.
    if (width == 0) {
      final intersectsWindow = originalWidth == 0
          ? bounds.right >= 0 && bounds.left <= window.width
          : bounds.right > 0 && bounds.left < window.width;
      if (!intersectsWindow) return null;
    }

    if (height == 0) {
      final intersectsWindow = originalHeight == 0
          ? bounds.bottom >= 0 && bounds.top <= window.height
          : bounds.bottom > 0 && bounds.top < window.height;
      if (!intersectsWindow) return null;
    }

    return Rect.fromLTWH(left, top, width, height);
  }

  static bool _windowValid(Size window) {
    return window.width.isFinite &&
        window.height.isFinite &&
        window.width > 0 &&
        window.height > 0;
  }

  static bool _rectValid(Rect rect) {
    return rect.left.isFinite &&
        rect.top.isFinite &&
        rect.width.isFinite &&
        rect.height.isFinite &&
        rect.width >= 0 &&
        rect.height >= 0;
  }

  static FoldAxis _axisFromGeometry(Rect bounds) {
    if (bounds.height > bounds.width) return FoldAxis.vertical;
    if (bounds.width > bounds.height) return FoldAxis.horizontal;
    return FoldAxis.unknown;
  }

  static FoldAxis _mapAxis(PlatformFoldAxis axis) {
    switch (axis) {
      case PlatformFoldAxis.vertical:
        return FoldAxis.vertical;
      case PlatformFoldAxis.horizontal:
        return FoldAxis.horizontal;
      case PlatformFoldAxis.unknown:
        return FoldAxis.unknown;
    }
  }

  static FoldFeatureState _mapState(PlatformFoldFeatureState state) {
    switch (state) {
      case PlatformFoldFeatureState.unknown:
        return FoldFeatureState.unknown;
      case PlatformFoldFeatureState.folded:
        return FoldFeatureState.folded;
      case PlatformFoldFeatureState.halfOpened:
        return FoldFeatureState.halfOpened;
      case PlatformFoldFeatureState.flat:
        return FoldFeatureState.flat;
    }
  }

  static FoldOcclusion _mapOcclusion(PlatformFoldOcclusion occlusion) {
    switch (occlusion) {
      case PlatformFoldOcclusion.unknown:
        return FoldOcclusion.unknown;
      case PlatformFoldOcclusion.none:
        return FoldOcclusion.none;
      case PlatformFoldOcclusion.full:
        return FoldOcclusion.full;
    }
  }

  static FoldFeatureState _mapDisplayFeatureState(DisplayFeatureState state) {
    switch (state) {
      case DisplayFeatureState.unknown:
        return FoldFeatureState.unknown;
      case DisplayFeatureState.postureFlat:
        return FoldFeatureState.flat;
      case DisplayFeatureState.postureHalfOpened:
        return FoldFeatureState.halfOpened;
    }
  }
}
