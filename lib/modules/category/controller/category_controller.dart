import '../../../services/category_services.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../model/category_model.dart';
import '../model/category_request_model.dart';
import '../model/my_category_model.dart';
import '../../../utils/app_snackbar.dart';
import '../../../widgets/category_tree_picker.dart';
import 'package:daalsetu/utils/background_refresh.dart';

class CategoryController extends GetxController {

  var isLoading = false.obs;
  var allCategories = <CategoryModel>[].obs;
  var systemCategories = <CategoryModel>[].obs;
  var categories = <CategoryModel>[].obs;
  var recentRequests = <CategoryRequestModel>[].obs;
  var searchQuery = ''.obs;

  /// Categories ticked on the page, waiting to be sent for approval.
  final selectedRequestIds = <int>{}.obs;

  /// The category tree (Default categories, then seller city -> category -> sub-category) and which of its
  /// categories are already approved or waiting. Empty from an older server (the plain list is shown then).
  final categoryTree = <CategoryTreeNode>[].obs;
  final approvedIds = <int>{}.obs;
  final pendingIds = <int>{}.obs;

  final assignedIds = <int>{}.obs;

  /// My Categories > Approved, listed as the seller's categories are (a tree). [hasMyCategories] stays false with an
  /// older server that does not send them: the plain lists are shown then.
  final approvedCategories = <MyCategoryRow>[].obs;
  final hasMyCategories = false.obs;

  /// My Categories > New Categories: the Send for Approval tree, only categories not asked for yet.
  final requestTree = <CategoryTreeNode>[].obs;

  /// The Approved tree, narrowed by the search box.
  List<MyCategoryNode> get approvedTree => MyCategoryNode.treeFrom(approvedCategories, query: searchQuery.value);

  int get approvedCount => approvedCategories.where((row) => row.isApproved).length;

  /// Approved, on the account or waiting for approval: never sent again.
  bool _blocked(int id) => approvedIds.contains(id) || pendingIds.contains(id) || assignedIds.contains(id);

  /// Approved system categories this buyer can still ask for: not already on the account and not
  /// already waiting for approval.
  List<CategoryModel> get requestableCategories {
    if (hasMyCategories.value) {
      final treeIds = {for (final group in requestTree) ...group.ids};
      return systemCategories.where((c) => treeIds.contains(c.id) && !_blocked(c.id)).toList();
    }
    if (categoryTree.isNotEmpty) {
      // Seller categories can share a name ("Chana Dal" of two cities): only the ids decide.
      final treeIds = {for (final group in categoryTree) ...group.ids};
      return systemCategories
          .where((c) => treeIds.contains(c.id) && !approvedIds.contains(c.id) && !pendingIds.contains(c.id))
          .toList();
    }
    bool taken(CategoryModel c) {
      final status = c.status?.toLowerCase();
      return status == 'approved' || status == 'pending';
    }

    final takenIds = allCategories.where(taken).map((c) => c.id).toSet();
    final takenNames = allCategories.where(taken).map((c) => c.categoryName.trim().toLowerCase()).toSet();
    return systemCategories
        .where((c) =>
            !takenIds.contains(c.id) &&
            !takenNames.contains(c.categoryName.trim().toLowerCase()) &&
            c.categoryName.trim().isNotEmpty)
        .toList();
  }

  /// The whole selection from the category tree (Select all, clear, ...).
  void setRequested(Set<int> ids) {
    selectedRequestIds
      ..clear()
      ..addAll(ids.where((id) => !_blocked(id)));
  }

  void toggleRequest(int id, bool selected) {
    if (selected) {
      selectedRequestIds.add(id);
    } else {
      selectedRequestIds.remove(id);
    }
  }

  /// Sends every ticked category for approval in one request; true once it is sent.
  Future<bool> sendSelectedForApproval() async {
    final ids = selectedRequestIds.toList();
    if (ids.isEmpty) {
      AppSnackbar.snackbar(
        "Notice",
        "Tick the categories you want to request first",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return false;
    }
    final sent = await sendForApproval(categoryIds: ids);
    if (sent) selectedRequestIds.clear();
    return sent;
  }

  @override
  void onInit() {
    fetchCategories();
    super.onInit();
  }

  Future<void> fetchCategories() async {
    try {
      if (!BackgroundRefresh.active) isLoading.value = true;

      final result = await CategoryService.fetchBuyerCategoryData();
      recentRequests.assignAll(result.requests);
      allCategories.assignAll(result.buyerCategories);
      systemCategories.assignAll(result.systemCategories);
      categoryTree.assignAll(CategoryTreeNode.groupsFrom(result.categoryTree));
      approvedIds
        ..clear()
        ..addAll(result.approvedIds);
      pendingIds
        ..clear()
        ..addAll(result.pendingIds);
      assignedIds
        ..clear()
        ..addAll(result.assignedIds);
      requestTree.assignAll(CategoryTreeNode.groupsFrom(result.requestTree));
      hasMyCategories.value = result.approvedCategories != null;
      approvedCategories.assignAll(result.approvedCategories ?? const []);
      selectedRequestIds.removeWhere(_blocked);
      _applyFilter();
    } catch (e) {
      // Background and screen-load failures should fail silently with graceful fallback
      // rather than interrupting the user with generic server error toasts.
      debugPrint("⚠️ fetchCategories error: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void searchCategories(String query) {
    searchQuery.value = query;
    _applyFilter();
  }

  void _applyFilter() {
    if (searchQuery.value.trim().isEmpty) {
      categories.assignAll(allCategories);
    } else {
      final q = searchQuery.value.trim().toLowerCase();
      categories.assignAll(
        allCategories.where((c) => c.categoryName.toLowerCase().contains(q)).toList(),
      );
    }
  }

  Future<bool> sendForApproval({List<int>? categoryIds, String? categoryName, String? note}) async {
    try {
      Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
      final response = await CategoryService.requestCategoryApproval(
        categoryIds: categoryIds ?? [],
        categoryName: categoryName,
        note: note,
      );
      if (Get.isDialogOpen ?? false) Get.back();

      AppSnackbar.snackbar(
        "Success",
        response['message'] ?? "Category request sent for approval successfully",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
      await fetchCategories(); // Refresh list
      return true;
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      AppSnackbar.snackbar(
        "Error",
        e.toString().replaceAll("Exception: ", ""),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }
  }

  Future<void> fetchCategoryBrands(int categoryId) async {
    try {
      Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
      final brands = await CategoryService.fetchCategoryBrands(categoryId);
      Get.back(); // close dialog
      
      _showBrandsBottomSheet(brands);
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      AppSnackbar.snackbar("Error", e.toString(), snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  void _showBrandsBottomSheet(List<dynamic> brands) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Get.theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Category Brands",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (brands.isEmpty)
              const Center(child: Text("No brands found for this category."))
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: brands.length,
                  itemBuilder: (context, index) {
                    final brand = brands[index];
                    return ListTile(
                      leading: const Icon(Icons.branding_watermark, color: Colors.blue),
                      title: Text(brand['brand_name'] ?? 'Unknown'),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }
}
