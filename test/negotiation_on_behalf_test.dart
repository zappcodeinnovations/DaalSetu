import 'package:daalsetu/modules/admin_catalog/view/on_behalf_actions.dart';
import 'package:daalsetu/utils/admin_on_behalf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// An Admin negotiating, accepting and rejecting for the Buyer or for the Seller.
void main() {
  Future<List<(String, bool, bool)>> pumpActions(WidgetTester tester, Map<String, dynamic> thread) async {
    final answers = <(String, bool, bool)>[];
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: OnBehalfActions(
          thread: thread,
          onAnswer: (party, accept, adminProposal) => answers.add((party, accept, adminProposal)),
        ),
      ),
    ));
    return answers;
  }

  testWidgets('the Buyer actions show only when the server allows them', (tester) async {
    final answers = await pumpActions(tester, {
      'can_admin_accept_for_buyer': true,
      'can_admin_reject_for_buyer': true,
    });
    expect(find.text('Buyer Action (on behalf)'), findsOneWidget);
    await tester.tap(find.text('Accept'));
    await tester.tap(find.text('Reject'));
    expect(answers, [('buyer', true, false), ('buyer', false, false)]);
  });

  testWidgets('nothing shows for a viewer who may not act for a party', (tester) async {
    await pumpActions(tester, {'can_admin_accept_for_buyer': false, 'pending_admin_proposal': true});
    expect(find.text('Accept'), findsNothing);
    expect(find.text('Reject'), findsNothing);
  });

  testWidgets('a pending Admin proposal can be answered for each party', (tester) async {
    final answers = await pumpActions(tester, {
      'pending_admin_proposal': true,
      'can_admin_answer_proposal_for_seller': true,
      'can_admin_answer_proposal_for_buyer': true,
    });
    expect(find.text('Admin Proposal: answer for Seller'), findsOneWidget);
    expect(find.text('Admin Proposal: answer for Buyer'), findsOneWidget);
    await tester.tap(find.text('Accept').first);
    expect(answers, [('seller', true, true)]);
  });

  test('"Send As" lists what the server allows', () {
    expect(sendAsOptions({'can_send_admin_proposal': true}), ['']);
    expect(
      sendAsOptions({
        'can_send_admin_proposal': true,
        'can_admin_counter_for_seller': true,
        'can_admin_counter_for_buyer': true,
      }),
      ['', 'seller', 'buyer'],
    );
    expect(sendAsOptions({'can_admin_counter_for_buyer': true}), ['buyer']);
    expect(sendAsOptions(const {}), isEmpty);
  });

  test("an Admin's counter for a party is a counter, not an acceptance", () {
    final row = {
      'action': 'negotiation_message',
      'actor_role': 'admin',
      'on_behalf_of': 'buyer',
      'counter_price': '2850',
    };
    expect(adminOnBehalfTitle(row), '');
    expect(adminCounterLabel(row), 'Admin on behalf of Buyer');
    expect(adminCounterLabel({'action': 'negotiation_message', 'actor_role': 'seller'}), '');
  });
}
