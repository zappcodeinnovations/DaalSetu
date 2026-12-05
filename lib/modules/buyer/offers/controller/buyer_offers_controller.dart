import 'dart:async';
import '../model/buyer_offer_model.dart';
import '../../../../services/buyer_services.dart';
import '../../../../services/product_services.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:daalsetu/services/realtime_socket.dart';
import '../../../../services/category_services.dart';
import '../../../category/model/category_model.dart';

class BuyerOffersController extends GetxController with RealtimeRefresh {
  var isLoading = true.obs;
  var isError = false.obs;
  var errorMessage = ''.obs;
  bool _isSubmittingInterest = false;
  bool _fetchingOffers = false;

  var offersList = <BuyerOfferModel>[].obs;
  var allOffersList = <BuyerOfferModel>[].obs;
  var searchQuery = ''.obs;

  /// Category filter of the offer list: built from the categories of the offers loaded (as on the web, the
  /// filter lists only categories that have offers); '' = all.
  var selectedCategory = ''.obs;

  List<String> get categoryOptions {
    final names = <String>{
      for (final offer in allOffersList)
        if ((offer.category ?? '').trim().isNotEmpty) offer.category!.trim(),
    }.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return names;
  }

  void filterByCategory(String name) {
    selectedCategory.value = name;
    _applyFilter();
  }

  /// Status filter of the offer list, the web list's choices; 'all' = no filter.
  static const statusOptions = <String, String>{
    'all': 'All Status',
    'active': 'Active',
    'inactive': 'Inactive',
    'deal_expired': 'Deal Expired',
    'partially_sold': 'Partially Sold',
    'seller_confirmed': 'Seller Confirmed',
    'deal_confirmed': 'Deal Confirmed',
    'out_of_stock': 'Out of Stock',
    'sold': 'Sold',
  };

  var selectedStatus = 'all'.obs;

  void filterByStatus(String key) {
    selectedStatus.value = key;
    _applyFilter();
  }

  bool _hasSelectedStatus(BuyerOfferModel o) {
    final wanted = selectedStatus.value;
    switch (wanted) {
      case 'active':
        return o.isActive && !o.isExpired && !o.isOutOfStock;
      case 'inactive':
        return !o.isActive;
      case 'deal_expired':
        return o.isExpired;
      case 'out_of_stock':
        return o.dealStatus == wanted || o.productStatus == wanted;
      case 'sold':
        return o.productStatus == wanted;
      case 'partially_sold':
      case 'seller_confirmed':
      case 'deal_confirmed':
        return o.dealStatus == wanted;
      default:
        return true;
    }
  }

  // The type of offers to fetch (e.g., 'all', 'today', 'pending', 'previous', 'interests')
  final String offerType;

  final RxSet<int> submittedProductIds = <int>{}.obs;

  /// The buyer's still running interest per product, so an offer card can open its negotiation.
  final RxMap<int, BuyerOfferModel> negotiationByProduct = <int, BuyerOfferModel>{}.obs;

  /// By the web's rule: no negotiation once the deal is confirmed, or the interest rejected / cancelled.
  static Map<int, BuyerOfferModel> openNegotiations(List<dynamic> interests) {
    final open = <int, BuyerOfferModel>{};
    final seen = <int>{};
    for (final item in interests) {
      if (item is! Map) continue;
      final raw = item['product_id'] ?? (item['product'] is Map ? item['product']['id'] : null);
      final productId = int.tryParse('${raw ?? ''}');
      // The list is newest first: only the latest interest on a product counts.
      if (productId == null || productId <= 0 || !seen.add(productId)) continue;
      final status = '${item['status'] ?? ''}'.trim().toLowerCase();
      if (const {'deal_confirmed', 'rejected', 'cancelled'}.contains(status) || item['can_open_negotiation'] == false) continue;
      final interest = BuyerOfferModel.fromJson(item);
      if (interest.interestId != null) open[productId] = interest;
    }
    return open;
  }

  bool isOfferSubmitted(int? productId, {BuyerOfferModel? offer}) {
    // Read the live set first: an Obx that returns without reading it throws (a grey box in the APK).
    final sentNow = submittedProductIds.contains(productId);
    return sentNow || (offer?.hasSubmittedOffer ?? false);
  }

  BuyerOffersController({required this.offerType});

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.negotiationUpdated, RealtimeSocket.offerCreated, RealtimeSocket.offerUpdated, RealtimeSocket.notificationCreated}, () => fetchOffers(silent: true));
    fetchOffers();
  }

  void searchOffers(String query) {
    searchQuery.value = query;
    _applyFilter();
  }

  void _applyFilter() {
    // A category that no longer has offers (after a refresh) stops filtering.
    if (selectedCategory.value.isNotEmpty && !categoryOptions.contains(selectedCategory.value)) {
      selectedCategory.value = '';
    }
    final inCategory = allOffersList
        .where((o) => selectedCategory.value.isEmpty || (o.category ?? '').trim() == selectedCategory.value)
        .where(_hasSelectedStatus)
        .toList();
    if (searchQuery.value.trim().isEmpty) {
      offersList.assignAll(inCategory);
    } else {
      final q = searchQuery.value.trim().toLowerCase();
      offersList.assignAll(
        inCategory
            .where(
              (o) =>
                  (o.displayTitle?.toLowerCase().contains(q) ?? false) ||
                  (o.displayQuantity?.toLowerCase().contains(q) ?? false) ||
                  (o.displayPrice?.toLowerCase().contains(q) ?? false) ||
                  (o.displayStatus?.toLowerCase().contains(q) ?? false),
            )
            .toList(),
      );
    }
  }

  /// The server rows of this list.
  @protected
  Future<List<dynamic>> loadRows({required bool silent}) {
    switch (offerType) {
      case 'today':
        return BuyerServices.getTodayOffers(silent: silent);
      case 'pending':
        return BuyerServices.getPendingOffers(silent: silent);
      case 'previous':
        return BuyerServices.getPreviousOffers(silent: silent);
      case 'interests':
        return BuyerServices.getMyInterests(silent: silent);
      case 'interests_open':
        return BuyerServices.getMyInterests(silent: silent, status: 'open');
      case 'requirements':
        return BuyerServices.getOffers(silent: silent);
      case 'all':
      default:
        return BuyerServices.getAllOffers(silent: silent, includeRfqs: false);
    }
  }

  Future<void> fetchOffers({bool silent = false}) async {
    if (_fetchingOffers || isClosed) return;
    _fetchingOffers = true;
    try {
      if (!silent) {
        isLoading(true);
        isError(false);
      }

      final data = await loadRows(silent: silent);

      debugPrint("📦 [BUYER OFFERS CONTROLLER] offerType: '$offerType' | fetched raw items count: ${data.length}");
      final mapped = data
          .map((e) => BuyerOfferModel.fromJson(e))
          .where((offer) {
            // Buyer requirements (RFQs) belong to the Requirements screen only; the Offers screens
            // list seller offers and the buyer's own interests.
            if (offerType != 'requirements' && !offerType.startsWith('interests') && offer.isRfq) {
              return false;
            }
            // 1. When an offer's visibility is turned off from the panel or backend,
            //    it should be immediately excluded from the public/buyer offers list ('today', 'all').
            // 2. Under the active 'today' feed, out-of-stock and expired items are excluded
            //    and moved exclusively to inactive/archived view ('previous').
            if (offerType == 'today') {
              return offer.isActive && !offer.isOutOfStock && !offer.isExpired;
            }
            if (offerType == 'all' || this is BuyerCategoryOffersController) {
              return offer.isActive;
            }
            return true;
          })
          .toList();
      if (isClosed) return;
      isError(false);
      // A visible reload looks again for photos that were missing before.
      if (!silent) _imageByProduct.removeWhere((_, url) => url.isEmpty);
      allOffersList.assignAll(mapped.map(_withKnownImage));
      for (final o in mapped) {
        if (o.hasSubmittedOffer) {
          final pId = o.productId ?? o.id;
          if (pId != null && pId > 0) {
            submittedProductIds.add(pId);
          }
        }
      }
      _applyFilter();
      _enrichMissingImages();
      // The quiet refreshes keep what is known; sending an offer adds to it itself.
      if (!silent) _syncSubmittedInterests();
    } catch (e) {
      if (silent || isClosed) return;
      isError(true);
      final raw = e
          .toString()
          .replaceAll("Exception: ", "")
          .replaceAll("Error: ", "")
          .trim();
      errorMessage(
        raw.isNotEmpty ? raw : "Unable to load offers. Please try again.",
      );
    } finally {
      _fetchingOffers = false;
      if (!isClosed && !silent) isLoading(false);
    }
  }

  Future<void> _syncSubmittedInterests() async {
    try {
      final myInterests = await BuyerServices.getMyInterests(silent: true);
      negotiationByProduct.assignAll(openNegotiations(myInterests));
      for (final item in myInterests) {
        if (item is Map) {
          final rawPid = item['product_id'] ?? (item['product'] is Map ? item['product']['id'] : null);
          final pId = rawPid is int ? rawPid : int.tryParse(rawPid?.toString() ?? '');
          if (pId != null && pId > 0) {
            submittedProductIds.add(pId);
          }
        }
      }
    } catch (_) {}
  }

  /// Photo address by product id, '' when the product has none: each product is asked about once, not on
  /// every refresh of every list.
  static final Map<int, String> _imageByProduct = {};

  BuyerOfferModel _withKnownImage(BuyerOfferModel offer) {
    if ((offer.imageUrl ?? '').trim().isNotEmpty || offer.isRfq) return offer;
    final known = _imageByProduct[offer.productId] ?? '';
    return known.isEmpty ? offer : offer.copyWith(imageUrl: known);
  }

  Future<void> _enrichMissingImages() async {
    try {
      final needsImage = allOffersList.where(
        (o) => (o.imageUrl == null || o.imageUrl!.trim().isEmpty),
      ).toList();
      if (needsImage.isEmpty) return;

      // /api/product-images/ is seller/admin only (403 for buyers, which used to
      // abort this whole enrichment), so read images from each product's detail.
      // Only real seller offers: buyer requirements (RFQs) and interest rows have
      // ids that are not product ids (/api/products/<id>/ "No Product matches").
      final remaining = allOffersList.where(
        (o) => (o.imageUrl == null || o.imageUrl!.trim().isEmpty) && !o.isRfq && o.productId != null &&
            !_imageByProduct.containsKey(o.productId),
      ).take(10).toList();

      for (final offer in remaining) {
        if (isClosed) return;
        final pId = offer.productId;
        if (pId != null && pId > 0) {
          try {
            final detail = await ProductService.getProductDetail(pId, silent: true);
            if (isClosed) return;
            final firstUrl = detail.images.isEmpty ? '' : detail.images.first.imageUrl.trim();
            _imageByProduct[pId] = firstUrl;
            if (detail.images.isNotEmpty) {
              if (firstUrl.isNotEmpty) {
                final idx = allOffersList.indexWhere((o) => !o.isRfq && o.productId == pId);
                if (idx != -1) {
                  allOffersList[idx] = allOffersList[idx].copyWith(imageUrl: firstUrl);
                  _applyFilter();
                }
              }
            }
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<bool> submitInterest(
    int productId,
    String amount,
    String qty,
    String remark, {
    String? deliveryDate,
    String? deliveryDateTo,
    String? loadingTo,
    String? condition,
    int? interestId,
  }) async {
    if (_isSubmittingInterest) return false;
    debugPrint("⭐ [BUYER SUBMIT INTEREST TRIGGERED] Product ID: $productId | Interest ID: $interestId | Amount: '$amount' | Qty: '$qty' | Date: '$deliveryDate' | To: '$loadingTo' | Condition: '$condition'");
    if (productId <= 0 && (interestId == null || interestId <= 0)) {
      AppSnackbar.showWarning(
        title: "Notice",
        message: "Invalid product or interest reference",
      );
      return false;
    }
    final effectiveProductId = productId > 0 ? productId : (interestId ?? 0);
    _isSubmittingInterest = true;

    bool dialogShown = false;
    try {
      Get.dialog(
        const PopScope(
          canPop: true,
          child: Center(child: CircularProgressIndicator()),
        ),
        barrierDismissible: true,
      );
      dialogShown = true;

      final res = await BuyerServices.showInterest(
        effectiveProductId,
        requestedAmount: amount,
        requestedQuantity: qty,
        deliveryDate: deliveryDate,
        deliveryDateTo: deliveryDateTo,
        loadingTo: loadingTo,
        condition: condition,
        interestId: interestId,
        remark: remark,
      );

      if (dialogShown) {
        dialogShown = false;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
      }

      AppSnackbar.showSuccess(
        title: "Success",
        message: res['message'] ?? "Interest submitted successfully",
      );
      if (effectiveProductId > 0) {
        submittedProductIds.add(effectiveProductId);
      }
      if (productId > 0) {
        submittedProductIds.add(productId);
      }
      fetchOffers();
      return true;
    } catch (e) {
      if (dialogShown) {
        dialogShown = false;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
      }
      final msg = e.toString().replaceFirst('Exception: ', '').trim();
      AppSnackbar.showError(title: "Error", message: msg.isNotEmpty ? msg : "Failed to submit interest.");
      return false;
    } finally {
      _isSubmittingInterest = false;
      if (dialogShown) {
        dialogShown = false;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
      }
    }
  }

  Future<bool> sendNegotiation(
    int productId,
    int interestId,
    String amount,
    String qty,
  ) async {
    debugPrint("💬 [BUYER COUNTER TRIGGERED] Product ID: $productId | Interest ID: $interestId | Counter Amount: '$amount' | Counter Qty: '$qty'");
    if (productId <= 0 || interestId <= 0) {
      AppSnackbar.showWarning(
        title: "Notice",
        message: "Invalid offer or interest reference",
      );
      return false;
    }

    bool dialogShown = false;
    try {
      Get.dialog(
        const PopScope(
          canPop: false,
          child: Center(child: CircularProgressIndicator()),
        ),
        barrierDismissible: false,
      );
      dialogShown = true;

      final res = await BuyerServices.sendNegotiationMessage(
        productId,
        interestId,
        counterAmount: amount.isNotEmpty ? amount : null,
        counterQuantity: qty.isNotEmpty ? qty : null,
      );

      if (dialogShown) {
        dialogShown = false;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
      }

      AppSnackbar.showSuccess(
        title: "Success",
        message: res['message'] ?? "Counter proposal sent",
      );
      fetchOffers();
      return true;
    } catch (e) {
      if (dialogShown) {
        dialogShown = false;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
      }
      final msg = e.toString().replaceFirst('Exception: ', '').trim();
      AppSnackbar.showError(title: "Error", message: msg.isNotEmpty ? msg : "Failed to send negotiation.");
      return false;
    } finally {
      if (dialogShown) {
        dialogShown = false;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
      }
    }
  }

  Future<bool> cancelInterest(int productId, int interestId) async {
    if (productId <= 0 || interestId <= 0) {
      AppSnackbar.showWarning(
        title: "Notice",
        message: "Invalid offer or interest reference.",
      );
      return false;
    }

    try {
      final response = await BuyerServices.cancelOfferInterest(
        productId,
        interestId,
      );
      AppSnackbar.showSuccess(
        title: "Success",
        message: response['message'] ?? "Interest cancelled successfully",
      );
      await fetchOffers();
      return true;
    } catch (e) {
      final message = e
          .toString()
          .replaceFirst('Exception: ', '')
          .replaceFirst('Error: ', '')
          .trim();
      AppSnackbar.showError(
        title: "Error",
        message: message.isEmpty ? "Could not cancel interest" : message,
      );
      return false;
    }
  }

  Future<void> performAction(
    String action,
    int productId,
    int interestId,
    String remark,
  ) async {
    debugPrint("🚀 [BUYER ACTION TRIGGERED] Action: $action | Product ID: $productId | Interest ID: $interestId | Remark: '$remark'");
    if (productId <= 0 || interestId <= 0) {
      AppSnackbar.showWarning(
        title: "Notice",
        message:
            "Invalid offer or interest reference. Please refresh and try again.",
      );
      return;
    }

    bool dialogShown = false;
    try {
      Get.dialog(
        const PopScope(
          canPop: false,
          child: Center(child: CircularProgressIndicator()),
        ),
        barrierDismissible: false,
      );
      dialogShown = true;

      Map<String, dynamic> response;
      switch (action) {
        case 'confirm':
          response = await BuyerServices.confirmOffer(
            productId,
            interestId,
            remark,
          );
          break;
        case 'reject_interest':
          response = await BuyerServices.rejectInterest(
            productId,
            interestId,
            remark,
          );
          break;
        case 'approve':
          response = await BuyerServices.approveOffer(
            productId,
            interestId,
            remark,
          );
          break;
        case 'reject_offer':
          response = await BuyerServices.rejectOffer(
            productId,
            interestId,
            remark,
          );
          break;
        default:
          throw Exception("Unknown action");
      }

      if (dialogShown) {
        dialogShown = false;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
      }

      if (response['success'] == true || response['message'] != null) {
        AppSnackbar.showSuccess(
          title: "Success",
          message: response['message'] ?? "Action successful",
        );
        fetchOffers(); // Refresh the list
      } else {
        AppSnackbar.showError(
          title: "Error",
          message: response['message'] ?? "Action failed",
        );
      }
    } catch (e) {
      if (dialogShown) {
        dialogShown = false;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
      }
      final msg = e.toString().replaceFirst('Exception: ', '').trim();
      AppSnackbar.showError(
        title: "Error",
        message: msg.isNotEmpty ? msg : "Action failed. Please try again.",
      );
    } finally {
      if (dialogShown) {
        dialogShown = false;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
      }
    }
  }
}

/// What one category of "Shop by Category" stands for, from the buyer's categories.
class BuyerCategoryScope {
  const BuyerCategoryScope({required this.ids, required this.requirementIds});

  /// The category and every category under it.
  final Set<int> ids;

  /// The approved categories a new requirement starts with: the category itself, or, when it is only the way
  /// to approved sub-categories, those. Empty while nothing here is approved yet.
  final List<int> requirementIds;

  factory BuyerCategoryScope.of(int categoryId, List<CategoryModel> categories, Set<int> approved) {
    final ids = <int>{categoryId};
    var grew = true;
    while (grew) {
      grew = false;
      for (final category in categories) {
        if (ids.contains(category.parentId) && ids.add(category.id)) grew = true;
      }
    }
    return BuyerCategoryScope(
      ids: ids,
      requirementIds: approved.contains(categoryId) ? [categoryId] : (ids.where(approved.contains).toList()..sort()),
    );
  }

  /// A live offer row belongs here by its category (or its main category).
  bool holds(Map<dynamic, dynamic> offer) {
    int? idOf(Object? value) => int.tryParse('${value is Map ? value['id'] : value ?? ''}');
    return ids.contains(idOf(offer['category'] ?? offer['category_id'])) || ids.contains(idOf(offer['root_category']));
  }
}

/// The live offers of one category and everything under it.
class BuyerCategoryOffersController extends BuyerOffersController {
  BuyerCategoryOffersController(this.category) : super(offerType: tagFor(category.id));

  static const tagPrefix = 'category-';
  static String tagFor(int categoryId) => '$tagPrefix$categoryId';

  final CategoryModel category;
  final scope = Rxn<BuyerCategoryScope>();

  @override
  Future<List<dynamic>> loadRows({required bool silent}) async {
    // The categories are read again on a visible reload; the quiet timers only re-read the offers.
    var current = scope.value;
    if (current == null || !silent) {
      final data = await CategoryService.fetchBuyerCategoryData();
      if (data.systemCategories.isEmpty) throw Exception('Could not load your categories. Please try again.');
      current = BuyerCategoryScope.of(category.id, data.systemCategories, data.approvedIds);
      scope.value = current;
    }
    final rows = await BuyerServices.getLiveOffers();
    return [
      for (final row in rows)
        if (row is Map && current.holds(row)) row,
    ];
  }
}
