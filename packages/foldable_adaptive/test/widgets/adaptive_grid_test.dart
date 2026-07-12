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

  group('AdaptiveGrid', () {
    Widget item(String label) => SizedBox.expand(key: ValueKey('item-$label'));

    testWidgets('validates minItemWidth must be positive', (tester) async {
      await pumpAtSize(
        tester,
        const Size(400, 400),
        AdaptiveGrid(minItemWidth: 0, children: const [SizedBox.shrink()]),
      );
      expect(tester.takeException(), isA<ArgumentError>());
    });

    testWidgets('validates horizontalSpacing must be non-negative', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(400, 400),
        AdaptiveGrid(
          minItemWidth: 100,
          horizontalSpacing: -1,
          children: const [SizedBox.shrink()],
        ),
      );
      expect(tester.takeException(), isA<ArgumentError>());
    });

    testWidgets('validates verticalSpacing must be non-negative', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(400, 400),
        AdaptiveGrid(
          minItemWidth: 100,
          verticalSpacing: -1,
          children: const [SizedBox.shrink()],
        ),
      );
      expect(tester.takeException(), isA<ArgumentError>());
    });

    testWidgets('validates childAspectRatio must be positive', (tester) async {
      await pumpAtSize(
        tester,
        const Size(400, 400),
        AdaptiveGrid(
          minItemWidth: 100,
          childAspectRatio: 0,
          children: const [SizedBox.shrink()],
        ),
      );
      expect(tester.takeException(), isA<ArgumentError>());
    });

    testWidgets('lays out one column when width is below minItemWidth', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(390, 800),
        AdaptiveGrid(minItemWidth: 400, children: [item('a')]),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('item-a')));
      expect(rect, const Rect.fromLTWH(0, 0, 390, 390));
    });

    testWidgets('matrix widths produce expected columns and item widths', (
      tester,
    ) async {
      Future<void> expectGrid(Size size, int columns, double itemWidth) async {
        await pumpAtSize(
          tester,
          size,
          AdaptiveGrid(
            minItemWidth: 200,
            children: List.generate(columns * 2, (i) => item(i.toString())),
          ),
        );

        for (var row = 0; row < 2; row++) {
          for (var col = 0; col < columns; col++) {
            final index = row * columns + col;
            final rect = tester.getRect(find.byKey(ValueKey('item-$index')));
            expect(rect.left, col * itemWidth);
            expect(rect.top, row * itemWidth);
            expect(rect.width, itemWidth);
            expect(rect.height, itemWidth);
          }
        }
      }

      await expectGrid(const Size(390, 800), 1, 390);
      await expectGrid(const Size(600, 800), 3, 200);
      await expectGrid(const Size(720, 800), 3, 240);
      await expectGrid(const Size(840, 800), 4, 210);
      await expectGrid(const Size(900, 800), 4, 225);
      await expectGrid(const Size(1200, 800), 6, 200);
    });

    testWidgets('honors horizontal and vertical spacing', (tester) async {
      await pumpAtSize(
        tester,
        const Size(230, 400),
        AdaptiveGrid(
          minItemWidth: 100,
          horizontalSpacing: 10,
          verticalSpacing: 20,
          childAspectRatio: 1,
          children: [item('0'), item('1')],
        ),
      );

      final first = tester.getRect(find.byKey(const ValueKey('item-0')));
      final second = tester.getRect(find.byKey(const ValueKey('item-1')));
      expect(first, const Rect.fromLTWH(0, 0, 110, 110));
      expect(second, const Rect.fromLTWH(120, 0, 110, 110));
    });

    testWidgets('uses childAspectRatio to determine item height', (
      tester,
    ) async {
      await pumpAtSize(
        tester,
        const Size(400, 800),
        AdaptiveGrid(
          minItemWidth: 250,
          childAspectRatio: 2,
          children: [item('0')],
        ),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('item-0')));
      expect(rect.width, 400);
      expect(rect.height, 200);
    });

    testWidgets('does not overflow on very narrow widths', (tester) async {
      await pumpAtSize(
        tester,
        const Size(10, 100),
        AdaptiveGrid(minItemWidth: 200, children: [item('0')]),
      );

      final rect = tester.getRect(find.byKey(const ValueKey('item-0')));
      expect(rect, const Rect.fromLTWH(0, 0, 10, 10));
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps keyed children stable across pumps', (tester) async {
      await pumpAtSize(
        tester,
        const Size(600, 800),
        AdaptiveGrid(
          minItemWidth: 200,
          children: [item('a'), item('b'), item('c')],
        ),
      );

      await pumpAtSize(
        tester,
        const Size(840, 800),
        AdaptiveGrid(
          minItemWidth: 200,
          children: [item('a'), item('b'), item('c')],
        ),
      );

      expect(find.byKey(const ValueKey('item-a')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-b')), findsOneWidget);
      expect(find.byKey(const ValueKey('item-c')), findsOneWidget);
    });

    testWidgets('falls back to minItemWidth when local width is unbounded', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1000, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              AdaptiveGrid(minItemWidth: 120, children: [item('a')]),
              const SizedBox(width: 50),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final rect = tester.getRect(find.byKey(const ValueKey('item-a')));
      expect(rect.width, 120);
      expect(rect.height, 120);
    });

    testWidgets('preserves child state by caller key when children reorder', (
      tester,
    ) async {
      Future<void> pumpGrid(List<Widget> children) async {
        await tester.binding.setSurfaceSize(const Size(1000, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: AdaptiveGrid(minItemWidth: 200, children: children),
            ),
          ),
        );
      }

      await pumpGrid([
        _CounterBox(key: const ValueKey('counter-a')),
        _CounterBox(key: const ValueKey('counter-b')),
      ]);

      await tester.tap(find.byKey(const ValueKey('counter-a')));
      await tester.pump();
      expect(_readCount(tester, const ValueKey('counter-a')), 'count:1');

      await pumpGrid([
        _CounterBox(key: const ValueKey('counter-b')),
        _CounterBox(key: const ValueKey('counter-a')),
      ]);

      expect(_readCount(tester, const ValueKey('counter-a')), 'count:1');
      expect(_readCount(tester, const ValueKey('counter-b')), 'count:0');
    });
  });
}

String _readCount(WidgetTester tester, ValueKey<String> key) {
  final finder = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Text),
  );
  final text = tester.widget<Text>(finder);
  return text.data!;
}

class _CounterBox extends StatefulWidget {
  const _CounterBox({super.key});

  @override
  State<_CounterBox> createState() => _CounterBoxState();
}

class _CounterBoxState extends State<_CounterBox> {
  var _count = 0;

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
