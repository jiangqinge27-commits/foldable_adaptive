import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'fold_enums.dart';

/// Immutable fact about a single fold feature, such as a crease or hinge.
///
/// All coordinates in [bounds] are in logical pixels relative to the current
/// application window. The source is recorded in [source] so callers can reason
/// about whether the feature came from native APIs or Flutter display features.
@immutable
class FoldFeature {
  /// Creates a fold feature.
  ///
  /// [bounds] must be in logical pixels relative to the current application
  /// window. Unknown axis, state, or occlusion should be represented by the
  /// corresponding [FoldAxis.unknown], [FoldFeatureState.unknown], or
  /// [FoldOcclusion.unknown] values.
  const FoldFeature({
    required this.bounds,
    this.axis = FoldAxis.unknown,
    this.state = FoldFeatureState.unknown,
    this.occlusion = FoldOcclusion.unknown,
    this.isSeparating = false,
    this.source = FoldDataSource.native,
  });

  /// Bounds of the feature in logical pixels, clipped to the current window.
  final Rect bounds;

  /// Direction the fold line runs.
  final FoldAxis axis;

  /// Physical state at this feature.
  final FoldFeatureState state;

  /// Occlusion mode at this feature.
  final FoldOcclusion occlusion;

  /// Whether content should be laid out as if the feature separates regions.
  final bool isSeparating;

  /// Source that produced this feature.
  final FoldDataSource source;

  /// Returns a copy of this feature with the given fields replaced.
  FoldFeature copyWith({
    Rect? bounds,
    FoldAxis? axis,
    FoldFeatureState? state,
    FoldOcclusion? occlusion,
    bool? isSeparating,
    FoldDataSource? source,
  }) => FoldFeature(
    bounds: bounds ?? this.bounds,
    axis: axis ?? this.axis,
    state: state ?? this.state,
    occlusion: occlusion ?? this.occlusion,
    isSeparating: isSeparating ?? this.isSeparating,
    source: source ?? this.source,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FoldFeature &&
          bounds == other.bounds &&
          axis == other.axis &&
          state == other.state &&
          occlusion == other.occlusion &&
          isSeparating == other.isSeparating &&
          source == other.source;

  @override
  int get hashCode =>
      Object.hash(bounds, axis, state, occlusion, isSeparating, source);

  @override
  String toString() =>
      'FoldFeature(bounds: $bounds, axis: $axis, state: $state, '
      'occlusion: $occlusion, isSeparating: $isSeparating, source: $source)';
}
