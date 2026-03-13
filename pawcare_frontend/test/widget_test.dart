import 'package:flutter_test/flutter_test.dart';
import 'package:pawcare_frontend/main.dart';

void main() {
  testWidgets('PawCare app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const PawCareApp());
    expect(find.text('PawCare AI'), findsOneWidget);
  });
}
