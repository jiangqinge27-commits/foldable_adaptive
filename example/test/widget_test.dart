import 'package:flutter_test/flutter_test.dart';

import 'package:foldable_adaptive_example/main.dart';

void main() {
  testWidgets('App renders the demo index', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Foldable Adaptive'), findsOneWidget);
    expect(find.text('Region Demo'), findsOneWidget);
  });
}
