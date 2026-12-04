import 'package:flutter/foundation.dart';
import '../comman/api_url.dart';
import '../modules/category/model/subcategory_model.dart';
import '../network/api_client.dart';
import '../modules/category/model/category_model.dart';
import '../modules/category/model/category_request_model.dart';
import '../modules/category/model/my_category_model.dart';

class BuyerCategoriesResult {
  final List<CategoryModel> buyerCategories;
  final List<CategoryModel> systemCategories;
  final List<CategoryRequestModel> requests;

  /// The category tree the server sends (`category_tree`): Default (admin) categories, then each seller city ->
  /// category -> sub-category, only from sellers with the buyer's branch and tag. Empty from an older server.
  final List<dynamic> categoryTree;

  /// Categories the buyer can use now (approved) and ones waiting for approval.
  final Set<int> approvedIds;
  final Set<int> pendingIds;

  /// Categories on the buyer's account (`assigned_category_ids`); cannot be sent for approval again.
  final Set<int> assignedIds;

  /// My Categories > Approved (`approved_categories`): the approved ones with the categories above them, listed as
  /// the seller's categories are. Null from an older server (the plain list is shown then).
  final List<MyCategoryRow>? approvedCategories;

  /// My Categories > New Categories (`request_category_tree`): the Send for Approval tree with only the categories
  /// not asked for yet (and the ones above them, to reach them).
  final List<dynamic> requestTree;

  const BuyerCategoriesResult({
    required this.buyerCategories,
    required this.systemCategories,
    this.requests = const [],
    this.categoryTree = const [],
    this.approvedIds = const {},
    this.pendingIds = const {},
    this.assignedIds = const {},
    this.approvedCategories,
    this.requestTree = const [],
  });
}

class CategoryService {
  /// ===============================
  /// FETCH BUYER CATEGORIES WITH SYSTEM CATEGORIES
  /// Single source of truth for buyer screen and approval picker.
  /// ===============================
  static Future<BuyerCategoriesResult> fetchBuyerCategoryData() async {
    try {
      final dynamic response = await ApiClient.get(
        endpoint: ApiUrls.buyerCategories,
        requireAuth: true,
        suppressErrorDialog: true,
      );

      debugPrint("📥 BUYER CATEGORIES RESPONSE: $response");

      if (response != null) {
        final List<CategoryModel> buyerCats = [];
        final List<CategoryModel> sysCats = [];
        final Map<String, dynamic> data = (response is Map<String, dynamic> && response["data"] is Map<String, dynamic>)
            ? (response["data"] as Map<String, dynamic>)
            : (response is Map<String, dynamic> ? response : <String, dynamic>{});

        final allCats = data["all_categories"] is List ? (data["all_categories"] as List) : [];
        final hasBuyerAssignments = data.containsKey('assigned_category_ids') ||
            data.containsKey('pending_category_ids');
        final assignedIds = (data["assigned_category_ids"] is List)
            ? (data["assigned_category_ids"] as List).map((e) => int.tryParse(e.toString()) ?? 0).toSet()
            : <int>{};
        final pendingIds = (data["pending_category_ids"] is List)
            ? (data["pending_category_ids"] as List).map((e) => int.tryParse(e.toString()) ?? 0).toSet()
            : <int>{};

        // Build a map of requested timestamps from data["requests"]
        final Map<int, String> requestedAtMap = {};
        final List<CategoryRequestModel> parsedRequests = [];
        if (data["requests"] is List) {
          for (var req in (data["requests"] as List)) {
            if (req is Map<String, dynamic>) {
              parsedRequests.add(CategoryRequestModel.fromJson(req));
              if (req["categories"] is List) {
                final reqTime = req["requested_at"]?.toString() ?? req["created_at"]?.toString();
                if (reqTime != null && reqTime.isNotEmpty) {
                  for (var cat in (req["categories"] as List)) {
                    if (cat is Map<String, dynamic>) {
                      final id = int.tryParse((cat["id"] ?? 0).toString()) ?? 0;
                      if (id > 0 && !requestedAtMap.containsKey(id)) {
                        requestedAtMap[id] = reqTime;
                      }
                    }
                  }
                }
              }
            }
          }
        }

        // 1. Process all_categories into systemCategories & buyer approved/pending list
        if (allCats.isNotEmpty) {
          for (var c in allCats) {
            if (c is Map<String, dynamic>) {
              final id = int.tryParse((c["id"] ?? 0).toString()) ?? 0;
              final name = (c["category_name"] ?? c["name"] ?? "").toString();
              if (id > 0 && name.trim().isNotEmpty) {
                final baseCat = CategoryModel.fromJson(c);
                sysCats.add(baseCat);

                final rawStatus = (c["status"] ?? "").toString().trim().toLowerCase();
                String status = "Request";
                if (assignedIds.contains(id) || (!hasBuyerAssignments &&
                    (rawStatus == "approved" || c["is_approved"] == true))) {
                  status = "Approved";
                } else if (pendingIds.contains(id) || (!hasBuyerAssignments && rawStatus == "pending")) {
                  status = "Pending";
                } else if (rawStatus.isNotEmpty) {
                  status = rawStatus[0].toUpperCase() + rawStatus.substring(1);
                } else if (assignedIds.isNotEmpty && !assignedIds.contains(id)) {
                  status = "Request";
                }

                // If assignedIds/pendingIds are specified, include assigned, pending, or approved categories
                final bool isRelevantForBuyer = assignedIds.contains(id) ||
                    pendingIds.contains(id) || (!hasBuyerAssignments &&
                    (rawStatus == "approved" || rawStatus == "pending" || c["is_approved"] == true));

                if (isRelevantForBuyer) {
                  final reqCreatedAt = requestedAtMap[id] ?? c["created_at"] ?? c["requested_at"];
                  buyerCats.add(CategoryModel.fromJson({
                    ...c,
                    "status": status,
                    if (reqCreatedAt != null) "created_at": reqCreatedAt,
                    if (reqCreatedAt != null) "requested_at": reqCreatedAt,
                  }));
                }
              }
            }
          }
        } else if (assignedIds.isNotEmpty || pendingIds.isNotEmpty) {
          // Fallback if all_categories was not provided
          for (var c in allCats) {
            if (c is Map<String, dynamic>) {
              final id = int.tryParse((c["id"] ?? 0).toString()) ?? 0;
              final name = (c["category_name"] ?? c["name"] ?? "").toString();
              if ((assignedIds.contains(id) || pendingIds.contains(id)) && name.trim().isNotEmpty) {
                final status = assignedIds.contains(id) ? "Approved" : "Pending";
                final reqCreatedAt = requestedAtMap[id] ?? c["created_at"] ?? c["requested_at"];
                final cat = CategoryModel.fromJson({
                  ...c,
                  "status": status,
                  if (reqCreatedAt != null) "created_at": reqCreatedAt,
                  if (reqCreatedAt != null) "requested_at": reqCreatedAt,
                });
                buyerCats.add(cat);
                sysCats.add(cat);
              }
            }
          }
        }

        // 2. Also check requests list if buyerCats is still empty
        if (!hasBuyerAssignments && buyerCats.isEmpty && data["requests"] is List) {
          final Set<int> seenIds = {};
          for (var req in (data["requests"] as List)) {
            if (req is Map<String, dynamic> && req["categories"] is List) {
              final reqStatus = req["status"]?.toString() ?? "Pending";
              final reqCreatedAt = req["requested_at"] ?? req["created_at"];
              for (var cat in (req["categories"] as List)) {
                if (cat is Map<String, dynamic>) {
                  final id = int.tryParse((cat["id"] ?? 0).toString()) ?? 0;
                  final name = (cat["category_name"] ?? cat["name"] ?? "").toString();
                  if (id > 0 && !seenIds.contains(id) && name.trim().isNotEmpty) {
                    seenIds.add(id);
                    final catModel = CategoryModel.fromJson({
                      ...cat,
                      "status": reqStatus,
                      "created_at": reqCreatedAt,
                      "requested_at": reqCreatedAt,
                    });
                    buyerCats.add(catModel);
                    sysCats.add(catModel);
                  }
                }
              }
            }
          }
        }

        // Filter out orphaned requests whose parent categories were deleted from the system
        final Set<int> existingCatIds = sysCats.map((c) => c.id).toSet();
        final Set<String> existingCatNames = sysCats
            .map((c) => c.categoryName.trim().toLowerCase())
            .where((n) => n.isNotEmpty)
            .toSet();

        final List<CategoryRequestModel> validRequests = [];
        for (var req in parsedRequests) {
          // If no categories exist anywhere in the backend/system, all approval history is orphaned
          if (sysCats.isEmpty) continue;

          final hasMatchingId = req.categoryIds.isNotEmpty &&
              req.categoryIds.any((id) => existingCatIds.contains(id));
          final hasMatchingName = req.categoryNames.isNotEmpty &&
              req.categoryNames.any((name) => existingCatNames.contains(name.trim().toLowerCase()));

          if (hasMatchingId || hasMatchingName) {
            validRequests.add(req);
          }
        }

        if (response is List) {
          final list = response
              .map((item) => CategoryModel.fromJson(Map<String, dynamic>.from(item)))
              .where((c) => c.categoryName.trim().isNotEmpty)
              .toList();
          return BuyerCategoriesResult(buyerCategories: list, systemCategories: list, requests: validRequests);
        }

        final approvedRaw = data["approved_category_ids"] is List ? data["approved_category_ids"] as List : null;
        return BuyerCategoriesResult(
          buyerCategories: buyerCats,
          systemCategories: sysCats,
          requests: validRequests,
          categoryTree: data["category_tree"] is List ? data["category_tree"] as List : const [],
          approvedIds: approvedRaw == null
              ? assignedIds
              : approvedRaw.map((e) => int.tryParse(e.toString()) ?? 0).where((id) => id > 0).toSet(),
          pendingIds: pendingIds,
          assignedIds: assignedIds,
          requestTree: data["request_category_tree"] is List ? data["request_category_tree"] as List : const [],
          approvedCategories: data["approved_categories"] is List
              ? [
                  for (final row in data["approved_categories"] as List)
                    if (row is Map) MyCategoryRow.fromJson(Map<String, dynamic>.from(row)),
                ].where((row) => row.id > 0).toList()
              : null,
        );
      }
    } catch (e) {
      debugPrint("⚠️ Buyer categories API failed gracefully: $e");
    }

    return const BuyerCategoriesResult(buyerCategories: [], systemCategories: []);
  }

  /// ===============================
  /// FETCH BUYER CATEGORIES
  /// ===============================
  static Future<List<CategoryModel>> fetchBuyerCategories() async {
    final result = await fetchBuyerCategoryData();
    return result.buyerCategories;
  }

  /// ===============================
  /// FETCH CATEGORIES (ALL)
  /// ===============================
  static Future<List<CategoryModel>> fetchCategories() async {
    try {
      final dynamic response = await ApiClient.get(
        endpoint: ApiUrls.categories,
        requireAuth: true,
        suppressErrorDialog: true,
      );

      if (response == null) {
        return [];
      }

      if (response is! List) {
        if (response is Map<String, dynamic>) {
          if (response["results"] is List) {
            return (response["results"] as List)
                .map((item) => CategoryModel.fromJson(Map<String, dynamic>.from(item)))
                .toList();
          }
          if (response["data"] is List) {
            return (response["data"] as List)
                .map((item) => CategoryModel.fromJson(Map<String, dynamic>.from(item)))
                .toList();
          }
        }
        return [];
      }

      final List<CategoryModel> categories = [];
      for (var item in response) {
        categories.add(CategoryModel.fromJson(Map<String, dynamic>.from(item)));
      }
      return categories;
    } catch (e) {
      debugPrint("⚠️ fetchCategories failed gracefully: $e");
      return [];
    }
  }

  /// ===============================
  /// FETCH SUBCATEGORIES
  /// ===============================
  static Future<List<SubCategoryModel>> fetchSubCategories() async {
    try {
      final dynamic response = await ApiClient.get(
        endpoint: ApiUrls.subcategories,
        requireAuth: true,
      );

      if (response == null) {
        throw Exception("Invalid SubCategories response");
      }

      if (response is! List) {
        throw Exception("Expected List but got ${response.runtimeType}");
      }

      final List<SubCategoryModel> subcategories = [];

      for (var item in response) {
        subcategories.add(
          SubCategoryModel.fromJson(Map<String, dynamic>.from(item)),
        );
      }

      return subcategories;
    } catch (e) {
      rethrow;
    }
  }

  /// ===============================
  /// CREATE CATEGORY
  /// ===============================
  static Future<Map<String, dynamic>> createCategory(String name) async {
    try {
      final response = await ApiClient.post(
        endpoint: ApiUrls.createCategory,
        body: {"category_name": name},
        requireAuth: true,
      );

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// ===============================
  /// FETCH CATEGORY BRANDS
  /// ===============================
  static Future<List<dynamic>> fetchCategoryBrands(int categoryId) async {
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.categoryBrands(categoryId),
        requireAuth: true,
      );

      if (response == null || response is! Map<String, dynamic>) {
        throw Exception("Invalid response format");
      }

      if (response['success'] == true) {
        return response['data'] ?? [];
      } else {
        throw Exception(response['message'] ?? "Failed to fetch brands");
      }
    } catch (e) {
      rethrow;
    }
  }

  /// ===============================
  /// REQUEST CATEGORY APPROVAL
  /// ===============================
  static Future<Map<String, dynamic>> requestCategoryApproval({
    required List<int> categoryIds,
    String? categoryName,
    String? note,
  }) async {
    final body = <String, dynamic>{
      if (categoryIds.isNotEmpty) "category_ids": categoryIds,
      if (categoryIds.isNotEmpty) "categories": categoryIds,
      if (categoryName != null && categoryName.trim().isNotEmpty) "category_name": categoryName.trim(),
      if (categoryName != null && categoryName.trim().isNotEmpty) "name": categoryName.trim(),
      "request_note": (note != null && note.trim().isNotEmpty) ? note.trim() : "Buyer requested category approval.",
      "note": (note != null && note.trim().isNotEmpty) ? note.trim() : "Buyer requested category approval.",
    };

    // 1. Primary endpoint: POST /api/buyer-categories/
    try {
      final response = await ApiClient.post(
        endpoint: ApiUrls.buyerCategories,
        body: body,
        requireAuth: true,
      );
      return response;
    } catch (e) {
      debugPrint("POST /api/buyer-categories/ failed: $e");
    }

    // 2. Fallback: POST /api/buyer-categories/request/
    try {
      final response = await ApiClient.post(
        endpoint: "/api/buyer-categories/request/",
        body: body,
        requireAuth: true,
      );
      return response;
    } catch (e) {
      debugPrint("POST /api/buyer-categories/request/ failed: $e");
    }

    // 3. Fallback: POST /api/buyer/categories/request/
    try {
      final response = await ApiClient.post(
        endpoint: "/api/buyer/categories/request/",
        body: body,
        requireAuth: true,
      );
      return response;
    } catch (e) {
      debugPrint("POST /api/buyer/categories/request/ failed: $e");
      rethrow;
    }
  }
}
