import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

void main() {
  group('FoldableRegionCalculator', () {
    const calculator = FoldableRegionCalculator();

    test('empty features return a single full-window region', () {
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: const [],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gap, isNull);
      expect(geometry.avoidanceGuides, isEmpty);
    });

    test('zero-width vertical crease splits left/right', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(450, 0, 0, 800),
        axis: FoldAxis.vertical,
        state: FoldFeatureState.halfOpened,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [
        const Rect.fromLTWH(0, 0, 450, 800),
        const Rect.fromLTWH(450, 0, 450, 800),
      ]);
      expect(geometry.gap, const Rect.fromLTWH(450, 0, 0, 800));
    });

    test('full-width horizontal hinge splits top/bottom', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(0, 350, 900, 50),
        axis: FoldAxis.horizontal,
        state: FoldFeatureState.halfOpened,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [
        const Rect.fromLTWH(0, 0, 900, 350),
        const Rect.fromLTWH(0, 400, 900, 400),
      ]);
      expect(geometry.gap, const Rect.fromLTWH(0, 350, 900, 50));
    });

    test('two vertical creases produce three regions', () {
      final features = [
        const FoldFeature(
          bounds: Rect.fromLTWH(300, 0, 20, 800),
          axis: FoldAxis.vertical,
          state: FoldFeatureState.flat,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
        const FoldFeature(
          bounds: Rect.fromLTWH(600, 0, 20, 800),
          axis: FoldAxis.vertical,
          state: FoldFeatureState.flat,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
      ];
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: features,
      );
      expect(geometry.regions, hasLength(3));
      expect(geometry.regions[0], const Rect.fromLTWH(0, 0, 300, 800));
      expect(geometry.regions[1], const Rect.fromLTWH(320, 0, 280, 800));
      expect(geometry.regions[2], const Rect.fromLTWH(620, 0, 280, 800));
    });

    test('out-of-order features are sorted deterministically', () {
      final features = [
        const FoldFeature(
          bounds: Rect.fromLTWH(600, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
        const FoldFeature(
          bounds: Rect.fromLTWH(300, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
      ];
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: features,
      );
      expect(geometry.regions, hasLength(3));
      expect(geometry.regions[0], const Rect.fromLTWH(0, 0, 300, 800));
      expect(geometry.regions[1], const Rect.fromLTWH(320, 0, 280, 800));
      expect(geometry.regions[2], const Rect.fromLTWH(620, 0, 280, 800));
    });

    test('features on both axes produce four regions', () {
      final features = [
        const FoldFeature(
          bounds: Rect.fromLTWH(400, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
        const FoldFeature(
          bounds: Rect.fromLTWH(0, 300, 900, 20),
          axis: FoldAxis.horizontal,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
      ];
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: features,
      );
      expect(geometry.regions, hasLength(4));
      expect(geometry.regions, contains(const Rect.fromLTWH(0, 0, 400, 300)));
      expect(geometry.regions, contains(const Rect.fromLTWH(420, 0, 480, 300)));
      expect(geometry.regions, contains(const Rect.fromLTWH(0, 320, 400, 480)));
      expect(
        geometry.regions,
        contains(const Rect.fromLTWH(420, 320, 480, 480)),
      );
    });

    test('non-separating non-occluding crease is an avoidance guide', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(445, 0, 10, 800),
        axis: FoldAxis.vertical,
        state: FoldFeatureState.flat,
        occlusion: FoldOcclusion.none,
        isSeparating: false,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gap, isNull);
      expect(geometry.avoidanceGuides, [const Rect.fromLTWH(445, 0, 10, 800)]);
    });

    test('full occlusion without isSeparating still splits', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(400, 0, 20, 800),
        axis: FoldAxis.vertical,
        state: FoldFeatureState.unknown,
        occlusion: FoldOcclusion.full,
        isSeparating: false,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, hasLength(2));
      expect(geometry.gap, isNotNull);
    });

    test('RTL places logical-start region first for vertical splits', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(400, 0, 20, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final ltr = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
        textDirection: TextDirection.ltr,
      );
      final rtl = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
        textDirection: TextDirection.rtl,
      );
      expect(ltr.regions.first, const Rect.fromLTWH(0, 0, 400, 800));
      expect(rtl.regions.first, const Rect.fromLTWH(420, 0, 480, 800));
    });

    test('window size zero yields empty geometry', () {
      final geometry = calculator.calculate(
        windowSize: Size.zero,
        features: const [],
      );
      expect(geometry.regions, isEmpty);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, isEmpty);
    });

    test('non-finite or negative window size throws at calculate', () {
      expect(
        () => calculator.calculate(
          windowSize: const Size(double.nan, 800),
          features: const [],
        ),
        throwsArgumentError,
      );
      expect(
        () => calculator.calculate(
          windowSize: const Size(double.infinity, 800),
          features: const [],
        ),
        throwsArgumentError,
      );
      expect(
        () => calculator.calculate(
          windowSize: const Size(-1, 800),
          features: const [],
        ),
        throwsArgumentError,
      );
    });

    test('non-finite minUsableExtent throws at calculate', () {
      final infiniteCalculator = FoldableRegionCalculator(
        minUsableExtent: double.infinity,
      );
      expect(
        () => infiniteCalculator.calculate(
          windowSize: const Size(900, 800),
          features: const [],
        ),
        throwsArgumentError,
      );
    });

    test('filtering retains largest region when none meet threshold', () {
      const filteringCalculator = FoldableRegionCalculator(
        minUsableExtent: 500,
      );
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(400, 0, 20, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = filteringCalculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, hasLength(1));
      expect(geometry.regions.first, const Rect.fromLTWH(420, 0, 480, 800));
    });

    test('RTL equal-area fallback retains logical-start region', () {
      const filteringCalculator = FoldableRegionCalculator(
        minUsableExtent: 500,
      );
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(450, 0, 0, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = filteringCalculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
        textDirection: TextDirection.rtl,
      );
      expect(geometry.regions, hasLength(1));
      expect(geometry.regions.first, const Rect.fromLTWH(450, 0, 450, 800));
    });

    test('LTR equal-area fallback retains first physical region', () {
      const filteringCalculator = FoldableRegionCalculator(
        minUsableExtent: 500,
      );
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(450, 0, 0, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = filteringCalculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
        textDirection: TextDirection.ltr,
      );
      expect(geometry.regions, hasLength(1));
      expect(geometry.regions.first, const Rect.fromLTWH(0, 0, 450, 800));
    });

    test(
      'coordinates are relative to the provided window, not whole display',
      () {
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(100, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        );
        final geometry = calculator.calculate(
          windowSize: const Size(900, 800),
          features: [feature],
        );
        expect(geometry.regions, [
          const Rect.fromLTWH(0, 0, 100, 800),
          const Rect.fromLTWH(120, 0, 780, 800),
        ]);
      },
    );

    test('features completely outside the window are ignored', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(1000, 0, 20, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gap, isNull);
    });

    test('gaps list reports each splitting feature exactly', () {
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
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: features,
      );
      expect(geometry.gaps, [
        const Rect.fromLTWH(300, 0, 20, 800),
        const Rect.fromLTWH(600, 0, 20, 800),
      ]);
      expect(geometry.gap, isNull);
    });

    test('non-finite or empty feature bounds are ignored', () {
      final features = [
        const FoldFeature(
          bounds: Rect.fromLTRB(double.nan, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
        const FoldFeature(
          bounds: Rect.fromLTRB(0, 0, 0, 0),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        ),
      ];
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: features,
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gap, isNull);
    });

    test('horizontal half-opened separating feature splits top/bottom', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(0, 390, 900, 20),
        axis: FoldAxis.horizontal,
        state: FoldFeatureState.halfOpened,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions[0], const Rect.fromLTWH(0, 0, 900, 390));
      expect(geometry.regions[1], const Rect.fromLTWH(0, 410, 900, 390));
      expect(geometry.gaps, [const Rect.fromLTWH(0, 390, 900, 20)]);
    });

    test('zero-height vertical feature does not split', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(400, 300, 20, 0),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, [const Rect.fromLTWH(400, 300, 20, 0)]);
    });

    test('zero-width horizontal feature does not split', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(300, 400, 0, 20),
        axis: FoldAxis.horizontal,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, [const Rect.fromLTWH(300, 400, 0, 20)]);
    });

    test('partial crossing vertical feature does not split', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(400, 100, 20, 400),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, [
        const Rect.fromLTWH(400, 100, 20, 400),
      ]);
    });

    test('partial crossing horizontal feature does not split', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(100, 400, 400, 20),
        axis: FoldAxis.horizontal,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, [
        const Rect.fromLTWH(100, 400, 400, 20),
      ]);
    });

    test('vertical splitting feature at left edge does not split', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(0, 0, 20, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, [const Rect.fromLTWH(0, 0, 20, 800)]);
    });

    test('vertical splitting feature at right edge does not split', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(880, 0, 20, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, [const Rect.fromLTWH(880, 0, 20, 800)]);
    });

    test('horizontal splitting feature at top edge does not split', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(0, 0, 900, 20),
        axis: FoldAxis.horizontal,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, [const Rect.fromLTWH(0, 0, 900, 20)]);
    });

    test('horizontal splitting feature at bottom edge does not split', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(0, 780, 900, 20),
        axis: FoldAxis.horizontal,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, [const Rect.fromLTWH(0, 780, 900, 20)]);
    });

    test('upper-T topology splits after retry regardless of input order', () {
      final horizontal = FoldFeature(
        bounds: Rect.fromLTWH(0, 20, 900, 0),
        axis: FoldAxis.horizontal,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final vertical = FoldFeature(
        bounds: Rect.fromLTWH(400, 20, 0, 780),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final forward = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [horizontal, vertical],
      );
      final reverse = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [vertical, horizontal],
      );
      for (final geometry in [forward, reverse]) {
        expect(geometry.regions, hasLength(3));
        expect(geometry.regions, contains(const Rect.fromLTWH(0, 0, 900, 20)));
        expect(
          geometry.regions,
          contains(const Rect.fromLTWH(0, 20, 400, 780)),
        );
        expect(
          geometry.regions,
          contains(const Rect.fromLTWH(400, 20, 500, 780)),
        );
        expect(geometry.gaps, [
          const Rect.fromLTWH(0, 20, 900, 0),
          const Rect.fromLTWH(400, 20, 0, 780),
        ]);
      }
    });

    test('side-T topology splits after retry regardless of input order', () {
      final vertical = FoldFeature(
        bounds: Rect.fromLTWH(20, 0, 0, 800),
        axis: FoldAxis.vertical,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final horizontal = FoldFeature(
        bounds: Rect.fromLTWH(20, 300, 880, 0),
        axis: FoldAxis.horizontal,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final forward = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [vertical, horizontal],
      );
      final reverse = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [horizontal, vertical],
      );
      for (final geometry in [forward, reverse]) {
        expect(geometry.regions, hasLength(3));
        expect(geometry.regions, contains(const Rect.fromLTWH(0, 0, 20, 800)));
        expect(
          geometry.regions,
          contains(const Rect.fromLTWH(20, 0, 880, 300)),
        );
        expect(
          geometry.regions,
          contains(const Rect.fromLTWH(20, 300, 880, 500)),
        );
        expect(geometry.gaps, [
          const Rect.fromLTWH(20, 0, 0, 800),
          const Rect.fromLTWH(20, 300, 880, 0),
        ]);
      }
    });

    test('unknown axis splitting feature is preserved as avoidance', () {
      final feature = FoldFeature(
        bounds: Rect.fromLTWH(400, 0, 20, 800),
        axis: FoldAxis.unknown,
        occlusion: FoldOcclusion.full,
        isSeparating: true,
      );
      final geometry = calculator.calculate(
        windowSize: const Size(900, 800),
        features: [feature],
      );
      expect(geometry.regions, [const Rect.fromLTWH(0, 0, 900, 800)]);
      expect(geometry.gaps, isEmpty);
      expect(geometry.avoidanceGuides, [const Rect.fromLTWH(400, 0, 20, 800)]);
    });

    test(
      'horizontal half-opened without separating or occlusion splits top/bottom',
      () {
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(0, 350, 900, 50),
          axis: FoldAxis.horizontal,
          state: FoldFeatureState.halfOpened,
          occlusion: FoldOcclusion.none,
          isSeparating: false,
        );
        final geometry = calculator.calculate(
          windowSize: const Size(900, 800),
          features: [feature],
        );
        expect(geometry.regions, [
          const Rect.fromLTWH(0, 0, 900, 350),
          const Rect.fromLTWH(0, 400, 900, 400),
        ]);
        expect(geometry.gaps, [const Rect.fromLTWH(0, 350, 900, 50)]);
      },
    );

    group('gaps and defensive copies', () {
      test('gaps list contains exact splitting feature bounds', () {
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(400, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        );
        final geometry = calculator.calculate(
          windowSize: const Size(900, 800),
          features: [feature],
        );
        expect(geometry.gaps, [const Rect.fromLTWH(400, 0, 20, 800)]);
      });

      test('gap convenience is null when multiple gaps exist', () {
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
        final geometry = calculator.calculate(
          windowSize: const Size(900, 800),
          features: features,
        );
        expect(geometry.gap, isNull);
        expect(geometry.gaps, hasLength(2));
        expect(geometry.gaps, [
          const Rect.fromLTWH(300, 0, 20, 800),
          const Rect.fromLTWH(600, 0, 20, 800),
        ]);
      });

      test('regions and gaps lists are defensively copied', () {
        final feature = FoldFeature(
          bounds: Rect.fromLTWH(400, 0, 20, 800),
          axis: FoldAxis.vertical,
          occlusion: FoldOcclusion.full,
          isSeparating: true,
        );
        final geometry = calculator.calculate(
          windowSize: const Size(900, 800),
          features: [feature],
        );
        expect(() => geometry.regions.add(Rect.zero), throwsUnsupportedError);
        expect(() => geometry.gaps.add(Rect.zero), throwsUnsupportedError);
        expect(
          () => geometry.avoidanceGuides.add(Rect.zero),
          throwsUnsupportedError,
        );
      });
    });
  });
}
