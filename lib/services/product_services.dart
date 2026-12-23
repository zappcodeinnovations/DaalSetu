import 'package:flutter/foundation.dart';
import '../comman/api_url.dart';
import '../modules/products/model/offer_interest_model.dart';
import '../modules/products/model/offer_option_model.dart';
import '../modules/products/model/product_model.dart';
import '../network/api_client.dart';
import 'seller_services.dart';

class ProductService {
  /// [silent] keeps background lookups from opening the error popup.
  static Future<ProductModel> getProductDetail(int productId, {bool silent = false}) async {
    final response = await ApiClient.get(
      endpoint: "${ApiUrls.products}$productId/",
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception("Invalid product detail response");
    }
    return ProductModel.fromJson(response);
  }

  static Future<List<OfferOption>> getParentCategories() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.parentCategories,
      requireAuth: true,
    );
    final data = response is Map ? response["data"] : null;
    return (data as List? ?? [])
        .map(
          (item) => OfferOption(
            id: item["id"] as int,
            name: item["category_name"]?.toString() ?? "",
          ),
        )
        .toList();
  }

  static Future<List<OfferOption>> getCategoryBrands(int categoryId) async {
    final response = await ApiClient.get(
      endpoint: "/api/categories/$categoryId/brands/",
      requireAuth: true,
    );
    final data = response is Map ? response["data"] : null;
    return (data as List? ?? [])
        .map(
          (item) => OfferOption(
            id: item["id"] as int,
            name: item["brand_name"]?.toString() ?? "",
          ),
        )
        .toList();
  }

  static Future<List<OfferOption>> getSellers() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.users,
      requireAuth: true,
    );
    return (response as List? ?? [])
        .where((item) => item["role"] == "seller" && item["is_active"] == true)
        .map(
          (item) => OfferOption(
            id: item["id"] as int,
            name: [item["first_name"], item["last_name"]]
                .where((value) => value?.toString().trim().isNotEmpty ?? false)
                .join(" "),
            subtitle: item["mobile"]?.toString() ?? "",
          ),
        )
        .toList();
  }

  static Future<List<OfferOption>> getSellerCompanies(int sellerId) async {
    final response = await ApiClient.get(
      endpoint: "${ApiUrls.company}?seller=$sellerId&seller_id=$sellerId&user_id=$sellerId",
      requireAuth: true,
    );
    final dynamic rawList = response is List
        ? response
        : (response is Map && response['results'] is List)
            ? response['results']
            : (response is Map && response['data'] is List)
                ? response['data']
                : null;

    final allItems = (rawList as List? ?? []).whereType<Map>().toList();

    // Filter strictly to companies assigned/belonging to the chosen seller
    final matchingItems = allItems.where((item) {
      final user = item['user'];
      final userId = item['user_id'];
      final seller = item['seller'];
      final sellerIdField = item['seller_id'];
      final createdBy = item['created_by'];

      final candidateIds = [
        if (user is int) user,
        if (user is Map && user['id'] is int) user['id'],
        if (user is String) int.tryParse(user),
        if (userId is int) userId,
        if (userId is String) int.tryParse(userId),
        if (seller is int) seller,
        if (seller is Map && seller['id'] is int) seller['id'],
        if (seller is String) int.tryParse(seller),
        if (sellerIdField is int) sellerIdField,
        if (sellerIdField is String) int.tryParse(sellerIdField),
        if (createdBy is int) createdBy,
        if (createdBy is Map && createdBy['id'] is int) createdBy['id'],
      ].whereType<int>().toSet();

      return candidateIds.contains(sellerId);
    }).toList();

    // If none matched, also check user details endpoint for direct assigned company
    if (matchingItems.isEmpty) {
      try {
        final userRes = await ApiClient.get(
          endpoint: '/api/users/$sellerId/',
          requireAuth: true,
        );
        if (userRes is Map) {
          final comp = userRes['company'] ?? userRes['registered_company'];
          if (comp is Map && comp['id'] != null) {
            return [
              OfferOption(
                id: comp['id'] as int,
                name: comp['legal_name']?.toString() ?? comp['company_name']?.toString() ?? '',
                subtitle: [comp['city'], comp['state']]
                    .where((value) => value?.toString().trim().isNotEmpty ?? false)
                    .join(', '),
              ),
            ];
          }
        }
      } catch (_) {}
    }

    return matchingItems
        .map(
          (item) => OfferOption(
            id: item["id"] as int,
            name: item["legal_name"]?.toString() ?? item["company_name"]?.toString() ?? "",
            subtitle: [item["city"], item["state"]]
                .where((value) => value?.toString().trim().isNotEmpty ?? false)
                .join(", "),
          ),
        )
        .toList();
  }

  static Future<List<OfferBranch>> getSellerBranches(int sellerId) async {
    final response = await ApiClient.get(
      endpoint: "${ApiUrls.sellerBranches}?seller=$sellerId",
      requireAuth: true,
    );
    final data = response is Map ? response["data"] : null;
    // The primary branch comes apart from my_branches (the others): the offer needs all of them.
    final branches = [
      if (data is Map && data["primary_branch"] is Map) data["primary_branch"],
      ...((data is Map ? data["my_branches"] : null) as List? ?? const []),
    ];
    final seen = <int>{};
    return branches
        .where((item) => item is Map && item["id"] is int && seen.add(item["id"] as int))
        .map(
          (item) => OfferBranch(
            id: item["id"] as int,
            name: item["location_name"]?.toString() ?? "",
            code: item["branch_code"]?.toString() ?? "",
            city: item["city"]?.toString() ?? "",
            state: item["state"]?.toString() ?? "",
          ),
        )
        .toList();
  }

  /// The Admin creates an offer through the same request as the Seller (/api/offers/create/); the body names
  /// the seller with `seller_id`.
  static Future<Map<String, dynamic>> createOffer(
    Map<String, dynamic> body, {
    List<String> imagePaths = const [],
    String? videoPath,
  }) {
    return SellerServices.createOffer(body, imagePaths: imagePaths, videoPath: videoPath);
  }

  static Future<dynamic> uploadProductVideo({
    required int productId,
    required String videoPath,
    Duration timeout = const Duration(minutes: 3),
  }) {
    return ApiClient.postMultipart(
      endpoint: ApiUrls.productVideos,
      fields: {
        "product": productId.toString(),
        "title": "Offer video",
        "is_primary": "true",
      },
      files: {"video": videoPath},
      requireAuth: true,
      timeout: timeout,
    );
  }

  /// ===============================
  /// GET PRODUCTS
  /// ===============================
  /// The offers this user may see; [filters] are the Offers page filters (status, seller, brand, category,
  /// location, price / quantity range per quintal, created dates, sort), sent as query parameters.
  static Future<List<ProductModel>> getProducts({bool silent = false, Map<String, String> filters = const {}}) async {
    try {
      final query = {for (final e in filters.entries) if (e.value.trim().isNotEmpty) e.key: e.value.trim()};
      final dynamic response = await ApiClient.get(
        endpoint: query.isEmpty ? ApiUrls.products : Uri(path: ApiUrls.products, queryParameters: query).toString(),
        requireAuth: true,
        suppressErrorDialog: silent,
      );

      debugPrint("📥 PRODUCT API RESPONSE: $response");

      if (response == null) {
        throw Exception("Invalid response from product API");
      }

      List rawList = [];
      if (response is List) {
        rawList = response;
      } else if (response is Map) {
        rawList = (response['results'] ?? response['data'] ?? response['products']) as List? ?? [];
      } else {
        throw Exception("Expected List or Map but got ${response.runtimeType}");
      }

      final List<ProductModel> products = [];

      for (var item in rawList) {
        if (item is Map) {
          products.add(ProductModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }

      return products;
    } catch (e) {
      debugPrint("❌ ProductService Error: $e");
      rethrow;
    }
  }

  /// One page of the offers, and whether the server has more. An older server answers with the whole list.
  static Future<(List<ProductModel>, bool)> getProductsPage(int page, {int pageSize = 20, bool silent = false}) async {
    final response = await ApiClient.get(
      endpoint: Uri(path: ApiUrls.products, queryParameters: {'page': '$page', 'page_size': '$pageSize'}).toString(),
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    final raw = response is List
        ? response
        : (response is Map ? (response['results'] ?? response['data'] ?? response['products']) : null);
    if (raw is! List) throw Exception('Invalid response from product API');
    final pagination = response is Map ? response['pagination'] : null;
    return (
      raw.whereType<Map>().map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item))).toList(),
      pagination is Map && pagination['has_next'] == true,
    );
  }

  static Future<dynamic> uploadProductImage({
    required int productId,
    required String imagePath,
    bool isPrimary = false,
  }) async {
    try {
      final response = await ApiClient.postMultipart(
        endpoint: ApiUrls.productImages,
        requireAuth: true,
        fields: {
          "product": productId.toString(),
          "is_primary": isPrimary.toString(),
        },
        files: {"image": imagePath},
      );

      debugPrint("📷 IMAGE UPLOAD RESPONSE: $response");

      return response;
    } catch (e) {
      debugPrint("❌ IMAGE UPLOAD ERROR: $e");
      rethrow;
    }
  }

  /// ===============================
  /// CREATE PRODUCT
  /// ===============================
  static Future<dynamic> createProduct({
    required String title,
    required String baseAmount,
    required String loadingLocation,
    required String categoryId,
    String? sellerId,
  }) async {
    try {
      Map<String, dynamic> body = {
        "title": title,
        "base_amount": baseAmount,
        "loading_location": loadingLocation,
        "category": categoryId,
      };

      /// Admin assigns seller
      if (sellerId != null && sellerId.isNotEmpty) {
        body["seller"] = sellerId;
      }

      final response = await ApiClient.post(
        endpoint: ApiUrls.products,
        requireAuth: true,
        body: body,
      );

      debugPrint("✅ PRODUCT CREATE RESPONSE: $response");

      return response;
    } catch (e) {
      debugPrint("❌ CREATE PRODUCT ERROR: $e");
      rethrow;
    }
  }

  static Future<ProductModel> updateProduct({
    required int productId,
    required String title,
    required String description,
    required String amount,
    required String loadingLocation,
    int? categoryId,
  }) async {
    final body = <String, dynamic>{
      "title": title,
      "description": description,
      "amount": amount,
      "loading_location": loadingLocation,
      if (categoryId != null) "category_id": categoryId,
    };

    final response = await ApiClient.patch(
      endpoint: "${ApiUrls.products}$productId/",
      data: body,
      requireAuth: true,
    );

    return ProductModel.fromJson(response);
  }

  static Future<void> deleteProduct(int productId) async {
    await ApiClient.delete(
      endpoint: "${ApiUrls.products}$productId/",
      requireAuth: true,
    );
  }

  /// ===============================
  /// UPDATE STOCK (Manage Stock)
  /// POST /api/offers/{product_id}/update-stock/
  /// action: 'Add' or 'Remove'
  /// ===============================
  static Future<Map<String, dynamic>> updateStock({
    required int productId,
    required String action,
    required String quantity,
    required String bags,
    required String packingKg,
  }) async {
    try {
      String apiMode = action.toLowerCase();
      if (apiMode == 'remove') {
        apiMode = 'reduce';
      }

      final body = <String, dynamic>{'mode': apiMode};

      if (quantity.isNotEmpty) body['quantity'] = quantity;
      if (bags.isNotEmpty) body['bag_count'] = bags;
      if (packingKg.isNotEmpty) body['packing_weight_kg'] = packingKg;

      debugPrint('📦 updateStock: productId=$productId, body=$body');

      final response = await ApiClient.post(
        endpoint: '/api/offers/$productId/update-stock/',
        body: body,
        requireAuth: true,
      );

      debugPrint('✅ updateStock response: $response');
      return response;
    } catch (e) {
      debugPrint('❌ updateStock Error: $e');
      rethrow;
    }
  }

  /// ===============================
  /// OFFER INTERESTS & APPROVAL
  /// ===============================
  /// What the offer filters can choose from: categories, brands and sellers that have offers in this list,
  /// the statuses and the sort orders.
  static Future<Map<String, dynamic>> getProductFilterOptions() async {
    final response = await ApiClient.get(
      endpoint: '${ApiUrls.products}?view=filter_options',
      requireAuth: true,
      suppressErrorDialog: true,
    );
    return response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
  }

  static Future<List<OfferInterestModel>> getOfferInterests(
    int productId, {
    bool silent = false,
  }) async {
    try {
      final response = await ApiClient.get(
        endpoint: "/api/offers/$productId/interests/",
        requireAuth: true,
        suppressErrorDialog: silent,
      );

      List<dynamic> data;
      if (response is List) {
        data = response;
      } else if (response is Map) {
        final extracted =
            response['results'] ??
            response['data'] ??
            response['interests'] ??
            response['interest_list'];
        if (extracted is List) {
          data = extracted;
        } else {
          data = [];
        }
      } else {
        data = [];
      }

      final interests = data
          .map(
            (item) =>
                OfferInterestModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();

      return interests;
    } catch (e) {
      debugPrint("❌ getOfferInterests Error: $e");
      if (e.toString().toLowerCase().contains('not found')) {
        return [];
      }
      rethrow;
    }
  }

  static Future<void> confirmOfferDeal({
    required int productId,
    required int interestId,
    required String decision,
    String superadminRemark = '',
    int? subAdminId,
  }) async {
    final body = {
      "interest_id": interestId,
      "decision": decision,
      "admin_remark": superadminRemark,
      if (subAdminId != null) ...{
        "assigned_sub_admin_id": subAdminId,
        "sub_admin_id": subAdminId,
      },
    };
    try {
      final response = await ApiClient.post(
        endpoint: ApiUrls.offerConfirmDeal(productId),
        requireAuth: true,
        body: body,
        suppressErrorDialog: true,
      );
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Could not complete the deal decision.');
      }
    } catch (e) {
      debugPrint("❌ confirmOfferDeal Error: $e");
      rethrow;
    }
  }

  /// Send a negotiation counter proposal.
  static Future<Map<String, dynamic>> sendNegotiationMessage({
    required int productId,
    required int interestId,
    required String counterPrice,
    String? counterQuantity,
    String? counterBagCount,
    String? counterPackingWeightKg,
    String? counterDeliveryFrom,
    String? counterDeliveryTo,
  }) async {
    final cleanPrice =
        counterPrice.replaceAll('₹', '').replaceAll(',', '').trim();
    final cleanQty =
        counterQuantity?.replaceAll(',', '').trim() ?? '';
    final cleanBags = counterBagCount?.trim() ?? '';
    final cleanWeight = counterPackingWeightKg?.trim() ?? '';

    // Calculate quantity automatically if bags and packing weight are entered
    String finalQty = cleanQty;
    if (finalQty.isEmpty && cleanBags.isNotEmpty && cleanWeight.isNotEmpty) {
      final bags = double.tryParse(cleanBags);
      final weight = double.tryParse(cleanWeight);
      if (bags != null && weight != null) {
        final calculatedQtl = (bags * weight) / 100.0;
        finalQty = calculatedQtl.toStringAsFixed(3);
      }
    }

    final body = <String, dynamic>{
      if (cleanPrice.isNotEmpty) "counter_price": cleanPrice,
      if (finalQty.isNotEmpty) "counter_quantity": finalQty,
      if (cleanBags.isNotEmpty) "counter_bag_count": cleanBags,
      if (cleanWeight.isNotEmpty)
        "counter_packing_weight_kg": cleanWeight,
      // A new Delivery Period proposal (yyyy-MM-dd), MoM point 8.
      if (counterDeliveryFrom != null && counterDeliveryFrom.isNotEmpty)
        "counter_delivery_from": counterDeliveryFrom,
      if (counterDeliveryTo != null && counterDeliveryTo.isNotEmpty)
        "counter_delivery_to": counterDeliveryTo,
    };

    final response = await ApiClient.post(
      endpoint: ApiUrls.offerInterestThread(productId, interestId),
      body: body,
      requireAuth: true,
      suppressErrorDialog: true,
    );

    if (response['success'] == false) {
      throw Exception(
        response['message'] ?? 'Could not send negotiation message',
      );
    }
    return response;
  }
}
