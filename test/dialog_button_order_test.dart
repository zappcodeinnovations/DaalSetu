import 'dart:io';

import 'package:daalsetu/widgets/confirm_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// App-wide rule: Cancel comes first (left or top), followed by the primary action.
void main() {
  testWidgets('confirmActions puts Cancel before the primary button', (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Get.defaultDialog(
                title: 'Leave Branch',
                middleText: 'Are you sure?',
                actions: confirmActions(confirmText: 'YES, LEAVE', onConfirm: () {}),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final confirmPos = tester.getTopLeft(find.text('YES, LEAVE'));
    final cancelPos = tester.getTopLeft(find.text('CANCEL'));
    expect(cancelPos.dx, lessThan(confirmPos.dx));
  });

  testWidgets('confirmActions: equal-size buttons fit on a narrow phone and Cancel is boxed', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Get.defaultDialog(
                title: 'Request resubmission?',
                middleText: 'This will move the negotiation to the next step.',
                actions: confirmActions(confirmText: 'REQUEST RESUBMISSION', onConfirm: () {}),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final confirm = tester.getSize(find.widgetWithText(FilledButton, 'REQUEST RESUBMISSION'));
    final cancel = tester.getSize(find.widgetWithText(OutlinedButton, 'CANCEL'));
    expect(cancel, confirm);
    expect(confirm.height, greaterThanOrEqualTo(44));
    // Even gap between the two, not touching and not far apart.
    final gap = tester.getTopLeft(find.widgetWithText(FilledButton, 'REQUEST RESUBMISSION')).dx -
      tester.getTopRight(find.widgetWithText(OutlinedButton, 'CANCEL')).dx;
    expect(gap, inInclusiveRange(8, 14));
  });

  test('no dialog in lib/ puts a primary action before its dismissal action', () {
    final offenders = <String>[];
    final listStart = RegExp(r'actions:\s*\[');
    final button = RegExp(r'(?:FilledButton|ElevatedButton|TextButton|OutlinedButton)\s*\(');
    final dismissalLabel = RegExp(r'''['"](?:Cancel|CANCEL|Back|Keep|No)['"]''');
     int closingBracket(String source, int openIndex) {
       var depth = 0;
       String? quote;
       var escaped = false;
       for (var index = openIndex; index < source.length; index++) {
         final character = source[index];
         if (quote != null) {
           if (escaped) {
             escaped = false;
           } else if (character == r'\') {
             escaped = true;
           } else if (character == quote) {
             quote = null;
           }
           continue;
         }
         if (character == "'" || character == '"') {
           quote = character;
         } else if (character == '[') {
           depth++;
         } else if (character == ']' && --depth == 0) {
           return index;
         }
       }
       return -1;
     }

    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final text = file.readAsStringSync();
      for (final match in listStart.allMatches(text)) {
         final end = closingBracket(text, match.end - 1);
         if (end < 0) continue;
         final actions = text.substring(match.end, end);
        final buttons = button.allMatches(actions).toList();
        if (buttons.length < 2) continue;
        final firstAction = actions.substring(buttons.first.start, buttons[1].start);
        final remainingActions = actions.substring(buttons[1].start);
        if (!dismissalLabel.hasMatch(firstAction) && dismissalLabel.hasMatch(remainingActions)) {
          final line = '\n'.allMatches(text.substring(0, match.start)).length + 1;
          offenders.add('${file.path}:$line');
        }
      }
    }
    expect(offenders, isEmpty, reason: 'Put Cancel before the primary action:\n${offenders.join('\n')}');
  });
}
