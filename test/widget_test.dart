// test/widget_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_incubator/main.dart';

void main() {
  testWidgets('App launches without crashing', (WidgetTester tester) async {
    // Just verify the app widget tree can be built
    await tester.pumpWidget(const SmartIncubatorApp());
    expect(find.byType(SmartIncubatorApp), findsOneWidget);
  });
}
