import 'package:daalsetu/modules/Auth/login/view/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('LoginScreen displays full DaalSetu logo unclipped with BoxFit.contain and padding',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoginScreen(),
      ),
    );

    // Initial frame
    await tester.pump();

    // Verify logo image
    final imageFinder = find.byWidgetPredicate(
      (w) => w is Image && (w.image is AssetImage) && (w.image as AssetImage).assetName == 'assets/images/thumb_logo.png',
    );
    expect(imageFinder, findsOneWidget);

    final imageWidget = tester.widget<Image>(imageFinder);
    expect(imageWidget.fit, BoxFit.contain);
    expect((imageWidget.image as AssetImage).assetName,
        'assets/images/thumb_logo.png');

    // The full logo, with room around it (never clipped into a circle)
    final paddingFinder = find.ancestor(
      of: imageFinder,
      matching: find.byType(Padding),
    );
    expect(paddingFinder, findsWidgets);
    expect(find.ancestor(of: imageFinder, matching: find.byType(ClipOval)), findsNothing);
  });

  testWidgets('LoginScreen shows Sign in with mobile, password, remember, forgot and create account (no KISOR)',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoginScreen(),
      ),
    );
    await tester.pump();

    expect(find.text('Sign in'), findsNWidgets(2));   // title and button
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Remember my number'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('KISOR'), findsNothing);
    expect(find.text('Operations control centre'), findsNothing);
  });
}
