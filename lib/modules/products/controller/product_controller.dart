import '../../category/model/category_model.dart';
import '../../../services/category_services.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../services/product_services.dart';
import '../model/product_model.dart';
import '../model/product_filters.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class ProductController extends GetxController with RealtimeRefresh {
  /// ===============================
  /// STATE VARIABLES
  /// ===============================
  final isLoading = false.obs;
  final isRefreshing = false.obs;
  final processingProductId = RxnInt();

  final products = <ProductModel>[].obs;
  final categories = <CategoryModel>[].obs;

  final errorMessage = "".obs;
  bool _fetchingProducts = false;

  /// The Offers page filters (as on the web) and what they can choose from.
  final filters = const ProductFilters().obs;
  final filterOptions = const ProductFilterOptions().obs;

  Future<void> loadFilterOptions() async {
    try {
      filterOptions.value = ProductFilterOptions.fromJson(await ProductService.getProductFilterOptions());
    } catch (e) {
      debugPrint('Product filter options error: $e');
    }
  }

  /// New filters: the list reloads with them.
  Future<void> applyFilters(ProductFilters next) async {
    filters.value = next;
    // A load already running would skip this one; wait for it, then load with the new filters.
    while (_fetchingProducts) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    await fetchProducts();
  }

  /// ===============================
  /// INIT
  /// ===============================
  @override
  void onInit() {
    fetchProducts();
    loadFilterOptions();
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.offerCreated, RealtimeSocket.offerUpdated, RealtimeSocket.notificationCreated}, () => fetchProducts(silent: true));
  }

  /// ===============================
  /// FETCH PRODUCTS
  /// ===============================
  Future<void> fetchProducts({bool silent = false}) async {
    if (_fetchingProducts || isClosed || (silent && (isRefreshing.value || processingProductId.value != null))) return;
    _fetchingProducts = true;
    try {
      if (!silent) isLoading.value = true;

      debugPrint("🚀 Fetching Products...");

      final data = await ProductService.getProducts(silent: silent, filters: filters.value.toQuery());
      if (isClosed) return;
      errorMessage.value = "";

      debugPrint("📦 PRODUCT COUNT: ${data.length}");

      products.assignAll(data);

      if (products.isEmpty) {
        debugPrint("⚠️ No products received from API");
      }
    } catch (e) {
      if (silent || isClosed) return;
      debugPrint("❌ PRODUCT FETCH ERROR: $e");

      errorMessage.value = e.toString();

      AppSnackbar.snackbar(
        "Error",
        "Failed to load products",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      _fetchingProducts = false;
      if (!silent && !isClosed) isLoading.value = false;
    }
  }

  Future<void> fetchCategories() async {
    try {
      final data = await CategoryService.fetchCategories();

      categories.assignAll(data);

      debugPrint("Loaded Categories: ${categories.length}");
    } catch (e) {
      debugPrint("Category error: $e");
    }
  }

  /// ===============================
  /// REFRESH PRODUCTS
  /// ===============================
  Future<void> refreshProducts() async {
    try {
      isRefreshing.value = true;

      debugPrint("🔄 Refreshing products...");

      final data = await ProductService.getProducts(filters: filters.value.toQuery());

      products.assignAll(data);

      debugPrint("✅ Products refreshed");
    } catch (e) {
      debugPrint("❌ REFRESH ERROR: $e");

      AppSnackbar.snackbar(
        "Error",
        "Failed to refresh products",
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isRefreshing.value = false;
    }
  }

  /// ===============================
  /// CREATE PRODUCT
  /// ===============================
  Future<void> createProduct({
    required String title,
    required String amount,
    required String location,
    required String categoryId,
    String? sellerId,
    String? imagePath,
  }) async {
    try {
      isLoading.value = true;

      final productResponse = await ProductService.createProduct(
        title: title,
        baseAmount: amount,
        loadingLocation: location,
        categoryId: categoryId,
        sellerId: sellerId,
      );

      final productId = productResponse["id"];

      /// Upload image if selected
      if (imagePath != null) {
        await ProductService.uploadProductImage(
          productId: productId,
          imagePath: imagePath,
          isPrimary: true,
        );
      }

      AppSnackbar.snackbar("Success", "Product created");

      await fetchProducts();

      Get.back();
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> updateProduct({
    required ProductModel product,
    required String title,
    required String description,
    required String amount,
    required String location,
  }) async {
    try {
      processingProductId.value = product.id;
      final updated = await ProductService.updateProduct(
        productId: product.id,
        title: title,
        description: description,
        amount: amount,
        loadingLocation: location,
        categoryId: product.category?.id,
      );
      final index = products.indexWhere((item) => item.id == product.id);
      if (index >= 0) products[index] = updated;
      AppSnackbar.snackbar(
        "Product updated",
        '@title was updated successfully.'.trParams({'title': title}),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade700,
        colorText: Colors.white,
      );
      return true;
    } catch (e) {
      AppSnackbar.snackbar(
        "Update failed",
        "Could not update this product. Please try again.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
      return false;
    } finally {
      processingProductId.value = null;
    }
  }

  Future<bool> deleteProduct(ProductModel product) async {
    try {
      processingProductId.value = product.id;
      await ProductService.deleteProduct(product.id);
      products.removeWhere((item) => item.id == product.id);
      AppSnackbar.snackbar(
        "Product deleted",
        '@title was removed.'.trParams({'title': product.title}),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade700,
        colorText: Colors.white,
      );
      return true;
    } catch (e) {
      AppSnackbar.snackbar(
        "Delete failed",
        "Could not delete this product. Please try again.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
      return false;
    } finally {
      processingProductId.value = null;
    }
  }

  /// ===============================
  /// CLEAR PRODUCTS
  /// ===============================
  void clearProducts() {
    products.clear();
  }
}
