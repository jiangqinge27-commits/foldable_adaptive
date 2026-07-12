import 'package:flutter/foundation.dart';

/// Immutable description of which foldable facts the native platform can report
/// for the current window.
///
/// A capability is `true` when the native implementation explicitly supports
/// the corresponding fact. Unsupported facts stay `false`; the Dart merger will
/// then treat the corresponding posture, bounds, occlusion, or separation as
/// unknown and may fill them from Flutter display features instead.
@immutable
class PlatformFoldableCapabilities {
  /// Creates a capability description.
  ///
  /// Every flag defaults to `false` (unknown/unsupported).
  const PlatformFoldableCapabilities({
    this.foldability = false,
    this.posture = false,
    this.featureBounds = false,
    this.occlusion = false,
    this.separation = false,
    this.liveUpdates = false,
  });

  /// Parses capabilities from the version-1 channel payload.
  ///
  /// Missing or malformed capability maps are treated as completely
  /// unsupported. Unknown keys are ignored.
  factory PlatformFoldableCapabilities.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const PlatformFoldableCapabilities();
    bool readBool(String key) {
      final value = map[key];
      return value is bool ? value : false;
    }

    return PlatformFoldableCapabilities(
      foldability: readBool('foldability'),
      posture: readBool('posture'),
      featureBounds: readBool('featureBounds'),
      occlusion: readBool('occlusion'),
      separation: readBool('separation'),
      liveUpdates: readBool('liveUpdates'),
    );
  }

  /// Whether the platform can report whether the device is foldable at all.
  final bool foldability;

  /// Whether the platform can report fold posture.
  final bool posture;

  /// Whether the platform can report fold feature bounds.
  final bool featureBounds;

  /// Whether the platform can report fold occlusion mode.
  final bool occlusion;

  /// Whether the platform can report separating fold behavior.
  final bool separation;

  /// Whether the platform can provide live posture/bounds updates.
  final bool liveUpdates;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlatformFoldableCapabilities &&
          runtimeType == other.runtimeType &&
          foldability == other.foldability &&
          posture == other.posture &&
          featureBounds == other.featureBounds &&
          occlusion == other.occlusion &&
          separation == other.separation &&
          liveUpdates == other.liveUpdates;

  @override
  int get hashCode => Object.hash(
    foldability,
    posture,
    featureBounds,
    occlusion,
    separation,
    liveUpdates,
  );

  @override
  String toString() =>
      'PlatformFoldableCapabilities(foldability: $foldability, posture: $posture, '
      'featureBounds: $featureBounds, occlusion: $occlusion, separation: $separation, '
      'liveUpdates: $liveUpdates)';
}
