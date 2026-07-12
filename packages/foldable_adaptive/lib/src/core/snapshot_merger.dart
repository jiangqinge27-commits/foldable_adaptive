import 'dart:ui';

import 'package:foldable_adaptive_platform_interface/foldable_adaptive_platform_interface.dart';

import '../model/fold_enums.dart';
import '../model/fold_feature.dart';
import '../model/foldable_capabilities.dart';
import '../model/foldable_snapshot.dart';
import 'feature_normalizer.dart';

/// Merges native platform facts and Flutter display features into a single
/// authoritative [FoldableSnapshot] for the current window.
///
/// Native facts always have priority. Flutter display features are only used
/// to fill unknown or missing values, and are never allowed to override a
/// known native value.
class SnapshotMerger {
  const SnapshotMerger._();

  /// Logical pixel tolerance used when deciding whether two fold features
  /// describe the same physical geometry.
  static const double geometryTolerance = 1.0;

  /// Merges platform and Flutter display-feature facts into a
  /// [FoldableSnapshot].
  ///
  /// [windowSize] and [devicePixelRatio] describe the current Flutter window.
  /// [platformSnapshot] is the latest native snapshot. [displayFeatures] is the
  /// current [MediaQuery.displayFeatures] list. [liveUpdates] is `true` when the
  /// caller is subscribed to a live platform stream.
  ///
  /// The returned snapshot is fully normalized: all feature bounds are clipped
  /// to [windowSize] and tagged with their source, and unknown values are
  /// represented by the corresponding `unknown` enum values.
  static FoldableSnapshot merge({
    required Size windowSize,
    required double devicePixelRatio,
    required PlatformFoldableSnapshot platformSnapshot,
    required List<DisplayFeature> displayFeatures,
    required bool liveUpdates,
  }) {
    final nativeFeatures =
        platformSnapshot.available &&
            platformSnapshot.capabilities.featureBounds
        ? _maskNativeFeatureStates(
            FeatureNormalizer.normalizePlatformFeatures(
              platformSnapshot.features,
              windowSize,
            ),
            platformSnapshot.capabilities,
          )
        : const <FoldFeature>[];
    final flutterFeatures = FeatureNormalizer.normalizeDisplayFeatures(
      displayFeatures,
      windowSize,
    );

    final mergedFeatures = _mergeFeatures(
      nativeFeatures: nativeFeatures,
      flutterFeatures: flutterFeatures,
      nativeSeparationCapable: platformSnapshot.capabilities.separation,
    );

    final nativeCaps = platformSnapshot.available
        ? _mapCapabilities(platformSnapshot.capabilities)
        : const FoldableCapabilities();
    final flutterCaps = _flutterCapabilities(flutterFeatures);
    final capabilities = _unionCapabilities(
      nativeCaps,
      flutterCaps,
      liveUpdates: liveUpdates,
    );

    final nativePosture =
        platformSnapshot.available &&
            platformSnapshot.capabilities.posture &&
            platformSnapshot.posture != PlatformFoldPosture.unknown
        ? _mapPosture(platformSnapshot.posture)
        : FoldPosture.unknown;

    final flutterPosture = _strongestFlutterPosture(flutterFeatures);
    final posture = nativePosture != FoldPosture.unknown
        ? nativePosture
        : flutterPosture;

    final bool isFoldable;
    if (!platformSnapshot.available) {
      isFoldable = mergedFeatures.isNotEmpty;
    } else if (platformSnapshot.capabilities.foldability) {
      isFoldable = platformSnapshot.isFoldable;
    } else {
      isFoldable = mergedFeatures.isNotEmpty;
    }

    return FoldableSnapshot(
      windowSize: windowSize,
      devicePixelRatio: devicePixelRatio,
      isFoldable: isFoldable,
      posture: posture,
      features: List<FoldFeature>.unmodifiable(mergedFeatures),
      capabilities: capabilities,
    );
  }

  static List<FoldFeature> _maskNativeFeatureStates(
    List<FoldFeature> features,
    PlatformFoldableCapabilities capabilities,
  ) {
    return features
        .map(
          (feature) => feature.copyWith(
            state: capabilities.posture
                ? feature.state
                : FoldFeatureState.unknown,
            occlusion: capabilities.occlusion
                ? feature.occlusion
                : FoldOcclusion.unknown,
            isSeparating: capabilities.separation
                ? feature.isSeparating
                : false,
          ),
        )
        .toList();
  }

  static List<FoldFeature> _mergeFeatures({
    required List<FoldFeature> nativeFeatures,
    required List<FoldFeature> flutterFeatures,
    required bool nativeSeparationCapable,
  }) {
    final merged = List<FoldFeature>.of(nativeFeatures);
    final usedNativeIndices = <int>{};

    for (final flutter in flutterFeatures) {
      var bestIndex = -1;
      double? bestDistance;

      for (var i = 0; i < merged.length; i++) {
        if (usedNativeIndices.contains(i)) continue;
        final native = merged[i];
        if (!_featuresMatch(native, flutter)) continue;
        final distance = _featureCenterDistance(native, flutter);
        if (bestDistance == null || distance < bestDistance) {
          bestDistance = distance;
          bestIndex = i;
        }
      }

      if (bestIndex == -1) {
        merged.add(flutter);
      } else {
        usedNativeIndices.add(bestIndex);
        final native = merged[bestIndex];
        merged[bestIndex] = _combineFeatures(
          native: native,
          flutter: flutter,
          nativeSeparationCapable: nativeSeparationCapable,
        );
      }
    }

    return merged;
  }

  static FoldFeature _combineFeatures({
    required FoldFeature native,
    required FoldFeature flutter,
    required bool nativeSeparationCapable,
  }) {
    return native.copyWith(
      axis: native.axis != FoldAxis.unknown ? native.axis : flutter.axis,
      state: native.state != FoldFeatureState.unknown
          ? native.state
          : flutter.state,
      occlusion: native.occlusion != FoldOcclusion.unknown
          ? native.occlusion
          : flutter.occlusion,
      isSeparating: nativeSeparationCapable
          ? native.isSeparating
          : flutter.isSeparating,
    );
  }

  static bool _featuresMatch(FoldFeature a, FoldFeature b) {
    final axis = _matchingAxis(a, b);
    if (axis == null) return false;
    return _geometryEquivalent(a.bounds, b.bounds, axis);
  }

  static FoldAxis? _matchingAxis(FoldFeature a, FoldFeature b) {
    if (a.axis != FoldAxis.unknown && b.axis != FoldAxis.unknown) {
      return a.axis == b.axis ? a.axis : null;
    }
    if (a.axis != FoldAxis.unknown) return a.axis;
    if (b.axis != FoldAxis.unknown) return b.axis;
    return FoldAxis.unknown;
  }

  static bool _geometryEquivalent(Rect a, Rect b, FoldAxis axis) {
    if (axis == FoldAxis.unknown) {
      return _withinTolerance(a.left, b.left) &&
          _withinTolerance(a.top, b.top) &&
          _withinTolerance(a.right, b.right) &&
          _withinTolerance(a.bottom, b.bottom);
    }
    if (axis == FoldAxis.vertical) {
      return _withinTolerance(a.center.dx, b.center.dx) &&
          _withinTolerance(a.top, b.top) &&
          _withinTolerance(a.bottom, b.bottom);
    }
    // FoldAxis.horizontal
    return _withinTolerance(a.center.dy, b.center.dy) &&
        _withinTolerance(a.left, b.left) &&
        _withinTolerance(a.right, b.right);
  }

  static bool _withinTolerance(double a, double b) {
    return (a - b).abs() <= geometryTolerance;
  }

  static double _featureCenterDistance(FoldFeature a, FoldFeature b) {
    return (a.bounds.center - b.bounds.center).distance;
  }

  static FoldableCapabilities _mapCapabilities(
    PlatformFoldableCapabilities capabilities,
  ) {
    return FoldableCapabilities(
      foldability: capabilities.foldability,
      posture: capabilities.posture,
      featureBounds: capabilities.featureBounds,
      occlusion: capabilities.occlusion,
      separation: capabilities.separation,
      liveUpdates: capabilities.liveUpdates,
    );
  }

  static FoldableCapabilities _flutterCapabilities(List<FoldFeature> features) {
    final hasFeatures = features.isNotEmpty;
    final hasKnownPosture = features.any(
      (f) => f.state != FoldFeatureState.unknown,
    );
    final hasKnownOcclusion = features.any(
      (f) => f.occlusion != FoldOcclusion.unknown,
    );
    final hasSeparation = features.any(
      (f) =>
          f.occlusion == FoldOcclusion.full ||
          f.state == FoldFeatureState.flat ||
          f.state == FoldFeatureState.halfOpened,
    );

    return FoldableCapabilities(
      foldability: hasFeatures,
      posture: hasKnownPosture,
      featureBounds: hasFeatures,
      occlusion: hasKnownOcclusion,
      separation: hasSeparation,
      liveUpdates: false,
    );
  }

  static FoldableCapabilities _unionCapabilities(
    FoldableCapabilities native,
    FoldableCapabilities flutter, {
    required bool liveUpdates,
  }) {
    return FoldableCapabilities(
      foldability: native.foldability || flutter.foldability,
      posture: native.posture || flutter.posture,
      featureBounds: native.featureBounds || flutter.featureBounds,
      occlusion: native.occlusion || flutter.occlusion,
      separation: native.separation || flutter.separation,
      liveUpdates: native.liveUpdates || flutter.liveUpdates || liveUpdates,
    );
  }

  static FoldPosture _mapPosture(PlatformFoldPosture posture) {
    switch (posture) {
      case PlatformFoldPosture.unknown:
        return FoldPosture.unknown;
      case PlatformFoldPosture.folded:
        return FoldPosture.folded;
      case PlatformFoldPosture.halfOpened:
        return FoldPosture.halfOpened;
      case PlatformFoldPosture.flat:
        return FoldPosture.flat;
    }
  }

  static FoldPosture _strongestFlutterPosture(List<FoldFeature> features) {
    var result = FoldPosture.unknown;
    for (final feature in features) {
      switch (feature.state) {
        case FoldFeatureState.halfOpened:
          return FoldPosture.halfOpened;
        case FoldFeatureState.flat:
          result = FoldPosture.flat;
        case FoldFeatureState.unknown:
        case FoldFeatureState.folded:
          break;
      }
    }
    return result;
  }
}
