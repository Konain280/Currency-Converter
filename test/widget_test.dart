import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:currency_converter_app/main.dart';

void main() {
  testWidgets('FXPulse starts on the converter screen', (tester) async {
    // Give the local preferences plugin an in-memory store for this test.
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const FXPulseApp());

    expect(find.text('currency converter'), findsOneWidget);
    expect(find.text('Markets'), findsNothing);
  });
}
