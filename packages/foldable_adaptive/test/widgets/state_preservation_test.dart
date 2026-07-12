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
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: size.width, height: size.height, child: child),
        ),
      ),
    );
  }

  final primaryKey = const ValueKey('primary');
  final secondaryKey = const ValueKey('secondary');
  final navigationKey = const ValueKey('navigation');

  String readCount(WidgetTester tester, ValueKey<String> key) {
    final finder = find.descendant(
      of: find.byKey(key),
      matching: find.byType(Text),
    );
    final text = tester.widget<Text>(finder);
    return text.data!;
  }

  Future<void> tapCount(WidgetTester tester, ValueKey<String> key) async {
    await tester.tap(find.byKey(key));
    await tester.pump();
  }

  group('AdaptiveRegionLayout state preservation', () {
    testWidgets('primary counter survives width and fold transitions', (
      tester,
    ) async {
      var disposals = 0;
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          primary: _CounterBox(key: primaryKey, onDispose: () => disposals++),
          secondary: _CounterBox(key: secondaryKey),
          navigation: _CounterBox(key: navigationKey),
        ),
      );

      await tapCount(tester, primaryKey);
      await tapCount(tester, primaryKey);
      expect(readCount(tester, primaryKey), 'count:2');
      expect(disposals, 0);

      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveRegionLayout(
          primary: _CounterBox(key: primaryKey, onDispose: () => disposals++),
          secondary: _CounterBox(key: secondaryKey),
          navigation: _CounterBox(key: navigationKey),
        ),
      );
      await tapCount(tester, primaryKey);
      expect(readCount(tester, primaryKey), 'count:3');
      expect(disposals, 0);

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
          primary: _CounterBox(key: primaryKey, onDispose: () => disposals++),
          secondary: _CounterBox(key: secondaryKey),
          navigation: _CounterBox(key: navigationKey),
        ),
      );
      await tapCount(tester, primaryKey);
      expect(readCount(tester, primaryKey), 'count:4');
      expect(disposals, 0);

      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          primary: _CounterBox(key: primaryKey, onDispose: () => disposals++),
          secondary: _CounterBox(key: secondaryKey),
          navigation: _CounterBox(key: navigationKey),
        ),
      );
      await tapCount(tester, primaryKey);
      expect(readCount(tester, primaryKey), 'count:5');
      expect(disposals, 0);
    });

    testWidgets('primary scroll offset survives transitions', (tester) async {
      var disposals = 0;
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          primary: _ScrollBox(
            key: primaryKey,
            controller: controller,
            onDispose: () => disposals++,
          ),
          secondary: _CounterBox(key: secondaryKey),
          navigation: _CounterBox(key: navigationKey),
        ),
      );

      controller.jumpTo(123);
      await tester.pump();
      expect(controller.offset, 123);
      expect(disposals, 0);

      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveRegionLayout(
          primary: _ScrollBox(
            key: primaryKey,
            controller: controller,
            onDispose: () => disposals++,
          ),
          secondary: _CounterBox(key: secondaryKey),
          navigation: _CounterBox(key: navigationKey),
        ),
      );
      expect(controller.offset, 123);
      expect(disposals, 0);

      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          primary: _ScrollBox(
            key: primaryKey,
            controller: controller,
            onDispose: () => disposals++,
          ),
          secondary: _CounterBox(key: secondaryKey),
          navigation: _CounterBox(key: navigationKey),
        ),
      );
      expect(controller.offset, 123);
      expect(disposals, 0);
    });

    testWidgets('secondary counter persists while offstage and after visible', (
      tester,
    ) async {
      var disposals = 0;
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          activeRegion: 1,
          primary: _CounterBox(key: primaryKey),
          secondary: _CounterBox(
            key: secondaryKey,
            onDispose: () => disposals++,
          ),
          navigation: _CounterBox(key: navigationKey),
        ),
      );

      await tapCount(tester, secondaryKey);
      await tapCount(tester, secondaryKey);
      expect(readCount(tester, secondaryKey), 'count:2');

      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          activeRegion: 0,
          primary: _CounterBox(key: primaryKey),
          secondary: _CounterBox(
            key: secondaryKey,
            onDispose: () => disposals++,
          ),
          navigation: _CounterBox(key: navigationKey),
        ),
      );

      expect(
        find.ancestor(
          of: find.byKey(secondaryKey, skipOffstage: false),
          matching: find.byType(Offstage, skipOffstage: false),
        ),
        findsOneWidget,
      );
      expect(disposals, 0);

      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          activeRegion: 1,
          primary: _CounterBox(key: primaryKey),
          secondary: _CounterBox(
            key: secondaryKey,
            onDispose: () => disposals++,
          ),
          navigation: _CounterBox(key: navigationKey),
        ),
      );

      expect(readCount(tester, secondaryKey), 'count:2');
      expect(disposals, 0);
    });

    testWidgets('activeRegion is caller-owned and clamped', (tester) async {
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          activeRegion: 0,
          primary: _CounterBox(key: primaryKey),
          secondary: _CounterBox(key: secondaryKey),
        ),
      );
      expect(readCount(tester, primaryKey), 'count:0');

      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          activeRegion: 1,
          primary: _CounterBox(key: primaryKey),
          secondary: _CounterBox(key: secondaryKey),
        ),
      );
      expect(readCount(tester, secondaryKey), 'count:0');

      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveRegionLayout(
          activeRegion: 5,
          primary: _CounterBox(key: primaryKey),
          secondary: _CounterBox(key: secondaryKey),
        ),
      );
      expect(readCount(tester, primaryKey), 'count:0');
    });
  });

  group('AdaptiveNavigation state preservation', () {
    testWidgets('navigation state survives bottom/start/bottom transitions', (
      tester,
    ) async {
      var disposals = 0;
      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptiveNavigation(
          content: _CounterBox(key: primaryKey),
          navigation: _CounterBox(
            key: navigationKey,
            onDispose: () => disposals++,
          ),
        ),
      );

      await tapCount(tester, navigationKey);
      await tapCount(tester, navigationKey);
      expect(readCount(tester, navigationKey), 'count:2');
      expect(disposals, 0);

      await pumpAtSize(
        tester,
        const Size(900, 800),
        AdaptiveNavigation(
          content: _CounterBox(key: primaryKey),
          navigation: _CounterBox(
            key: navigationKey,
            onDispose: () => disposals++,
          ),
        ),
      );

      await tapCount(tester, navigationKey);
      expect(readCount(tester, navigationKey), 'count:3');
      expect(disposals, 0);

      await pumpAtSize(
        tester,
        const Size(720, 800),
        AdaptiveNavigation(
          content: _CounterBox(key: primaryKey),
          navigation: _CounterBox(
            key: navigationKey,
            onDispose: () => disposals++,
          ),
        ),
      );

      await tapCount(tester, navigationKey);
      expect(readCount(tester, navigationKey), 'count:4');
      expect(disposals, 0);
    });

    testWidgets(
      'content state survives navigation appearing and disappearing',
      (tester) async {
        var contentDisposals = 0;
        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveNavigation(
            content: _CounterBox(
              key: primaryKey,
              onDispose: () => contentDisposals++,
            ),
          ),
        );

        await tapCount(tester, primaryKey);
        expect(readCount(tester, primaryKey), 'count:1');
        expect(contentDisposals, 0);

        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveNavigation(
            content: _CounterBox(
              key: primaryKey,
              onDispose: () => contentDisposals++,
            ),
            navigation: _CounterBox(key: navigationKey),
          ),
        );

        expect(readCount(tester, primaryKey), 'count:1');
        expect(contentDisposals, 0);

        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptiveNavigation(
            content: _CounterBox(
              key: primaryKey,
              onDispose: () => contentDisposals++,
            ),
          ),
        );

        expect(readCount(tester, primaryKey), 'count:1');
        expect(contentDisposals, 0);
      },
    );
  });

  group('AdaptivePanel state preservation', () {
    final contentKey = const ValueKey('panel-content');
    final panelKey = const ValueKey('panel-aux');

    testWidgets(
      'content and panel counters survive bottom/side/center/bottom transitions',
      (tester) async {
        var contentDisposals = 0;
        var panelDisposals = 0;

        await pumpAtSize(
          tester,
          const Size(390, 800),
          AdaptivePanel(
            content: _CounterBox(
              key: contentKey,
              onDispose: () => contentDisposals++,
            ),
            panel: _CounterBox(
              key: panelKey,
              onDispose: () => panelDisposals++,
            ),
          ),
        );

        await tapCount(tester, contentKey);
        await tapCount(tester, panelKey);
        await tapCount(tester, panelKey);
        expect(readCount(tester, contentKey), 'count:1');
        expect(readCount(tester, panelKey), 'count:2');
        expect(contentDisposals, 0);
        expect(panelDisposals, 0);

        await pumpAtSize(
          tester,
          const Size(720, 800),
          AdaptivePanel(
            content: _CounterBox(
              key: contentKey,
              onDispose: () => contentDisposals++,
            ),
            panel: _CounterBox(
              key: panelKey,
              onDispose: () => panelDisposals++,
            ),
          ),
        );

        expect(readCount(tester, contentKey), 'count:1');
        expect(readCount(tester, panelKey), 'count:2');
        expect(contentDisposals, 0);
        expect(panelDisposals, 0);
        await tapCount(tester, contentKey);
        expect(readCount(tester, contentKey), 'count:2');

        await pumpAtSize(
          tester,
          const Size(900, 800),
          AdaptivePanel(
            content: _CounterBox(
              key: contentKey,
              onDispose: () => contentDisposals++,
            ),
            panel: _CounterBox(
              key: panelKey,
              onDispose: () => panelDisposals++,
            ),
          ),
        );

        expect(readCount(tester, contentKey), 'count:2');
        expect(readCount(tester, panelKey), 'count:2');
        expect(contentDisposals, 0);
        expect(panelDisposals, 0);

        await pumpAtSize(
          tester,
          const Size(390, 800),
          AdaptivePanel(
            content: _CounterBox(
              key: contentKey,
              onDispose: () => contentDisposals++,
            ),
            panel: _CounterBox(
              key: panelKey,
              onDispose: () => panelDisposals++,
            ),
          ),
        );

        expect(readCount(tester, contentKey), 'count:2');
        expect(readCount(tester, panelKey), 'count:2');
        expect(contentDisposals, 0);
        expect(panelDisposals, 0);
      },
    );

    testWidgets('content state survives panel appearing and disappearing', (
      tester,
    ) async {
      var contentDisposals = 0;
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptivePanel(
          content: _CounterBox(
            key: contentKey,
            onDispose: () => contentDisposals++,
          ),
        ),
      );

      await tapCount(tester, contentKey);
      expect(readCount(tester, contentKey), 'count:1');
      expect(contentDisposals, 0);

      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptivePanel(
          content: _CounterBox(
            key: contentKey,
            onDispose: () => contentDisposals++,
          ),
          panel: _CounterBox(key: panelKey),
        ),
      );

      expect(readCount(tester, contentKey), 'count:1');
      expect(contentDisposals, 0);

      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptivePanel(
          content: _CounterBox(
            key: contentKey,
            onDispose: () => contentDisposals++,
          ),
        ),
      );

      expect(readCount(tester, contentKey), 'count:1');
      expect(contentDisposals, 0);
    });
  });
}

class _CounterBox extends StatefulWidget {
  const _CounterBox({super.key, this.onDispose});

  final VoidCallback? onDispose;

  @override
  State<_CounterBox> createState() => _CounterBoxState();
}

class _CounterBoxState extends State<_CounterBox> {
  var _count = 0;

  @override
  void dispose() {
    widget.onDispose?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _count++),
      child: Container(
        color: const Color(0xFF0000FF),
        child: Text('count:$_count', textDirection: TextDirection.ltr),
      ),
    );
  }
}

class _ScrollBox extends StatefulWidget {
  const _ScrollBox({super.key, required this.controller, this.onDispose});

  final ScrollController controller;
  final VoidCallback? onDispose;

  @override
  State<_ScrollBox> createState() => _ScrollBoxState();
}

class _ScrollBoxState extends State<_ScrollBox> {
  @override
  void dispose() {
    widget.onDispose?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: widget.controller,
      children: [Container(height: 2000, color: const Color(0xFF00FF00))],
    );
  }
}
