import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'platform_enums.dart';

/// A single fold feature reported by the native platform.
///
/// All bounds are in logical pixels relative to the current application window.
/// The native implementation (Android or HarmonyOS) is responsible for this
/// conversion before encoding the channel payload; Dart must not scale these
/// values again.
@immutable
class PlatformFoldFeature {
  /// Creates a platform fold feature.
  ///
  /// [bounds] must be in logical pixels relative to the current application
  /// window.
  const PlatformFoldFeature({
    required this.bounds,
    this.axis = PlatformFoldAxis.unknown,
    this.state = PlatformFoldFeatureState.unknown,
    this.occlusion = PlatformFoldOcclusion.unknown,
    this.isSeparating = false,
  });

  /// Parses a feature from the version-1 channel payload.
  ///
  /// Returns `null` when required bounds fields are missing or non-finite. This
  /// lets malformed feature entries be dropped individually without making the
  /// whole snapshot unavailable.
  static PlatformFoldFeature? fromMap(Map<Object?, Object?>? map) {
    if (map == null) return null;

    double? readFiniteDouble(String key) {
      final value = map[key];
      if (value is num) {
        final d = value.toDouble();
        if (d.isFinite) return d;
      }
      return null;
    }

    double? readNonNegativeFiniteDouble(String key) {
      final value = map[key];
      if (value is num) {
        final d = value.toDouble();
        if (d.isFinite && d >= 0) return d;
      }
      return null;
    }

    final left = readFiniteDouble('left');
    final top = readFiniteDouble('top');
    final width = readNonNegativeFiniteDouble('width');
    final height = readNonNegativeFiniteDouble('height');
    if (left == null || top == null || width == null || height == null) {
      return null;
    }

    bool readBool(String key) {
      final value = map[key];
      return value is bool ? value : false;
    }

    return PlatformFoldFeature(
      bounds: Rect.fromLTWH(left, top, width, height),
      axis: PlatformFoldAxis.parse(map['axis']),
      state: PlatformFoldFeatureState.parse(map['state']),
      occlusion: PlatformFoldOcclusion.parse(map['occlusion']),
      isSeparating: readBool('isSeparating'),
    );
  }

  /// Bounds of the feature in logical pixels relative to the current
  /// application window.
  final Rect bounds;

  /// Direction the fold line runs.
  final PlatformFoldAxis axis;

  /// Physical state at this feature.
  final PlatformFoldFeatureState state;

  /// Occlusion mode at this feature.
  final PlatformFoldOcclusion occlusion;

  /// Whether content should be laid out as if the feature separates regions.
  final bool isSeparating;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlatformFoldFeature &&
          runtimeType == other.runtimeType &&
          bounds == other.bounds &&
          axis == other.axis &&
          state == other.state &&
          occlusion == other.occlusion &&
          isSeparating == other.isSeparating;

  @override
  int get hashCode => Object.hash(bounds, axis, state, occlusion, isSeparating);

  @override
  String toString() =>
      'PlatformFoldFeature(bounds: $bounds, axis: $axis, state: $state, '
      'occlusion: $occlusion, isSeparating: $isSeparating)';
}
