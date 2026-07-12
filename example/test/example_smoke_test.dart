import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:foldable_adaptive_example/main.dart';

void main() {
  group('Example smoke tests', () {
    testWidgets('app launches and shows demo list', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      expect(find.text('Foldable Adaptive'), findsOneWidget);
      expect(find.text('Region Demo'), findsOneWidget);
      expect(find.text('Grid Demo'), findsOneWidget);
      expect(find.text('Panel Demo'), findsOneWidget);
      expect(find.text('Content Demo'), findsOneWidget);
      expect(find.text('Facts Demo'), findsOneWidget);
      expect(find.text('Custom Policy Demo'), findsOneWidget);
    });

    testWidgets('navigates to region demo and responds to width', (
      WidgetTester tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(400, 800));
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Region Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Region Demo'), findsWidgets);
      expect(find.byKey(const ValueKey('region.feed')), findsOneWidget);
      expect(find.byKey(const ValueKey('region.detail')), findsNothing);

      await tester.tap(find.text('Feed item 2'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('region.feed')), findsNothing);
      expect(find.byKey(const ValueKey('region.detail')), findsOneWidget);
      expect(find.text('Feed item 2'), findsOneWidget);

      // Wider surface should show both regions side by side.
      await tester.binding.setSurfaceSize(const Size(900, 800));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('region.feed')), findsOneWidget);
      expect(find.byKey(const ValueKey('region.detail')), findsOneWidget);
      expect(find.text('Feed item 2'), findsWidgets);
    });

    testWidgets('navigates to grid demo', (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Grid Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Grid Demo'), findsWidgets);
      expect(find.byType(Icon), findsWidgets);
    });

    testWidgets('navigates to panel demo', (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Panel Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Panel Demo'), findsWidgets);
      expect(find.text('Show Panel'), findsOneWidget);

      await tester.tap(find.text('Show Panel'));
      await tester.pumpAndSettle();
      expect(find.text('Panel Content'), findsOneWidget);
    });

    testWidgets('navigates to content demo', (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Content Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Content Demo'), findsWidgets);
      expect(find.byType(TextField), findsWidgets);
    });

    testWidgets('navigates to facts demo', (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Facts Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Foldable Facts'), findsOneWidget);
    });

    testWidgets('navigates to custom policy demo', (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Custom Policy Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Custom Policy Demo'), findsWidgets);
      expect(find.text('Custom Layout'), findsOneWidget);
    });

    testWidgets('custom policy lays out every child at compact width', (
      WidgetTester tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(400, 800));
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Custom Policy Demo'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Primary'), findsOneWidget);
    });
  });
}
