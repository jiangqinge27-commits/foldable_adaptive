import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../layout/adaptive_layout_policy.dart';
import '../layout/default_adaptive_layout_policy.dart';
import '../layout/layout_decision.dart';
import '../model/foldable_snapshot.dart';
import '_adaptive_shell.dart';
import 'foldable_scope.dart';

/// Signature for [AdaptiveRegionLayout.builder].
///
/// [primary], [secondary], and [navigation] are wrapped in stable
/// [KeyedSubtree] widgets so custom builders can keep identities stable.
typedef AdaptiveRegionLayoutBuilder =
    Widget Function(
      BuildContext context,
      LayoutDecision decision,
      Widget primary,
      Widget? secondary,
      Widget? navigation,
    );

/// Lays out primary, optional secondary, and optional caller-provided
/// navigation according to the current window size class and foldable regions.
///
/// The widget never mutates [activeRegion] or any application state. It keeps
/// inactive compact children mounted offstage so state is preserved across
/// layout mode changes.
class AdaptiveRegionLayout extends StatelessWidget {
  /// Creates an adaptive region layout.
  ///
  /// [activeRegion] selects which child is visible in compact mode: 0 for
  /// [primary], 1 for [secondary]. Out-of-range values fall back to 0.
  /// [policy] defaults to [DefaultAdaptiveLayoutPolicy]. [builder] is optional;
  /// when omitted, a default multi-child layout is used.
  const AdaptiveRegionLayout({
    super.key,
    required this.primary,
    this.secondary,
    this.navigation,
    this.activeRegion = 0,
    this.policy,
    this.builder,
    this.snapshot,
  });

  /// Primary content. Always required.
  final Widget primary;

  /// Optional secondary content.
  final Widget? secondary;

  /// Optional caller-provided navigation widget.
  final Widget? navigation;

  /// Index selecting the visible compact child: 0 for [primary], 1 for
  /// [secondary].
  final int activeRegion;

  /// Optional layout policy. Defaults to [DefaultAdaptiveLayoutPolicy].
  ///
  /// Use this to replace the default width/fold decisions with a custom
  /// implementation. See `doc/custom-policy.md`.
  final AdaptiveLayoutPolicy? policy;

  /// Optional custom builder. Receives the layout decision and stable keyed
  /// wrappers for [primary], [secondary], and [navigation].
  final AdaptiveRegionLayoutBuilder? builder;

  /// Optional explicit snapshot. When omitted, the nearest [FoldableScope] is
  /// used, falling back to a responsive snapshot derived from local
  /// constraints.
  final FoldableSnapshot? snapshot;

  static const _primaryKey = ValueKey('foldable_adaptive.region.primary');
  static const _secondaryKey = ValueKey('foldable_adaptive.region.secondary');
  static const _navigationKey = ValueKey('foldable_adaptive.region.navigation');

  static const _primaryLayoutId = ValueKey(
    'foldable_adaptive.region.layout.primary',
  );
  static const _secondaryLayoutId = ValueKey(
    'foldable_adaptive.region.layout.secondary',
  );
  static const _navigationLayoutId = ValueKey(
    'foldable_adaptive.region.layout.navigation',
  );

  @override
  Widget build(BuildContext context) {
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    return LayoutBuilder(
      builder: (context, outerConstraints) {
        final snapshot = _effectiveSnapshot(context, outerConstraints);
        final decision = _decide(outerConstraints, snapshot, textDirection);

        final primaryWrapped = KeyedSubtree(key: _primaryKey, child: primary);
        final secondaryWrapped = secondary != null
            ? KeyedSubtree(key: _secondaryKey, child: secondary!)
            : null;
        final navigationWrapped = navigation != null
            ? KeyedSubtree(key: _navigationKey, child: navigation!)
            : null;

        final maxIndex = secondary != null ? 1 : 0;
        final effectiveActive = (activeRegion < 0 || activeRegion > maxIndex)
            ? 0
            : activeRegion;

        final isCompactMode = decision.mode == AdaptiveLayoutMode.compact;
        final primaryOffstage =
            isCompactMode && secondary != null && effectiveActive != 0;
        final secondaryOffstage =
            secondary != null &&
            ((isCompactMode && effectiveActive != 1) ||
                (!isCompactMode && decision.regions.length < 2));

        if (builder != null) {
          return builder!(
            context,
            decision,
            primaryWrapped,
            secondaryWrapped,
            navigationWrapped,
          );
        }

        final children = <Widget>[
          LayoutId(
            id: _primaryLayoutId,
            child: Offstage(offstage: primaryOffstage, child: primaryWrapped),
          ),
          if (secondaryWrapped != null)
            LayoutId(
              id: _secondaryLayoutId,
              child: Offstage(
                offstage: secondaryOffstage,
                child: secondaryWrapped,
              ),
            ),
          if (navigationWrapped != null)
            LayoutId(id: _navigationLayoutId, child: navigationWrapped),
        ];

        return _RegionLayout(
          decision: decision,
          effectiveActive: effectiveActive,
          hasSecondary: secondary != null,
          textDirection: textDirection,
          snapshot: snapshot,
          constraints: outerConstraints,
          children: children,
        );
      },
    );
  }

  FoldableSnapshot _effectiveSnapshot(
    BuildContext context,
    BoxConstraints constraints,
  ) {
    if (snapshot != null) return snapshot!;
    final scopeSnapshot = FoldableScope.maybeOf(context);
    if (scopeSnapshot != null) return scopeSnapshot;
    return FoldableSnapshot.fallback(
      localWindowSizeFromConstraints(constraints),
    );
  }

  LayoutDecision _decide(
    BoxConstraints constraints,
    FoldableSnapshot snapshot,
    TextDirection textDirection,
  ) {
    final effectivePolicy = policy ?? const DefaultAdaptiveLayoutPolicy();
    final declaredRegions = _computeDeclaredRegions(constraints);
    final maxIndex = secondary != null ? 1 : 0;
    final effectiveActive = (activeRegion < 0 || activeRegion > maxIndex)
        ? 0
        : activeRegion;
    return effectivePolicy.decide(
      constraints: constraints,
      snapshot: snapshot,
      declaredRegions: declaredRegions,
      activeCompactRegion: effectiveActive,
      textDirection: textDirection,
    );
  }

  List<Rect> _computeDeclaredRegions(BoxConstraints constraints) {
    final size = constraints.biggest;
    if (!size.isFinite || size.isEmpty) return const [];
    if (secondary == null) {
      return [Rect.fromLTWH(0, 0, size.width, size.height)];
    }
    final half = size.width / 2;
    return [
      Rect.fromLTWH(0, 0, half, size.height),
      Rect.fromLTWH(half, 0, size.width - half, size.height),
    ];
  }
}

class _RegionLayout extends StatelessWidget {
  const _RegionLayout({
    required this.decision,
    required this.effectiveActive,
    required this.hasSecondary,
    required this.textDirection,
    required this.snapshot,
    required this.constraints,
    required this.children,
  });

  final LayoutDecision decision;
  final int effectiveActive;
  final bool hasSecondary;
  final TextDirection textDirection;
  final FoldableSnapshot snapshot;
  final BoxConstraints constraints;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final size = _fallbackSize(constraints, snapshot);
    return ConstrainedBox(
      constraints: BoxConstraints.tightFor(
        width: size.width,
        height: size.height,
      ),
      child: CustomMultiChildLayout(
        delegate: _RegionLayoutDelegate(
          decision: decision,
          effectiveActive: effectiveActive,
          hasSecondary: hasSecondary,
          textDirection: textDirection,
        ),
        children: children,
      ),
    );
  }

  static Size _fallbackSize(
    BoxConstraints constraints,
    FoldableSnapshot snapshot,
  ) {
    double pick(double max, double min, double fallback) {
      if (max.isFinite && max >= 0) return max;
      if (fallback.isFinite && fallback >= 0) return fallback;
      if (min.isFinite && min >= 0) return min;
      return 0.0;
    }

    return Size(
      pick(
        constraints.maxWidth,
        constraints.minWidth,
        snapshot.windowSize.width,
      ),
      pick(
        constraints.maxHeight,
        constraints.minHeight,
        snapshot.windowSize.height,
      ),
    );
  }
}

class _RegionLayoutDelegate extends MultiChildLayoutDelegate {
  _RegionLayoutDelegate({
    required this.decision,
    required this.effectiveActive,
    required this.hasSecondary,
    required this.textDirection,
  });

  final LayoutDecision decision;
  final int effectiveActive;
  final bool hasSecondary;
  final TextDirection textDirection;

  static const _primaryLayoutId = ValueKey(
    'foldable_adaptive.region.layout.primary',
  );
  static const _secondaryLayoutId = ValueKey(
    'foldable_adaptive.region.layout.secondary',
  );
  static const _navigationLayoutId = ValueKey(
    'foldable_adaptive.region.layout.navigation',
  );

  @override
  void performLayout(Size size) {
    final hasNav = hasChild(_navigationLayoutId);

    late Rect contentRect;
    if (hasNav) {
      switch (decision.navigationPlacement) {
        case NavigationPlacement.bottom:
          final navSize = layoutChild(
            _navigationLayoutId,
            BoxConstraints(
              minWidth: size.width,
              maxWidth: size.width,
              maxHeight: size.height,
            ),
          );
          final contentHeight = math.max(0.0, size.height - navSize.height);
          contentRect = Rect.fromLTWH(0, 0, size.width, contentHeight);
          positionChild(_navigationLayoutId, Offset(0, contentHeight));
        case NavigationPlacement.start:
          final navSize = layoutChild(
            _navigationLayoutId,
            BoxConstraints(
              minHeight: size.height,
              maxHeight: size.height,
              maxWidth: size.width,
            ),
          );
          final contentWidth = math.max(0.0, size.width - navSize.width);
          if (textDirection == TextDirection.rtl) {
            contentRect = Rect.fromLTWH(0, 0, contentWidth, size.height);
            positionChild(_navigationLayoutId, Offset(contentWidth, 0));
          } else {
            contentRect = Rect.fromLTWH(
              navSize.width,
              0,
              contentWidth,
              size.height,
            );
            positionChild(_navigationLayoutId, Offset.zero);
          }
      }
    } else {
      contentRect = Rect.fromLTWH(0, 0, size.width, size.height);
    }

    final List<Rect> contentRegions;
    if (decision.mode == AdaptiveLayoutMode.compact || !hasSecondary) {
      if (decision.regions.isNotEmpty && decision.regionsAreAuthoritative) {
        contentRegions = decision.regions
            .map((r) => r.intersect(contentRect))
            .where((r) => r.width > 0 && r.height > 0)
            .toList();
      } else {
        contentRegions = [contentRect];
      }
    } else if (decision.regions.isNotEmpty) {
      contentRegions = decision.regions
          .map((r) => r.intersect(contentRect))
          .where((r) => r.width > 0 && r.height > 0)
          .toList();
    } else {
      final half = contentRect.width / 2;
      final left = Rect.fromLTWH(
        contentRect.left,
        contentRect.top,
        half,
        contentRect.height,
      );
      final right = Rect.fromLTWH(
        contentRect.left + half,
        contentRect.top,
        contentRect.width - half,
        contentRect.height,
      );
      contentRegions = textDirection == TextDirection.rtl
          ? [right, left]
          : [left, right];
    }

    final isCompact =
        decision.mode == AdaptiveLayoutMode.compact || !hasSecondary;
    final Rect primaryRect;
    final Rect secondaryRect;
    if (isCompact) {
      final activeRect = contentRegions.isNotEmpty
          ? contentRegions.first
          : contentRect;
      if (effectiveActive == 0) {
        primaryRect = activeRect;
        secondaryRect = Rect.zero;
      } else {
        primaryRect = Rect.zero;
        secondaryRect = activeRect;
      }
    } else {
      primaryRect = contentRegions.isNotEmpty ? contentRegions[0] : Rect.zero;
      secondaryRect = contentRegions.length >= 2
          ? contentRegions[1]
          : Rect.zero;
    }

    _layoutIfPresent(_primaryLayoutId, primaryRect);
    _layoutIfPresent(_secondaryLayoutId, secondaryRect);
  }

  void _layoutIfPresent(Object id, Rect rect) {
    if (hasChild(id)) {
      layoutChild(id, BoxConstraints.tight(rect.size));
      positionChild(id, rect.topLeft);
    }
  }

  @override
  bool shouldRelayout(covariant _RegionLayoutDelegate oldDelegate) {
    return decision != oldDelegate.decision ||
        effectiveActive != oldDelegate.effectiveActive ||
        hasSecondary != oldDelegate.hasSecondary ||
        textDirection != oldDelegate.textDirection;
  }
}
