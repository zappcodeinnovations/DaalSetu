import 'package:daalsetu/widgets/company_type_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Company Type is a list of common types plus Other (the same as the web Registered Company page): what is
/// saved stays in the controller the form already submits.
void main() {
  Future<void> pump(WidgetTester tester, TextEditingController saved) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CompanyTypeField(
              controller: saved,
              selectionBuilder: (value, onTap) => ListTile(
                key: const ValueKey('type-picker'),
                title: Text(value ?? 'Select Company Type'),
                onTap: onTap,
              ),
              otherFieldBuilder: (other) => TextField(
                key: const ValueKey('type-other'),
                controller: other,
                decoration: const InputDecoration(hintText: 'Type the company type'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> choose(WidgetTester tester, String option) async {
    await tester.tap(find.byKey(const ValueKey('type-picker')));
    await tester.pumpAndSettle();
    // The list scrolls: Other is the last entry.
    await tester.scrollUntilVisible(find.text(option), 100, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)));
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a new company shows nothing chosen and no text box', (tester) async {
    final saved = TextEditingController();
    await pump(tester, saved);
    expect(find.text('Select Company Type'), findsOneWidget);
    expect(find.byKey(const ValueKey('type-other')), findsNothing);
    expect(saved.text, '');
  });

  testWidgets('the list has the common types and Other', (tester) async {
    await pump(tester, TextEditingController());
    await tester.tap(find.byKey(const ValueKey('type-picker')));
    await tester.pumpAndSettle();
    final scrollable = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable));
    for (final type in [...kCompanyTypePresets, kCompanyTypeOther]) {
      await tester.scrollUntilVisible(find.text(type), 100, scrollable: scrollable);
      expect(find.text(type), findsOneWidget, reason: type);
    }
  });

  testWidgets('picking a type saves it without a text box', (tester) async {
    final saved = TextEditingController();
    await pump(tester, saved);
    await choose(tester, 'Private Limited');
    expect(saved.text, 'Private Limited');
    expect(find.text('Private Limited'), findsOneWidget);
    expect(find.byKey(const ValueKey('type-other')), findsNothing);
  });

  testWidgets('Other opens a text box and what is typed is what is saved', (tester) async {
    final saved = TextEditingController(text: 'LLP');
    await pump(tester, saved);
    await choose(tester, kCompanyTypeOther);
    expect(find.byKey(const ValueKey('type-other')), findsOneWidget);
    expect(saved.text, '', reason: 'the earlier preset is not kept under Other');

    await tester.enterText(find.byKey(const ValueKey('type-other')), '  Producer Company ');
    expect(saved.text, 'Producer Company');

    // Back to a preset: the box goes away and the preset is saved.
    await choose(tester, 'HUF');
    expect(find.byKey(const ValueKey('type-other')), findsNothing);
    expect(saved.text, 'HUF');
  });

  testWidgets('a saved value that is not in the list opens as Other with the text filled', (tester) async {
    final saved = TextEditingController(text: 'Producer Company');
    await pump(tester, saved);
    expect(find.text(kCompanyTypeOther), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Producer Company'), findsOneWidget);
    expect(saved.text, 'Producer Company');
  });

  testWidgets('a saved preset opens with it chosen', (tester) async {
    final saved = TextEditingController(text: 'Partnership Firm');
    await pump(tester, saved);
    expect(find.text('Partnership Firm'), findsOneWidget);
    expect(find.byKey(const ValueKey('type-other')), findsNothing);
  });

  testWidgets('a company opened for editing after the form is built is shown, and clearing blanks it', (tester) async {
    final saved = TextEditingController();
    await pump(tester, saved);
    saved.text = 'Trust / Society';
    await tester.pump();
    expect(find.text('Trust / Society'), findsOneWidget);

    saved.text = 'Mandi Samiti';
    await tester.pump();
    expect(find.text(kCompanyTypeOther), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Mandi Samiti'), findsOneWidget);

    saved.clear();
    await tester.pump();
    expect(find.text('Select Company Type'), findsOneWidget);
    expect(find.byKey(const ValueKey('type-other')), findsNothing);
  });

  testWidgets('the typed type is cut at 100 characters', (tester) async {
    final saved = TextEditingController();
    await pump(tester, saved);
    await choose(tester, kCompanyTypeOther);
    await tester.enterText(find.byKey(const ValueKey('type-other')), 'A' * 130);
    expect(saved.text.length, kCompanyTypeMaxLength);
  });
}
