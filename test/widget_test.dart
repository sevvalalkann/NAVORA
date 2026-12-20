import 'package:flutter_test/flutter_test.dart';
import 'package:navora/main.dart';

void main() {
  testWidgets('NAVORA ana ekran testi', (WidgetTester tester) async {
    await tester.pumpWidget(const NavoraApp());

    expect(find.text('NAVORA'), findsWidgets);
  });
}
