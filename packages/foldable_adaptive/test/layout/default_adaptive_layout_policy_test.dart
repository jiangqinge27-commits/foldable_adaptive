import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

void main() {
  group('WindowSizeClass', () {
    test('classifies width boundaries exactly', () {
      expect(WindowSizeClass.fromWidth(389), WindowSizeClass.compact);
      expect(WindowSizeClass.fromWidth(390), WindowSizeClass.compact);
      expect(WindowSizeClass.fromWidth(599), WindowSizeClass.compact);
      expect(WindowSizeClass.fromWidth(600), WindowSizeClass.medium);
      expect(WindowSizeClass.fromWidth(720), WindowSizeClass.medium);
      expect(WindowSizeClass.fromWidth(839), WindowSizeClass.medium);
      expect(WindowSizeClass.fromWidth(840), WindowSizeClass.expanded);
      expect(WindowSizeClass.fromWidth(900), WindowSizeClass.expanded);
      expect(WindowSizeClass.fromWidth(1200), WindowSizeClass.expanded);
    });

    test('boundary-near values are stable', () {
      expect(WindowSizeClass.fromWidth(600 - 0.0001), WindowSizeClass.compact);
      expect(WindowSizeClass.fromWidth(600 + 0.0001), WindowSizeClass.medium);
      expect(WindowSizeClass.fromWidth(840 - 0.0001), WindowSizeClass.medium);
      expect(WindowSizeClass.fromWidth(840 + 0.0001), WindowSizeClass.expanded);
    });

    test('non-finite or negative width throws', () {
      expect(() => WindowSizeClass.fromWidth(double.nan), throwsArgumentError);
      expect(
        () => WindowSizeClass.fromWidth(double.infinity),
        throwsArgumentError,
      );
      expect(
        () => WindowSizeClass.fromWidth(double.negativeInfinity),
        throwsArgumentError,
      );
      expect(() => WindowSizeClass.fromWidth(-1), throwsArgumentError);
      expect(() => WindowSizeClass.fromWidth(-0.0001), throwsArgumentError);
    });
  });

  group('DefaultAdaptiveLayoutPolicy', () {
    const primary = Rect.fromLTWH(0, 0, 200, 400);
    const secondary = Rect.fromLTWH(200, 0, 200, 400);

    FoldableSnapshot snapshot(
      double width, {
      List<FoldFeature> features = const [],
    }) => FoldableSnapshot(
      windowSize: Size(width, 800),
      devicePixelRatio: 2.0,
      isFoldable: features.isNotEmpty,
      posture: features.isNotEmpty
          ? FoldPosture.halfOpened
          : FoldPosture.unknown,
      features: features,
      capabilities: const FoldableCapabilities(),
    );

    test('compact returns single active region', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 390, height: 800),
        snapshot: snapshot(390),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 1,
      );
      expect(decision.sizeClass, WindowSizeClass.compact);
      expect(decision.mode, AdaptiveLayoutMode.compact);
      expect(decision.regions, [secondary]);
      expect(decision.regionsAreAuthoritative, isFalse);
    });

    test(
      'custom calculator can provide one authoritative compact safe region',
      () {
        const policy = DefaultAdaptiveLayoutPolicy(
          regionCalculator: _InsetRegionCalculator(),
        );
        final decision = policy.decide(
          constraints: BoxConstraints.tightFor(width: 390, height: 800),
          snapshot: snapshot(390),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        );

        expect(decision.regions, const [Rect.fromLTWH(20, 30, 350, 740)]);
        expect(decision.regionsAreAuthoritative, isTrue);
      },
    );

    test('medium is dual when both regions declared', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 720, height: 800),
        snapshot: snapshot(720),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(decision.sizeClass, WindowSizeClass.medium);
      expect(decision.mode, AdaptiveLayoutMode.medium);
      expect(decision.regions, [primary, secondary]);
    });

    test('expanded is dual when both regions declared', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 1200, height: 800),
        snapshot: snapshot(1200),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(decision.sizeClass, WindowSizeClass.expanded);
      expect(decision.mode, AdaptiveLayoutMode.expanded);
      expect(decision.regions, [primary, secondary]);
    });

    test('falls back to single region when only one declared', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900),
        declaredRegions: const [primary],
        activeCompactRegion: 0,
      );
      expect(decision.regions, [primary]);
    });

    test('navigation is bottom below 840 and start at or above 840', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final below = policy.decide(
        constraints: BoxConstraints.tightFor(width: 839, height: 800),
        snapshot: snapshot(839),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      final at = policy.decide(
        constraints: BoxConstraints.tightFor(width: 840, height: 800),
        snapshot: snapshot(840),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(below.navigationPlacement, NavigationPlacement.bottom);
      expect(at.navigationPlacement, NavigationPlacement.start);
    });

    test('panel defaults are bottom/side/center by size class', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final compact = policy.decide(
        constraints: BoxConstraints.tightFor(width: 390, height: 800),
        snapshot: snapshot(390),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      final medium = policy.decide(
        constraints: BoxConstraints.tightFor(width: 720, height: 800),
        snapshot: snapshot(720),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      final expanded = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(compact.panelPlacement, PanelPlacement.bottom);
      expect(medium.panelPlacement, PanelPlacement.side);
      expect(expanded.panelPlacement, PanelPlacement.center);
    });

    test('placement overrides are respected', () {
      const policy = DefaultAdaptiveLayoutPolicy(
        navigationPlacement: NavigationPlacement.start,
        panelPlacement: PanelPlacement.bottom,
      );
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 390, height: 800),
        snapshot: snapshot(390),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(decision.navigationPlacement, NavigationPlacement.start);
      expect(decision.panelPlacement, PanelPlacement.bottom);
    });

    test('breakpoint overrides change size class boundaries', () {
      const policy = DefaultAdaptiveLayoutPolicy(
        compactBreakpoint: 500,
        mediumBreakpoint: 700,
      );
      final compact = policy.decide(
        constraints: BoxConstraints.tightFor(width: 450, height: 800),
        snapshot: snapshot(450),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      final medium = policy.decide(
        constraints: BoxConstraints.tightFor(width: 650, height: 800),
        snapshot: snapshot(650),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      final expanded = policy.decide(
        constraints: BoxConstraints.tightFor(width: 750, height: 800),
        snapshot: snapshot(750),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(compact.sizeClass, WindowSizeClass.compact);
      expect(medium.sizeClass, WindowSizeClass.medium);
      expect(expanded.sizeClass, WindowSizeClass.expanded);
    });

    test('active compact region is clamped when out of range', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 390, height: 800),
        snapshot: snapshot(390),
        declaredRegions: const [primary],
        activeCompactRegion: 5,
      );
      expect(decision.regions, [primary]);
    });

    test('vertical separating feature produces gap', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(400, 0, 20, 800),
        axis: FoldAxis.vertical,
        state: FoldFeatureState.halfOpened,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900, features: [feature]),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(decision.gap, const Rect.fromLTWH(400, 0, 20, 800));
      expect(decision.avoidanceGuides, isEmpty);
    });

    test('horizontal half-opened separating feature produces gap', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(0, 350, 900, 50),
        axis: FoldAxis.horizontal,
        state: FoldFeatureState.halfOpened,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900, features: [feature]),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(decision.gap, const Rect.fromLTWH(0, 350, 900, 50));
    });

    test(
      'flat non-occluding non-separating crease is an avoidance guide, not a gap',
      () {
        const policy = DefaultAdaptiveLayoutPolicy();
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(400, 0, 10, 800),
          axis: FoldAxis.vertical,
          state: FoldFeatureState.flat,
          occlusion: FoldOcclusion.none,
          isSeparating: false,
        );
        final decision = policy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(900, features: [feature]),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        );
        expect(decision.gap, isNull);
        expect(decision.avoidanceGuides, [
          const Rect.fromLTWH(400, 0, 10, 800),
        ]);
      },
    );

    test(
      'vertical separating feature returns exact left/right physical regions',
      () {
        const policy = DefaultAdaptiveLayoutPolicy();
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(400, 0, 20, 800),
          axis: FoldAxis.vertical,
          state: FoldFeatureState.halfOpened,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        );
        final decision = policy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(900, features: [feature]),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        );
        expect(decision.regions, [
          const Rect.fromLTWH(0, 0, 400, 800),
          const Rect.fromLTWH(420, 0, 480, 800),
        ]);
        expect(decision.gaps, [const Rect.fromLTWH(400, 0, 20, 800)]);
        expect(decision.gap, const Rect.fromLTWH(400, 0, 20, 800));
      },
    );

    test(
      'horizontal half-opened splits top/bottom even without separating or occlusion',
      () {
        const policy = DefaultAdaptiveLayoutPolicy();
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(0, 350, 900, 50),
          axis: FoldAxis.horizontal,
          state: FoldFeatureState.halfOpened,
          occlusion: FoldOcclusion.none,
          isSeparating: false,
        );
        final decision = policy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(900, features: [feature]),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        );
        expect(decision.regions, [
          const Rect.fromLTWH(0, 0, 900, 350),
          const Rect.fromLTWH(0, 400, 900, 400),
        ]);
        expect(decision.gaps, [const Rect.fromLTWH(0, 350, 900, 50)]);
      },
    );

    test(
      'vertical half-opened without separating or occlusion does not split',
      () {
        const policy = DefaultAdaptiveLayoutPolicy();
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(400, 0, 20, 800),
          axis: FoldAxis.vertical,
          state: FoldFeatureState.halfOpened,
          occlusion: FoldOcclusion.none,
          isSeparating: false,
        );
        final decision = policy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(900, features: [feature]),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        );
        expect(decision.regions, [primary, secondary]);
        expect(decision.gaps, isEmpty);
        expect(decision.avoidanceGuides, [
          const Rect.fromLTWH(400, 0, 20, 800),
        ]);
      },
    );

    test(
      'unknown axis splitting feature is preserved as avoidance, not split',
      () {
        const policy = DefaultAdaptiveLayoutPolicy();
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(400, 0, 20, 800),
          axis: FoldAxis.unknown,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        );
        final decision = policy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(900, features: [feature]),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        );
        expect(decision.regions, [primary, secondary]);
        expect(decision.gaps, isEmpty);
        expect(decision.avoidanceGuides, [
          const Rect.fromLTWH(400, 0, 20, 800),
        ]);
      },
    );

    test('two creases report exact gaps and central region is usable', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final features = [
        const FoldFeature(
          bounds: Rect.fromLTWH(300, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
        const FoldFeature(
          bounds: Rect.fromLTWH(600, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
      ];
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900, features: features),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(decision.regions, [
        const Rect.fromLTWH(0, 0, 300, 800),
        const Rect.fromLTWH(320, 0, 280, 800),
      ]);
      expect(decision.gaps, [
        const Rect.fromLTWH(300, 0, 20, 800),
        const Rect.fromLTWH(600, 0, 20, 800),
      ]);
      expect(decision.gap, isNull);
      for (final gap in decision.gaps) {
        expect(decision.regions, isNot(contains(gap)));
      }
    });

    test('decision regions and gaps are defensively copied', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(() => decision.regions.add(Rect.zero), throwsUnsupportedError);
      expect(() => decision.gaps.add(Rect.zero), throwsUnsupportedError);
      expect(
        () => decision.avoidanceGuides.add(Rect.zero),
        throwsUnsupportedError,
      );
    });

    test('invalid breakpoints or sizes throw at calculation time', () {
      final zeroCompactPolicy = DefaultAdaptiveLayoutPolicy(
        compactBreakpoint: 0,
      );
      final equalBreakpointPolicy = DefaultAdaptiveLayoutPolicy(
        compactBreakpoint: 600,
        mediumBreakpoint: 600,
      );
      final negativeExtentCalculator = FoldableRegionCalculator(
        minUsableExtent: -1,
      );
      const policy = DefaultAdaptiveLayoutPolicy();

      expect(
        () => zeroCompactPolicy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(900),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => equalBreakpointPolicy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(900),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => negativeExtentCalculator.calculate(
          windowSize: const Size(900, 800),
          features: const [],
        ),
        throwsArgumentError,
      );
      expect(
        () => policy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(double.nan),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => policy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(double.infinity),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        ),
        throwsArgumentError,
      );
    });

    test('decision does not contain widgets or business state', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(decision.toString(), isNot(contains('Widget')));
      expect(decision.toString(), isNot(contains('Route')));
    });

    test('unbounded constraints fall back to snapshot window width', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final compact = policy.decide(
        constraints: const BoxConstraints(
          minWidth: 0,
          maxWidth: double.infinity,
        ),
        snapshot: snapshot(390),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      final medium = policy.decide(
        constraints: const BoxConstraints(
          minWidth: 0,
          maxWidth: double.infinity,
        ),
        snapshot: snapshot(720),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(compact.sizeClass, WindowSizeClass.compact);
      expect(compact.navigationPlacement, NavigationPlacement.bottom);
      expect(medium.sizeClass, WindowSizeClass.medium);
      expect(medium.navigationPlacement, NavigationPlacement.bottom);
    });

    test('non-finite maxWidth falls back to snapshot window width', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: double.nan, height: 800),
        snapshot: snapshot(900),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
      );
      expect(decision.sizeClass, WindowSizeClass.expanded);
      expect(decision.navigationPlacement, NavigationPlacement.start);
    });

    test(
      'uses physical region from calculator even when filtering leaves one region',
      () {
        const policy = DefaultAdaptiveLayoutPolicy(
          regionCalculator: FoldableRegionCalculator(minUsableExtent: 500),
        );
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(400, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        );
        final decision = policy.decide(
          constraints: BoxConstraints.tightFor(width: 900, height: 800),
          snapshot: snapshot(900, features: [feature]),
          declaredRegions: const [primary, secondary],
          activeCompactRegion: 0,
        );
        expect(decision.gaps, [const Rect.fromLTWH(400, 0, 20, 800)]);
        expect(decision.regions, [const Rect.fromLTWH(420, 0, 480, 800)]);
        expect(decision.regions, isNot(contains(primary)));
        expect(decision.regions, isNot(contains(secondary)));
      },
    );

    test('RTL places logical-start physical region first', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(400, 0, 20, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final ltr = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900, features: [feature]),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
        textDirection: TextDirection.ltr,
      );
      final rtl = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900, features: [feature]),
        declaredRegions: const [primary, secondary],
        activeCompactRegion: 0,
        textDirection: TextDirection.rtl,
      );
      expect(ltr.regions.first, const Rect.fromLTWH(0, 0, 400, 800));
      expect(rtl.regions.first, const Rect.fromLTWH(420, 0, 480, 800));
    });

    test('empty declaredRegions yields empty decision regions', () {
      const policy = DefaultAdaptiveLayoutPolicy();
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(400, 0, 20, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final decision = policy.decide(
        constraints: BoxConstraints.tightFor(width: 900, height: 800),
        snapshot: snapshot(900, features: [feature]),
        declaredRegions: const [],
        activeCompactRegion: 0,
      );
      expect(decision.regions, isEmpty);
      expect(decision.gaps, [const Rect.fromLTWH(400, 0, 20, 800)]);
    });
  });
}

class _InsetRegionCalculator extends FoldableRegionCalculator {
  const _InsetRegionCalculator();

  @override
  FoldableGeometry calculate({
    required Size windowSize,
    required List<FoldFeature> features,
    TextDirection? textDirection,
  }) {
    return FoldableGeometry(regions: const [Rect.fromLTWH(20, 30, 350, 740)]);
  }
}
