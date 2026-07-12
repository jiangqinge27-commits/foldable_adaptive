import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpAtSize(WidgetTester tester, Size size, Widget child) async {
    const surface = Size(1400, 1000);
    await tester.binding.setSurfaceSize(surface);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: size.width, height: size.height, child: child),
      ),
    );
  }

  group('FoldableSubScreens', () {
    const verticalHinge = FoldFeature(
      bounds: Rect.fromLTWH(400, 0, 20, 800),
      axis: FoldAxis.vertical,
      state: FoldFeatureState.halfOpened,
      occlusion: FoldOcclusion.full,
      isSeparating: true,
    );

    testWidgets('builds geometry from explicit snapshot', (tester) async {
      FoldableGeometry? builtGeometry;
      await pumpAtSize(
        tester,
        const Size(900, 800),
        FoldableSubScreens(
          snapshot: FoldableSnapshot(
            windowSize: const Size(900, 800),
            isFoldable: true,
            posture: FoldPosture.halfOpened,
            features: const [verticalHinge],
          ),
          builder: (context, geometry) {
            builtGeometry = geometry;
            return const SizedBox.expand();
          },
        ),
      );

      expect(builtGeometry, isNotNull);
      expect(builtGeometry!.regions, [
        const Rect.fromLTWH(0, 0, 400, 800),
        const Rect.fromLTWH(420, 0, 480, 800),
      ]);
      expect(builtGeometry!.gaps, [const Rect.fromLTWH(400, 0, 20, 800)]);
      expect(builtGeometry!.avoidanceGuides, isEmpty);
    });

    testWidgets('reads snapshot from FoldableScope when not explicit', (
      tester,
    ) async {
      FoldableSnapshot? builtSnapshot;
      await pumpAtSize(
        tester,
        const Size(900, 800),
        MediaQuery(
          data: const MediaQueryData(
            size: Size(900, 800),
            devicePixelRatio: 2.0,
          ),
          child: FoldableScope(
            child: FoldableSubScreens(
              builder: (context, geometry) {
                builtSnapshot = FoldableScope.of(context);
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      await tester.pump();

      expect(builtSnapshot, isNotNull);
      expect(builtSnapshot!.windowSize, const Size(900, 800));
    });

    testWidgets('orders regions LTR by default', (tester) async {
      FoldableGeometry? builtGeometry;
      await pumpAtSize(
        tester,
        const Size(900, 800),
        FoldableSubScreens(
          snapshot: FoldableSnapshot(
            windowSize: const Size(900, 800),
            features: const [verticalHinge],
          ),
          builder: (context, geometry) {
            builtGeometry = geometry;
            return const SizedBox.expand();
          },
        ),
      );

      expect(builtGeometry!.regions.first, const Rect.fromLTWH(0, 0, 400, 800));
      expect(
        builtGeometry!.regions.last,
        const Rect.fromLTWH(420, 0, 480, 800),
      );
    });

    testWidgets('orders regions RTL when text direction is rtl', (
      tester,
    ) async {
      FoldableGeometry? builtGeometry;
      await pumpAtSize(
        tester,
        const Size(900, 800),
        Directionality(
          textDirection: TextDirection.rtl,
          child: FoldableSubScreens(
            snapshot: FoldableSnapshot(
              windowSize: const Size(900, 800),
              features: const [verticalHinge],
            ),
            builder: (context, geometry) {
              builtGeometry = geometry;
              return const SizedBox.expand();
            },
          ),
        ),
      );

      expect(
        builtGeometry!.regions.first,
        const Rect.fromLTWH(420, 0, 480, 800),
      );
      expect(builtGeometry!.regions.last, const Rect.fromLTWH(0, 0, 400, 800));
    });

    testWidgets('returns empty geometry for zero window size', (tester) async {
      FoldableGeometry? builtGeometry;
      await pumpAtSize(
        tester,
        Size.zero,
        FoldableSubScreens(
          snapshot: FoldableSnapshot.fallback(Size.zero),
          builder: (context, geometry) {
            builtGeometry = geometry;
            return const SizedBox.expand();
          },
        ),
      );

      expect(builtGeometry!.regions, isEmpty);
      expect(builtGeometry!.gaps, isEmpty);
      expect(builtGeometry!.avoidanceGuides, isEmpty);
    });

    testWidgets('applies minUsableExtent to filter geometry', (tester) async {
      FoldableGeometry? builtGeometry;
      await pumpAtSize(
        tester,
        const Size(900, 800),
        FoldableSubScreens(
          minUsableExtent: 500,
          snapshot: FoldableSnapshot(
            windowSize: const Size(900, 800),
            features: const [verticalHinge],
          ),
          builder: (context, geometry) {
            builtGeometry = geometry;
            return const SizedBox.expand();
          },
        ),
      );

      expect(builtGeometry!.regions, [const Rect.fromLTWH(420, 0, 480, 800)]);
    });

    testWidgets('validates non-negative minUsableExtent', (tester) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        FoldableSubScreens(
          minUsableExtent: -1,
          snapshot: FoldableSnapshot.fallback(const Size(900, 800)),
          builder: (context, geometry) => const SizedBox.expand(),
        ),
      );
      expect(tester.takeException(), isA<ArgumentError>());
    });
  });

  group('HingeAvoider', () {
    const verticalHinge = FoldFeature(
      bounds: Rect.fromLTWH(400, 0, 20, 800),
      axis: FoldAxis.vertical,
      state: FoldFeatureState.halfOpened,
      occlusion: FoldOcclusion.full,
      isSeparating: true,
    );

    Widget expandingChild(String label) =>
        SizedBox.expand(key: ValueKey(label));

    testWidgets('places child in logical-start region by default', (
      tester,
    ) async {
      final geometry = FoldableRegionCalculator().calculate(
        windowSize: const Size(900, 800),
        features: const [verticalHinge],
      );
      await pumpAtSize(
        tester,
        const Size(900, 800),
        HingeAvoider(geometry: geometry, child: expandingChild('child')),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, const Rect.fromLTWH(0, 0, 400, 800));
    });

    testWidgets('places child in selected region by index', (tester) async {
      final geometry = FoldableRegionCalculator().calculate(
        windowSize: const Size(900, 800),
        features: const [verticalHinge],
      );
      await pumpAtSize(
        tester,
        const Size(900, 800),
        HingeAvoider(
          geometry: geometry,
          regionIndex: 1,
          child: expandingChild('child'),
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, const Rect.fromLTWH(420, 0, 480, 800));
    });

    testWidgets('respects alignment within region', (tester) async {
      final geometry = FoldableRegionCalculator().calculate(
        windowSize: const Size(900, 800),
        features: const [verticalHinge],
      );
      await pumpAtSize(
        tester,
        const Size(900, 800),
        HingeAvoider(
          geometry: geometry,
          regionIndex: 0,
          alignment: Alignment.topLeft,
          child: Container(key: const ValueKey('child')),
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect.topLeft, Offset.zero);
    });

    testWidgets('uses RTL logical start when text direction is rtl', (
      tester,
    ) async {
      final geometry = FoldableRegionCalculator().calculate(
        windowSize: const Size(900, 800),
        features: const [verticalHinge],
        textDirection: TextDirection.rtl,
      );
      await pumpAtSize(
        tester,
        const Size(900, 800),
        Directionality(
          textDirection: TextDirection.rtl,
          child: HingeAvoider(
            geometry: geometry,
            child: expandingChild('child'),
          ),
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, const Rect.fromLTWH(420, 0, 480, 800));
    });

    testWidgets('falls back to zero-sized layout when no regions exist', (
      tester,
    ) async {
      final geometry = FoldableGeometry(regions: const []);
      await pumpAtSize(
        tester,
        const Size(900, 800),
        HingeAvoider(geometry: geometry, child: expandingChild('child')),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, Rect.zero);
    });

    testWidgets('falls back to region 0 when index is out of range', (
      tester,
    ) async {
      final geometry = FoldableRegionCalculator().calculate(
        windowSize: const Size(900, 800),
        features: const [verticalHinge],
      );
      await pumpAtSize(
        tester,
        const Size(900, 800),
        HingeAvoider(
          geometry: geometry,
          regionIndex: 10,
          child: expandingChild('child'),
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, const Rect.fromLTWH(0, 0, 400, 800));
    });

    testWidgets(
      'avoids full-height vertical flexible crease using logical-start safe subregion LTR',
      (tester) async {
        final geometry = FoldableRegionCalculator().calculate(
          windowSize: const Size(900, 800),
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(445, 0, 10, 800),
              axis: FoldAxis.vertical,
              state: FoldFeatureState.flat,
              occlusion: FoldOcclusion.none,
              isSeparating: false,
            ),
          ],
        );
        expect(geometry.avoidanceGuides, isNotEmpty);

        await pumpAtSize(
          tester,
          const Size(900, 800),
          HingeAvoider(geometry: geometry, child: expandingChild('child')),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('child')));
        expect(rect, const Rect.fromLTWH(0, 0, 445, 800));
      },
    );

    testWidgets(
      'avoids full-height vertical flexible crease using logical-start safe subregion RTL',
      (tester) async {
        final geometry = FoldableRegionCalculator().calculate(
          windowSize: const Size(900, 800),
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(445, 0, 10, 800),
              axis: FoldAxis.vertical,
              state: FoldFeatureState.flat,
              occlusion: FoldOcclusion.none,
              isSeparating: false,
            ),
          ],
          textDirection: TextDirection.rtl,
        );
        expect(geometry.avoidanceGuides, isNotEmpty);

        await pumpAtSize(
          tester,
          const Size(900, 800),
          Directionality(
            textDirection: TextDirection.rtl,
            child: HingeAvoider(
              geometry: geometry,
              child: expandingChild('child'),
            ),
          ),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('child')));
        expect(rect, const Rect.fromLTWH(455, 0, 445, 800));
      },
    );

    testWidgets(
      'avoids full-width horizontal flexible crease using top safe subregion',
      (tester) async {
        final geometry = FoldableRegionCalculator().calculate(
          windowSize: const Size(900, 800),
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(0, 395, 900, 10),
              axis: FoldAxis.horizontal,
              state: FoldFeatureState.flat,
              occlusion: FoldOcclusion.none,
              isSeparating: false,
            ),
          ],
        );
        expect(geometry.avoidanceGuides, isNotEmpty);

        await pumpAtSize(
          tester,
          const Size(900, 800),
          HingeAvoider(geometry: geometry, child: expandingChild('child')),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('child')));
        expect(rect, const Rect.fromLTWH(0, 0, 900, 395));
      },
    );

    testWidgets(
      'regionIndex selects safe subregion on the opposite side of a crease',
      (tester) async {
        final geometry = FoldableRegionCalculator().calculate(
          windowSize: const Size(900, 800),
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(445, 0, 10, 800),
              axis: FoldAxis.vertical,
              state: FoldFeatureState.flat,
              occlusion: FoldOcclusion.none,
              isSeparating: false,
            ),
          ],
        );

        await pumpAtSize(
          tester,
          const Size(900, 800),
          HingeAvoider(
            geometry: geometry,
            regionIndex: 1,
            child: expandingChild('child'),
          ),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('child')));
        expect(rect, const Rect.fromLTWH(455, 0, 445, 800));
      },
    );

    testWidgets('supports internal zero-width vertical guide', (tester) async {
      final geometry = FoldableRegionCalculator().calculate(
        windowSize: const Size(900, 800),
        features: const [
          FoldFeature(
            bounds: Rect.fromLTWH(450, 0, 0, 800),
            axis: FoldAxis.vertical,
            state: FoldFeatureState.flat,
            occlusion: FoldOcclusion.none,
            isSeparating: false,
          ),
        ],
      );
      expect(geometry.avoidanceGuides, isNotEmpty);

      await pumpAtSize(
        tester,
        const Size(900, 800),
        HingeAvoider(geometry: geometry, child: expandingChild('child')),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, const Rect.fromLTWH(0, 0, 450, 800));
    });

    testWidgets('does not split region when guide does not fully cross it', (
      tester,
    ) async {
      final geometry = FoldableRegionCalculator().calculate(
        windowSize: const Size(900, 800),
        features: const [
          FoldFeature(
            bounds: Rect.fromLTWH(445, 100, 10, 600),
            axis: FoldAxis.vertical,
            state: FoldFeatureState.flat,
            occlusion: FoldOcclusion.none,
            isSeparating: false,
          ),
        ],
      );
      expect(geometry.avoidanceGuides, isNotEmpty);

      await pumpAtSize(
        tester,
        const Size(900, 800),
        HingeAvoider(geometry: geometry, child: expandingChild('child')),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, const Rect.fromLTWH(0, 0, 900, 800));
    });

    testWidgets(
      'regionIndex selects safe subregion across all regions in T-guide layout LTR',
      (tester) async {
        final geometry = FoldableRegionCalculator().calculate(
          windowSize: const Size(900, 800),
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(400, 0, 20, 800),
              axis: FoldAxis.vertical,
              state: FoldFeatureState.halfOpened,
              occlusion: FoldOcclusion.full,
              isSeparating: true,
            ),
            FoldFeature(
              bounds: Rect.fromLTWH(0, 395, 900, 10),
              axis: FoldAxis.horizontal,
              state: FoldFeatureState.flat,
              occlusion: FoldOcclusion.none,
              isSeparating: false,
            ),
          ],
        );
        expect(geometry.regions.length, 2);
        expect(geometry.avoidanceGuides, isNotEmpty);

        await pumpAtSize(
          tester,
          const Size(900, 800),
          HingeAvoider(
            geometry: geometry,
            regionIndex: 2,
            child: expandingChild('child'),
          ),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('child')));
        expect(rect, const Rect.fromLTWH(0, 405, 400, 395));
      },
    );

    testWidgets(
      'regionIndex selects safe subregion across all regions in T-guide layout RTL',
      (tester) async {
        final geometry = FoldableRegionCalculator().calculate(
          windowSize: const Size(900, 800),
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(400, 0, 20, 800),
              axis: FoldAxis.vertical,
              state: FoldFeatureState.halfOpened,
              occlusion: FoldOcclusion.full,
              isSeparating: true,
            ),
            FoldFeature(
              bounds: Rect.fromLTWH(0, 395, 900, 10),
              axis: FoldAxis.horizontal,
              state: FoldFeatureState.flat,
              occlusion: FoldOcclusion.none,
              isSeparating: false,
            ),
          ],
          textDirection: TextDirection.rtl,
        );
        expect(geometry.regions.length, 2);
        expect(geometry.avoidanceGuides, isNotEmpty);

        await pumpAtSize(
          tester,
          const Size(900, 800),
          Directionality(
            textDirection: TextDirection.rtl,
            child: HingeAvoider(
              geometry: geometry,
              regionIndex: 2,
              child: expandingChild('child'),
            ),
          ),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('child')));
        expect(rect, const Rect.fromLTWH(420, 405, 480, 395));
      },
    );

    testWidgets('ignores square avoidance guide', (tester) async {
      final geometry = FoldableRegionCalculator().calculate(
        windowSize: const Size(900, 800),
        features: const [
          FoldFeature(
            bounds: Rect.fromLTWH(445, 395, 10, 10),
            axis: FoldAxis.vertical,
            state: FoldFeatureState.flat,
            occlusion: FoldOcclusion.none,
            isSeparating: false,
          ),
        ],
      );
      expect(geometry.avoidanceGuides, isNotEmpty);

      await pumpAtSize(
        tester,
        const Size(900, 800),
        HingeAvoider(geometry: geometry, child: expandingChild('child')),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, const Rect.fromLTWH(0, 0, 900, 800));
    });

    testWidgets('ignores point avoidance guide', (tester) async {
      final geometry = FoldableGeometry(
        regions: const [Rect.fromLTWH(0, 0, 900, 800)],
        avoidanceGuides: const [Rect.fromLTWH(450, 400, 0, 0)],
      );

      await pumpAtSize(
        tester,
        const Size(900, 800),
        HingeAvoider(geometry: geometry, child: expandingChild('child')),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, const Rect.fromLTWH(0, 0, 900, 800));
    });

    testWidgets(
      'retries partial guides after a split to form a T-guide (horizontal first)',
      (tester) async {
        final geometry = FoldableGeometry(
          regions: const [Rect.fromLTWH(0, 0, 900, 800)],
          avoidanceGuides: const [
            // Horizontal guide splits the original region first.
            Rect.fromLTWH(0, 395, 900, 10),
            // Vertical guide only spans the bottom subregion.
            Rect.fromLTWH(445, 400, 10, 400),
          ],
        );

        await pumpAtSize(
          tester,
          const Size(900, 800),
          HingeAvoider(
            geometry: geometry,
            regionIndex: 1,
            child: expandingChild('child'),
          ),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('child')));
        expect(rect, const Rect.fromLTWH(0, 405, 445, 395));
      },
    );

    testWidgets(
      'retries partial guides after a split to form a T-guide (vertical first)',
      (tester) async {
        final geometry = FoldableGeometry(
          regions: const [Rect.fromLTWH(0, 0, 900, 800)],
          avoidanceGuides: const [
            // Vertical guide is partial on the original region.
            Rect.fromLTWH(445, 400, 10, 400),
            // Horizontal guide splits the original region first.
            Rect.fromLTWH(0, 395, 900, 10),
          ],
        );

        await pumpAtSize(
          tester,
          const Size(900, 800),
          HingeAvoider(
            geometry: geometry,
            regionIndex: 1,
            child: expandingChild('child'),
          ),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('child')));
        expect(rect, const Rect.fromLTWH(0, 405, 445, 395));
      },
    );

    testWidgets('retries partial guides after a split to form a T-guide RTL', (
      tester,
    ) async {
      final geometry = FoldableGeometry(
        regions: const [Rect.fromLTWH(0, 0, 900, 800)],
        avoidanceGuides: const [
          Rect.fromLTWH(445, 400, 10, 400),
          Rect.fromLTWH(0, 395, 900, 10),
        ],
      );

      await pumpAtSize(
        tester,
        const Size(900, 800),
        Directionality(
          textDirection: TextDirection.rtl,
          child: HingeAvoider(
            geometry: geometry,
            regionIndex: 1,
            child: expandingChild('child'),
          ),
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('child')));
      expect(rect, const Rect.fromLTWH(455, 405, 445, 395));
    });

    testWidgets(
      'ignores pending guides that never become full-cross after retries',
      (tester) async {
        final geometry = FoldableGeometry(
          regions: const [Rect.fromLTWH(0, 0, 900, 800)],
          avoidanceGuides: const [
            // Horizontal guide splits the original region.
            Rect.fromLTWH(0, 395, 900, 10),
            // Vertical guide is partial on both top and bottom subregions.
            Rect.fromLTWH(445, 100, 10, 600),
          ],
        );

        await pumpAtSize(
          tester,
          const Size(900, 800),
          HingeAvoider(
            geometry: geometry,
            regionIndex: 1,
            child: expandingChild('child'),
          ),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('child')));
        expect(rect, const Rect.fromLTWH(0, 405, 900, 395));
      },
    );
  });

  group('AdaptiveRegionLayout', () {
    Widget buildBox({required String label, required Color color}) =>
        ColoredBox(
          color: color,
          child: SizedBox.expand(key: ValueKey('box-$label')),
        );

    testWidgets('compact shows primary and keeps secondary offstage', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          secondary: buildBox(
            label: 'secondary',
            color: const Color(0xFF00FF00),
          ),
        ),
      );

      expect(find.byKey(const ValueKey('box-primary')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('box-secondary'), skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('box-secondary'), skipOffstage: false),
          matching: find.byType(Offstage, skipOffstage: false),
        ),
        findsOneWidget,
      );

      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      expect(primaryRect, const Rect.fromLTWH(0, 0, 390, 800));
    });

    testWidgets('compact activeRegion selects secondary as visible child', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          activeRegion: 1,
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          secondary: buildBox(
            label: 'secondary',
            color: const Color(0xFF00FF00),
          ),
        ),
      );

      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('box-primary'), skipOffstage: false),
          matching: find.byType(Offstage, skipOffstage: false),
        ),
        findsOneWidget,
      );
      final secondaryRect = tester.getRect(
        find.byKey(const ValueKey('box-secondary')),
      );
      expect(secondaryRect, const Rect.fromLTWH(0, 0, 390, 800));
    });

    testWidgets('medium shows primary and secondary side by side', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptiveRegionLayout(
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          secondary: buildBox(
            label: 'secondary',
            color: const Color(0xFF00FF00),
          ),
        ),
      );

      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      final secondaryRect = tester.getRect(
        find.byKey(const ValueKey('box-secondary')),
      );
      expect(primaryRect, const Rect.fromLTWH(0, 0, 360, 800));
      expect(secondaryRect, const Rect.fromLTWH(360, 0, 360, 800));
    });

    testWidgets('expanded shows primary and secondary side by side', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveRegionLayout(
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          secondary: buildBox(
            label: 'secondary',
            color: const Color(0xFF00FF00),
          ),
        ),
      );

      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      final secondaryRect = tester.getRect(
        find.byKey(const ValueKey('box-secondary')),
      );
      expect(primaryRect, const Rect.fromLTWH(0, 0, 450, 800));
      expect(secondaryRect, const Rect.fromLTWH(450, 0, 450, 800));
    });

    testWidgets('navigation is placed at bottom below 840', (tester) async {
      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptiveRegionLayout(
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          navigation: SizedBox(height: 56, key: const ValueKey('nav')),
        ),
      );

      final navRect = tester.getRect(find.byKey(const ValueKey('nav')));
      expect(navRect, const Rect.fromLTWH(0, 744, 720, 56));
    });

    testWidgets('navigation is placed at logical start at or above 840', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveRegionLayout(
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          navigation: SizedBox(width: 72, key: const ValueKey('nav')),
        ),
      );

      final navRect = tester.getRect(find.byKey(const ValueKey('nav')));
      expect(navRect, const Rect.fromLTWH(0, 0, 72, 800));
    });

    testWidgets('navigation respects RTL logical start', (tester) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        Directionality(
          textDirection: TextDirection.rtl,
          child: AdaptiveRegionLayout(
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            navigation: SizedBox(width: 72, key: const ValueKey('nav')),
          ),
        ),
      );

      final navRect = tester.getRect(find.byKey(const ValueKey('nav')));
      expect(navRect, const Rect.fromLTWH(900 - 72, 0, 72, 800));
    });

    testWidgets('uses physical fold regions when fold features exist', (
      tester,
    ) async {
      final snapshot = FoldableSnapshot(
        windowSize: const Size(900, 800),
        isFoldable: true,
        posture: FoldPosture.halfOpened,
        features: const [
          FoldFeature(
            bounds: Rect.fromLTWH(400, 0, 20, 800),
            axis: FoldAxis.vertical,
            state: FoldFeatureState.halfOpened,
            occlusion: FoldOcclusion.full,
            isSeparating: true,
          ),
        ],
      );
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveRegionLayout(
          snapshot: snapshot,
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          secondary: buildBox(
            label: 'secondary',
            color: const Color(0xFF00FF00),
          ),
        ),
      );

      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      final secondaryRect = tester.getRect(
        find.byKey(const ValueKey('box-secondary')),
      );
      expect(primaryRect, const Rect.fromLTWH(0, 0, 400, 800));
      expect(secondaryRect, const Rect.fromLTWH(420, 0, 480, 800));
    });

    testWidgets('activeRegion selects secondary region with physical folds', (
      tester,
    ) async {
      final snapshot = FoldableSnapshot(
        windowSize: const Size(900, 800),
        isFoldable: true,
        posture: FoldPosture.halfOpened,
        features: const [
          FoldFeature(
            bounds: Rect.fromLTWH(400, 0, 20, 800),
            axis: FoldAxis.vertical,
            state: FoldFeatureState.halfOpened,
            occlusion: FoldOcclusion.full,
            isSeparating: true,
          ),
        ],
      );
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveRegionLayout(
          activeRegion: 1,
          snapshot: snapshot,
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          secondary: buildBox(
            label: 'secondary',
            color: const Color(0xFF00FF00),
          ),
        ),
      );

      final secondaryRect = tester.getRect(
        find.byKey(const ValueKey('box-secondary')),
      );
      expect(secondaryRect, const Rect.fromLTWH(420, 0, 480, 800));
    });

    testWidgets(
      'compact Offstage.offstage is true only for the inactive slot',
      (tester) async {
        await pumpAtSize(
          tester,
          const Size(390, 800),
          AdaptiveRegionLayout(
            activeRegion: 0,
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
          ),
        );

        final primaryOffstage = tester.widget<Offstage>(
          find.ancestor(
            of: find.byKey(const ValueKey('box-primary'), skipOffstage: false),
            matching: find.byType(Offstage, skipOffstage: false),
          ),
        );
        final secondaryOffstage = tester.widget<Offstage>(
          find.ancestor(
            of: find.byKey(
              const ValueKey('box-secondary'),
              skipOffstage: false,
            ),
            matching: find.byType(Offstage, skipOffstage: false),
          ),
        );
        expect(primaryOffstage.offstage, isFalse);
        expect(secondaryOffstage.offstage, isTrue);

        await pumpAtSize(
          tester,
          const Size(390, 800),
          AdaptiveRegionLayout(
            activeRegion: 1,
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
          ),
        );

        final primaryOffstageAfter = tester.widget<Offstage>(
          find.ancestor(
            of: find.byKey(const ValueKey('box-primary'), skipOffstage: false),
            matching: find.byType(Offstage, skipOffstage: false),
          ),
        );
        final secondaryOffstageAfter = tester.widget<Offstage>(
          find.ancestor(
            of: find.byKey(
              const ValueKey('box-secondary'),
              skipOffstage: false,
            ),
            matching: find.byType(Offstage, skipOffstage: false),
          ),
        );
        expect(primaryOffstageAfter.offstage, isTrue);
        expect(secondaryOffstageAfter.offstage, isFalse);
      },
    );

    testWidgets(
      'compact with vertical fold occupies selected physical region, not full content',
      (tester) async {
        final snapshot = FoldableSnapshot(
          windowSize: const Size(390, 800),
          isFoldable: true,
          posture: FoldPosture.halfOpened,
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(150, 0, 20, 800),
              axis: FoldAxis.vertical,
              state: FoldFeatureState.halfOpened,
              occlusion: FoldOcclusion.full,
              isSeparating: true,
            ),
          ],
        );
        await pumpAtSize(
          tester,
          const Size(390, 800),
          AdaptiveRegionLayout(
            activeRegion: 0,
            snapshot: snapshot,
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
          ),
        );

        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        expect(primaryRect, const Rect.fromLTWH(0, 0, 150, 800));
        expect(primaryRect.right, lessThanOrEqualTo(150));
      },
    );

    testWidgets(
      'expanded single primary with vertical fold occupies first physical region',
      (tester) async {
        final snapshot = FoldableSnapshot(
          windowSize: const Size(900, 800),
          isFoldable: true,
          posture: FoldPosture.halfOpened,
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(400, 0, 20, 800),
              axis: FoldAxis.vertical,
              state: FoldFeatureState.halfOpened,
              occlusion: FoldOcclusion.full,
              isSeparating: true,
            ),
          ],
        );
        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveRegionLayout(
            snapshot: snapshot,
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          ),
        );

        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        expect(primaryRect, const Rect.fromLTWH(0, 0, 400, 800));
        expect(primaryRect.right, lessThanOrEqualTo(400));
      },
    );

    testWidgets('custom builder receives decision and stable keyed children', (
      tester,
    ) async {
      LayoutDecision? builtDecision;
      Widget? builtPrimary;
      Widget? builtSecondary;
      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptiveRegionLayout(
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          secondary: buildBox(
            label: 'secondary',
            color: const Color(0xFF00FF00),
          ),
          builder: (context, decision, primary, secondary, navigation) {
            builtDecision = decision;
            builtPrimary = primary;
            builtSecondary = secondary;
            return Column(
              children: [
                Expanded(child: primary),
                if (secondary != null) Expanded(child: secondary),
              ],
            );
          },
        ),
      );

      expect(builtDecision, isNotNull);
      expect(builtDecision!.sizeClass, WindowSizeClass.medium);
      expect(builtPrimary, isNotNull);
      expect(builtSecondary, isNotNull);
    });

    testWidgets(
      'custom policy with no gaps positions children in exact declared regions',
      (tester) async {
        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveRegionLayout(
            policy: _FixedPolicy(),
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
          ),
        );

        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        final secondaryRect = tester.getRect(
          find.byKey(const ValueKey('box-secondary')),
        );
        expect(primaryRect, const Rect.fromLTWH(0, 0, 200, 800));
        expect(secondaryRect, const Rect.fromLTWH(200, 0, 700, 800));
      },
    );

    testWidgets('compact custom policy honors a safe region without gaps', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          policy: _CompactFixedPolicy(),
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          secondary: buildBox(
            label: 'secondary',
            color: const Color(0xFF00FF00),
          ),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('box-primary'))),
        const Rect.fromLTWH(20, 30, 350, 740),
      );
    });

    testWidgets(
      'compact Default-derived policy honors a safe region without gaps',
      (tester) async {
        await pumpAtSize(
          tester,
          const Size(390, 800),
          AdaptiveRegionLayout(
            policy: _DefaultDerivedCompactPolicy(),
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
          ),
        );

        expect(
          tester.getRect(find.byKey(const ValueKey('box-primary'))),
          const Rect.fromLTWH(20, 30, 350, 740),
        );
      },
    );

    testWidgets('active region index is clamped and never mutated', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          activeRegion: 5,
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          secondary: buildBox(
            label: 'secondary',
            color: const Color(0xFF00FF00),
          ),
        ),
      );

      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      expect(primaryRect, const Rect.fromLTWH(0, 0, 390, 800));
    });

    testWidgets('single primary only positions one region', (tester) async {
      await pumpAtSize(
        tester,
        const Size(1200, 800),
        AdaptiveRegionLayout(
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
        ),
      );

      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      expect(primaryRect, const Rect.fromLTWH(0, 0, 1200, 800));
    });

    testWidgets(
      'horizontal separating fold positions primary above secondary',
      (tester) async {
        final snapshot = FoldableSnapshot(
          windowSize: const Size(900, 800),
          isFoldable: true,
          posture: FoldPosture.halfOpened,
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(0, 350, 900, 20),
              axis: FoldAxis.horizontal,
              state: FoldFeatureState.halfOpened,
              occlusion: FoldOcclusion.full,
              isSeparating: true,
            ),
          ],
        );
        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveRegionLayout(
            snapshot: snapshot,
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
          ),
        );

        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        final secondaryRect = tester.getRect(
          find.byKey(const ValueKey('box-secondary')),
        );
        expect(primaryRect, const Rect.fromLTWH(0, 0, 900, 350));
        expect(secondaryRect, const Rect.fromLTWH(0, 370, 900, 430));
      },
    );

    testWidgets(
      'vertical separating fold with start navigation LTR clips regions to content and does not overlap nav',
      (tester) async {
        final snapshot = FoldableSnapshot(
          windowSize: const Size(900, 800),
          isFoldable: true,
          posture: FoldPosture.halfOpened,
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(400, 0, 20, 800),
              axis: FoldAxis.vertical,
              state: FoldFeatureState.halfOpened,
              occlusion: FoldOcclusion.full,
              isSeparating: true,
            ),
          ],
        );
        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveRegionLayout(
            snapshot: snapshot,
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
            navigation: SizedBox(width: 80, key: const ValueKey('nav')),
          ),
        );

        final navRect = tester.getRect(find.byKey(const ValueKey('nav')));
        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        final secondaryRect = tester.getRect(
          find.byKey(const ValueKey('box-secondary')),
        );
        expect(navRect, const Rect.fromLTWH(0, 0, 80, 800));
        expect(primaryRect, const Rect.fromLTWH(80, 0, 320, 800));
        expect(secondaryRect, const Rect.fromLTWH(420, 0, 480, 800));
        expect(primaryRect.left, greaterThanOrEqualTo(navRect.right));
        expect(secondaryRect.right, lessThanOrEqualTo(900));
      },
    );

    testWidgets(
      'vertical separating fold with start navigation RTL clips regions to content and does not overlap nav',
      (tester) async {
        final snapshot = FoldableSnapshot(
          windowSize: const Size(900, 800),
          isFoldable: true,
          posture: FoldPosture.halfOpened,
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(400, 0, 20, 800),
              axis: FoldAxis.vertical,
              state: FoldFeatureState.halfOpened,
              occlusion: FoldOcclusion.full,
              isSeparating: true,
            ),
          ],
        );
        await pumpAtSize(
          tester,
          const Size(900, 800),
          Directionality(
            textDirection: TextDirection.rtl,
            child: AdaptiveRegionLayout(
              snapshot: snapshot,
              primary: buildBox(
                label: 'primary',
                color: const Color(0xFFFF0000),
              ),
              secondary: buildBox(
                label: 'secondary',
                color: const Color(0xFF00FF00),
              ),
              navigation: SizedBox(width: 80, key: const ValueKey('nav')),
            ),
          ),
        );

        final navRect = tester.getRect(find.byKey(const ValueKey('nav')));
        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        final secondaryRect = tester.getRect(
          find.byKey(const ValueKey('box-secondary')),
        );
        expect(navRect, const Rect.fromLTWH(820, 0, 80, 800));
        expect(primaryRect, const Rect.fromLTWH(420, 0, 400, 800));
        expect(secondaryRect, const Rect.fromLTWH(0, 0, 400, 800));
        expect(primaryRect.right, lessThanOrEqualTo(navRect.left));
        expect(secondaryRect.left, greaterThanOrEqualTo(0));
      },
    );

    testWidgets(
      'horizontal separating fold with bottom navigation clips regions to content and does not overlap nav',
      (tester) async {
        final snapshot = FoldableSnapshot(
          windowSize: const Size(900, 800),
          isFoldable: true,
          posture: FoldPosture.halfOpened,
          features: const [
            FoldFeature(
              bounds: Rect.fromLTWH(0, 350, 900, 20),
              axis: FoldAxis.horizontal,
              state: FoldFeatureState.halfOpened,
              occlusion: FoldOcclusion.full,
              isSeparating: true,
            ),
          ],
        );
        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveRegionLayout(
            policy: const DefaultAdaptiveLayoutPolicy(
              navigationPlacement: NavigationPlacement.bottom,
            ),
            snapshot: snapshot,
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
            navigation: SizedBox(height: 56, key: const ValueKey('nav')),
          ),
        );

        final navRect = tester.getRect(find.byKey(const ValueKey('nav')));
        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        final secondaryRect = tester.getRect(
          find.byKey(const ValueKey('box-secondary')),
        );
        expect(navRect, const Rect.fromLTWH(0, 744, 900, 56));
        expect(primaryRect, const Rect.fromLTWH(0, 0, 900, 350));
        expect(secondaryRect, const Rect.fromLTWH(0, 370, 900, 374));
        expect(secondaryRect.bottom, lessThanOrEqualTo(navRect.top));
      },
    );

    testWidgets('caps bottom navigation height to available space', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptiveRegionLayout(
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          navigation: SizedBox(height: 1000, key: const ValueKey('nav')),
        ),
      );

      final navRect = tester.getRect(find.byKey(const ValueKey('nav')));
      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      expect(navRect, const Rect.fromLTWH(0, 0, 720, 800));
      expect(primaryRect, const Rect.fromLTWH(0, 0, 720, 0));
    });

    testWidgets('caps start navigation width to available space', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveRegionLayout(
          primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
          navigation: SizedBox(width: 1000, key: const ValueKey('nav')),
        ),
      );

      final navRect = tester.getRect(find.byKey(const ValueKey('nav')));
      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      expect(navRect, const Rect.fromLTWH(0, 0, 900, 800));
      expect(primaryRect, const Rect.fromLTWH(900, 0, 0, 800));
    });

    testWidgets('falls back to finite size when width is unbounded', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1000, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              AdaptiveRegionLayout(
                primary: buildBox(
                  label: 'primary',
                  color: const Color(0xFFFF0000),
                ),
              ),
              const SizedBox(width: 50),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      expect(primaryRect.width, 0);
    });

    testWidgets(
      'keeps secondary offstage when custom policy provides fewer than two regions',
      (tester) async {
        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveRegionLayout(
            policy: _SingleRegionPolicy(),
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
            navigation: SizedBox(width: 80, key: const ValueKey('nav')),
          ),
        );

        final secondaryOffstage = tester.widget<Offstage>(
          find.ancestor(
            of: find.byKey(
              const ValueKey('box-secondary'),
              skipOffstage: false,
            ),
            matching: find.byType(Offstage, skipOffstage: false),
          ),
        );
        expect(secondaryOffstage.offstage, isTrue);
        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        expect(primaryRect, const Rect.fromLTWH(80, 0, 820, 800));
      },
    );

    testWidgets(
      'keeps secondary offstage with activeRegion 1 when custom policy provides one region',
      (tester) async {
        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveRegionLayout(
            activeRegion: 1,
            policy: _SingleRegionPolicy(),
            primary: buildBox(label: 'primary', color: const Color(0xFFFF0000)),
            secondary: buildBox(
              label: 'secondary',
              color: const Color(0xFF00FF00),
            ),
            navigation: SizedBox(width: 80, key: const ValueKey('nav')),
          ),
        );

        final secondaryOffstage = tester.widget<Offstage>(
          find.ancestor(
            of: find.byKey(
              const ValueKey('box-secondary'),
              skipOffstage: false,
            ),
            matching: find.byType(Offstage, skipOffstage: false),
          ),
        );
        expect(secondaryOffstage.offstage, isTrue);
        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        expect(primaryRect, const Rect.fromLTWH(80, 0, 820, 800));
      },
    );

    testWidgets(
      'falls back to explicit snapshot size when constraints are unbounded',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                AdaptiveRegionLayout(
                  snapshot: FoldableSnapshot.fallback(const Size(600, 400)),
                  primary: buildBox(
                    label: 'primary',
                    color: const Color(0xFFFF0000),
                  ),
                ),
                const SizedBox(width: 50),
              ],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        final primaryRect = tester.getRect(
          find.byKey(const ValueKey('box-primary')),
        );
        expect(primaryRect, const Rect.fromLTWH(0, 0, 600, 800));
      },
    );

    testWidgets('falls back to finite height when height is unbounded', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1000, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              AdaptiveRegionLayout(
                primary: buildBox(
                  label: 'primary',
                  color: const Color(0xFFFF0000),
                ),
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final primaryRect = tester.getRect(
        find.byKey(const ValueKey('box-primary')),
      );
      expect(primaryRect.height, 0);
    });
  });

  group('_FixedPolicy helpers', () {
    // Placeholder to keep the helper class close to usage; actual helper is below.
  });
}

class _SingleRegionPolicy extends AdaptiveLayoutPolicy {
  @override
  LayoutDecision decide({
    required BoxConstraints constraints,
    required FoldableSnapshot snapshot,
    required List<Rect> declaredRegions,
    required int activeCompactRegion,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    return LayoutDecision(
      sizeClass: WindowSizeClass.expanded,
      mode: AdaptiveLayoutMode.expanded,
      navigationPlacement: NavigationPlacement.start,
      panelPlacement: PanelPlacement.side,
      regions: const [Rect.fromLTWH(0, 0, double.infinity, double.infinity)],
    );
  }
}

class _FixedPolicy extends AdaptiveLayoutPolicy {
  @override
  LayoutDecision decide({
    required BoxConstraints constraints,
    required FoldableSnapshot snapshot,
    required List<Rect> declaredRegions,
    required int activeCompactRegion,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    return LayoutDecision(
      sizeClass: WindowSizeClass.expanded,
      mode: AdaptiveLayoutMode.expanded,
      navigationPlacement: NavigationPlacement.start,
      panelPlacement: PanelPlacement.side,
      regions: [
        Rect.fromLTWH(0, 0, 200, constraints.maxHeight),
        Rect.fromLTWH(
          200,
          0,
          constraints.maxWidth - 200,
          constraints.maxHeight,
        ),
      ],
    );
  }
}

class _CompactFixedPolicy extends AdaptiveLayoutPolicy {
  @override
  LayoutDecision decide({
    required BoxConstraints constraints,
    required FoldableSnapshot snapshot,
    required List<Rect> declaredRegions,
    required int activeCompactRegion,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    return LayoutDecision(
      sizeClass: WindowSizeClass.compact,
      mode: AdaptiveLayoutMode.compact,
      navigationPlacement: NavigationPlacement.bottom,
      panelPlacement: PanelPlacement.bottom,
      regions: const [Rect.fromLTWH(20, 30, 350, 740)],
    );
  }
}

class _DefaultDerivedCompactPolicy extends DefaultAdaptiveLayoutPolicy {
  @override
  LayoutDecision decide({
    required BoxConstraints constraints,
    required FoldableSnapshot snapshot,
    required List<Rect> declaredRegions,
    required int activeCompactRegion,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    return LayoutDecision(
      sizeClass: WindowSizeClass.compact,
      mode: AdaptiveLayoutMode.compact,
      navigationPlacement: NavigationPlacement.bottom,
      panelPlacement: PanelPlacement.bottom,
      regions: const [Rect.fromLTWH(20, 30, 350, 740)],
    );
  }
}
