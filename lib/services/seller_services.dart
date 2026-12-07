import 'package:daalsetu/utils/challan_filter.dart';
import '../utils/dashboard_filter.dart';
import '../network/api_client.dart';
import '../comman/api_url.dart';
import '../modules/seller/company/model/seller_company_model.dart';
import 'package:daalsetu/services/dispatch_bill_services.dart';

class SellerServices {
  /// ============================================================
  /// GET BRANDS DROPDOWN
  /// ============================================================
  static Future<List<dynamic>> getBrandsDropdown() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.brandsDropdown,
      requireAuth: true,
      suppressErrorDialog: true,
    );

    if (response == null) {
      throw Exception("Failed to fetch brands");
    }

    if (response is List) return response;
    if (response is Map<String, dynamic>) {
      if (response["data"] is List) return response["data"];
      if (response["results"] is List) return response["results"];
    }
    return [];
  }

  static Future<List<dynamic>> getCategoryBrands(int categoryId) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.categoryBrands(categoryId),
      requireAuth: true,
    );
    if (response is Map<String, dynamic> && response['success'] == true) {
      return response['data'] is List ? response['data'] as List : const [];
    }
    throw Exception(
      response is Map<String, dynamic>
          ? response['message'] ?? 'Failed to fetch category brands'
          : 'Failed to fetch category brands',
    );
  }

  /// ============================================================
  /// CREATE CATEGORY (ROOT)
  /// ============================================================
  static Future<Map<String, dynamic>> createCategory(
    Map<String, dynamic> data,
  ) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.categories,
      body: data,
      requireAuth: true,
    );

    return response;
  }

  /// Create Category, the same request as the web page: {category_name, parent_id?, city?, brand_ids?,
  /// subcategories: [{name, children: [name]}]} - a main category (or subcategories under an existing one)
  /// with its sub-subcategories. Answers {success, message, category_id, status, display_name}; a refusal
  /// (e.g. "You already have "Chana Dal (NAG)" for Nagpur.") is thrown with the server's message.
  static Future<Map<String, dynamic>> createCategoryTree(
    Map<String, dynamic> data,
  ) async {
    return ApiClient.post(
      endpoint: ApiUrls.categoryCreateTree,
      body: data,
      requireAuth: true,
      suppressErrorDialog: true,
    );
  }

  /// A seller corrects a rejected category and sends it for approval again.
  static Future<Map<String, dynamic>> resubmitCategory(int id) async {
    final response = await ApiClient.post(
      endpoint: '${ApiUrls.categories}$id/resubmit/',
      body: const {},
      requireAuth: true,
    );
    return response;
  }

  /// ============================================================
  /// GET SELLER DASHBOARD
  /// ============================================================
  static Future<Map<String, dynamic>> getDashboard() async {
    final response = await ApiClient.get(
      endpoint: DashboardFilter.apply(ApiUrls.sellerDashboard),
      requireAuth: true,
    );

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    if (response["success"] == true) {
      return response["data"];
    } else {
      throw Exception(response["message"] ?? "Failed to fetch dashboard data");
    }
  }

  /// ============================================================
  /// GET COMPANY LIST
  /// ============================================================
  static Future<List<SellerCompanyModel>> getCompanies() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.company,
      requireAuth: true,
    );

    if (response == null) {
      throw Exception("Failed to fetch companies");
    }

    if (response is List) {
      return response
          .map((e) => SellerCompanyModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else if (response is Map<String, dynamic> &&
        response.containsKey("data")) {
      return (response["data"] as List)
          .map((e) => SellerCompanyModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else if (response is Map<String, dynamic>) {
      return [SellerCompanyModel.fromJson(response)];
    } else {
      return [];
    }
  }

  /// ============================================================
  /// CREATE COMPANY
  /// ============================================================
  static Future<SellerCompanyModel> createCompany(
    Map<String, dynamic> data,
  ) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.company,
      body: data,
      requireAuth: true,
    );

    return SellerCompanyModel.fromJson(response);
  }

  /// ============================================================
  /// UPDATE COMPANY (PUT)
  /// ============================================================
  static Future<SellerCompanyModel> updateCompany(
    int id,
    Map<String, dynamic> data,
  ) async {
    final response = await ApiClient.put(
      endpoint: ApiUrls.companyDetails(id),
      data: data,
      requireAuth: true,
    );
    return SellerCompanyModel.fromJson(response);
  }

  static Future<Map<String, dynamic>> editCompany(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await ApiClient.patch(
      endpoint: "/api/company/$id/",
      data: data,
      requireAuth: true,
    );

    return response;
  }

  /// ============================================================
  /// COMPANY APPROVALS (Admin / Super Admin, in Registered Company)
  /// ============================================================
  /// {status, counts: {all, pending, approved, rejected}, page, total_pages, total, results: [...]}.
  static Future<Map<String, dynamic>> getCompanyApprovals({
    String status = 'pending',
    String search = '',
    int page = 1,
  }) async {
    final query = <String>[
      'status=${Uri.encodeQueryComponent(status)}',
      if (search.trim().isNotEmpty) 'search=${Uri.encodeQueryComponent(search.trim())}',
      'page=$page',
    ].join('&');
    final response = await ApiClient.get(
      endpoint: '${ApiUrls.companyApprovals}?$query',
      requireAuth: true,
    );
    if (response is Map && response['success'] == true && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw Exception(response is Map ? (response['message'] ?? 'Unable to load company approvals.') : 'Unable to load company approvals.');
  }

  /// Approve or reject (reason required) a Pending company; returns {success, message, data}.
  static Future<Map<String, dynamic>> decideCompany(int id, String action, {String reason = ''}) {
    return ApiClient.post(
      endpoint: ApiUrls.companyDecision(id),
      body: {'action': action, if (reason.trim().isNotEmpty) 'reason': reason.trim()},
      requireAuth: true,
    );
  }

  /// ============================================================
  /// GET COMPANY DROPDOWN
  /// ============================================================
  static Future<List<dynamic>> getCompanyDropdown() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.companyDropdown,
      requireAuth: true,
    );

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    if (response["success"] == true) {
      return response["data"];
    } else {
      throw Exception(
        response["message"] ?? "Failed to fetch company dropdown",
      );
    }
  }

  /// ============================================================
  /// GET PRIMARY COMPANY
  /// ============================================================
  static Future<Map<String, dynamic>> getPrimaryCompany() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.companyPrimary,
      requireAuth: true,
    );

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    if (response["success"] == true) {
      return response["data"];
    } else {
      throw Exception(response["message"] ?? "Failed to fetch primary company");
    }
  }

  /// ============================================================
  /// SET PRIMARY COMPANY
  /// ============================================================
  static Future<void> setPrimaryCompany(dynamic id) async {
    await ApiClient.post(
      endpoint: ApiUrls.setPrimaryCompany(int.tryParse(id.toString()) ?? 0),
      body: {},
      requireAuth: true,
    );
  }

  /// ============================================================
  /// GET COMPANY BY ID
  /// ============================================================
  static Future<SellerCompanyModel> getCompanyById(int id) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.companyDetails(id),
      requireAuth: true,
    );

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    return SellerCompanyModel.fromJson(response);
  }

  /// ============================================================
  /// CATEGORIES DASHBOARD
  /// ============================================================
  static Future<Map<String, dynamic>> getCategoriesDashboard() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.categoriesDashboard,
      requireAuth: true,
    );

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    if (response["success"] == true) {
      return response["data"];
    } else {
      throw Exception(
        response["message"] ?? "Failed to fetch categories dashboard",
      );
    }
  }

  /// ============================================================
  /// CATEGORIES TREE (GET)
  /// ============================================================
  /// [forOffer]: only the categories a new offer can use (the seller's own approved ones), as the web form.
  static Future<List<dynamic>> getCategoriesTree({bool forOffer = false}) async {
    final response = await ApiClient.get(
      endpoint: forOffer ? '${ApiUrls.categoriesTree}?for_offer=1' : ApiUrls.categoriesTree,
      requireAuth: true,
    );

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    if (response["success"] == true) {
      return response["data"];
    } else {
      throw Exception(response["message"] ?? "Failed to fetch categories tree");
    }
  }

  /// ============================================================
  /// GET CATEGORY BY ID
  /// ============================================================
  static Future<Map<String, dynamic>> getCategoryById(int id) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.categoryDetails(id),
      requireAuth: true,
    );

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    return response;
  }

  /// ============================================================
  /// SEARCH CATEGORIES
  /// ============================================================
  static Future<List<dynamic>> searchCategories(String query) async {
    final response = await ApiClient.get(
      endpoint: "${ApiUrls.categories}?search=$query",
      requireAuth: true,
    );

    if (response == null) {
      throw Exception("Failed to search categories");
    }

    if (response is List) {
      return response;
    } else if (response is Map<String, dynamic> &&
        response.containsKey("data")) {
      return response["data"];
    }
    return [];
  }

  /// ============================================================
  /// CATEGORY CITIES (GET)
  /// ============================================================
  /// The cities a seller's new category can be for - the cities of the seller's company registration, the
  /// primary company first: [{city: Nagpur, code: NAG}]. Empty for an admin (shared categories have no city).
  static Future<List<Map<String, dynamic>>> getCategoryCities() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.categoryCities,
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is Map<String, dynamic> && response["data"] is List) {
      return (response["data"] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  /// ============================================================
  /// CREATE SUB CATEGORY
  /// ============================================================
  /// [city]: the seller's city for a subcategory under a shared (admin) category; under the seller's own
  /// category the server uses that category's city.
  static Future<Map<String, dynamic>> createSubCategory(
    int parentId,
    String name, {
    String? city,
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.createSubCategory(parentId),
      body: {
        "category_name": name,
        if (city != null && city.isNotEmpty) "city": city,
      },
      requireAuth: true,
    );

    return response;
  }

  /// ============================================================
  /// UPDATE CATEGORY (PUT)
  /// ============================================================
  /// [brandIds]: the main category's new brand mapping (an empty list unmaps all); null leaves it as it is.
  static Future<Map<String, dynamic>> updateCategory(
    int id,
    String name, {
    List<int>? brandIds,
  }) async {
    final response = await ApiClient.put(
      endpoint: ApiUrls.categoryDetails(id),
      data: {"category_name": name, if (brandIds != null) "brand_ids": brandIds},
      requireAuth: true,
    );

    return response;
  }

  /// ============================================================
  /// DELETE CATEGORY
  /// ============================================================
  static Future<void> deleteCategory(
    int id, {
    bool deleteSubcategories = false,
  }) async {
    await ApiClient.delete(
      endpoint:
          "${ApiUrls.categoryDetails(id)}${deleteSubcategories ? "?delete_subcategories=true" : ""}",
      requireAuth: true,
    );
  }

  /// ============================================================
  /// UPLOAD CATEGORY IMAGE
  /// ============================================================
  static Future<Map<String, dynamic>> uploadCategoryImage(
    int id,
    String imagePath,
  ) async {
    final response = await ApiClient.postMultipart(
      endpoint: ApiUrls.categoryImage(id),
      fields: {},
      files: {"image": imagePath},
      requireAuth: true,
    );

    return response;
  }

  /// ============================================================
  /// GET SELLER BRANCHES
  /// ============================================================
  static Future<Map<String, dynamic>> getBranches() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.sellerBranches,
      requireAuth: true,
    );
    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }
    return response;
  }

  /// ============================================================
  /// REQUEST JOIN BRANCH BY CODE
  /// ============================================================
  static Future<void> requestJoinBranch(String code) async {
    await ApiClient.post(
      endpoint: ApiUrls.branchRequestByCode,
      body: {"branch_code": code},
      requireAuth: true,
    );
  }

  /// ============================================================
  /// GET DELIVERY CHALLANS
  /// ============================================================
  /// One page of the seller's challans, filtered by the server.
  static Future<Map<String, dynamic>> getDeliveryChallanPage(int page, ChallanFilter filter) async {
    final query = Uri(queryParameters: {'page': '$page', ...filter.query}).query;
    final response = await ApiClient.get(endpoint: '${ApiUrls.sellerChallans}?$query', requireAuth: true);
    if (response is! Map<String, dynamic>) {
      throw Exception("Failed to fetch challans");
    }
    return response;
  }

  static Future<List<dynamic>> getDeliveryChallans() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.sellerChallans,
      requireAuth: true,
    );
    if (response == null) {
      throw Exception("Failed to fetch challans");
    }
    if (response is Map<String, dynamic>) {
      if (response.containsKey("results")) {
        return response["results"] is List ? response["results"] : [];
      } else if (response.containsKey("data")) {
        return response["data"] is List ? response["data"] : [];
      }
    }
    return response is List ? response : [];
  }

  /// ============================================================
  /// GET CHALLAN DETAILS
  /// ============================================================
  static Future<Map<String, dynamic>> getChallanDetails(int id) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.challanDetails(id),
      requireAuth: true,
    );
    return response;
  }

  /// ============================================================
  /// DISPATCH CHALLAN
  /// ============================================================
  static Future<void> dispatchChallan(int id, {List<String> billPaths = const []}) async {
    if (billPaths.isNotEmpty) {
      await DispatchBillServices.dispatchWithBills(ApiUrls.dispatchChallan(id), billPaths);
      return;
    }
    await ApiClient.post(
      endpoint: ApiUrls.dispatchChallan(id),
      body: {},
      requireAuth: true,
    );
  }

  /// ============================================================
  /// GET PRODUCTS
  /// ============================================================
  /// [silent] for background refreshes: no global server-error popup on a failed poll.
  static Future<List<dynamic>> getProducts({bool silent = false}) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.products,
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    if (response == null) {
      throw Exception("Failed to fetch products");
    }
    if (response is Map<String, dynamic> && response.containsKey("data")) {
      return response["data"] is List ? response["data"] : [];
    }
    return response is List ? response : [];
  }

  /// ============================================================
  /// CREATE PRODUCT
  /// ============================================================
  static Future<void> createProduct(Map<String, dynamic> data) async {
    await ApiClient.post(
      endpoint: ApiUrls.products,
      body: data,
      requireAuth: true,
    );
  }

  /// ============================================================
  /// GET CONTRACTS
  /// ============================================================
  static Future<List<dynamic>> getContracts() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.contracts,
      requireAuth: true,
    );
    if (response == null) {
      throw Exception("Failed to fetch contracts");
    }
    if (response is Map<String, dynamic>) {
      if (response.containsKey("results")) {
        return response["results"] is List ? response["results"] : [];
      } else if (response.containsKey("data")) {
        return response["data"] is List ? response["data"] : [];
      }
    }
    return response is List ? response : [];
  }

  /// ============================================================
  /// OFFER INTERESTS & NEGOTIATIONS
  /// ============================================================
  static Future<Map<String, dynamic>> getOfferInterests(
    int productId, {
    String mode = 'seller',
  }) async {
    final response = await ApiClient.get(
      endpoint: "${ApiUrls.offerInterests(productId)}?mode=$mode",
      requireAuth: true,
    );
    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Failed to fetch offer interests");
    }
    return response;
  }

  static Future<Map<String, dynamic>> sendCounterOfferMessage(
    int productId,
    int interestId, {
    required String counterPrice,
    required String counterQuantity,
    int? counterBagCount,
    String? counterPackingWeightKg,
    String? counterDeliveryFrom,
    String? counterDeliveryTo,
    // An Admin countering for 'seller' or 'buyer', and why.
    String? onBehalfOf,
    String reason = '',
  }) async {
    final cleanPrice =
        counterPrice.replaceAll('₹', '').replaceAll(',', '').trim();
    final cleanQty = counterQuantity.replaceAll(',', '').trim();
    final cleanWeight = counterPackingWeightKg?.trim();

    final body = {
      if (onBehalfOf != null && onBehalfOf.isNotEmpty) "on_behalf_of": onBehalfOf,
      if (reason.trim().isNotEmpty) "reason": reason.trim(),
      // A new Delivery Period proposal (yyyy-MM-dd), MoM point 8.
      if (counterDeliveryFrom != null && counterDeliveryFrom.isNotEmpty)
        "counter_delivery_from": counterDeliveryFrom,
      if (counterDeliveryTo != null && counterDeliveryTo.isNotEmpty)
        "counter_delivery_to": counterDeliveryTo,
      if (cleanPrice.isNotEmpty) "counter_price": cleanPrice,
      if (cleanQty.isNotEmpty) "counter_quantity": cleanQty,
      if (counterBagCount != null && counterBagCount > 0)
        "counter_bag_count": counterBagCount,
      if (cleanWeight != null && cleanWeight.isNotEmpty)
        "counter_packing_weight_kg": cleanWeight,
    };

    // The old /message/ endpoint answers with a redirect for mobile, so use the thread API.
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerInterestThread(productId, interestId),
      body: body,
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response['success'] == false) {
      throw Exception(
        response['message'] ?? "Failed to send counter offer",
      );
    }
    return response;
  }

  static Future<Map<String, dynamic>> getOfferInterestThread(
    int productId,
    int interestId,
  ) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.offerInterestThread(productId, interestId),
      requireAuth: true,
    );
    return _asMap(response, "Failed to load negotiation");
  }

  static Future<Map<String, dynamic>> confirmOfferDeal(
    int productId,
    int interestId, {
    String? adminRemark,
    int? subAdminId,
  }) async {
    final body = {
      "interest_id": interestId,
      if (adminRemark != null) "admin_remark": adminRemark,
      if (subAdminId != null) "assigned_sub_admin_id": subAdminId,
    };
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerConfirmDeal(productId),
      body: body,
      requireAuth: true,
    );
    return response;
  }

  /// ============================================================
  /// STOCK & ACTIVE TOGGLE
  /// ============================================================
  static Future<Map<String, dynamic>> updateOfferStock(
    int productId, {
    required String mode,
    required String operation,
    required String quantity,
    String? quantityUnit,
  }) async {
    final body = {
      "mode": mode,
      "operation": operation,
      "quantity": quantity,
      if (quantityUnit != null && quantityUnit.isNotEmpty) "quantity_unit": quantityUnit,
    };
    final response = await ApiClient.patch(
      endpoint: ApiUrls.offerUpdateStock(productId),
      data: body,
      requireAuth: true,
    );
    return response;
  }

  static Future<Map<String, dynamic>> toggleOfferStatus(
    int productId,
    bool isActive,
  ) async {
    final response = await ApiClient.patch(
      endpoint: "${ApiUrls.offerToggle(productId)}?is_active=$isActive",
      data: {"is_active": isActive},
      requireAuth: true,
    );
    return response;
  }

  /// ============================================================
  /// PRODUCT IMAGES & VIDEOS
  /// ============================================================
  static Future<List<dynamic>> getProductImages({int? productId}) async {
    String endpoint = ApiUrls.productImages;
    if (productId != null && productId > 0) {
      endpoint += "?product=$productId";
    }
    final response = await ApiClient.get(endpoint: endpoint, requireAuth: true);
    if (response is List) return response;
    if (response is Map<String, dynamic>) {
      if (response["results"] is List) return response["results"];
      if (response["data"] is List) return response["data"];
    }
    return [];
  }

  static Future<Map<String, dynamic>> uploadProductImage(
    int productId,
    String imagePath, {
    bool isPrimary = true,
  }) async {
    final response = await ApiClient.postMultipart(
      endpoint: ApiUrls.productImages,
      fields: {
        "product": productId.toString(),
        "is_primary": isPrimary.toString(),
      },
      files: {"image": imagePath},
      requireAuth: true,
    );
    return response;
  }

  static Future<void> deleteProductImage(int imageId) async {
    await ApiClient.delete(
      endpoint: ApiUrls.productImageDetail(imageId),
      requireAuth: true,
    );
  }

  static Future<List<dynamic>> getProductVideos({int? productId}) async {
    String endpoint = ApiUrls.productVideos;
    if (productId != null && productId > 0) {
      endpoint += "?product=$productId";
    }
    final response = await ApiClient.get(endpoint: endpoint, requireAuth: true);
    if (response is List) return response;
    if (response is Map<String, dynamic>) {
      if (response["results"] is List) return response["results"];
      if (response["data"] is List) return response["data"];
    }
    return [];
  }

  static Future<Map<String, dynamic>> uploadProductVideo(
    int productId,
    String videoPath,
    String title, {
    bool isPrimary = true,
    Duration timeout = const Duration(minutes: 3),
  }) async {
    final response = await ApiClient.postMultipart(
      endpoint: ApiUrls.productVideos,
      fields: {
        "product": productId.toString(),
        "title": title,
        "is_primary": isPrimary.toString(),
      },
      files: {"video": videoPath},
      requireAuth: true,
      timeout: timeout,
    );
    return response;
  }

  static Future<void> deleteProductVideo(int videoId) async {
    await ApiClient.delete(
      endpoint: ApiUrls.productVideoDetail(videoId),
      requireAuth: true,
    );
  }

  /// ============================================================
  /// TAGS DROPDOWN
  /// ============================================================
  static Future<List<dynamic>> getTagsDropdown() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.tagsDropdown,
      requireAuth: true,
    );
    if (response is List) return response;
    if (response is Map<String, dynamic> && response["data"] is List) {
      return response["data"];
    }
    return [];
  }

  /// ============================================================
  /// BUYER REQUIREMENTS / RFQS & QUOTING
  /// ============================================================
  static Future<List<dynamic>> getBuyerRFQs({
    String? categoryId,
    String? search,
  }) async {
    String endpoint = ApiUrls.sellerRFQs;
    final Map<String, String> queryParams = {};
    if (categoryId != null && categoryId.isNotEmpty) {
      queryParams['category'] = categoryId;
    }
    if (search != null && search.isNotEmpty) {
      queryParams['search'] = search;
    }
    if (queryParams.isNotEmpty) {
      endpoint += "?${Uri(queryParameters: queryParams).query}";
    }

    final response = await ApiClient.get(endpoint: endpoint, requireAuth: true);
    if (response is List) return response;
    if (response is Map<String, dynamic> && response["rfqs"] is List) {
      return response["rfqs"];
    }
    if (response is Map<String, dynamic> && response["results"] is List) {
      return response["results"];
    }
    if (response is Map<String, dynamic> && response["data"] is List) {
      return response["data"];
    }
    return [];
  }

  static Future<Map<String, dynamic>> submitRFQQuote(
    int rfqId,
    Map<String, dynamic> body,
  ) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.submitRFQQuote(rfqId),
      body: body,
      requireAuth: true,
    );
    return response;
  }

  /// ============================================================
  /// CONTRACTS & DELIVERY CHALLANS
  /// ============================================================
  /// Every page of the contract list (it is paginated); [status] narrows it, e.g. 'active'.
  static Future<List<dynamic>> getSellerContracts({bool silent = false, String? status}) async {
    final rows = <dynamic>[];
    for (var page = 1; page <= 50; page++) {
      final query = {'page': '$page', if (status != null && status.isNotEmpty) 'status': status};
      final response = await ApiClient.get(
        endpoint: "${ApiUrls.mobileContracts}?${Uri(queryParameters: query).query}",
        requireAuth: true,
        suppressErrorDialog: silent,
      );
      if (response is List) return [...rows, ...response];
      if (response is! Map<String, dynamic>) break;
      final list = response["results"] ?? response["data"];
      if (list is List) rows.addAll(list);
      final pagination = response["pagination"];
      if (pagination is! Map || pagination["has_next"] != true) break;
    }
    return rows;
  }

  static Future<Map<String, dynamic>> getContractDetails(
    int contractId, {
    bool silent = false,
  }) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.mobileContractDetails(contractId),
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    if (response is Map<String, dynamic>) return response;
    return {};
  }

  static Future<Map<String, dynamic>> dispatchDeliveryChallan(
    int challanId, {
    List<String> billPaths = const [],
  }) async {
    if (billPaths.isNotEmpty) {
      return DispatchBillServices.dispatchWithBills(ApiUrls.sellerDispatchChallan(challanId), billPaths);
    }
    final response = await ApiClient.post(
      endpoint: ApiUrls.sellerDispatchChallan(challanId),
      body: {},
      requireAuth: true,
    );
    return response;
  }

  /// ============================================================
  /// SELLER COMPANY BRANCHES
  /// ============================================================
  static Future<Map<String, dynamic>> getSellerBranches({
    bool silent = false,
  }) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.sellerBranches,
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    if (response is Map<String, dynamic>) return response;
    return {};
  }

  static Future<Map<String, dynamic>> getBranchDetails(int branchId) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.branchDetails(branchId),
      requireAuth: true,
    );
    if (response is Map<String, dynamic>) return response;
    return {};
  }

  static Future<Map<String, dynamic>> requestBranchByCode(
    String branchCode,
  ) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.requestBranchByCode,
      body: {"branch_code": branchCode},
      requireAuth: true,
    );
    return response;
  }

  static Future<Map<String, dynamic>> cancelBranchRequest(int branchId) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.cancelBranchRequest(branchId),
      body: {},
      requireAuth: true,
    );
    return response;
  }

  static Future<Map<String, dynamic>> leaveBranch(int branchId) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.leaveBranch(branchId),
      body: {},
      requireAuth: true,
    );
    return response;
  }

  /// Switches the user's primary branch to one they already belong to.
  static Future<Map<String, dynamic>> makePrimaryBranch(int branchId) {
    return ApiClient.post(
      endpoint: ApiUrls.makePrimaryBranch(branchId),
      body: {},
      requireAuth: true,
    );
  }

  static Future<Map<String, dynamic>> createBranch(
    Map<String, dynamic> body,
  ) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.createBranch,
      body: body,
      requireAuth: true,
    );
    return response;
  }

  /// ============================================================
  /// MASTER DATA (BRANDS, CATEGORIES, TAGS)
  /// ============================================================
  /// Brand Master list: same as the web page (all statuses, so a seller sees
  /// their own pending brands). The dropdown API only has active brands.
  static Future<List<dynamic>> getBrandsList() async {
    for (final endpoint in [ApiUrls.brands, ApiUrls.brandsDropdown]) {
      try {
        final response = await ApiClient.get(
          endpoint: endpoint,
          requireAuth: true,
          suppressErrorDialog: true,
        );
        if (response is List) return response;
        if (response is Map<String, dynamic>) {
          if (response["data"] is List) return response["data"];
          if (response["results"] is List) return response["results"];
        }
      } catch (_) {}
    }
    return [];
  }

  static Future<Map<String, dynamic>> createBrand(
    String name, {
    String? description,
    String? status,
    List<int> categoryIds = const [],
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.brands,
      body: {
        "brand_name": name.trim(),
        if (status != null) "status": status,
        if (categoryIds.isNotEmpty) "category_ids": categoryIds,
      },
      requireAuth: true,
      suppressErrorDialog: true,
    );
    return _asMap(response, "Failed to create brand");
  }

  static Future<Map<String, dynamic>> updateBrand(
    int brandId,
    String name,
  ) async {
    final response = await ApiClient.patch(
      endpoint: "${ApiUrls.brands}$brandId/",
      data: {"brand_name": name.trim()},
      requireAuth: true,
    );
    return _asMap(response, "Failed to update brand");
  }

  static Future<Map<String, dynamic>> deleteBrand(int brandId) async {
    final response = await ApiClient.delete(
      endpoint: "${ApiUrls.brands}$brandId/",
      requireAuth: true,
    );
    return _asMap(response, "Failed to delete brand");
  }

  static Future<List<dynamic>> getCategoryTree() async {
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.categoriesTree,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (response is List) return response;
      if (response is Map<String, dynamic>) {
        if (response["data"] is List) return response["data"];
        if (response["categories"] is List) return response["categories"];
        if (response["results"] is List) return response["results"];
      }
    } catch (_) {}

    try {
      final fallbackRes = await ApiClient.get(
        endpoint: ApiUrls.categories,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (fallbackRes is List) return fallbackRes;
      if (fallbackRes is Map<String, dynamic> && fallbackRes["data"] is List) {
        return fallbackRes["data"];
      }
      if (fallbackRes is Map<String, dynamic> && fallbackRes["results"] is List) {
        return fallbackRes["results"];
      }
    } catch (_) {}
    return [];
  }

  static Future<List<dynamic>> getTagsList() async {
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.tagsDropdown,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (response is List) return response;
      if (response is Map<String, dynamic>) {
        if (response["data"] is List) return response["data"];
        if (response["results"] is List) return response["results"];
      }
    } catch (_) {}

    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.tagsList,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (response is List) return response;
      if (response is Map<String, dynamic> && response["results"] is List) {
        return response["results"];
      }
      if (response is Map<String, dynamic> && response["data"] is List) {
        return response["data"];
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> createTag(String name) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.tags,
      body: {"tag_name": name.trim()},
      requireAuth: true,
      suppressErrorDialog: true,
    );
    return _asMap(response, "Failed to create tag");
  }

  static Map<String, dynamic> _asMap(dynamic response, String error) {
    if (response is Map<String, dynamic>) return response;
    throw Exception(error);
  }

  static String _withQuery(String endpoint, Map<String, String?> params) {
    final query = {
      for (final entry in params.entries)
        if (entry.value != null && entry.value!.isNotEmpty)
          entry.key: entry.value!,
    };
    return query.isEmpty
        ? endpoint
        : "$endpoint?${Uri(queryParameters: query).query}";
  }

  /// ============================================================
  /// OFFER MANAGEMENT (edit, delete, stock history, buyer interests)
  /// ============================================================
  static Future<Map<String, dynamic>> createOffer(
    Map<String, dynamic> body, {
    String? imagePath,
    List<String> imagePaths = const [],
    String? videoPath,
  }) async {
    final images = [
      ...imagePaths.where((path) => path.trim().isNotEmpty),
      if (imagePaths.isEmpty && imagePath != null && imagePath.trim().isNotEmpty) imagePath.trim(),
    ];
    final hasImage = images.isNotEmpty;
    final hasVideo = videoPath != null && videoPath.trim().isNotEmpty;

    dynamic response;
    if (hasImage || hasVideo) {
      final Map<String, String> fields = {};
      body.forEach((key, value) {
        if (value != null) {
          if (value is List) {
            fields[key] = value.join(',');
          } else {
            fields[key] = value.toString();
          }
        }
      });

      final Map<String, String> files = {};
      if (hasVideo) files['product_video'] = videoPath.trim();

      response = await ApiClient.postMultipart(
        endpoint: ApiUrls.offerCreate,
        fields: fields,
        files: files,
        // Up to 10 offer images in one request.
        fileLists: hasImage ? {'product_image': images} : null,
        requireAuth: true,
        // Offer videos can take longer than the normal API timeout to upload.
        timeout: hasVideo ? const Duration(minutes: 3) : null,
      );
    } else {
      response = await ApiClient.post(
        endpoint: ApiUrls.offerCreate,
        body: body,
        requireAuth: true,
      );
    }
    return _asMap(response, "Failed to create offer");
  }

  static Future<Map<String, dynamic>> getOfferDetail(int productId) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.offerDetail(productId),
      requireAuth: true,
    );
    return _asMap(response, "Failed to load offer");
  }

  static Future<Map<String, dynamic>> updateOffer(
    int productId,
    Map<String, dynamic> body,
  ) async {
    final response = await ApiClient.patch(
      endpoint: ApiUrls.offerUpdate(productId),
      data: body,
      requireAuth: true,
    );
    return _asMap(response, "Failed to update offer");
  }

  static Future<Map<String, dynamic>> deleteOffer(int productId) async {
    final response = await ApiClient.delete(
      endpoint: ApiUrls.offerDelete(productId),
      requireAuth: true,
    );
    return _asMap(response, "Failed to delete offer");
  }

  static Future<Map<String, dynamic>> getOfferStockHistory(
    int productId, {
    int page = 1,
  }) async {
    final response = await ApiClient.get(
      endpoint: "${ApiUrls.offerStockHistory(productId)}?page=$page",
      requireAuth: true,
    );
    return _asMap(response, "Failed to load stock history");
  }

  static Future<Map<String, dynamic>> approveBuyerInterest(
    int productId,
    int interestId, {
    String remark = "",
    int? subAdminId,
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerApproveBuyer(productId),
      body: {
        "interest_id": interestId,
        "seller_remark": remark,
        if (subAdminId != null) ...{
          "assigned_sub_admin_id": subAdminId,
          "sub_admin_id": subAdminId,
        },
      },
      requireAuth: true,
    );
    return _asMap(response, "Failed to approve buyer interest");
  }

  static Future<Map<String, dynamic>> rejectBuyerInterest(
    int productId,
    int interestId, {
    String remark = "",
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerRejectBuyer(productId),
      body: {"interest_id": interestId, "seller_remark": remark},
      requireAuth: true,
    );
    return _asMap(response, "Failed to reject buyer interest");
  }

  /// An Admin accepts or rejects for the Buyer. Only these two endpoints: nothing here may fall
  /// back to the final deal approval.
  static Future<Map<String, dynamic>> answerForBuyer(
    int productId,
    int interestId, {
    required bool accept,
    String proposalId = '',
    String reason = '',
  }) async {
    final response = await ApiClient.post(
      endpoint: accept ? ApiUrls.offerBuyerConfirm(productId) : ApiUrls.offerBuyerReject(productId),
      body: {
        "interest_id": interestId,
        if (accept && proposalId.isNotEmpty) "proposal_id": proposalId,
        if (reason.isNotEmpty) "buyer_remark": reason,
      },
      requireAuth: true,
      suppressErrorDialog: true,
    );
    final result = _asMap(response, "Failed to answer for the Buyer");
    if (result['success'] == false) {
      throw Exception(result['message'] ?? "Failed to answer for the Buyer");
    }
    return result;
  }

  /// ============================================================
  /// BUYER REQUIREMENTS (RFQ) - single API
  /// ============================================================
  static Future<Map<String, dynamic>> getBuyerRequirements({
    String tab = "incoming",
    String? search,
    String? status,
    int page = 1,
  }) async {
    final response = await ApiClient.get(
      endpoint: _withQuery(ApiUrls.buyerRequirements, {
        "tab": tab,
        "search": search,
        "status": status,
        "page": "$page",
      }),
      requireAuth: true,
    );
    return _asMap(response, "Failed to load buyer requirements");
  }

  static Future<Map<String, dynamic>> getBuyerRequirement(
    String rfqId, {
    int? quotationId,
    bool silent = false,
  }) async {
    final response = await ApiClient.get(
      endpoint: _withQuery(ApiUrls.buyerRequirementDetail(rfqId), {
        "quotation_id": quotationId?.toString(),
      }),
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    return _asMap(response, "Failed to load buyer requirement");
  }

  static Future<Map<String, dynamic>> buyerRequirementAction(
    String rfqId,
    Map<String, dynamic> body,
  ) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.buyerRequirementDetail(rfqId),
      body: body,
      requireAuth: true,
    );
    return _asMap(response, "Request failed");
  }

  /// ============================================================
  /// CONSIGNMENTS - single API
  /// ============================================================
  static Future<Map<String, dynamic>> getConsignments({
    String? workflowStatus,
    String? search,
    int page = 1,
  }) async {
    final response = await ApiClient.get(
      endpoint: _withQuery(ApiUrls.consignments, {
        "workflow_status": workflowStatus,
        "search": search,
        "page": "$page",
      }),
      requireAuth: true,
    );
    return _asMap(response, "Failed to load consignments");
  }

  static Future<Map<String, dynamic>> getConsignmentDetail(
    int contractId,
    {bool silent = false}
  ) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.consignmentDetail(contractId),
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    return _asMap(response, "Failed to load consignment");
  }

  static Future<Map<String, dynamic>> consignmentAction(
    int contractId,
    String action, {
    List<String> billPaths = const [],
  }) async {
    if (billPaths.isNotEmpty) {
      // Consignment Ready with the seller's bill (MoM point 6), in one request.
      return ApiClient.postMultipart(
        endpoint: ApiUrls.consignmentDetail(contractId),
        fields: {"action": action},
        fileLists: {'bill_files': billPaths},
        requireAuth: true,
      );
    }
    final response = await ApiClient.post(
      endpoint: ApiUrls.consignmentDetail(contractId),
      body: {"action": action},
      requireAuth: true,
    );
    return _asMap(response, "Request failed");
  }

  /// The seller's bill on a ready consignment (needed before the delivery challan).
  static Future<Map<String, dynamic>> uploadConsignmentBills(int contractId, List<String> paths) {
    return ApiClient.postMultipart(
      endpoint: '/api/contracts/$contractId/bills/',
      fields: const {},
      fileLists: {'bill_files': paths},
      requireAuth: true,
    );
  }

  /// ============================================================
  /// BUYER OFFERS (seller side)
  /// ============================================================
  static Future<List<dynamic>> getBuyerOfferRequests({
    String tab = "incoming",
    String? search,
    String? status,
  }) async {
    final response = await ApiClient.get(
      endpoint: _withQuery(ApiUrls.buyerOffers, {
        "tab": tab,
        "search": search,
        "status": status,
      }),
      requireAuth: true,
    );
    if (response is Map<String, dynamic> && response["buyer_offers"] is List) {
      return response["buyer_offers"];
    }
    if (response is List) return response;
    return [];
  }

  static Future<Map<String, dynamic>> getBuyerOfferRequest(int id) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.buyerOfferDetails(id),
      requireAuth: true,
    );
    final map = _asMap(response, "Failed to load buyer offer");
    return map["buyer_offer"] is Map<String, dynamic>
        ? map["buyer_offer"]
        : map;
  }

  static Future<Map<String, dynamic>> buyerOfferAction(
    int id,
    Map<String, dynamic> body,
  ) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.buyerOfferAction(id),
      body: body,
      requireAuth: true,
    );
    return _asMap(response, "Request failed");
  }

  static Future<Map<String, dynamic>> deleteCompany(int companyId) async {
    // DELETE answers 204 with an empty body, which the client returns as an empty map.
    return ApiClient.delete(
      endpoint: ApiUrls.companyDetails(companyId),
      requireAuth: true,
    );
  }

  static Future<List<Map<String, dynamic>>> getPublicBranches() async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.publicBranches,
      requireAuth: true,
    );
    final list = response is Map<String, dynamic> ? response['data'] : response;
    return (list is List ? list : const [])
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  /// ============================================================
  /// QUALITY TAGS (edit / delete; delete never forces removal from users)
  /// ============================================================
  static Future<Map<String, dynamic>> updateTag(int tagId, String name) async {
    final response = await ApiClient.patch(
      endpoint: "${ApiUrls.tags}$tagId/",
      data: {"tag_name": name},
      requireAuth: true,
    );
    return _asMap(response, "Failed to update tag");
  }

  static Future<Map<String, dynamic>> deleteTag(int tagId) async {
    final response = await ApiClient.delete(
      endpoint: "${ApiUrls.tags}$tagId/",
      requireAuth: true,
    );
    return _asMap(response, "Failed to delete tag");
  }

  /// ============================================================
  /// KYC RE-APPROVAL
  /// ============================================================
  static Future<Map<String, dynamic>> requestKycApproval() async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.kycRequestApproval,
      body: {},
      requireAuth: true,
    );
    return _asMap(response, "Failed to send KYC request");
  }
}
