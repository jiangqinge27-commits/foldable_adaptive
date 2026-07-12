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

  group('AdaptiveContent', () {
    Widget expandingChild(String label) =>
        SizedBox.expand(key: ValueKey('content-$label'));

    testWidgets('validates maxWidth must be finite and positive', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(400, 400),
        AdaptiveContent(maxWidth: 0, child: expandingChild('a')),
      );
      expect(tester.takeException(), isA<ArgumentError>());
    });

    testWidgets('centers child within maxWidth', (tester) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveContent(maxWidth: 400, child: expandingChild('a')),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('content-a')));
      expect(rect, const Rect.fromLTWH(250, 0, 400, 800));
    });

    testWidgets('applies compact insets below 600', (tester) async {
      await pumpAtSize(
        tester,
        const Size(599, 800),
        AdaptiveContent(
          compactInsets: const EdgeInsets.symmetric(horizontal: 50),
          mediumInsets: const EdgeInsets.symmetric(horizontal: 80),
          expandedInsets: const EdgeInsets.symmetric(horizontal: 120),
          child: expandingChild('a'),
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('content-a')));
      expect(rect, const Rect.fromLTWH(50, 0, 499, 800));
    });

    testWidgets('applies medium insets at 600', (tester) async {
      await pumpAtSize(
        tester,
        const Size(600, 800),
        AdaptiveContent(
          compactInsets: const EdgeInsets.symmetric(horizontal: 50),
          mediumInsets: const EdgeInsets.symmetric(horizontal: 80),
          expandedInsets: const EdgeInsets.symmetric(horizontal: 120),
          child: expandingChild('a'),
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('content-a')));
      expect(rect, const Rect.fromLTWH(80, 0, 440, 800));
    });

    testWidgets('applies expanded insets at 840', (tester) async {
      await pumpAtSize(
        tester,
        const Size(840, 800),
        AdaptiveContent(
          compactInsets: const EdgeInsets.symmetric(horizontal: 50),
          mediumInsets: const EdgeInsets.symmetric(horizontal: 80),
          expandedInsets: const EdgeInsets.symmetric(horizontal: 120),
          child: expandingChild('a'),
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('content-a')));
      expect(rect, const Rect.fromLTWH(120, 0, 600, 800));
    });

    testWidgets('clamps content width to zero when insets exceed width', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(30, 100),
        AdaptiveContent(
          compactInsets: const EdgeInsets.symmetric(horizontal: 20),
          child: expandingChild('a'),
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('content-a')));
      expect(rect.width, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('preserves child identity with stable key', (tester) async {
      await pumpAtSize(
        tester,
        const Size(600, 800),
        AdaptiveContent(child: expandingChild('a')),
      );

      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveContent(child: expandingChild('a')),
      );

      expect(find.byKey(const ValueKey('content-a')), findsOneWidget);
    });

    testWidgets(
      'falls back to compact size class and zero width when local width is unbounded and no maxWidth is set',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                AdaptiveContent(
                  compactInsets: const EdgeInsets.symmetric(horizontal: 50),
                  mediumInsets: const EdgeInsets.symmetric(horizontal: 80),
                  expandedInsets: const EdgeInsets.symmetric(horizontal: 120),
                  child: SizedBox.expand(
                    key: const ValueKey('content-unbounded'),
                  ),
                ),
                const SizedBox(width: 50),
              ],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        final rect = tester.getRect(
          find.byKey(const ValueKey('content-unbounded')),
        );
        expect(rect, const Rect.fromLTWH(50, 0, 0, 800));
      },
    );

    testWidgets(
      'uses widget maxWidth for size class and effective width when local width is unbounded',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                AdaptiveContent(
                  maxWidth: 700,
                  compactInsets: const EdgeInsets.symmetric(horizontal: 50),
                  mediumInsets: const EdgeInsets.symmetric(horizontal: 80),
                  expandedInsets: const EdgeInsets.symmetric(horizontal: 120),
                  child: SizedBox.expand(
                    key: const ValueKey('content-unbounded-max'),
                  ),
                ),
                const SizedBox(width: 50),
              ],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        final rect = tester.getRect(
          find.byKey(const ValueKey('content-unbounded-max')),
        );
        expect(rect, const Rect.fromLTWH(80, 0, 540, 800));
      },
    );

    testWidgets(
      'falls back to minWidth when local maxWidth is infinite and minWidth is finite',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 300),
                  child: AdaptiveContent(
                    compactInsets: const EdgeInsets.symmetric(horizontal: 50),
                    mediumInsets: const EdgeInsets.symmetric(horizontal: 80),
                    expandedInsets: const EdgeInsets.symmetric(horizontal: 120),
                    child: SizedBox.expand(
                      key: const ValueKey('content-minwidth'),
                    ),
                  ),
                ),
                const SizedBox(width: 50),
              ],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        final rect = tester.getRect(
          find.byKey(const ValueKey('content-minwidth')),
        );
        expect(rect, const Rect.fromLTWH(50, 0, 200, 800));
      },
    );

    testWidgets('clamps effective width to zero when constraints are zero', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        Size.zero,
        AdaptiveContent(
          maxWidth: 400,
          child: SizedBox.expand(key: const ValueKey('content-zero')),
        ),
      );

      expect(tester.takeException(), isNull);
      final rect = tester.getRect(find.byKey(const ValueKey('content-zero')));
      expect(rect.width, 0);
      expect(rect.height, 0);
    });

    testWidgets('validates compact insets must be non-negative', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(400, 400),
        AdaptiveContent(
          compactInsets: const EdgeInsets.all(-1),
          child: expandingChild('a'),
        ),
      );
      expect(tester.takeException(), isA<ArgumentError>());
    });

    testWidgets('validates medium insets must be finite', (tester) async {
      await pumpAtSize(
        tester,
        const Size(400, 400),
        AdaptiveContent(
          mediumInsets: const EdgeInsets.all(double.infinity),
          child: expandingChild('a'),
        ),
      );
      expect(tester.takeException(), isA<ArgumentError>());
    });
  });

  group('AdaptivePanel', () {
    Widget contentBox() => ColoredBox(
      color: const Color(0xFFFF0000),
      child: SizedBox.expand(key: const ValueKey('panel-content')),
    );
    Widget panelBox() =>
        SizedBox(width: 200, height: 100, key: const ValueKey('panel-aux'));

    testWidgets('places panel at bottom in compact mode', (tester) async {
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptivePanel(content: contentBox(), panel: panelBox()),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('panel-content'))),
        const Rect.fromLTWH(0, 0, 390, 700),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('panel-aux'))),
        const Rect.fromLTWH(0, 700, 390, 100),
      );
    });

    testWidgets('places panel at side in medium mode', (tester) async {
      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptivePanel(content: contentBox(), panel: panelBox()),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('panel-aux'))),
        const Rect.fromLTWH(0, 0, 200, 800),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('panel-content'))),
        const Rect.fromLTWH(200, 0, 520, 800),
      );
    });

    testWidgets('centers panel over content in expanded mode', (tester) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptivePanel(content: contentBox(), panel: panelBox()),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('panel-content'))),
        const Rect.fromLTWH(0, 0, 900, 800),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('panel-aux'))),
        const Rect.fromLTWH(350, 350, 200, 100),
      );
    });

    testWidgets('places panel at logical start side in RTL', (tester) async {
      await pumpAtSize(
        tester,
        const Size(720, 800),
        Directionality(
          textDirection: TextDirection.rtl,
          child: AdaptivePanel(content: contentBox(), panel: panelBox()),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('panel-aux'))),
        const Rect.fromLTWH(520, 0, 200, 800),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('panel-content'))),
        const Rect.fromLTWH(0, 0, 520, 800),
      );
    });

    testWidgets('honors panel placement override', (tester) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptivePanel(
          content: contentBox(),
          panel: panelBox(),
          policy: const DefaultAdaptiveLayoutPolicy(
            panelPlacement: PanelPlacement.bottom,
          ),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('panel-content'))),
        const Rect.fromLTWH(0, 0, 900, 700),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('panel-aux'))),
        const Rect.fromLTWH(0, 700, 900, 100),
      );
    });

    testWidgets('passes through content when panel is omitted', (tester) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptivePanel(content: contentBox()),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('panel-content'))),
        const Rect.fromLTWH(0, 0, 900, 800),
      );
    });

    testWidgets('caps bottom panel height to available space', (tester) async {
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptivePanel(
          content: contentBox(),
          panel: SizedBox(height: 1000, key: const ValueKey('panel-aux')),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('panel-content'))),
        const Rect.fromLTWH(0, 0, 390, 0),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('panel-aux'))),
        const Rect.fromLTWH(0, 0, 390, 800),
      );
    });

    testWidgets('caps side panel width to available space', (tester) async {
      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptivePanel(
          content: contentBox(),
          panel: SizedBox(width: 1000, key: const ValueKey('panel-aux')),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('panel-aux'))),
        const Rect.fromLTWH(0, 0, 720, 800),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('panel-content'))),
        const Rect.fromLTWH(720, 0, 0, 800),
      );
    });

    testWidgets('uses a finite height when vertically unbounded', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: UnconstrainedBox(
            constrainedAxis: Axis.horizontal,
            alignment: Alignment.topLeft,
            child: AdaptivePanel(
              content: contentBox(),
              panel: const SizedBox(width: 72, key: ValueKey('panel-aux')),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(AdaptivePanel)), const Size(800, 0));
    });
  });

  group('AdaptiveNavigation', () {
    Widget contentBox() => ColoredBox(
      color: const Color(0xFF00FF00),
      child: SizedBox.expand(key: const ValueKey('nav-content')),
    );

    testWidgets('places navigation at bottom below 840', (tester) async {
      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptiveNavigation(
          content: contentBox(),
          navigation: SizedBox(height: 56, key: const ValueKey('nav-bar')),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('nav-content'))),
        const Rect.fromLTWH(0, 0, 720, 744),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('nav-bar'))),
        const Rect.fromLTWH(0, 744, 720, 56),
      );
    });

    testWidgets('places navigation at logical start at or above 840', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(840, 800),
        AdaptiveNavigation(
          content: contentBox(),
          navigation: SizedBox(width: 72, key: const ValueKey('nav-rail')),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('nav-rail'))),
        const Rect.fromLTWH(0, 0, 72, 800),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('nav-content'))),
        const Rect.fromLTWH(72, 0, 768, 800),
      );
    });

    testWidgets('uses wider start layout at 900', (tester) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveNavigation(
          content: contentBox(),
          navigation: SizedBox(width: 72, key: const ValueKey('nav-rail')),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('nav-rail'))),
        const Rect.fromLTWH(0, 0, 72, 800),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('nav-content'))),
        const Rect.fromLTWH(72, 0, 828, 800),
      );
    });

    testWidgets('places navigation at logical start in RTL', (tester) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        Directionality(
          textDirection: TextDirection.rtl,
          child: AdaptiveNavigation(
            content: contentBox(),
            navigation: SizedBox(width: 72, key: const ValueKey('nav-rail')),
          ),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('nav-rail'))),
        const Rect.fromLTWH(900 - 72, 0, 72, 800),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('nav-content'))),
        const Rect.fromLTWH(0, 0, 828, 800),
      );
    });

    testWidgets('honors navigation placement override', (tester) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveNavigation(
          content: contentBox(),
          navigation: SizedBox(height: 56, key: const ValueKey('nav-bar')),
          policy: const DefaultAdaptiveLayoutPolicy(
            navigationPlacement: NavigationPlacement.bottom,
          ),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('nav-content'))),
        const Rect.fromLTWH(0, 0, 900, 744),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('nav-bar'))),
        const Rect.fromLTWH(0, 744, 900, 56),
      );
    });

    testWidgets('passes through content when navigation is omitted', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveNavigation(content: contentBox()),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('nav-content'))),
        const Rect.fromLTWH(0, 0, 900, 800),
      );
    });

    testWidgets('caps bottom navigation height to available space', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptiveNavigation(
          content: contentBox(),
          navigation: SizedBox(height: 1000, key: const ValueKey('nav-bar')),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('nav-content'))),
        const Rect.fromLTWH(0, 0, 720, 0),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('nav-bar'))),
        const Rect.fromLTWH(0, 0, 720, 800),
      );
    });

    testWidgets('caps start navigation width to available space', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveNavigation(
          content: contentBox(),
          navigation: SizedBox(width: 1000, key: const ValueKey('nav-rail')),
        ),
      );

      expect(
        tester.getRect(find.byKey(const ValueKey('nav-rail'))),
        const Rect.fromLTWH(0, 0, 900, 800),
      );
      expect(
        tester.getRect(find.byKey(const ValueKey('nav-content'))),
        const Rect.fromLTWH(900, 0, 0, 800),
      );
    });

    testWidgets('uses a finite width when horizontally unbounded', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: UnconstrainedBox(
            constrainedAxis: Axis.vertical,
            alignment: Alignment.topLeft,
            child: AdaptiveNavigation(
              content: contentBox(),
              navigation: const SizedBox(height: 56, key: ValueKey('nav-bar')),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(AdaptiveNavigation)),
        const Size(0, 600),
      );
    });
  });
}
