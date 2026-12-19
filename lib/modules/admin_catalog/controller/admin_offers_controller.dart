import 'dart:async';
import 'package:daalsetu/network/api_client.dart';
import 'package:flutter/material.dart';
import 'package:daalsetu/modules/products/model/product_model.dart';
import 'package:daalsetu/services/product_services.dart';
import 'package:daalsetu/services/seller_services.dart';
import 'package:get/get.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class AdminOffersController extends GetxController with RealtimeRefresh {
  var isLoading = true.obs;
  var hasError = false.obs;
  var errorMessage = ''.obs;

  var offers = <ProductModel>[].obs;
  bool _fetchingOffers = false;

  /// The list loads a page at a time.
  static const pageSize = 20;
  var hasMore = false.obs;
  var isLoadingMore = false.obs;
  int _page = 1;

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.offerCreated, RealtimeSocket.offerUpdated, RealtimeSocket.negotiationUpdated}, () => fetchOffers(silent: true));
    fetchOffers();
  }

  Future<void> fetchOffers({bool silent = false}) async {
    if (_fetchingOffers || isClosed) return;
    // A background reload leaves a list that was scrolled further as it is.
    if (silent && (_page > 1 || isLoadingMore.value)) return;
    _fetchingOffers = true;
    try {
      if (!silent) isLoading(true);
      List<ProductModel> products = [];
      var more = false;
      try {
        (products, more) = await ProductService.getProductsPage(1, pageSize: pageSize, silent: silent);
      } catch (_) {
        if (silent) rethrow;
      }

      if (products.isEmpty) {
        try {
          final response = await ApiClient.get(
            endpoint: '/api/offers/list/',
            requireAuth: true,
            suppressErrorDialog: true,
          );
          final rawList = response is List
              ? response
              : (response is Map
                  ? (response['results'] ?? response['data'] ?? response['offers'] ?? [])
                  : []);
          if (rawList is List && rawList.isNotEmpty) {
            products = rawList
                .whereType<Map>()
                .map((m) => ProductModel.fromJson(Map<String, dynamic>.from(m)))
                .toList();
          }
        } catch (_) {
          if (silent) rethrow;
        }
      }

      if (isClosed) return;
      hasError(false);
      _page = 1;
      hasMore(more);
      offers.assignAll(products);
    } catch (e) {
      if (silent || isClosed) return;
      hasError(true);
      errorMessage(e.toString());
    } finally {
      _fetchingOffers = false;
      if (!silent && !isClosed) isLoading(false);
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value || isLoadingMore.value || _fetchingOffers || isClosed) return;
    isLoadingMore(true);
    try {
      final (products, more) = await ProductService.getProductsPage(_page + 1, pageSize: pageSize);
      if (isClosed) return;
      _page += 1;
      hasMore(more);
      final shown = {for (final offer in offers) offer.id};
      offers.addAll(products.where((offer) => !shown.contains(offer.id)));
    } catch (e) {
      AppSnackbar.snackbar('Error', e.toString().replaceFirst('Exception: ', ''));
    } finally {
      isLoadingMore(false);
    }
  }

  Future<void> toggleVisibility(int productId, bool currentValue) async {
    // Optimistic update
    final index = offers.indexWhere((o) => o.id == productId);
    if (index != -1) {
      final old = offers[index];
      offers[index] = old.copyWith(isActive: !currentValue);
      try {
        // Same endpoint the web "Active" switch uses.
        await SellerServices.toggleOfferStatus(productId, !currentValue);
      } catch (e) {
        offers[index] = old;
        AppSnackbar.snackbar("Error", e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> deleteOffer(int productId) async {
    try {
      await ProductService.deleteProduct(productId);
      offers.removeWhere((o) => o.id == productId);
      // The rows after it moved up a place: the next load reads that page again so none is skipped.
      _page = offers.length ~/ pageSize;
      AppSnackbar.snackbar("Success", "Offer deleted successfully");
    } catch (e) {
      AppSnackbar.snackbar("Error", "Failed to delete offer");
    }
  }

  Future<void> manageStock(
    int productId, {
    required String action,
    required String quantity,
    required String bags,
    required String packingKg,
  }) async {
    // Validate: quantity ya bags mein se ek hona chahiye
    if (quantity.trim().isEmpty && bags.trim().isEmpty) {
      AppSnackbar.snackbar(
        'Validation Error',
        'Please enter Quantity or Bags to update stock.',
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      await ProductService.updateStock(
        productId: productId,
        action: action,
        quantity: quantity.trim(),
        bags: bags.trim(),
        packingKg: packingKg.trim(),
      );

      AppSnackbar.snackbar(
        'Stock Updated ✅',
        'Stock @action action applied successfully.',
        params: {'action': action.tr},
        backgroundColor: Colors.green.shade100,
        colorText: Colors.green.shade900,
        snackPosition: SnackPosition.BOTTOM,
      );

      // Refresh list to show updated stock
      await fetchOffers();
    } catch (e) {
      AppSnackbar.snackbar(
        'Error ❌',
        'Failed to update stock: @error',
        params: {'error': e.toString()},
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
