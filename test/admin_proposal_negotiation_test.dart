import 'dart:convert';

import 'package:daalsetu/modules/admin_catalog/view/negotiation_page.dart';
import 'package:daalsetu/modules/products/model/offer_interest_model.dart';
import 'package:daalsetu/modules/shared/view/offer_interest_negotiation_chat_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Seller, Buyer and Admin all take part in the negotiation: the Admin sends proposals of its own, the
/// Seller and the Buyer answer them one by one, own messages sit on the right and every proposal says
/// what it is waiting for.
void main() {
  setUp(() {
    Get.testMode = true;
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'buyer'});
  });
  tearDown(() => Get.reset());

  Map<String, dynamic> row(
    String role,
    String price, {
    String id = '',
    int? round,
    bool mine = false,
    String status = 'countered',
    String kind = '',
    bool latest = false,
    String waiting = '',
    String sellerResponse = 'pending',
    String buyerResponse = 'pending',
    String message = '',
  }) => {
    'actor_role': role,
    'action': kind == 'admin' ? 'admin_proposal' : 'negotiation_message',
    'counter_price': price,
    'counter_quantity': '12.000',
    'price_unit': 'qtl',
    'quantity_unit': 'qtl',
    'timestamp': '2026-11-18T16:40:00',
    'is_mine': mine,
    if (message.isNotEmpty) 'message': message,
    if (id.isNotEmpty) ...{
      'proposal_id': id,
      'round': round,
      'is_admin_proposal': kind == 'admin',
      'proposal_status': status,
      'is_latest_proposal': latest,
      'waiting_for': waiting,
      'seller_response': sellerResponse,
      'buyer_response': buyerResponse,
    },
  };

  Map<String, dynamic> thread({
    List<Map<String, dynamic>>? messages,
    String viewer = 'buyer',
    bool adminPending = false,
    bool canRespond = false,
    bool canAcceptProposal = false,
    bool canReply = true,
    bool canSendAdminProposal = false,
    String latestProposalId = 'P3',
    bool canSellerAction = false,
    bool canBuyerAccept = false,
  }) => {
    'status': 'interested',
    'viewer_role': viewer,
    'product_title': 'MIX DAAL',
    'seller_price': '40.00',
    'available_quantity': '40.000',
    'price_unit': 'qtl',
    'quantity_unit': 'qtl',
    'buyer_display_id': 'BUY-20261105-F9PJ',
    'buyer_required_quantity': '40.000',
    'initial_offered_amount': '40.00',
    'offered_amount': '42.00',
    'required_quantity': '12.000',
    'delivery_date': '2099-01-02',
    'delivery_date_to': '2099-01-05',
    'created_at': '2026-11-18T16:33:00',
    'can_reply': canReply,
    'can_seller_accept': canSellerAction,
    'can_seller_action': canSellerAction,
    'can_seller_reject': false,
    'can_buyer_accept': canBuyerAccept,
    'can_buyer_reject': false,
    'is_read_only': false,
    'pending_admin_proposal': adminPending,
    'can_accept_proposal': canAcceptProposal,
    'can_reject_proposal': canRespond,
    'can_send_admin_proposal': canSendAdminProposal,
    'latest_proposal_id': latestProposalId,
    'messages': messages ?? const [],
  };

  List<Map<String, dynamic>> adminRounds() => [
    row('seller', '3000', id: 'P1', round: 1),
    row('buyer', '2900', id: 'P2', round: 2, mine: true),
    row(
      'admin',
      '2950',
      id: 'P3',
      round: 3,
      kind: 'admin',
      status: 'pending',
      latest: true,
      waiting: 'Buyer',
      sellerResponse: 'accepted',
      message: 'Meet in the middle',
    ),
    {
      'actor_role': 'seller',
      'action': 'proposal_response',
      'proposal_id': 'P3',
      'responder_role': 'seller',
      'decision': 'accepted',
      'round': 3,
      'is_admin_proposal': true,
      'timestamp': '2026-11-18T16:41:00',
    },
  ];

  Future<List<http.Request>> pumpChat(
    WidgetTester tester,
    Map<String, dynamic> body, {
    required bool isBuyer,
    Size size = const Size(400, 1700),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final posts = <http.Request>[];
    await http.runWithClient(() async {
      await tester.pumpWidget(
        GetMaterialApp(
          home: OfferInterestNegotiationChatView(productId: 7, interestId: 9, isBuyer: isBuyer),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // The chat scrolls to the latest message once the thread is loaded.
      await tester.pumpAndSettle();
    }, () => MockClient((request) async {
      if (request.method == 'POST') posts.add(request);
      return http.Response(
        jsonEncode({'success': true, 'data': body, 'message': 'ok'}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }));
    return posts;
  }

  /// Taps [target] and then confirms the dialog with its own [confirm] button.
  Future<List<http.Request>> tapAndConfirm(
    WidgetTester tester,
    Finder target,
    String confirm,
    Map<String, dynamic> body,
  ) async {
    final posts = <http.Request>[];
    await http.runWithClient(() async {
      await tester.tap(target);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(confirm)));
      await tester.pumpAndSettle();
    }, () => MockClient((request) async {
      if (request.method == 'POST') posts.add(request);
      return http.Response(
        jsonEncode({'success': true, 'data': body, 'message': 'Your response is recorded.'}),
        200,
        headers: {'content-type': 'application/json'},
      );
    }));
    return posts;
  }

  Alignment cardSide(WidgetTester tester, Finder inside) {
    final align = tester.widget<Align>(find.ancestor(of: inside, matching: find.byType(Align)).first);
    return align.alignment as Alignment;
  }

  testWidgets('an Admin proposal is a card of its own with the Seller and Buyer answers and its status', (tester) async {
    await pumpChat(
      tester,
      thread(messages: adminRounds(), adminPending: true, canRespond: true, canAcceptProposal: true),
      isBuyer: true,
    );
    expect(find.text('Admin Proposal · Round 3'), findsOneWidget);
    expect(find.text('Seller response: Accepted'), findsOneWidget);
    expect(find.text('Buyer response: Pending'), findsOneWidget);
    expect(find.text('Waiting for Buyer'), findsOneWidget);
    expect(find.byKey(const Key('negotiation-status-pending')), findsOneWidget);
    expect(find.text('Meet in the middle'), findsOneWidget);
    // The earlier rounds stay in the chat, marked as countered.
    expect(find.text('Counter Proposal · Round 1'), findsOneWidget);
    expect(find.text('Counter Proposal · Round 2'), findsOneWidget);
    expect(find.byKey(const Key('negotiation-status-countered')), findsNWidgets(2));
    // The Seller's answer is a small note between the proposals.
    expect(find.textContaining('Seller accepted the Admin proposal (Round 3)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('own messages are on the right, the others on the left', (tester) async {
    await pumpChat(tester, thread(messages: adminRounds(), adminPending: true), isBuyer: true);
    expect(cardSide(tester, find.text('You · Buyer')), Alignment.centerRight);
    expect(cardSide(tester, find.text('Admin Proposal · Round 3')), Alignment.centerLeft);
    expect(cardSide(tester, find.text('Counter Proposal · Round 1')), Alignment.centerLeft);
  });

  testWidgets('Accept and Reject sit on the Admin proposal and send the answer for that proposal', (tester) async {
    final body = thread(messages: adminRounds(), adminPending: true, canRespond: true, canAcceptProposal: true);
    await pumpChat(tester, body, isBuyer: true);
    expect(find.byKey(const Key('negotiation-proposal-accept')), findsOneWidget);
    expect(find.byKey(const Key('negotiation-proposal-reject')), findsOneWidget);
    // The bottom bar does not repeat them while the Admin proposal is open.
    expect(find.byKey(const Key('compact-accept')), findsNothing);
    expect(find.text('Accept Interest'), findsNothing);

    final posts = await tapAndConfirm(tester, find.byKey(const Key('negotiation-proposal-accept')), 'Accept', body);
    expect(posts, isNotEmpty);
    expect(posts.first.url.path, endsWith('/proposals/P3/respond/'));
    expect(jsonDecode(posts.first.body), {'decision': 'accept'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('rejecting the Admin proposal keeps the negotiation open', (tester) async {
    final body = thread(messages: adminRounds(), adminPending: true, canRespond: true, canAcceptProposal: true);
    await pumpChat(tester, body, isBuyer: true);
    final posts = await tapAndConfirm(tester, find.byKey(const Key('negotiation-proposal-reject')), 'Reject', body);
    expect(posts.first.url.path, endsWith('/proposals/P3/respond/'));
    expect(jsonDecode(posts.first.body), {'decision': 'reject'});
    expect(posts.first.url.path, isNot(contains('reject-interest')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('someone who already answered has no Accept / Reject, and a proposal that was answered has none', (tester) async {
    await pumpChat(
      tester,
      thread(messages: adminRounds(), adminPending: true, canRespond: false),
      isBuyer: false,
    );
    expect(find.byKey(const Key('negotiation-proposal-accept')), findsNothing);
    expect(find.byKey(const Key('negotiation-proposal-reject')), findsNothing);
    expect(find.text('Seller response: Accepted'), findsOneWidget);
  });

  testWidgets('the Seller rejects a Buyer proposal as a proposal: the negotiation is not closed', (tester) async {
    final rounds = [row('buyer', '2900', id: 'P1', round: 1, status: 'pending', latest: true, waiting: 'Seller')];
    final body = {
      ...thread(messages: rounds, viewer: 'seller', canRespond: true, canSellerAction: true, latestProposalId: 'P1'),
      'can_seller_reject': true,
    };
    await pumpChat(tester, body, isBuyer: false);
    final posts = await tapAndConfirm(tester, find.widgetWithText(OutlinedButton, 'Reject').first, 'Reject', body);
    expect(posts, isNotEmpty);
    expect(posts.first.url.path, endsWith('/proposals/P1/respond/'));
    expect(jsonDecode(posts.first.body), {'decision': 'reject'});
    expect(tester.takeException(), isNull);
  });

  group('Admin negotiation page', () {
    Future<List<http.Request>> pumpAdmin(WidgetTester tester, Map<String, dynamic> body) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final posts = <http.Request>[];
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            GetMaterialApp(
              home: NegotiationPage(
                offerId: '7',
                offerTitle: 'Test offer',
                interest: OfferInterestModel.fromJson({'interest_id': 11, 'status': 'interested'}),
              ),
            ),
          );
          await tester.pumpAndSettle();
          // Fill and send the proposal.
          if (body['can_send_admin_proposal'] == true) {
            await tester.enterText(find.byType(TextFormField).at(0), '2950');
            await tester.enterText(find.byType(TextFormField).at(1), '12');
            await tester.ensureVisible(find.text('Send Proposal'));
            await tester.tap(find.text('Send Proposal'));
            await tester.pumpAndSettle();
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        },
        () => MockClient((request) async {
          if (request.method == 'POST') posts.add(request);
          return http.Response(
            jsonEncode({'success': true, 'data': body, 'message': 'Sent'}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      return posts;
    }

    testWidgets('the Admin form has price, quantity, delivery period and a message, and sends an Admin proposal', (tester) async {
      final posts = await pumpAdmin(
        tester,
        thread(
          viewer: 'admin',
          messages: [row('seller', '3000', id: 'P1', round: 1)],
          canSendAdminProposal: true,
          canReply: true,
          latestProposalId: 'P1',
        ),
      );
      expect(posts, hasLength(1));
      expect(posts.first.url.path, '/api/offers/7/interests/11/admin-proposal/');
      final sent = jsonDecode(posts.first.body) as Map<String, dynamic>;
      expect(sent['price'], '2950');
      expect(sent['quantity'], '12');
      // Delivery period starts from the current terms.
      expect(sent['delivery_from'], '2099-01-02');
      expect(sent['delivery_to'], '2099-01-05');
      expect(sent.containsKey('counter_bag_count'), isFalse);
    });

    testWidgets('the Admin proposal is on the right, with the Seller and Buyer answers; no form while it is open', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final rounds = [
        row('buyer', '2900', id: 'P1', round: 1),
        row('admin', '2950', id: 'P2', round: 2, kind: 'admin', status: 'pending', latest: true,
            waiting: 'Buyer', sellerResponse: 'accepted', mine: true),
        {
          'actor_role': 'seller',
          'action': 'proposal_response',
          'proposal_id': 'P2',
          'responder_role': 'seller',
          'decision': 'accepted',
          'round': 2,
          'is_admin_proposal': true,
          'timestamp': '2026-11-18T16:41:00',
        },
      ];
      final body = {
        ...thread(viewer: 'admin', messages: rounds, adminPending: true, canReply: false, latestProposalId: 'P2'),
        'blocked_reason': 'Waiting for the Seller and the Buyer to respond to the Admin proposal.',
        'waiting_for_response': false,
      };
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            GetMaterialApp(
              home: NegotiationPage(
                offerId: '7',
                offerTitle: 'Test offer',
                interest: OfferInterestModel.fromJson({'interest_id': 11, 'status': 'interested'}),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Admin Proposal · Round 2'), findsOneWidget);
          expect(find.text('Seller response: Accepted'), findsOneWidget);
          expect(find.text('Buyer response: Pending'), findsOneWidget);
          expect(find.textContaining('Seller accepted the Admin proposal (Round 2)'), findsOneWidget);
          expect(find.text('You · Admin'), findsOneWidget);
          expect(cardSide(tester, find.text('Admin Proposal · Round 2')), Alignment.centerRight);
          expect(cardSide(tester, find.text('Counter Proposal · Round 1')), Alignment.centerLeft);
          expect(find.text('Send Proposal'), findsNothing);
          expect(find.text('Waiting for the Seller and the Buyer to respond to the Admin proposal.'), findsOneWidget);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        },
        () => MockClient(
          (_) async => http.Response(
            jsonEncode({'success': true, 'data': body}),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
