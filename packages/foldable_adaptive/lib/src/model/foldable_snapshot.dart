import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'fold_enums.dart';
import 'fold_feature.dart';
import 'foldable_capabilities.dart';

/// Immutable snapshot of foldable facts for the current window.
///
/// This is the fully merged snapshot produced by the package's native and
/// Flutter display-feature pipeline. All feature coordinates are in logical
/// pixels relative to the current application window. Unknown values are
/// represented by the corresponding `unknown` enums or empty collections
/// rather than exceptions.
@immutable
class FoldableSnapshot {
  /// Creates a snapshot.
  ///
  /// [windowSize] is in logical pixels. [features] is copied into an
  /// unmodifiable list.
  FoldableSnapshot({
    required this.windowSize,
    this.devicePixelRatio = 1.0,
    this.isFoldable = false,
    this.posture = FoldPosture.unknown,
    List<FoldFeature> features = const <FoldFeature>[],
    this.capabilities = const FoldableCapabilities(),
  }) : features = List<FoldFeature>.unmodifiable(features);

  /// Creates a safe responsive snapshot for an ordinary, non-foldable window.
  ///
  /// Use this factory when no native platform is available and no Flutter
  /// display features are present.
  factory FoldableSnapshot.fallback(
    Size windowSize, {
    double devicePixelRatio = 1.0,
  }) => FoldableSnapshot(
    windowSize: windowSize,
    devicePixelRatio: devicePixelRatio,
    isFoldable: false,
    posture: FoldPosture.unknown,
    features: const <FoldFeature>[],
    capabilities: const FoldableCapabilities(),
  );

  /// Current window size in logical pixels.
  final Size windowSize;

  /// Device pixel ratio of the window.
  ///
  /// This is descriptive; public feature coordinates are already in logical
  /// pixels and must not be scaled again.
  final double devicePixelRatio;

  /// Whether this window is on a foldable device.
  ///
  /// This is `true` only when the platform explicitly reports foldability or
  /// when a genuine fold/hinge feature exists.
  final bool isFoldable;

  /// Overall posture of the foldable device.
  ///
  /// [FoldPosture.unknown] means neither native nor Flutter sources reported a
  /// known posture.
  final FoldPosture posture;

  /// Normalized fold features for the current window.
  ///
  /// All rectangles are in logical pixels relative to the current application
  /// window. Invalid, inverted, or fully out-of-window rectangles have already
  /// been discarded.
  final List<FoldFeature> features;

  /// Capabilities that describe which facts are available.
  final FoldableCapabilities capabilities;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FoldableSnapshot &&
          windowSize == other.windowSize &&
          devicePixelRatio == other.devicePixelRatio &&
          isFoldable == other.isFoldable &&
          posture == other.posture &&
          listEquals(features, other.features) &&
          capabilities == other.capabilities;

  @override
  int get hashCode => Object.hashAll([
    windowSize,
    devicePixelRatio,
    isFoldable,
    posture,
    capabilities,
    ...features,
  ]);

  @override
  String toString() =>
      'FoldableSnapshot(windowSize: $windowSize, devicePixelRatio: $devicePixelRatio, '
      'isFoldable: $isFoldable, posture: $posture, features: $features, '
      'capabilities: $capabilities)';
}
