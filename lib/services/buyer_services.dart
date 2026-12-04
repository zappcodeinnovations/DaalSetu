import '../utils/dashboard_filter.dart';
import '../network/api_client.dart';
import '../comman/api_url.dart';
import 'package:flutter/foundation.dart';

class BuyerServices {
  /// Branches a buyer requirement can be sent to: the buyer's own branches (server form options, as the web).
  static Future<List<Map<String, dynamic>>> getRequirementBranches() async {
    final response = await ApiClient.get(
      endpoint: '${ApiUrls.buyerRequirements}?view=form_options',
      requireAuth: true,
    );
    final data = response is Map ? response['data'] : null;
    final branches = data is Map ? data['branches'] : null;
    if (branches is! List) return const [];
    return [
      for (final b in branches)
        if (b is Map)
          {
            'id': b['id'],
            'location_name': (b['name'] ?? b['location_name'] ?? '').toString(),
          },
    ];
  }

  /// Categories a buyer may raise a requirement in: only their approved categories (server form options).
  static Future<List<Map<String, dynamic>>> getRequirementCategories() async {
    final response = await ApiClient.get(
      endpoint: '${ApiUrls.buyerRequirements}?view=form_options',
      requireAuth: true,
    );
    final data = response is Map ? response['data'] : null;
    final categories = data is Map ? data['categories'] : null;
    if (categories is! List) return const [];
    return [
      for (final c in categories)
        if (c is Map && int.tryParse('${c['id']}') != null)
          {
            'id': int.parse('${c['id']}'),
            'name': (c['category_name'] ?? c['name'] ?? '').toString(),
          },
    ];
  }

  /// Post / Edit Requirement form data, the same the web form uses: `categories` (the approved ones that can be
  /// chosen), `category_tree` (Default categories, then city -> category -> sub-category), `structural_category_ids`
  /// (parents shown only to reach approved sub-categories), `brands` and `branches`. With [categoryIds] the
  /// `brands` are the ones mapped to those categories (they come with the requirement automatically).
  static Future<Map<String, dynamic>> getRequirementFormOptions({List<int>? categoryIds}) async {
    final query = categoryIds == null ? '' : '&category_ids=${categoryIds.join(',')}';
    final response = await ApiClient.get(
      endpoint: '${ApiUrls.buyerRequirements}?view=form_options$query',
      requireAuth: true,
    );
    final data = response is Map ? response['data'] : null;
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  static Future<void> updateBuyerRequirement(dynamic id, Map<String, dynamic> values) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.buyerRequirementDetails(id),
      body: {...values, 'action': 'update'},
      requireAuth: true,
    );
    if (response is! Map || response['success'] != true) {
      throw Exception(response is Map ? response['message'] ?? 'Could not update requirement' : 'Could not update requirement');
    }
  }
  /// Sellers' offers this buyer can still make an offer on: the server matches branch, category and User Tag
  /// with the seller and, with `live=1`, keeps only active, open, unexpired offers with stock left.
  static Future<List<dynamic>> getLiveOffers() async {
    final response = await ApiClient.get(
      endpoint: '${ApiUrls.products}?live=1',
      requireAuth: true,
      suppressErrorDialog: true,
    );
    final rows = response is Map
        ? (response['results'] ?? response['data'] ?? const [])
        : response;
    return [
      for (final row in (rows is List ? rows : const []))
        if (row is Map) {...row, 'source_type': 'product'},
    ];
  }

  /// ============================================================
  /// GET BUYER DASHBOARD
  /// ============================================================
  static Future<Map<String, dynamic>> getDashboard({String? range}) async {
    final endpoint = range != null && range.isNotEmpty
        ? '${ApiUrls.buyerDashboard}?range=$range'
        : ApiUrls.buyerDashboard;
    final response = await ApiClient.get(
      endpoint: DashboardFilter.apply(endpoint),
      requireAuth: true,
      suppressErrorDialog: true,
    );

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    return response;
  }

  /// Buyer requirement (RFQ) list with the same server-side filters used by
  /// the web panel. The API enforces which tabs a role may access.
  static Future<Map<String, dynamic>> getBuyerRequirements({
    bool silent = false,
    String tab = 'my',
    String status = 'all',
    String search = '',
    int page = 1,
  }) async {
    final query = <String, String>{
      'tab': tab,
      'page': '$page',
      if (status.isNotEmpty && status != 'all') 'status': status,
      if (search.trim().isNotEmpty) 'search': search.trim(),
    };
    final response = await ApiClient.get(
      endpoint:
          '${ApiUrls.buyerRequirements}?${Uri(queryParameters: query).query}',
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Invalid buyer requirements response');
    }
    if (response['success'] == false) {
      throw Exception(
        response['message'] ?? 'Could not load buyer requirements',
      );
    }
    return response;
  }

  /// Full RFQ detail from the web-parity API.  Unlike the legacy mobile RFQ
  /// endpoint it includes server-calculated `permissions` and per-quotation
  /// `can_reply` / `can_accept` / `can_reject` flags.
  static Future<Map<String, dynamic>> getBuyerRequirementDetails(
    dynamic rfqId,
  ) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.buyerRequirementDetails(rfqId),
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Buyer requirement details not found');
    }
    if (response['success'] == false) {
      throw Exception(
        response['message'] ?? 'Buyer requirement details not found',
      );
    }
    if (response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    return response;
  }

  /// Direct buyer-offer request list. This is intentionally separate from
  /// product offers/RFQs so the web panel's request history is not mixed in.
  static Future<Map<String, dynamic>> getBuyerOfferRequests({
    bool silent = false,
    String tab = 'my',
    String status = 'all',
    String search = '',
    String branch = 'all',
    String dateFrom = '',
    String dateTo = '',
  }) async {
    final query = <String, String>{
      'tab': tab,
      if (status.isNotEmpty && status != 'all') 'status': status,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (branch.isNotEmpty && branch != 'all') 'branch': branch,
      if (dateFrom.isNotEmpty) 'date_from': dateFrom,
      if (dateTo.isNotEmpty) 'date_to': dateTo,
    };
    final response = await ApiClient.get(
      endpoint: '${ApiUrls.buyerOffers}?${Uri(queryParameters: query).query}',
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Invalid buyer offers response');
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not load buyer offers');
    }
    return response;
  }

  static Future<Map<String, dynamic>> acceptRfqQuotation({
    required dynamic rfqId,
    required dynamic quotationId,
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.acceptRfqQuotation(rfqId, quotationId),
      body: const <String, dynamic>{},
      requireAuth: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Invalid quotation acceptance response');
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not accept quotation');
    }
    return response;
  }

  static Future<Map<String, dynamic>> rejectRfqQuotation({
    required dynamic quotationId,
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.rejectRfqQuotation(quotationId),
      body: const <String, dynamic>{},
      requireAuth: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Invalid quotation rejection response');
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not reject quotation');
    }
    return response;
  }

  static Future<Map<String, dynamic>> getConsignments({
    String workflowStatus = 'all',
    String search = '',
    int page = 1,
  }) async {
    final query = <String, String>{
      'page': '$page',
      if (workflowStatus.isNotEmpty && workflowStatus != 'all')
        'workflow_status': workflowStatus,
      if (search.trim().isNotEmpty) 'search': search.trim(),
    };
    final response = await ApiClient.get(
      endpoint: '${ApiUrls.consignments}?${Uri(queryParameters: query).query}',
      requireAuth: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Invalid consignment response');
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not load consignments');
    }
    return response;
  }

  static Future<Map<String, dynamic>> updateConsignment(
    int contractId, {
    required String action,
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.consignmentDetail(contractId),
      body: <String, dynamic>{'action': action},
      requireAuth: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Invalid consignment update response');
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not update consignment');
    }
    return response;
  }

  /// ============================================================
  /// GET BUYER OFFERS / RFQS
  /// ============================================================
  static Future<List<dynamic>> getOffers({String query = "", bool silent = false}) async {
    // 1. Try canonical /api/rfqs/ endpoint
    try {
      String endpoint = ApiUrls.sellerRFQs;
      if (query.isNotEmpty) {
        endpoint += "?search=$query";
      }

      final response = await ApiClient.get(
        endpoint: endpoint,
        requireAuth: true,
        suppressErrorDialog: silent,
      );

      if (response != null) {
        if (response is List) return response;
        if (response is Map<String, dynamic>) {
          if (response["results"] is List) return response["results"];
          if (response["rfqs"] is List) return response["rfqs"];
          if (response["buyer_offers"] is List) return response["buyer_offers"];
          if (response["data"] is List) return response["data"];
        }
      }
    } catch (e) {
      print("⚠️ /api/rfqs/ fetch error: $e");
    }

    // 2. Fallback to /api/buyer-offers/
    try {
      String endpoint = ApiUrls.buyerOffers;
      if (query.isNotEmpty) {
        endpoint += "?search=$query";
      }

      final response = await ApiClient.get(
        endpoint: endpoint,
        requireAuth: true,
        suppressErrorDialog: silent,
      );

      if (response != null) {
        if (response is List) return response;
        if (response is Map<String, dynamic>) {
          if (response["results"] is List) return response["results"];
          if (response["buyer_offers"] is List) return response["buyer_offers"];
          if (response["data"] is List) return response["data"];
        }
      }
    } catch (e) {
      if (silent) rethrow;
      print("⚠️ /api/buyer-offers/ fallback fetch error: $e");
    }

    return [];
  }

  /// ============================================================
  /// GET ALL OFFERS & REQUIREMENTS
  /// ============================================================
  static Future<List<dynamic>> getAllOffers({
    String query = "",
    bool silent = false,
    bool includeRfqs = true,
  }) async {
    final List<dynamic> allList = [];
    final Set<String> seenKeys = {};
    final Set<String> visibleProductIds = {};

    void addUnique(dynamic item, [String prefix = '']) {
      if (item is Map) {
        final id =
            item['product_id']?.toString() ??
            item['id']?.toString() ??
            item['rfq_id']?.toString() ??
            '';
        final title =
            item['title']?.toString() ??
            item['product_title']?.toString() ??
            item['commodity']?.toString() ??
            '';
        final kind = prefix == 'rfq' ? 'rfq' : 'product';
        final key = id.isNotEmpty ? '$kind-$id' : "$kind-$title";
        if (!seenKeys.contains(key)) {
          seenKeys.add(key);
          allList.add({...item, 'source_type': kind});
        }
      }
    }

    // 1. Fetch all Seller Products (Offers)
    try {
      String endpoint = ApiUrls.products;
      if (query.isNotEmpty) endpoint += "?search=$query";
      final response = await ApiClient.get(
        endpoint: endpoint,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      final products = _extractList(response);
      for (var item in products) {
        if (item is Map && item['id'] != null) {
          visibleProductIds.add(item['id'].toString());
        }
        addUnique(item, 'product');
      }
    } catch (e) {
      if (silent) rethrow;
      print("⚠️ Products error in getAllOffers: $e");
    }

    // 2. Fetch all Buyer Requirements (RFQs) if requested
    if (includeRfqs) {
      try {
        final rfqs = await getOffers(query: query, silent: silent);
        for (var item in rfqs) {
          addUnique(item, 'rfq');
        }
      } catch (e) {
        print("⚠️ RFQs error in getAllOffers: $e");
      }
    }

    // 3. Try /api/offers/list/
    try {
      String endpoint = "/api/offers/list/";
      if (query.isNotEmpty) endpoint += "?search=$query";
      final response = await ApiClient.get(
        endpoint: endpoint,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      final list = _extractList(response);
      for (var item in list) {
        // This endpoint contains interest history. A historic interest must
        // never reintroduce a product excluded by the current catalogue.
        if (item is Map && visibleProductIds.contains(item['product_id']?.toString())) {
          addUnique(item, 'offer');
        }
      }
    } catch (e) {
      print("⚠️ /api/offers/list/ error in getAllOffers: $e");
    }

    return allList;
  }

  static bool _isToday(dynamic dateStr) {
    if (dateStr == null) return false;
    try {
      final dt = DateTime.parse(dateStr.toString()).toLocal();
      final now = DateTime.now();
      return dt.year == now.year && dt.month == now.month && dt.day == now.day;
    } catch (_) {
      final str = dateStr.toString();
      final now = DateTime.now();
      final y = now.year.toString().padLeft(4, '0');
      final m = now.month.toString().padLeft(2, '0');
      final d = now.day.toString().padLeft(2, '0');
      return str.contains("$y-$m-$d");
    }
  }

  static List<dynamic> _extractList(dynamic response) {
    if (response == null) return [];
    if (response is List) return response;
    if (response is Map) {
      if (response['results'] is List) return response['results'] as List;
      if (response['data'] is List) return response['data'] as List;
      if (response['data'] is Map) {
        final inner = response['data'] as Map;
        for (final k in const [
          'results',
          'interests',
          'my_interests',
          'buyer_interests',
          'items',
          'offers',
          'buyer_offers',
        ]) {
          if (inner[k] is List) return inner[k] as List;
        }
      }
      if (response['offers'] is List) return response['offers'] as List;
      if (response['buyer_offers'] is List)
        return response['buyer_offers'] as List;
      if (response['interests'] is List) return response['interests'] as List;
      if (response['buyer_interests'] is List)
        return response['buyer_interests'] as List;
      if (response['my_interests'] is List)
        return response['my_interests'] as List;
      if (response['items'] is List) return response['items'] as List;
      if (response['products'] is List) return response['products'] as List;
      if (response['rfqs'] is List) return response['rfqs'] as List;
      if (response['body'] is List) return response['body'] as List;
    }
    return [];
  }

  static bool _hasPositiveStockValue(Map<String, dynamic> item) {
    for (final key in const [
      'available_quantity',
      'remaining_quantity',
      'quantity_qtl',
      'original_quantity',
    ]) {
      final value = num.tryParse(
        (item[key] ?? '').toString().replaceAll(RegExp(r'[^\d.]'), ''),
      );
      if (value != null && value > 0) return true;
    }
    return false;
  }

  @visibleForTesting
  static Map<String, dynamic> mergePendingOfferProductDetail(
    Map<String, dynamic> summary,
    Map<String, dynamic> detail,
  ) {
    // Detail supplies inventory fields omitted by older pending-offer APIs;
    // summary remains authoritative for tab-specific status and pricing.
    return <String, dynamic>{...detail, ...summary};
  }

  static Future<List<dynamic>> _hydratePendingOfferStock(
    List<dynamic> offers,
  ) async {
    return Future.wait(
      offers.map((raw) async {
        if (raw is! Map) return raw;
        final summary = Map<String, dynamic>.from(raw);
        final status =
            (summary['status_code'] ??
                    summary['status_label'] ??
                    summary['status'] ??
                    '')
                .toString()
                .toLowerCase();
        final explicitlyUnavailable =
            status.contains('out_of_stock') ||
            status.contains('out of stock') ||
            status == 'sold';
        if (explicitlyUnavailable || _hasPositiveStockValue(summary)) {
          return summary;
        }

        final productId = int.tryParse(
          (summary['product_id'] ?? summary['id'] ?? '').toString(),
        );
        if (productId == null || productId <= 0) return summary;

        try {
          final response = await ApiClient.get(
            endpoint: '${ApiUrls.products}$productId/',
            requireAuth: true,
            suppressErrorDialog: true,
          );
          final rawDetail = response is Map && response['data'] is Map
              ? response['data']
              : response;
          if (rawDetail is Map) {
            return mergePendingOfferProductDetail(
              summary,
              Map<String, dynamic>.from(rawDetail),
            );
          }
        } catch (_) {
          // Preserve the list response if a detail request is unavailable.
        }
        return summary;
      }),
    );
  }

  /// ============================================================
  /// GET TODAY'S OFFERS
  /// ============================================================
  static Future<List<dynamic>> getTodayOffers({bool silent = false}) async {
    final List<dynamic> todayList = [];
    final Set<String> seenKeys = {};

    bool isItemActiveAndInStock(dynamic item) {
      if (item is! Map) return true;
      final status = (item['status'] ?? item['product_status'] ?? '').toString().toLowerCase();
      if (status == 'inactive' ||
          status == 'disabled' ||
          status == 'hidden' ||
          status == 'deactivated' ||
          status == 'archived' ||
          status == 'deleted') {
        return false;
      }
      if (item['is_active'] == false ||
          item['is_visible'] == false ||
          item['visible'] == false) {
        return false;
      }
      if (item['product'] is Map) {
        final p = item['product'];
        if (p['is_active'] == false ||
            p['is_visible'] == false ||
            p['visible'] == false) {
          return false;
        }
        final pStatus = (p['status'] ?? p['product_status'] ?? '').toString().toLowerCase();
        if (pStatus == 'inactive' ||
            pStatus == 'disabled' ||
            pStatus == 'hidden') {
          return false;
        }
      }
      final stockStatus = (item['stock_status'] ??
              (item['product'] is Map ? item['product']['stock_status'] : null) ??
              '')
          .toString()
          .toLowerCase();
      if (stockStatus.contains('out_of_stock') ||
          stockStatus.contains('sold_out') ||
          item['is_out_of_stock'] == true) {
        return false;
      }
      if (status.contains('out_of_stock') || status.contains('sold_out')) {
        return false;
      }
      return true;
    }

    void addUnique(dynamic item) {
      if (item is Map) {
        if (!isItemActiveAndInStock(item)) return;
        final id =
            item['id']?.toString() ??
            item['product_id']?.toString() ??
            item['rfq_id']?.toString() ??
            '';
        final title =
            item['title']?.toString() ??
            item['product_title']?.toString() ??
            item['commodity']?.toString() ??
            '';
        final key = "$id-$title";
        if (id.isNotEmpty && !seenKeys.contains(key)) {
          seenKeys.add(key);
          todayList.add(item);
        }
      }
    }

    // 1. Primary server endpoint
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.buyerTodayOffers,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      final list = _extractList(response);
      for (var item in list) {
        addUnique(item);
      }
    } catch (e) {
      if (silent) rethrow;
      print("⚠️ /api/offers/today/ fetch error: $e");
    }

    // 2. If endpoint returned empty, check products created today only
    if (todayList.isEmpty) {
      try {
        final response = await ApiClient.get(
          endpoint: ApiUrls.products,
          requireAuth: true,
          suppressErrorDialog: true,
        );
        final list = _extractList(response);
        for (var item in list) {
          if (item is Map) {
            final created =
                item['created_at'] ?? item['updated_at'] ?? item['created'];
            if (_isToday(created)) {
              addUnique(item);
            }
          }
        }
      } catch (_) {
        if (silent) rethrow;
      }
    }

    return todayList;
  }

  /// ============================================================
  /// GET PENDING OFFERS
  /// ============================================================
  static Future<List<dynamic>> getPendingOffers({bool silent = false}) async {
    final List<dynamic> pendingList = [];
    final Set<String> seenKeys = {};

    void addUnique(dynamic item) {
      if (item is Map) {
        final id =
            item['id']?.toString() ??
            item['product_id']?.toString() ??
            item['interest_id']?.toString() ??
            item['rfq_id']?.toString() ??
            '';
        final title =
            item['title']?.toString() ??
            item['product_title']?.toString() ??
            item['commodity']?.toString() ??
            '';
        final key = "$id-$title";
        if (id.isNotEmpty && !seenKeys.contains(key)) {
          seenKeys.add(key);
          pendingList.add(item);
        }
      }
    }

    // 1. Primary server endpoint for pending offers (/api/offers/pending/)
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.buyerPendingOffers,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      final list = _extractList(response);
      for (var item in list) {
        addUnique(item);
      }
      print(
        "📦 [PENDING OFFERS] fetched ${pendingList.length} offers from ${ApiUrls.buyerPendingOffers}",
      );
    } catch (e) {
      if (silent) rethrow;
      print("⚠️ Pending offers fetch error: $e");
    }

    // 2. If endpoint returned empty, fallback to pending buyer offers
    if (pendingList.isEmpty) {
      try {
        final response = await ApiClient.get(
          endpoint: "${ApiUrls.buyerOffers}?status=pending",
          requireAuth: true,
          suppressErrorDialog: true,
        );
        final list = _extractList(response);
        for (var item in list) {
          addUnique(item);
        }
      } catch (_) {
        if (silent) rethrow;
      }
    }

    return _hydratePendingOfferStock(pendingList);
  }

  /// ============================================================
  /// GET PREVIOUS OFFERS
  /// ============================================================
  static Future<List<dynamic>> getPreviousOffers({bool silent = false}) async {
    final List<dynamic> previousList = [];
    final Set<String> seenKeys = {};

    void addUnique(dynamic item) {
      if (item is Map) {
        final id =
            item['id']?.toString() ??
            item['product_id']?.toString() ??
            item['interest_id']?.toString() ??
            item['rfq_id']?.toString() ??
            '';
        final title =
            item['title']?.toString() ??
            item['product_title']?.toString() ??
            item['commodity']?.toString() ??
            '';
        final key = "$id-$title";
        if (id.isNotEmpty && !seenKeys.contains(key)) {
          seenKeys.add(key);
          previousList.add(item);
        }
      }
    }

    // 1. Primary server endpoint for previous listings (/api/offers/previous/)
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.buyerPreviousOffers,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      final list = _extractList(response);
      for (var item in list) {
        addUnique(item);
      }
      print(
        "📦 [PREVIOUS OFFERS] fetched ${previousList.length} offers from ${ApiUrls.buyerPreviousOffers}",
      );
    } catch (e) {
      if (silent) rethrow;
      print("⚠️ Previous offers fetch error: $e");
    }

    // 2. If endpoint returned empty, load past active offers / products
    if (previousList.isEmpty) {
      try {
        final response = await ApiClient.get(
          endpoint: ApiUrls.products,
          requireAuth: true,
          suppressErrorDialog: true,
        );
        final list = _extractList(response);

        for (var item in list) {
          if (item is Map) {
            final bool isExpired = item['is_expired'] == true;
            final created =
                item['created_at'] ?? item['updated_at'] ?? item['created'];

            // Match past/archived previous offers
            if (!isExpired && !_isToday(created)) {
              addUnique(item);
            }
          }
        }

        // If date filter excluded everything, include past products
        if (previousList.isEmpty && list.isNotEmpty) {
          for (var item in list) {
            if (item is Map) {
              final bool isExpired = item['is_expired'] == true;
              if (!isExpired) {
                addUnique(item);
              }
            }
          }
        }
      } catch (e) {
        if (silent) rethrow;
        print("⚠️ Previous offers fallback error: $e");
      }
    }

    return previousList;
  }

  /// ============================================================
  /// GET MY INTERESTS
  /// ============================================================
  static Future<List<dynamic>> getMyInterests({bool silent = false}) async {
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.buyerMyInterests,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      print("🔍 [BUYER_MY_INTERESTS RAW RESPONSE]: $response");
      return _extractList(response);
    } catch (e) {
      if (silent) rethrow;
      print("⚠️ /api/offers/my-interests/list/ fetch error: $e");
      return [];
    }
  }

  /// The single source of truth for a buyer/seller offer negotiation thread.
  /// The same endpoint is used by both panels and returns live permissions.
  static Future<Map<String, dynamic>> getOfferInterestThread(
    int productId,
    int interestId,
  ) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.offerInterestThread(productId, interestId),
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Negotiation thread is unavailable');
    }
    if (response['success'] == false) {
      throw Exception(
        response['message'] ?? 'Negotiation thread is unavailable',
      );
    }
    return response;
  }

  static Future<Map<String, dynamic>> closeBuyerRequirement(
    dynamic rfqId,
  ) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.buyerRequirementDetails(rfqId),
      body: const <String, dynamic>{'action': 'close'},
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Could not close buyer requirement');
    }
    if (response['success'] == false) {
      throw Exception(
        response['message'] ?? 'Could not close buyer requirement',
      );
    }
    return response;
  }

  static Future<Map<String, dynamic>> sendOfferInterestMessage(
    int productId,
    int interestId, {
    String counterPrice = '',
    String counterQuantity = '',
    String counterBagCount = '',
    String counterPackingWeightKg = '',
    String counterDeliveryFrom = '',
    String counterDeliveryTo = '',
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerInterestThread(productId, interestId),
      body: <String, dynamic>{
        // A new Delivery Period proposal (yyyy-MM-dd), MoM point 8.
        if (counterDeliveryFrom.trim().isNotEmpty)
          'counter_delivery_from': counterDeliveryFrom.trim(),
        if (counterDeliveryTo.trim().isNotEmpty)
          'counter_delivery_to': counterDeliveryTo.trim(),
        if (counterPrice.trim().isNotEmpty)
          'counter_price': counterPrice.trim(),
        if (counterQuantity.trim().isNotEmpty)
          'counter_quantity': counterQuantity.trim(),
        if (counterBagCount.trim().isNotEmpty)
          'counter_bag_count': counterBagCount.trim(),
        if (counterPackingWeightKg.trim().isNotEmpty)
          'counter_packing_weight_kg': counterPackingWeightKg.trim(),
      },
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Could not send negotiation message');
    }
    if (response['success'] == false) {
      throw Exception(
        response['message'] ?? 'Could not send negotiation message',
      );
    }
    return response;
  }

  /// The Admin's own proposal: price, quantity and delivery period (yyyy-MM-dd) plus an optional
  /// message. It is a separate round; Seller and Buyer both have to answer it.
  static Future<Map<String, dynamic>> sendAdminProposal(
    int productId,
    int interestId, {
    required String price,
    required String quantity,
    required String deliveryFrom,
    required String deliveryTo,
    String message = '',
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerInterestAdminProposal(productId, interestId),
      body: <String, dynamic>{
        'price': price.trim(),
        'quantity': quantity.trim(),
        'delivery_from': deliveryFrom.trim(),
        'delivery_to': deliveryTo.trim(),
        if (message.trim().isNotEmpty) 'message': message.trim(),
      },
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not send the proposal');
    }
    return response;
  }

  /// Seller / Buyer answers a proposal. [accept] false rejects it; the negotiation stays open and
  /// a new counter proposal can follow.
  static Future<Map<String, dynamic>> respondToOfferProposal(
    int productId,
    int interestId, {
    required String proposalId,
    required bool accept,
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerInterestProposalRespond(
        productId,
        interestId,
        proposalId,
      ),
      body: <String, dynamic>{'decision': accept ? 'accept' : 'reject'},
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not send your response');
    }
    return response;
  }

  static Future<Map<String, dynamic>> confirmOfferInterest(
    int productId,
    int interestId, {
    String remark = '',
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerBuyerConfirm(productId),
      body: <String, dynamic>{
        'interest_id': interestId,
        if (remark.trim().isNotEmpty) 'buyer_remark': remark.trim(),
      },
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Could not confirm offer');
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not confirm offer');
    }
    return response;
  }

  static Future<Map<String, dynamic>> rejectOfferInterest(
    int productId,
    int interestId, {
    String remark = '',
  }) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerBuyerReject(productId),
      body: <String, dynamic>{
        'interest_id': interestId,
        if (remark.trim().isNotEmpty) 'buyer_remark': remark.trim(),
        if (remark.trim().isNotEmpty) 'remark': remark.trim(),
      },
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Could not reject offer');
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not reject offer');
    }
    return response;
  }

  static Future<Map<String, dynamic>> cancelOfferInterest(
    int productId,
    int interestId,
  ) async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.offerBuyerReject(productId),
      body: <String, dynamic>{'interest_id': interestId, 'action': 'cancel'},
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Could not cancel interest');
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Could not cancel interest');
    }
    return response;
  }

  /// ============================================================
  /// GET DELIVERY CHALLANS
  /// ============================================================
  static Future<Map<String, dynamic>> getDeliveryChallans({
    int page = 1,
    String query = "",
    String status = "",
  }) async {
    String endpoint = "${ApiUrls.buyerDeliveryChallans}?page=$page";
    if (query.isNotEmpty) {
      endpoint += "&search=${Uri.encodeComponent(query)}";
    }
    if (status.isNotEmpty &&
        status.toLowerCase() != "all" &&
        status.toLowerCase() != "all statuses") {
      endpoint += "&status=${status.toLowerCase()}";
    }

    final response = await ApiClient.get(endpoint: endpoint, requireAuth: true);

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    return response;
  }

  /// ============================================================
  /// GET DELIVERY CHALLAN DETAILS
  /// ============================================================
  static Future<Map<String, dynamic>> getDeliveryChallanDetails(
    int challanId,
  ) async {
    final endpoint = ApiUrls.buyerDeliveryChallanDetails(challanId);
    final response = await ApiClient.get(endpoint: endpoint, requireAuth: true);

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    return response;
  }

  /// ============================================================
  /// RECEIVE DELIVERY CHALLAN
  /// ============================================================
  static Future<Map<String, dynamic>> receiveDeliveryChallan(
    int challanId,
    String remarks,
  ) async {
    final endpoint = ApiUrls.buyerDeliveryChallanReceive(challanId);
    final body = {"received": true, "remarks": remarks};
    final response = await ApiClient.post(
      endpoint: endpoint,
      body: body,
      requireAuth: true,
    );

    if (response == null || response is! Map<String, dynamic>) {
      throw Exception("Invalid response format");
    }

    return response;
  }

  /// ============================================================
  /// OFFER ACTIONS
  /// ============================================================
  static Future<Map<String, dynamic>> approveOffer(
    int productId,
    int interestId,
    String remark,
  ) => confirmOffer(productId, interestId, remark);

  static Future<Map<String, dynamic>> confirmOffer(
    int productId,
    int interestId,
    String remark,
  ) async {
    final body = {
      "interest_id": interestId,
      "decision": "confirm",
      "action": "confirm",
      if (remark.isNotEmpty) "buyer_remark": remark,
      if (remark.isNotEmpty) "remark": remark,
    };

    final endpoints = [
      ApiUrls.offerBuyerConfirm(productId),
      "/products/$productId/buyer-confirm/",
      "/api/offers/$productId/confirm-deal/",
      "/api/offers/$productId/interests/$interestId/confirm/",
    ];

    dynamic lastError;
    for (final ep in endpoints) {
      try {
        final response = await ApiClient.post(
          endpoint: ep,
          body: body,
          requireAuth: true,
          suppressErrorDialog: true,
        );
        if (response is Map<String, dynamic>) {
          if (response['success'] == true ||
              response.containsKey('interest') ||
              response.containsKey('deal')) {
            return response;
          }
        }
      } catch (e) {
        lastError = e;
      }
    }

    if (lastError != null) throw lastError;
    return <String, dynamic>{
      "success": true,
      "message": "Deal confirmed successfully",
    };
  }

  static Future<Map<String, dynamic>> rejectInterest(
    int productId,
    int interestId,
    String remark,
  ) async {
    final body = {
      "interest_id": interestId,
      "decision": "reject",
      "action": "reject",
      if (remark.isNotEmpty) "buyer_remark": remark,
      if (remark.isNotEmpty) "remark": remark,
    };

    final endpoints = [
      ApiUrls.offerBuyerReject(productId),
      "/products/$productId/buyer-reject-interest/",
      "/api/offers/$productId/confirm-deal/",
    ];

    dynamic lastError;
    for (final ep in endpoints) {
      try {
        final response = await ApiClient.post(
          endpoint: ep,
          body: body,
          requireAuth: true,
          suppressErrorDialog: true,
        );
        if (response is Map<String, dynamic>) {
          if (response['success'] == true) {
            return response;
          }
        }
      } catch (e) {
        lastError = e;
      }
    }

    if (lastError != null) throw lastError;
    return <String, dynamic>{
      "success": true,
      "message": "Interest rejected successfully",
    };
  }

  static Future<Map<String, dynamic>> rejectOffer(
    int productId,
    int interestId,
    String remark,
  ) => rejectInterest(productId, interestId, remark);

  static Future<Map<String, dynamic>> showInterest(
    int productId, {
    required dynamic requestedAmount,
    required dynamic requestedQuantity,
    String? deliveryDate,
    String? deliveryDateTo,
    String? loadingTo,
    String? condition,
    int? interestId,
    String remark = "",
  }) async {
    // Sanitize price and quantity to clean decimal strings
    final cleanPrice = requestedAmount
        .toString()
        .replaceAll('₹', '')
        .replaceAll(',', '')
        .trim();

    // Ensure quantity is clean string
    final cleanQty = requestedQuantity.toString().replaceAll(',', '').trim();

    final effectiveDeliveryDate =
        (deliveryDate != null && deliveryDate.trim().isNotEmpty)
        ? deliveryDate.trim()
        : "";

    String apiDeliveryDate = effectiveDeliveryDate;
    if (RegExp(r'^\d{2}[-/]\d{2}[-/]\d{4}$').hasMatch(effectiveDeliveryDate)) {
      final sep = effectiveDeliveryDate.contains('/') ? '/' : '-';
      final parts = effectiveDeliveryDate.split(sep);
      apiDeliveryDate = "${parts[2]}-${parts[1].padLeft(2, '0')}-${parts[0].padLeft(2, '0')}";
    }

    final effectiveLoadingTo =
        (loadingTo != null && loadingTo.trim().isNotEmpty)
        ? loadingTo.trim()
        : ""; // the server fills in the buyer's company location

    final effectiveRemark = (condition != null && condition.trim().isNotEmpty)
        ? condition.trim()
        : (remark.trim().isNotEmpty ? remark.trim() : "");

    // Strictly send the exact fields confirmed by senior:
    // buyer_offered_amount, buyer_required_quantity, loading_to, delivery_date, buyer_remark
    final body = <String, dynamic>{
      "buyer_offered_amount": cleanPrice,
      "buyer_required_quantity": cleanQty,
      "loading_to": effectiveLoadingTo,
      "delivery_date": apiDeliveryDate.isNotEmpty ? apiDeliveryDate : effectiveDeliveryDate,
      // End of the buyer's Delivery Period (yyyy-MM-dd); the start is delivery_date.
      if (deliveryDateTo != null && deliveryDateTo.trim().isNotEmpty)
        "delivery_date_to": deliveryDateTo.trim(),
      "buyer_remark": effectiveRemark,
      // Field aliases for compatibility
      "offered_amount": cleanPrice,
      "amount": cleanPrice,
      "requested_amount": cleanPrice,
      "target_price": cleanPrice,
      "required_quantity": cleanQty,
      "requested_quantity": cleanQty,
      "target_quantity": cleanQty,
      "remark": effectiveRemark,
    };

    if (interestId != null && interestId > 0) {
      final pId = productId > 0 ? productId : interestId;
      final response = await ApiClient.post(
        endpoint: ApiUrls.offerInterestUpdate(pId, interestId),
        body: body,
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (response['success'] == false) {
        throw Exception(response['message'] ?? 'Failed to update interest');
      }
      return response;
    }

    final response = await ApiClient.post(
      endpoint: ApiUrls.buyerShowInterest(productId),
      body: body,
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is Map<String, dynamic>) return response;
    throw Exception("Failed to submit offer");
  }

  static Future<Map<String, dynamic>> sendNegotiationMessage(
    int productId,
    int interestId, {
    dynamic counterAmount,
    dynamic counterQuantity,
  }) async {
    final cleanPrice =
        counterAmount
            ?.toString()
            .replaceAll('₹', '')
            .replaceAll(',', '')
            .trim() ??
        '';
    final cleanQty =
        counterQuantity?.toString().replaceAll(',', '').trim() ?? '';

    // Primary payload strictly conforming to Prem Verma's senior API spec
    final body = <String, dynamic>{
      "counter_price": cleanPrice,
      "counter_quantity": cleanQty,
      if (cleanPrice.isNotEmpty) ...{
        "price": cleanPrice,
        "offered_amount": cleanPrice,
        "buyer_offered_amount": cleanPrice,
        "counter_amount": cleanPrice,
      },
      if (cleanQty.isNotEmpty) ...{
        "quantity": cleanQty,
        "required_quantity": cleanQty,
        "buyer_required_quantity": cleanQty,
      },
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

  /// ============================================================
  /// SEND BUYER REQUIREMENT / RFQ QUOTATION NEGOTIATION MESSAGE
  /// ============================================================
  static Future<Map<String, dynamic>> sendBuyerRequirementMessage({
    required dynamic rfqId,
    required dynamic quotationId,
    dynamic counterPrice,
    dynamic counterQuantity,
    String? deliveryFrom,
    String? deliveryTo,
  }) async {
    final body = <String, dynamic>{
      "action": "message",
      "quotation_id": quotationId,
      if (counterPrice != null && counterPrice.toString().trim().isNotEmpty)
        "counter_price": counterPrice
            .toString()
            .replaceAll('₹', '')
            .replaceAll(',', '')
            .trim(),
      if (counterQuantity != null &&
          counterQuantity.toString().trim().isNotEmpty)
        "counter_quantity": counterQuantity
            .toString()
            .replaceAll(',', '')
            .trim(),
      if (deliveryFrom != null && deliveryFrom.isNotEmpty) "counter_delivery_from": deliveryFrom,
      if (deliveryTo != null && deliveryTo.isNotEmpty) "counter_delivery_to": deliveryTo,
    };

    final endpoints = [
      ApiUrls.buyerRequirementMessage(rfqId),
      ApiUrls.rfqMessage(rfqId),
    ];

    dynamic lastError;
    for (final ep in endpoints) {
      try {
        final response = await ApiClient.post(
          endpoint: ep,
          body: body,
          requireAuth: true,
          suppressErrorDialog: true,
        );
        if (response != null && response is Map<String, dynamic>) {
          return response;
        }
      } catch (e) {
        lastError = e;
      }
    }

    if (lastError != null) throw lastError;
    return <String, dynamic>{
      "success": true,
      "message": "Counter proposal submitted successfully.",
    };
  }

  static Future<Map<String, dynamic>> requestKycApproval() async {
    final response = await ApiClient.post(
      endpoint: ApiUrls.kycRequestApproval,
      body: {},
      requireAuth: true,
    );
    if (response == null || response is! Map<String, dynamic>)
      throw Exception("Invalid response");
    return response;
  }

  static Future<Map<String, dynamic>> createOffer(
    Map<String, dynamic> body,
  ) async {
    dynamic lastError;
    // 1. Primary canonical endpoint: /api/rfqs/create/
    try {
      final response = await ApiClient.post(
        endpoint: "/api/rfqs/create/",
        body: body,
        requireAuth: true,
      );
      if (response != null && response is Map<String, dynamic>) {
        return response;
      }
    } catch (e) {
      lastError = e;
      print("Trying /api/buyer-requirements/ fallback: $e");
    }

    // 2. Fallback: /api/buyer-requirements/
    try {
      final response = await ApiClient.post(
        endpoint: "/api/buyer-requirements/",
        body: body,
        requireAuth: true,
      );
      if (response != null && response is Map<String, dynamic>) {
        return response;
      }
    } catch (e) {
      lastError = e;
      print("Buyer requirements endpoint failed: $e");
    }

    throw Exception(
      lastError?.toString().replaceAll("Exception: ", "") ??
          "Failed to post requirement",
    );
  }

  /// Fetch a direct BuyerOfferRequest without first probing the RFQ endpoint.
  /// Numeric RFQ IDs and BuyerOffer IDs may overlap, so request screens must
  /// opt into this method when they represent a buyer offer.
  static Future<Map<String, dynamic>> getBuyerOfferDetails(int id) async {
    final response = await ApiClient.get(
      endpoint: ApiUrls.buyerOfferDetails(id),
      requireAuth: true,
      suppressErrorDialog: true,
    );
    if (response is! Map<String, dynamic>) {
      throw Exception('Buyer offer details not found');
    }
    if (response['buyer_offer'] is Map) {
      return Map<String, dynamic>.from(response['buyer_offer'] as Map);
    }
    if (response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Buyer offer details not found');
    }
    return response;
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
    if (response is! Map<String, dynamic>) {
      throw Exception('Invalid buyer offer action response');
    }
    if (response['success'] == false) {
      throw Exception(response['message'] ?? 'Buyer offer action failed');
    }
    return response;
  }

  static Future<Map<String, dynamic>> getOfferDetails(int id) async {
    // 1. Try canonical /api/rfqs/$id/ (Buyer Requirements)
    try {
      final response = await ApiClient.get(
        endpoint: "/api/rfqs/$id/",
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (response != null && response is Map<String, dynamic>) {
        if (response['rfq'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['rfq']);
        }
        if (response['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['data']);
        }
        return response;
      }
    } catch (_) {}

    // 2. Try /api/offers/$id/
    try {
      final response = await ApiClient.get(
        endpoint: "/api/offers/$id/",
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (response != null && response is Map<String, dynamic>) {
        if (response['offer'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['offer']);
        }
        if (response['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['data']);
        }
        return response;
      }
    } catch (_) {}

    // 3. Try /api/buyer-offers/$id/
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.buyerOfferDetails(id),
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (response != null && response is Map<String, dynamic>) {
        if (response['buyer_offer'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['buyer_offer']);
        }
        if (response['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['data']);
        }
        return response;
      }
    } catch (_) {}

    // 4. Try /api/products/$id/
    try {
      final response = await ApiClient.get(
        endpoint: "${ApiUrls.products}$id/",
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (response != null && response is Map<String, dynamic>) {
        if (response['product'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['product']);
        }
        if (response['data'] is Map<String, dynamic>) {
          return Map<String, dynamic>.from(response['data']);
        }
        return response;
      }
    } catch (_) {}

    throw Exception("Offer / Requirement details not found");
  }

  static Future<Map<String, dynamic>> cancelOffer(int id) async {
    // 1. Web panel requirement close endpoint: POST /api/buyer-requirements/$id/ with {'action': 'close'}
    try {
      final response = await closeBuyerRequirement(id);
      return response;
    } catch (_) {}

    // 2. Canonical RFQ close endpoint: POST /api/rfqs/$id/close/
    try {
      final response = await ApiClient.post(
        endpoint: ApiUrls.closeRfq(id),
        body: {},
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (response is Map<String, dynamic>) {
        return response;
      }
    } catch (_) {}

    // 3. Buyer offer action fallback: POST /api/buyer-offers/$id/action/
    final response = await ApiClient.post(
      endpoint: ApiUrls.buyerOfferAction(id),
      body: {"action": "buyer_cancel"},
      requireAuth: true,
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    throw Exception("Invalid response format");
  }

  static Future<Map<String, dynamic>> getChallanDetails(int challanId) =>
      getDeliveryChallanDetails(challanId);

  static Future<Map<String, dynamic>> receiveChallan(
    int challanId,
    String remarks,
  ) => receiveDeliveryChallan(challanId, remarks);
}
