import 'package:flutter/rendering.dart';

import '../model/foldable_snapshot.dart';
import 'adaptive_layout_policy.dart';
import 'foldable_region_calculator.dart';
import 'layout_decision.dart';
import 'window_size_class.dart';

/// Default [AdaptiveLayoutPolicy] based on current window width and foldable
/// features.
///
/// Breakpoints and placements can be overridden via the constructor. The policy
/// is a pure function and produces no widgets or routes. All rectangles in the
/// returned [LayoutDecision] are in logical pixels relative to the current
/// application window.
class DefaultAdaptiveLayoutPolicy extends AdaptiveLayoutPolicy {
  /// Creates the default policy.
  ///
  /// [compactBreakpoint] and [mediumBreakpoint] must be finite, positive, and
  /// ordered. [regionCalculator] is used to derive usable regions from fold
  /// features.
  const DefaultAdaptiveLayoutPolicy({
    this.compactBreakpoint = 600.0,
    this.mediumBreakpoint = 840.0,
    this.navigationPlacement,
    this.panelPlacement,
    this.regionCalculator = const FoldableRegionCalculator(),
  });

  /// Width at which the window leaves the compact size class.
  final double compactBreakpoint;

  /// Width at which the window leaves the medium size class.
  final double mediumBreakpoint;

  /// Optional override for navigation placement.
  ///
  /// When `null`, navigation is placed at the bottom below [mediumBreakpoint]
  /// and at the logical start edge at or above it.
  final NavigationPlacement? navigationPlacement;

  /// Optional override for panel placement.
  ///
  /// When `null`, panels use [PanelPlacement.bottom] in compact windows,
  /// [PanelPlacement.side] in medium windows, and [PanelPlacement.center] in
  /// expanded windows.
  final PanelPlacement? panelPlacement;

  /// Calculator used to derive usable regions, gaps, and avoidance guides from
  /// fold features.
  final FoldableRegionCalculator regionCalculator;

  @override
  LayoutDecision decide({
    required BoxConstraints constraints,
    required FoldableSnapshot snapshot,
    required List<Rect> declaredRegions,
    required int activeCompactRegion,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    _validateBreakpoints();
    final width = _effectiveWidth(constraints, snapshot);

    final sizeClass = _sizeClassFromWidth(width);
    final mode = _modeFromSizeClass(sizeClass);

    final navPlacement =
        navigationPlacement ?? _defaultNavigationPlacement(width);
    final panelPlacement =
        this.panelPlacement ?? _defaultPanelPlacement(sizeClass);

    final geometry = regionCalculator.calculate(
      windowSize: snapshot.windowSize,
      features: snapshot.features,
      textDirection: textDirection,
    );

    final windowRect = Rect.fromLTWH(
      0,
      0,
      snapshot.windowSize.width,
      snapshot.windowSize.height,
    );
    final hasAuthoritativeGeometry =
        geometry.gaps.isNotEmpty ||
        geometry.regions.length >= 2 ||
        (geometry.regions.length == 1 && geometry.regions.single != windowRect);
    final sourceRegions = hasAuthoritativeGeometry
        ? geometry.regions
        : _orderRegions(declaredRegions, textDirection);

    final regions = _selectRegions(
      sourceRegions: sourceRegions,
      declaredCount: declaredRegions.length,
      sizeClass: sizeClass,
      activeCompactRegion: activeCompactRegion,
    );

    return LayoutDecision(
      sizeClass: sizeClass,
      mode: mode,
      navigationPlacement: navPlacement,
      panelPlacement: panelPlacement,
      regions: regions,
      regionsAreAuthoritative:
          sizeClass != WindowSizeClass.compact || hasAuthoritativeGeometry,
      gaps: geometry.gaps,
      avoidanceGuides: geometry.avoidanceGuides,
    );
  }

  void _validateBreakpoints() {
    if (!compactBreakpoint.isFinite ||
        !mediumBreakpoint.isFinite ||
        compactBreakpoint <= 0 ||
        mediumBreakpoint <= compactBreakpoint) {
      throw ArgumentError(
        'Breakpoints must be finite, positive, and ordered: '
        '0 < compactBreakpoint ($compactBreakpoint) < mediumBreakpoint ($mediumBreakpoint)',
      );
    }
  }

  double _effectiveWidth(
    BoxConstraints constraints,
    FoldableSnapshot snapshot,
  ) {
    final maxWidth = constraints.maxWidth;
    if (constraints.hasBoundedWidth && maxWidth.isFinite && maxWidth >= 0) {
      return maxWidth;
    }
    final windowWidth = snapshot.windowSize.width;
    if (windowWidth.isFinite && windowWidth >= 0) {
      return windowWidth;
    }
    return 0;
  }

  WindowSizeClass _sizeClassFromWidth(double width) {
    if (width < compactBreakpoint) return WindowSizeClass.compact;
    if (width < mediumBreakpoint) return WindowSizeClass.medium;
    return WindowSizeClass.expanded;
  }

  static AdaptiveLayoutMode _modeFromSizeClass(WindowSizeClass sizeClass) {
    switch (sizeClass) {
      case WindowSizeClass.compact:
        return AdaptiveLayoutMode.compact;
      case WindowSizeClass.medium:
        return AdaptiveLayoutMode.medium;
      case WindowSizeClass.expanded:
        return AdaptiveLayoutMode.expanded;
    }
  }

  NavigationPlacement _defaultNavigationPlacement(double width) =>
      width >= mediumBreakpoint
      ? NavigationPlacement.start
      : NavigationPlacement.bottom;

  static PanelPlacement _defaultPanelPlacement(WindowSizeClass sizeClass) {
    switch (sizeClass) {
      case WindowSizeClass.compact:
        return PanelPlacement.bottom;
      case WindowSizeClass.medium:
        return PanelPlacement.side;
      case WindowSizeClass.expanded:
        return PanelPlacement.center;
    }
  }

  List<Rect> _selectRegions({
    required List<Rect> sourceRegions,
    required int declaredCount,
    required WindowSizeClass sizeClass,
    required int activeCompactRegion,
  }) {
    if (declaredCount == 0 || sourceRegions.isEmpty) return const <Rect>[];
    if (sizeClass == WindowSizeClass.compact || declaredCount <= 1) {
      final index = activeCompactRegion.clamp(0, sourceRegions.length - 1);
      return <Rect>[sourceRegions[index]];
    }
    return sourceRegions.take(2).toList();
  }

  static List<Rect> _orderRegions(
    List<Rect> regions,
    TextDirection textDirection,
  ) {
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
}
