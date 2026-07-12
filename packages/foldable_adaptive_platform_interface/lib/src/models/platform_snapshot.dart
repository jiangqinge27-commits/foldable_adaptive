import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'platform_capabilities.dart';
import 'platform_enums.dart';
import 'platform_feature.dart';

/// Immutable snapshot of foldable facts reported by the native platform for the
/// current application window.
///
/// Every number in the version-1 channel payload is already a logical pixel
/// relative to the current application window. Unsupported or malformed
/// payloads decode to [PlatformFoldableSnapshot.unavailable], which signals a
/// safe capability downgrade to the Dart merger.
@immutable
class PlatformFoldableSnapshot {
  const PlatformFoldableSnapshot._({
    required this.schemaVersion,
    required this.available,
    required this.isFoldable,
    required this.posture,
    required this.windowSize,
    required this.devicePixelRatio,
    required this.capabilities,
    required this.features,
  });

  /// An unavailable snapshot used when the platform plugin is missing, the
  /// payload is malformed, or the schema version is unsupported.
  ///
  /// The Dart merger treats this as a capability downgrade and falls back to
  /// Flutter display features and responsive width classes.
  const PlatformFoldableSnapshot.unavailable()
    : schemaVersion = 0,
      available = false,
      isFoldable = false,
      posture = PlatformFoldPosture.unknown,
      windowSize = Size.zero,
      devicePixelRatio = 1.0,
      capabilities = const PlatformFoldableCapabilities(),
      features = const <PlatformFoldFeature>[];

  /// Parses a snapshot from the version-1 channel payload.
  ///
  /// Returns [PlatformFoldableSnapshot.unavailable] when the payload is null,
  /// has an unsupported schema version, or is missing required fields.
  /// Malformed individual feature entries are dropped rather than failing the
  /// whole snapshot.
  factory PlatformFoldableSnapshot.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const PlatformFoldableSnapshot.unavailable();

    final schemaVersion = map['schemaVersion'];
    if (schemaVersion is! int || schemaVersion != 1) {
      return const PlatformFoldableSnapshot.unavailable();
    }

    final available = map['available'];
    final isFoldable = map['isFoldable'];
    if (available is! bool || isFoldable is! bool) {
      return const PlatformFoldableSnapshot.unavailable();
    }

    double? readWindowDimension(String key) {
      if (!map.containsKey(key)) return 0.0;
      final value = map[key];
      if (value is num) {
        final d = value.toDouble();
        if (d.isFinite && d >= 0) return d;
      }
      return null;
    }

    final windowWidth = readWindowDimension('windowWidth');
    final windowHeight = readWindowDimension('windowHeight');
    if (windowWidth == null || windowHeight == null) {
      return const PlatformFoldableSnapshot.unavailable();
    }

    double devicePixelRatio;
    final dprValue = map['devicePixelRatio'];
    if (dprValue is num) {
      final d = dprValue.toDouble();
      devicePixelRatio = d.isFinite && d > 0 ? d : 1.0;
    } else {
      devicePixelRatio = 1.0;
    }

    final posture = PlatformFoldPosture.parse(map['posture']);
    final capabilities = PlatformFoldableCapabilities.fromMap(
      _asMap(map['capabilities']),
    );

    final features = _parseFeatures(map['features']);

    return PlatformFoldableSnapshot._(
      schemaVersion: schemaVersion,
      available: available,
      isFoldable: isFoldable,
      posture: posture,
      windowSize: Size(windowWidth, windowHeight),
      devicePixelRatio: devicePixelRatio,
      capabilities: capabilities,
      features: features,
    );
  }

  /// Schema version of the channel payload that produced this snapshot.
  final int schemaVersion;

  /// Whether a native implementation responded successfully.
  ///
  /// When `false`, all other fields except [windowSize] and
  /// [devicePixelRatio] are fallback values and the Dart layer should rely on
  /// Flutter display features instead.
  final bool available;

  /// Whether the native platform reports that this window is on a foldable
  /// device.
  ///
  /// This value is only meaningful when [available] and
  /// [PlatformFoldableCapabilities.foldability] are both `true`.
  final bool isFoldable;

  /// Overall fold posture reported by the native platform.
  ///
  /// This value is only meaningful when [available] and
  /// [PlatformFoldableCapabilities.posture] are both `true`.
  final PlatformFoldPosture posture;

  /// Window size reported by the native platform, in logical pixels.
  final Size windowSize;

  /// Device pixel ratio reported by the native platform.
  ///
  /// This is descriptive; the Dart merger uses it only for consistency checks
  /// because all channel coordinates are already in logical pixels.
  final double devicePixelRatio;

  /// Capabilities describing which facts are available from the native
  /// platform.
  final PlatformFoldableCapabilities capabilities;

  /// Fold features reported by the native platform.
  ///
  /// All rectangles are in logical pixels relative to the current application
  /// window.
  final List<PlatformFoldFeature> features;

  static Map<Object?, Object?>? _asMap(Object? value) {
    if (value is Map<Object?, Object?>) return value;
    return null;
  }

  static List<PlatformFoldFeature> _parseFeatures(Object? value) {
    if (value is! List<Object?>) {
      return List<PlatformFoldFeature>.unmodifiable(<PlatformFoldFeature>[]);
    }

    final parsed = <PlatformFoldFeature>[];
    for (final item in value) {
      if (item is Map<Object?, Object?>) {
        final feature = PlatformFoldFeature.fromMap(item);
        if (feature != null) {
          parsed.add(feature);
        }
      }
    }
    return List<PlatformFoldFeature>.unmodifiable(parsed);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlatformFoldableSnapshot &&
          runtimeType == other.runtimeType &&
          schemaVersion == other.schemaVersion &&
          available == other.available &&
          isFoldable == other.isFoldable &&
          posture == other.posture &&
          windowSize == other.windowSize &&
          devicePixelRatio == other.devicePixelRatio &&
          capabilities == other.capabilities &&
          listEquals(features, other.features);

  @override
  int get hashCode => Object.hashAll([
    schemaVersion,
    available,
    isFoldable,
    posture,
    windowSize,
    devicePixelRatio,
    capabilities,
    ...features,
  ]);

  @override
  String toString() =>
      'PlatformFoldableSnapshot(schemaVersion: $schemaVersion, available: $available, '
      'isFoldable: $isFoldable, posture: $posture, windowSize: $windowSize, '
      'devicePixelRatio: $devicePixelRatio, capabilities: $capabilities, features: $features)';
}
