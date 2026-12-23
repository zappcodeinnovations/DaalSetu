import 'dart:convert';
import 'dart:io';

import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/modules/products/view/add_product.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/services/product_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Admin's Create Offer posted to /api/products/ (which wants a title) with the old field names, so no
/// offer was created. It must use /api/offers/create/, like the Seller's form.
const _created = {
  'success': true,
  'message': 'Product created successfully.',
  'product': {'id': 2, 'title': 'Toor Dal'},
};

final _posts = <http.Request>[];
Object _createAnswer = _created;
int _createStatus = 200;

http.Response _json(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

Future<http.Response> _answer(http.Request request) async {
  final path = request.url.path;
  if (request.method != 'GET') {
    _posts.add(request);
    return _json(_createAnswer, _createStatus);
  }
  if (path.endsWith('/brands/')) return _json({'data': [{'id': 9, 'brand_name': 'Best'}]});
  if (path.contains('categor')) return _json({'data': [{'id': 2, 'category_name': 'Toor'}]});
  if (path == '/api/users/') {
    return _json([
      {'id': 5, 'role': 'seller', 'is_active': true, 'first_name': 'Ram', 'last_name': '', 'mobile': '98'},
    ]);
  }
  if (path.contains('branches')) {
    return _json({'data': {'primary_branch': {'id': 1, 'location_name': 'Nagpur', 'branch_code': 'NGP'}, 'my_branches': [{'id': 3, 'location_name': 'Pune', 'branch_code': 'PUN'}]}});
  }
  if (path.contains('compan')) return _json([{'id': 7, 'user_id': 5, 'legal_name': 'Ram Traders'}]);
  return _json({'success': true, 'data': []});
}

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await _wait(tester);
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

/// Fills in the whole form and presses Create.
Future<void> _fillAndCreate(WidgetTester tester,
    {String price = '8500', String quantity = '99', bool brand = false}) async {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(GetMaterialApp(
    translations: AppTranslations(),
    locale: const Locale('en', 'GB'),
    fallbackLocale: AppTranslations.fallbackLocale,
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AddProductScreen())),
        child: const Text('open'),
      ),
    ),
  ));
  await _tap(tester, find.text('open'));
  await _tap(tester, find.text('Not now'));

  Future<void> choose(String label, String option) async {
    await _tap(tester, find.ancestor(of: find.text(label), matching: find.byType(InputDecorator)).first);
    await _tap(tester, find.textContaining(option).last);
  }

  await choose('Parent category *', 'Toor');
  if (brand) await choose('Brand', 'Best');
  await choose('Seller *', 'Ram');
  await _tap(tester, find.text('Pune (PUN)')); // only Nagpur stays

  await tester.enterText(_field('Offer quantity *'), quantity);
  await tester.enterText(_field('Price *'), price);
  for (final tile in ['Loading from date', 'Loading to date']) {
    await _tap(tester, find.text(tile));
    await _tap(tester, find.text('OK'));
  }
  await _tap(tester, find.text('dd-mm-yyyy').first);
  await _tap(tester, find.text('OK'));
  await _tap(tester, find.text('Deal expiry date & time'));
  await _tap(tester, find.text('OK'));
  await _tap(tester, find.text('OK')); // 11:59 PM
  await tester.enterText(_field('Enter Loading Location *'), 'Nagpur');
  await tester.pump();
  await _tap(tester, find.byIcon(Icons.add_business_rounded));
}

Future<void> _end(WidgetTester tester) async {
  // An error popup left open would stop the next one from showing.
  if (find.byType(Dialog).evaluate().isNotEmpty) {
    Navigator.of(tester.element(find.byType(Dialog).first)).pop();
    await _wait(tester);
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 6));
  Get.deleteAll(force: true);
}

void _form(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) => http.runWithClient(() async {
          await body(tester);
          await _end(tester);
        }, () => MockClient(_answer)));

void main() {
  setUp(() {
    Get.testMode = true;
    _posts.clear();
    _createAnswer = _created;
    _createStatus = 200;
    SharedPreferences.setMockInitialValues({'access_token': 'test'});
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test', 'user_role': 'admin'});
  });
  tearDown(Get.reset);

  _form('posts the documented fields to /api/offers/create/ and closes the form', (tester) async {
    await _fillAndCreate(tester);
    expect(_posts.map((r) => r.url.path), ['/api/offers/create/']);
    final body = jsonDecode(_posts.single.body) as Map<String, dynamic>;
    expect(body['seller_id'], 5);
    expect(body['seller_company_id'], 7);
    expect(body['category_id'], 2);
    expect(body['visible_branch_ids'], [1]);
    expect(body['amount'], '8500');
    expect(body['quantity'], '99');
    expect(body['amount_unit'], 'ton');
    expect(body['quantity_unit'], 'ton');
    expect(body['packing_weight_kg'], '30');
    expect(body['loading_location'], 'Nagpur');
    for (final date in ['loading_from', 'loading_to', 'delivery_from', 'delivery_to']) {
      expect(body[date], matches(r'^\d{4}-\d\d-\d\d$'), reason: date);
    }
    expect(body['deal_expiry_datetime'], matches(r'^\d{4}-\d\d-\d\dT23:59$'));
    for (final old in ['seller', 'company', 'brand', 'root_category_id', 'original_bag_count', 'remaining_bag_count', 'status', 'is_active', 'title']) {
      expect(body.containsKey(old), isFalse, reason: old);
    }
    expect(find.byType(AddProductScreen), findsNothing);
  });

  _form("the server's message is shown as it is and the form stays open", (tester) async {
    _createStatus = 400;
    _createAnswer = {'success': false, 'message': 'Selected company does not belong to this seller.', 'field': 'seller_company_id'};
    await _fillAndCreate(tester);
    expect(find.text('Selected company does not belong to this seller.'), findsOneWidget);
    expect(find.byType(AddProductScreen), findsOneWidget);
  });

  _form('a success: false answer with status 200 is not taken as created', (tester) async {
    _createAnswer = {'success': false, 'message': 'You can only select branches assigned to the seller.'};
    await _fillAndCreate(tester);
    expect(find.text('You can only select branches assigned to the seller.'), findsOneWidget);
    expect(find.byType(AddProductScreen), findsOneWidget);
  });

  _form('a decimal price is stopped before the server', (tester) async {
    await _fillAndCreate(tester, price: '8500.5');
    expect(_posts, isEmpty);
    expect(find.text('The price must be a whole number greater than zero.'), findsOneWidget);
  });

  _form('a quantity that does not fill the bags is stopped, not rounded', (tester) async {
    await _fillAndCreate(tester, quantity: '10'); // 10000 kg / 30 kg
    expect(_posts, isEmpty);
    expect(find.text('10 TON is not a whole number of 30 KG bags.'), findsOneWidget);
  });

  test('amountsProblem: price, quantity and packing rules', () {
    String? check(String price, String quantity, String unit, String packing) =>
        AddProductScreen.amountsProblem(price: price, quantity: quantity, unit: unit, packing: packing);
    expect(check('8500', '99', 'qtl', '30'), isNull);
    expect(check('8500.0', '99', 'qtl', '30'), isNull);
    expect(check('0', '99', 'qtl', '30'), contains('price'));
    expect(check('8500', '9.5', 'qtl', '30'), contains('quantity'));
    expect(check('8500', '99', 'qtl', '0'), contains('packing weight'));
    expect(check('8500', '100', 'qtl', '30'), contains('not a whole number'));
  });

  test('after a timeout the admin is told to look in the list first, so the offer is not made twice', () {
    expect(
      AddProductScreen.offerErrorText(
          const ApiRequestException('The server took too long to respond. Please try again.')),
      'The server took too long to respond. The offer may already be created: check the Offers list before trying again.',
    );
  });

  test('photos and video go in the same request, lists comma-separated', () async {
    final dir = Directory.systemTemp.createTempSync('offer_media');
    addTearDown(() => dir.deleteSync(recursive: true));
    String file(String name) => (File('${dir.path}/$name')..writeAsStringSync('x')).path;
    await http.runWithClient(
      () => ProductService.createOffer(
        {'seller_id': 5, 'visible_branch_ids': [1, 2]},
        imagePaths: [file('a.jpg'), file('b.jpg')],
        videoPath: file('v.mp4'),
      ),
      () => MockClient(_answer),
    );
    expect(_posts.single.url.path, '/api/offers/create/');
    expect(_posts.single.headers['content-type'], startsWith('multipart/form-data'));
    final body = latin1.decode(_posts.single.bodyBytes);
    expect('name="product_image"'.allMatches(body), hasLength(2));
    expect('name="product_video"'.allMatches(body), hasLength(1));
    expect(body.indexOf('a.jpg'), lessThan(body.indexOf('b.jpg')), reason: 'the first photo is the cover');
    expect(body, matches(RegExp(r'name="visible_branch_ids"\r\n\r\n1,2\r\n')));
  });
}
