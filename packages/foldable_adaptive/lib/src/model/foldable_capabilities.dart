import 'package:flutter/foundation.dart';

/// Immutable description of which foldable facts are available for the current
/// window.
///
/// This is the union of native platform capabilities and fallback capabilities
/// inferred from Flutter [DisplayFeature] data. A capability is `true` when
/// either the native platform reports it or when Flutter display features make
/// the fact knowable without native support.
@immutable
class FoldableCapabilities {
  /// Creates a capability description.
  ///
  /// Every flag defaults to `false` (fact unavailable).
  const FoldableCapabilities({
    this.foldability = false,
    this.posture = false,
    this.featureBounds = false,
    this.occlusion = false,
    this.separation = false,
    this.liveUpdates = false,
  });

  /// Whether the device can report whether it is foldable at all.
  final bool foldability;

  /// Whether fold posture is reported.
  final bool posture;

  /// Whether fold feature bounds are reported.
  final bool featureBounds;

  /// Whether fold occlusion mode is reported.
  final bool occlusion;

  /// Whether separating fold behavior is reported.
  final bool separation;

  /// Whether live posture/bounds updates are available.
  final bool liveUpdates;

  /// Returns a copy of these capabilities with the given fields replaced.
  FoldableCapabilities copyWith({
    bool? foldability,
    bool? posture,
    bool? featureBounds,
    bool? occlusion,
    bool? separation,
    bool? liveUpdates,
  }) => FoldableCapabilities(
    foldability: foldability ?? this.foldability,
    posture: posture ?? this.posture,
    featureBounds: featureBounds ?? this.featureBounds,
    occlusion: occlusion ?? this.occlusion,
    separation: separation ?? this.separation,
    liveUpdates: liveUpdates ?? this.liveUpdates,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FoldableCapabilities &&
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
      'FoldableCapabilities(foldability: $foldability, posture: $posture, '
      'featureBounds: $featureBounds, occlusion: $occlusion, '
      'separation: $separation, liveUpdates: $liveUpdates)';
}
