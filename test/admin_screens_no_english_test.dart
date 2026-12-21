import 'dart:convert';

import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_detail_config.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:daalsetu/modules/admin_catalog/model/admin_record.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_module_list_screen.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_record_detail_screen.dart';
import 'package:daalsetu/modules/admin_catalog/view/negotiation_page.dart';
import 'package:daalsetu/modules/admin_catalog/view/stock_history_dialog.dart';
import 'package:daalsetu/modules/admin_catalog/view/transport_bids_sheet.dart';
import 'package:daalsetu/modules/admin_dc/model/admin_challan_model.dart';
import 'package:daalsetu/modules/admin_dc/widgets/admin_challan_card.dart';
import 'package:daalsetu/modules/admin_notifications/controller/admin_notification_controller.dart';
import 'package:daalsetu/modules/admin_notifications/model/admin_notification_model.dart';
import 'package:daalsetu/modules/admin_notifications/view/admin_notification_view.dart';
import 'package:daalsetu/modules/admin_reports/model/branch_report_model.dart';
import 'package:daalsetu/modules/admin_reports/widgets/branch_report_card.dart';
import 'package:daalsetu/modules/products/model/offer_interest_model.dart';
import 'package:daalsetu/modules/users/controller/user_controller.dart';
import 'package:daalsetu/modules/users/model/user_model.dart';
import 'package:daalsetu/modules/users/view/user_detail_screen.dart';
import 'package:daalsetu/modules/users/view/user_view.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_branch_settings_screen.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_brokerage_bills_screen.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_category_master_screen.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_complaints_view.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_offers_list_screen.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_permissions_matrix_screen.dart';
import 'package:daalsetu/modules/analytics/view/my_analytics_screen.dart';
import 'package:daalsetu/modules/contracts/view/contract_details_view.dart';
import 'package:daalsetu/modules/contracts/view/contract_view.dart';
import 'package:daalsetu/modules/kyc_users/view/kyc_review_screen.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/modules/profile/model/profile_model.dart';
import 'package:daalsetu/modules/profile/view/profile_page.dart';
import 'package:daalsetu/modules/settings/view/settings_page.dart';
import 'package:daalsetu/modules/users/view/add_user_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens the admin screens in Hindi, Marathi and Gujarati with what the server really sends (English statuses,
/// units, dates, roles) and fails on any English left. "Zqname" stands for everything a user typed.
class _Users extends UserController {
  @override
  Future<void> fetchUsers() async {}
}

class _Profile extends ProfileController {
  @override
  Future<void> fetchProfile({bool showError = false, bool silent = false}) async {}
}

class _Notifications extends AdminNotificationController {
  @override
  Future<void> fetchNotifications({bool isRefresh = false}) async {}
  @override
  Future<void> fetchUnreadCount() async {}
}

/// Written the same way in every language: names, codes, AM / PM.
final _allowed = RegExp(r'zqname|DaalSetu|CMP-\d+|JBC\d+|\bv\d|^Z$|\b(KYC|GTV|GST|PAN|OTD|AM|PM|ID|RC|IFSC|PDF|OTP|QA|L\d)\b', caseSensitive: false);

Set<String> _english(WidgetTester tester) => {
      for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText, skipOffstage: false)))
        if (!RegExp(r'^[\uE000-\uF8FF]|^[\u{F0000}-\u{10FFFF}]', unicode: true).hasMatch(p.text.toPlainText()))
          if (RegExp('[A-Za-z]').hasMatch(p.text.toPlainText().replaceAll(_allowed, ''))) p.text.toPlainText(),
    };

Object? _value(String key, [AdminDetailFieldType? type]) {
  final k = key.toLowerCase();
  if (type == AdminDetailFieldType.boolean || k.startsWith('is_')) return true;
  if (type == AdminDetailFieldType.date || RegExp(r'(_at|date|_on|expiry\w*|joined|login|_from|_to)$').hasMatch(k)) {
    return '2026-12-05T10:15:00+05:30';
  }
  if (type == AdminDetailFieldType.image || type == AdminDetailFieldType.video || type == AdminDetailFieldType.download) return null;
  if (k.contains('status')) return 'pending';
  if (k.contains('fuel')) return 'diesel';
  if (k.contains('body_type')) return 'Open Body';
  if (k.contains('permit_type')) return 'National Permit';
  if (k == 'role' || k == 'user_role') return 'both_sellerandbuyer';
  if (k == 'tag_type') return 'product';
  if (k.contains('unit')) return 'qtl';
  if (k.contains('quantity') || k.contains('stock')) return '10.000 QTL';
  if (RegExp('count|amount|price|level|capacity|experience|bags').hasMatch(k)) return 5;
  return 'Zqname';
}

Map<String, dynamic> _row(AdminModuleConfig config) {
  final row = <String, dynamic>{'id': 5};
  void put(String key, Object? value) {
    var map = row;
    final parts = key.split('.');
    for (final part in parts.take(parts.length - 1)) {
      map = map.putIfAbsent(part, () => <String, dynamic>{}) is Map<String, dynamic> ? map[part] as Map<String, dynamic> : map;
    }
    map.putIfAbsent(parts.last, () => value);
  }

  for (final key in [...config.titleKeys, ...config.subtitleKeys]) {
    put(key, _value(key));
  }
  for (final field in [for (final section in config.detailSections) ...section.fields]) {
    put(field.key, _value(field.key, field.type));
  }
  return row;
}

Future<Set<String>> _open(WidgetTester tester, String code, Widget home, Object body) async {
  tester.view.physicalSize = const Size(420, 5000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  var found = <String>{};
  await http.runWithClient(() async {
    await tester.pumpWidget(GetMaterialApp(
      translations: AppTranslations(),
      locale: AppTranslations.supportedLanguages.firstWhere((l) => l.code == code).locale,
      fallbackLocale: AppTranslations.fallbackLocale,
      home: home,
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    found = _english(tester);
    final broken = tester.takeException();
    if (broken != null) found.add('LAYOUT $broken');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }, () => MockClient((_) async => http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'})));
  return found;
}

void main() {
  setUp(() {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({'access_token': 'dummy_token'});
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test_token', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  for (final code in ['hi', 'mr', 'gu']) {
    testWidgets('module lists and their details show no English in $code', (tester) async {
      final found = <String>{};
      for (final MapEntry(:key, value: config) in AdminModules.all.entries) {
        final row = _row(config);
        for (final (name, screen) in <(String, Widget)>[
          ('list', AdminModuleListScreen(moduleKey: key, showAdminDrawer: false)),
          (
            'detail',
            AdminRecordDetailScreen(
              // The real config without its detail URL: the row is the detail.
              config: AdminModuleConfig(
                key: config.key,
                title: config.title,
                icon: config.icon,
                listEndpoint: config.listEndpoint,
                titleKeys: config.titleKeys,
                detailSections: config.detailSections,
                customActions: config.customActions,
              ),
              record: AdminRecord(row),
            ),
          ),
        ]) {
          final texts = await _open(tester, code, screen, {'success': true, 'count': 1, 'results': [row]});
          found.addAll(texts.map((t) => '$key $name: $t'));
          Get.deleteAll(force: true);
        }
      }
      expect(found, isEmpty, reason: found.join('\n'));
    });

    testWidgets('notifications show no English in $code', (tester) async {
      Get.put<AdminNotificationController>(_Notifications())
        ..isLoading.value = false
        ..notifications.assignAll([
          for (final (i, (title, message, type, ago)) in const [
            ('New Product Added', 'New product added: Zqname', 'product', '5 minutes ago'),
            ('Deal Confirmed', 'Deal Confirmed by Zqname Contract ID: ZQNAME', 'contract', '1 hour, 5 minutes ago'),
            ('Offer Accepted', 'Seller accepted your offer for Zqname.', 'interest', '2h ago'),
            ('KYC Approved', 'Your KYC has been approved successfully', 'kyc', 'Just now'),
            ('Consignment Ready', 'Consignment Ready marked for contract ZQNAME.', 'deal', '3d ago'),
            ('Branch Request Approved', 'Branch request for ZQNAME was approved by Zqname.', 'general', '2 weeks ago'),
            ('New Quotation Submitted',
                "Seller 'Zqname' submitted a quotation for 'Zqname'. Price: 7150.00/qtl. Quantity: 90.000 qtl.", 'rfq', '1 day ago'),
          ].indexed)
            AdminNotificationModel(id: i, title: title, message: message, type: type, timeAgo: ago),
        ]);
      final found = await _open(tester, code, const AdminNotificationView(), const {});
      expect(found, isEmpty, reason: found.join('\n'));
    });

    testWidgets('bids, negotiation and stock history show no English in $code', (tester) async {
      final bids = await _open(tester, code, const Scaffold(body: TransportBidsSheet(contractId: 7, contractNumber: 'ZQNAME')), {
        'contract': {'max_bid': null, 'can_set_max_bid': false},
        'bids': [
          for (final (i, status) in ['pending', 'accepted', 'rejected'].indexed)
            {
              'bid_id': i + 1,
              'status': status,
              'bid_amount': '600.00',
              'bid_date': '14 Dec 2026, 10:00 AM',
              'bid_type': 'negotiation',
              'bid_type_label': 'Negotiation',
              'transporter_name': 'Zqname',
              'history': [
                {'by': 'transporter', 'action': 'bid', 'amount': '600', 'at': '14 Dec 2026'},
                {'by': 'admin', 'action': 'counter', 'amount': '500', 'at': '15 Dec 2026'},
              ],
            },
        ],
      });
      Map<String, dynamic> message(String role, String status, {bool admin = false}) => {
            'actor_role': role,
            'action': admin ? 'admin_proposal' : 'negotiation_message',
            'counter_price': '2950',
            'counter_quantity': '12.000',
            'price_unit': 'qtl',
            'quantity_unit': 'qtl',
            'timestamp': '2026-11-18T16:40:00',
            'proposal_id': 'P$status$role',
            'is_admin_proposal': admin,
            'proposal_status': status,
            'waiting_for': 'seller',
            'seller_response': 'accepted',
            'buyer_response': 'pending',
          };
      final negotiation = await _open(
        tester,
        code,
        NegotiationPage(
          offerId: '7',
          offerTitle: 'Zqname',
          sellerOfferAmount: '40.00',
          availableStock: '40.000 QTL',
          interest: OfferInterestModel.fromJson({'interest_id': 11, 'status': 'buyer_confirmed', 'buyer_name': 'Zqname', 'required_quantity': '12.000'}),
        ),
        {
          'success': true,
          'data': {
            'status': 'interested',
            'viewer_role': 'admin',
            'product_title': 'Zqname',
            'price_unit': 'qtl',
            'quantity_unit': 'qtl',
            'buyer_display_id': 'ZQNAME',
            'required_bag_count': 1800,
            'packing_weight_kg': '25',
            'created_at': '2026-11-18T16:33:00',
            'messages': [
              message('seller', 'countered'),
              message('buyer', 'accepted'),
              message('admin', 'pending', admin: true),
              {'actor_role': 'buyer', 'action': 'status_changed_to_buyer_confirmed', 'to_status': 'buyer_confirmed', 'timestamp': '2026-11-18T16:40:00'},
            ],
          },
        },
      );
      final stock = await _open(
        tester,
        code,
        const Scaffold(body: StockHistoryDialog(productId: '1', productTitle: 'Zqname', sellerName: 'Zqname', currentStock: '10 QTL')),
        {
          'success': true,
          'results': [
            {
              'action_label': 'Stock Updated',
              'quantity_unit': 'qtl',
              'quantity_change': '+5',
              'previous_stock': '5',
              'updated_stock': '10',
              'updated_bag_count': 20,
              'packing_weight_kg': '50',
              'created_at_display': '14 Dec 2026, 10:00 AM',
              'performed_by': 'Zqname',
            },
          ],
        },
      );
      expect({...bids, ...negotiation, ...stock}, isEmpty, reason: 'bids $bids\nnegotiation $negotiation\nstock $stock');
    });

    testWidgets('the other admin screens show no English in $code', (tester) async {
      const at = '2026-12-05T10:15:00+05:30';
      final found = <String>{};
      Future<void> check(String name, Widget home, Object body) async {
        found.addAll((await _open(tester, code, home, body)).map((t) => '$name: $t'));
        Get.deleteAll(force: true);
      }

      final doc = {'field': 'pan_image', 'label': 'PAN Card Image', 'required': true, 'uploaded': true, 'url': '', 'is_pdf': true};
      await check('kyc review', const KycReviewScreen(userId: 3), {
        'success': true,
        'data': {
          'id': 3,
          'name': 'Zqname',
          'role': 'buyer',
          'kyc': {
            'status': 'pending',
            'status_label': 'Pending Approval',
            'registration': {'full_name': 'Zqname', 'email': 'Zqname', 'mobile': '98', 'registration_date': at, 'username': 'Zqname'},
            'submission': {'id': 1, 'version': 1, 'status': 'pending', 'status_label': 'Pending Approval', 'pan_number': 'ZQNAME', 'submitted_at': at, 'documents': [doc]},
            'history': [
              {'action_label': 'Submitted', 'to_status_label': 'Pending Approval', 'actor': 'Zqname', 'version': 1, 'created_at': at},
              {'action_label': 'Rejected', 'to_status_label': 'Rejected', 'actor': 'Zqname', 'version': 1, 'created_at': at, 'correction_labels': ['PAN Number', 'PAN Card Image']},
            ],
          },
        },
      });

      final contract = {
        'id': 7,
        'contract_id': 'ZQNAME',
        'status': 'active',
        'product_title': 'Zqname',
        'product_brand': 'Zqname',
        'product_category': 'Zqname',
        'deal_amount': '4000.00',
        'amount_unit': 'qtl',
        'deal_quantity': '10.000',
        'quantity_unit': 'qtl',
        'seller_quantity': '10',
        'bag_count': 20,
        'packing_weight_kg': '50',
        'buyer_name': 'Zqname',
        'seller_name': 'Zqname',
        'loading_from': 'Zqname',
        'loading_to': 'Zqname',
        'created_at': at,
        'confirmed_at': at,
        'updated_at': at,
        'timeline': {'start_date': '2026-12-05', 'expected_completion_date': '2026-12-15', 'is_overdue': true, 'duration_label': '3 days'},
        'activity': [
          {'action': 'status_changed', 'from_status_label': 'Pending', 'to_status_label': 'Active', 'by': 'Zqname', 'at': at},
          {'action': 'created', 'note': 'Contract created', 'by': 'Zqname', 'at': at},
        ],
      };
      await check('contracts', const ContractsScreen(), {'success': true, 'count': 1, 'results': [contract], 'data': [contract]});

      await check('contract', const ContractDetailScreen(), {
        ...contract, 'id': 0,
        'success': true,
        'data': {...contract, 'id': 0},
      });

      final offer = {
        'id': 7,
        'title': 'Zqname',
        'description': 'Zqname',
        'amount': '4000.00',
        'amount_unit': 'qtl',
        'original_quantity': '10',
        'remaining_quantity': '10',
        'available_quantity': '10',
        'quantity_unit': 'qtl',
        'packing_weight_kg': '50',
        'status': 'deal_confirmed',
        'deal_status': 'available',
        'stock_status': 'out_of_stock',
        'loading_from': '2026-12-05',
        'loading_to': '2026-12-15',
        'deal_expiry_datetime': at,
        'created_at': at,
        'is_active': true,
        'category': {'id': 1, 'name': 'Zqname'},
        'brand': {'id': 1, 'name': 'Zqname'},
        'seller': {'id': 1, 'full_name': 'Zqname'},
      };
      await check('offers', const AdminOffersListScreen(), {'success': true, 'count': 1, 'results': [offer], 'data': [offer]});

      final bill = {
        'id': 9,
        'bill_number': 'ZQNAME',
        'status': 'draft',
        'billing_company_name': 'Zqname',
        'seller': {'id': 1, 'first_name': 'Zqname'},
        'bill_date': '2026-12-05',
        'period_from': '2026-12-01',
        'period_to': '2026-12-31',
        'commission_type': 'percentage',
        'default_brokerage_rate': '2',
        'total_trade_value': '5000',
        'total_brokerage_amount': '100',
        'created_at': at,
        'created_by': 'Zqname',
        'lines': [
          {
            'id': 1, 'challan_number': 'ZQNAME', 'product_name': 'Zqname', 'buyer_name': 'Zqname', 'quantity': '10', 'quantity_unit': 'QTL',
            'rate': '4000', 'rate_unit': 'QTL', 'bag_count': 20, 'packing_weight_kg': '50', 'commission_type': 'per_qtl', 'brokerage_rate': '2', 'brokerage_amount': '20',
          },
        ],
      };
      await check('bills', const AdminBrokerageBillsScreen(), {
        'success': true,
        'results': [bill],
        'data': {'statuses': [{'value': 'draft', 'label': 'Draft'}, {'value': 'issued', 'label': 'Issued'}]},
      });
      await check('bill', const AdminBrokerageBillDetailScreen(billId: '9'), {'success': true, 'data': bill});

      await check('analytics', const MyAnalyticsScreen(), {
        'success': true,
        'role_view': 'admin',
        'data': {'statuses': [{'value': 'active', 'label': 'Active'}]},
        'kpis': [
            {'key': 'total', 'label': 'Total Contracts', 'value': 5},
            {'key': 'value', 'label': 'Total Trade Value', 'value': '₹5,000.00'},
        ],
        'results': [
            {'contract_id': 'ZQNAME', 'product_title': 'Zqname', 'status': 'active', 'deal_quantity': '10', 'quantity_unit': 'QTL', 'deal_amount': '40', 'amount_unit': 'QTL'},
        ],
      });
      await check('categories', const AdminCategoryMasterScreen(), {
        'success': true,
        'data': [
          {'id': 1, 'name': 'Zqname', 'category_name': 'Zqname', 'status': 'pending', 'level': 0, 'children': <dynamic>[]},
        ],
      });
      await check('matrix', const AdminPermissionsMatrixScreen(), {'success': true, 'data': <dynamic>[], 'results': <dynamic>[]});
      await check('add user', const AddUserScreen(), {'success': true, 'data': <dynamic>[], 'results': <dynamic>[]});
      await check('complaints', const AdminComplaintsView(initialOpenCount: 2), const {'success': true, 'results': <dynamic>[]});
      await check('branch settings', const AdminBranchSettingsScreen(), const {'success': true, 'data': {'buyer_cross_branch_access': true}});
      await check('settings', const SettingsScreen(), const {'success': true});
      Get.put<ProfileController>(_Profile())
        ..isLoading.value = false
        ..profile.value = ProfileModel.fromJson({
        'id': 1, 'username': 'Zqname', 'first_name': 'Zqname', 'last_name': 'Zqname', 'role': 'admin', 'email': 'Zqname', 'mobile': '98',
        'account_status': 'active', 'kyc_status': 'approved', 'gender': 'male', 'is_active': true,
      });
      await check('profile', ProfileScreen(), const {'success': true});
      expect(found, isEmpty, reason: found.join('\n'));
    });

    testWidgets('users, challan card and branch report show no English in $code', (tester) async {
      final users = [
        for (final (i, role) in ['buyer', 'seller', 'transporter', 'sub_admin', 'both_sellerandbuyer'].indexed)
          UserModel.fromJson({
            'id': i + 1,
            'username': 'Zqname',
            'first_name': 'Zqname',
            'last_name': 'Zqname',
            'mobile': '9876543210',
            'email': 'Zqname',
            'role': role,
            'gender': 'male',
            'kyc_status': 'approved',
            'account_status': 'active',
            'is_active': true,
            'date_joined': '2026-12-05T10:15:00Z',
          }),
      ];
      Get.put<UserController>(_Users())
        ..isLoading.value = false
        ..users.assignAll(users);
      final list = await _open(tester, code, const UserManagementScreen(), const {});
      final details = <String>{};
      for (final user in users) {
        details.addAll(await _open(tester, code, UserDetailScreen(initialUser: user), const {}));
      }
      final cards = await _open(
        tester,
        code,
        Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                for (final status in ['draft', 'dispatched', 'in_transit', 'delivered', 'cancelled'])
                  AdminChallanCard(
                    challan: AdminChallanModel.fromJson({
                      'id': 7,
                      'status': status,
                      'challan_date': '2026-12-05',
                      'items': [
                        {'product_name': 'Zqname', 'quantity': '12.000', 'unit': 'QTL', 'bag_count': 5},
                      ],
                    }),
                    onTap: () {},
                    onMarkDelivered: () {},
                  ),
                for (final (gtv, status) in const [(25000000.0, 'active'), (250000.0, 'watchlist')])
                  BranchReportCard(
                    report: BranchReportModel.fromJson({'name': 'Zqname', 'admin': 'Zqname', 'gtv_mtd': gtv, 'status': status}),
                  ),
              ],
            ),
          ),
        ),
        const {},
      );
      expect({...list, ...details, ...cards}, isEmpty, reason: 'users $list\ndetails $details\ncards $cards');
    });
  }

  test('server words are found however they are written; names and English stay', () {
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('hi', 'IN');
    for (final same in ['buyer_confirmed', 'BUYER CONFIRMED', 'Buyer Confirmed']) {
      expect(trServer(same), 'Buyer Confirmed'.tr);
    }
    expect(trServer('Zqname'), 'Zqname');
    expect(trMeasure('May Traders 5 kg'), 'May Traders 5 किलो');
    expect(trMeasure('Kg Traders'), 'Kg Traders');
    expect(trMessage('Something new the server says'), 'Something new the server says');
    Get.locale = const Locale('en', 'US');
    expect(trServer('buyer_confirmed'), 'buyer_confirmed');
    expect(trMeasure('5 days, 10 QTL'), '5 days, 10 QTL');
    expect(trTimeAgo('5 minutes ago'), '5 minutes ago');
  });
}
