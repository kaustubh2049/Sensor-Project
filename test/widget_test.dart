import 'package:flutter_test/flutter_test.dart';
import 'package:sl_project/main.dart';

void main() {
  testWidgets('App launches successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartHelmetApp());
    expect(find.text('Smart Helmet'), findsOneWidget);
  });
}
