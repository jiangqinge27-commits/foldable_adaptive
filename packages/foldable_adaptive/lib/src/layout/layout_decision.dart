import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'window_size_class.dart';

/// Layout mode derived from the current window size class.
enum AdaptiveLayoutMode {
  /// Compact mode: a single active region is shown.
  compact,

  /// Medium mode: primary and secondary regions are shown together when both
  /// are declared.
  medium,

  /// Expanded mode: primary and secondary regions are shown together when both
  /// are declared.
  expanded,
}

/// Placement of navigation relative to the content.
enum NavigationPlacement {
  /// Navigation is placed below the content.
  bottom,

  /// Navigation is placed at the logical start edge.
  start,
}

/// Placement of an auxiliary panel.
enum PanelPlacement {
  /// Panel is placed below the content.
  bottom,

  /// Panel is placed at the side of the content.
  side,

  /// Panel is placed in the center of the content area.
  center,
}

/// Immutable layout facts produced by an [AdaptiveLayoutPolicy].
///
/// A decision contains only geometry and placement facts; it never contains
/// widgets, routes, business state, device categories, or hinge angles. All
/// rectangles are in logical pixels relative to the current application window.
@immutable
class LayoutDecision {
  /// Creates a layout decision.
  ///
  /// [regions], [gaps], and [avoidanceGuides] are defensively copied and made
  /// unmodifiable.
  LayoutDecision({
    required this.sizeClass,
    required this.mode,
    required this.navigationPlacement,
    required this.panelPlacement,
    required List<Rect> regions,
    this.regionsAreAuthoritative = true,
    List<Rect> gaps = const <Rect>[],
    List<Rect> avoidanceGuides = const <Rect>[],
  }) : regions = List<Rect>.unmodifiable(regions),
       gaps = List<Rect>.unmodifiable(gaps),
       avoidanceGuides = List<Rect>.unmodifiable(avoidanceGuides);

  /// Window size class that produced this decision.
  final WindowSizeClass sizeClass;

  /// Layout mode selected by the policy.
  final AdaptiveLayoutMode mode;

  /// Placement of navigation.
  final NavigationPlacement navigationPlacement;

  /// Placement of any auxiliary panel.
  final PanelPlacement panelPlacement;

  /// Usable regions selected for the current mode.
  ///
  /// All rectangles are in logical pixels relative to the current application
  /// window.
  final List<Rect> regions;

  /// Whether [regions] are authoritative placement geometry.
  ///
  /// Custom policies normally leave this at `true`. The default policy sets
  /// it to `false` for compact decisions derived only from caller-declared
  /// presentation slots, allowing a compact widget to use its full content
  /// rectangle while still selecting the requested active child.
  final bool regionsAreAuthoritative;

  /// Exact bounds of separating or fully occluding features. Content that must
  /// remain visible should be kept out of these rectangles.
  final List<Rect> gaps;

  /// Convenience accessor that returns the single gap when exactly one exists,
  /// otherwise `null`.
  Rect? get gap => gaps.length == 1 ? gaps.single : null;

  /// Bounds of features that should be avoided by important content but may be
  /// crossed by backgrounds.
  final List<Rect> avoidanceGuides;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LayoutDecision &&
          sizeClass == other.sizeClass &&
          mode == other.mode &&
          navigationPlacement == other.navigationPlacement &&
          panelPlacement == other.panelPlacement &&
          regionsAreAuthoritative == other.regionsAreAuthoritative &&
          listEquals(regions, other.regions) &&
          listEquals(gaps, other.gaps) &&
          listEquals(avoidanceGuides, other.avoidanceGuides);

  @override
  int get hashCode => Object.hashAll([
    sizeClass,
    mode,
    navigationPlacement,
    panelPlacement,
    regionsAreAuthoritative,
    ...regions,
    ...gaps,
    ...avoidanceGuides,
  ]);

  @override
  String toString() =>
      'LayoutDecision(sizeClass: $sizeClass, mode: $mode, '
      'navigationPlacement: $navigationPlacement, panelPlacement: $panelPlacement, '
      'regions: $regions, regionsAreAuthoritative: $regionsAreAuthoritative, '
      'gaps: $gaps, avoidanceGuides: $avoidanceGuides)';
}
