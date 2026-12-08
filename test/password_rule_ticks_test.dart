import 'package:daalsetu/modules/Auth/widgets/auth_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Create account: each password rule gets its own tick as it is met.
void main() {
  Future<void> type(WidgetTester tester, String password) => tester.pumpWidget(
        MaterialApp(home: Scaffold(body: PasswordStrength(password: password, personal: const ['Ravi', '9700000002']))),
      );

  testWidgets('a tick appears next to each rule that is met', (tester) async {
    await type(tester, '');
    expect(find.byIcon(Icons.check_rounded), findsNothing);

    await type(tester, '1234'); // only "Not your name, email or mobile"
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await type(tester, 'toor'); // not only numbers, still too short
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));

    await type(tester, 'toordal2026');
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(3));
  });
}
