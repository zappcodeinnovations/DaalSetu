import 'package:daalsetu/widgets/confirm_actions.dart';
import '../model/category_dashboard_model.dart';
import '../model/seller_category_model.dart';
import '../../../../services/seller_services.dart';
import '../../../../network/api_client.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../utils/app_snackbar.dart';

class SellerCategoryController extends GetxController {
  var isLoading = true.obs;
  var dashboardData = Rxn<CategoryDashboardModel>();
  var categoryTree = <CategoryTreeModel>[].obs;
  var searchResults = <CategoryDetailModel>[].obs;
  var isSearching = false.obs;

  var brandsList = <BrandModel>[].obs;
  var selectedBrandIds = <int>[].obs;
  var isBrandsLoading = false.obs;

  /// Add-category form (same fields as the web Category Master).
  final selectedParentId = Rxn<int>();
  final pickedImagePath = RxnString();

  /// The cities a new category can be for - from the seller's company registration, the primary company
  /// first ({city, code}). A category is shown with its city code: "Chana Dal (NAG)".
  final cityOptions = <Map<String, dynamic>>[].obs;
  final selectedCity = RxnString();

  final searchController = TextEditingController();
  final categoryNameController = TextEditingController();

  /// "+ Create Brand" on the Create Category form.
  final brandNameController = TextEditingController();

  /// Subcategories typed together with a new main category (one box each).
  final subcategoryControllers = <TextEditingController>[].obs;

  void addSubcategoryField() => subcategoryControllers.add(TextEditingController());

  void removeSubcategoryField(int index) {
    if (index < 0 || index >= subcategoryControllers.length) return;
    subcategoryControllers.removeAt(index).dispose();
  }

  List<String> get subcategoryNames {
    final seen = <String>{};
    return subcategoryControllers
        .map((c) => c.text.trim())
        .where((name) => name.isNotEmpty && seen.add(name.toLowerCase()))
        .toList();
  }

  @override
  void onInit() {
    super.onInit();
    fetchAllData();
    fetchBrands();
  }

  /// Loaded when an Add dialog opens (only a seller adds categories; the transporter screen shares this
  /// controller), so a city changed on the company registration shows up the next time.
  Future<void> fetchCities() async {
    try {
      final data = await SellerServices.getCategoryCities();
      cityOptions.assignAll(data);
      _defaultCity();
    } catch (_) {
      // Without the list the server still uses the primary company's city.
    }
  }

  void _defaultCity() {
    final known = cityOptions.any((c) => '${c['city']}' == selectedCity.value);
    if (!known) {
      selectedCity.value = cityOptions.isNotEmpty ? '${cityOptions.first['city']}' : null;
    }
  }

  String cityLabel(Map<String, dynamic> option) =>
      '${option['city']}${'${option['code'] ?? ''}'.isNotEmpty ? ' (${option['code']})' : ''}';

  /// Under the seller's own category a new subcategory takes that category's city: nothing to choose.
  /// A new main category, or one under a shared (admin) category, is for the city chosen here.
  bool needsCity(int? parentId) {
    if (parentId == null) return true;
    CategoryTreeModel? find(Iterable<CategoryTreeModel> nodes) {
      for (final node in nodes) {
        if (node.id == parentId) return node;
        final inside = find(node.children);
        if (inside != null) return inside;
      }
      return null;
    }
    return !(find(categoryTree)?.isMine ?? false);
  }

  String? cityFor(int? parentId) => needsCity(parentId) ? selectedCity.value : null;

  Future<void> fetchAllData() async {
    try {
      isLoading(true);
      await Future.wait([fetchDashboard(), fetchTree()]);
      if (isSearching.value && searchController.text.trim().isNotEmpty) {
        await search(searchController.text);
      }
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading(false);
    }
  }

  Future<void> fetchBrands() async {
    try {
      isBrandsLoading.value = true;
      final data = await SellerServices.getBrandsDropdown();
      brandsList.assignAll(data.map((e) => BrandModel.fromJson(e)).toList());
    } catch (e) {
      AppSnackbar.snackbar(
        "Could not load brands",
        ApiClient.userFriendlyErrorMessage(e.toString()),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isBrandsLoading.value = false;
    }
  }

  /// "+ Create Brand" (when there is none) / "+ Add New Brand" (after) on the Create Category form. A seller's
  /// brand is ready to use at once: it is ticked here and mapped to the main category when that is saved.
  Future<void> createBrand() async {
    final name = brandNameController.text.trim();
    if (name.isEmpty) {
      AppSnackbar.snackbar("Validation", "Please enter a brand name.");
      return;
    }
    try {
      final result = await SellerServices.createBrand(name);
      final data = result['data'] is Map
          ? result['data'] as Map
          : (result['brand'] is Map ? result['brand'] as Map : const {});
      final newId = int.tryParse('${data['id']}');
      brandNameController.clear();
      await fetchBrands();
      if (newId != null &&
          brandsList.any((brand) => brand.id == newId) &&
          !selectedBrandIds.contains(newId)) {
        selectedBrandIds.add(newId);
      }
      if (Get.isDialogOpen ?? false) Get.back();
      AppSnackbar.snackbar(
        "Success",
        "Brand \"$name\" is ready to use and selected for this category.",
      );
    } catch (e) {
      AppSnackbar.snackbar("Error", ApiClient.userFriendlyErrorMessage(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<void> fetchDashboard() async {
    final data = await SellerServices.getCategoriesDashboard();
    dashboardData.value = CategoryDashboardModel.fromJson(data);
  }

  Future<void> fetchTree() async {
    final data = await SellerServices.getCategoriesTree();
    categoryTree.assignAll(
      data.map((e) => CategoryTreeModel.fromJson(e)).toList(),
    );
  }

  Future<void> search(String query) async {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) {
      isSearching(false);
      searchResults.clear();
      return;
    }

    isSearching(true);

    if (categoryTree.isEmpty && isLoading.value) {
      await fetchTree();
    }

    final List<CategoryDetailModel> localResults = [];
    void traverse(
      List<CategoryTreeModel> nodes, {
      String parentPath = '',
      String? parentName,
    }) {
      for (final node in nodes) {
        final currentPath = parentPath.isEmpty
            ? node.displayName
            : '$parentPath > ${node.displayName}';

        if (node.name.toLowerCase().contains(cleanQuery) ||
            currentPath.toLowerCase().contains(cleanQuery)) {
          final isNodeActive = node.status.toLowerCase() == 'active';
          localResults.add(
            CategoryDetailModel(
              id: node.id,
              name: node.name,
              parent: node.parentId,
              parentName: parentName,
              level: node.level,
              path: currentPath,
              isActive: isNodeActive,
              status: node.status,
              childrenCount: node.children.length,
              fullPath: currentPath,
              isRoot: node.level == 0 || node.parentId == null,
              isLeaf: node.children.isEmpty,
              imageUrl: node.image,
              hasChildren: node.children.isNotEmpty,
              brands: node.brands,
              displayName: node.displayName,
            ),
          );
        }

        if (node.children.isNotEmpty) {
          traverse(
            node.children,
            parentPath: currentPath,
            parentName: node.displayName,
          );
        }
      }
    }

    traverse(categoryTree);

    if (localResults.isEmpty && categoryTree.isEmpty) {
      try {
        final data = await SellerServices.searchCategories(cleanQuery);
        for (final item in data) {
          if (item is Map<String, dynamic>) {
            final name =
                (item['category_name'] ?? item['name'] ?? '').toString();
            if (name.toLowerCase().contains(cleanQuery)) {
              localResults.add(CategoryDetailModel.fromJson(item));
            }
          }
        }
      } catch (e) {
        debugPrint("API search fallback error: $e");
      }
    }

    searchResults.assignAll(localResults);
  }

  /// Seller-created categories wait for admin approval; say so instead of a plain "added".
  String _savedMessage(Map<String, dynamic> result, String label) {
    final data = result['data'] is Map ? result['data'] as Map : result;
    final pending = (data['status'] ?? '').toString().toLowerCase() == 'pending';
    return pending
        ? "$label sent for admin approval. It becomes active once approved."
        : "$label added successfully";
  }

  void resetAddForm() {
    categoryNameController.clear();
    for (final field in subcategoryControllers) {
      field.dispose();
    }
    subcategoryControllers.assignAll([TextEditingController()]);
    selectedBrandIds.clear();
    selectedParentId.value = null;
    pickedImagePath.value = null;
    _defaultCity();
  }

  Future<void> pickCategoryImage() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (image == null) return;
    // Same limit as the web form: JPG / PNG / WEBP, max 2 MB.
    final lower = image.path.toLowerCase();
    final okType = lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');
    if (!okType) {
      AppSnackbar.snackbar("Error", "Image must be JPG, PNG or WEBP");
      return;
    }
    if (await image.length() > 2 * 1024 * 1024) {
      AppSnackbar.snackbar("Error", "Image is too large. Maximum size is 2MB.");
      return;
    }
    pickedImagePath.value = image.path;
  }

  int? _createdId(Map<String, dynamic> result) {
    for (final source in [result, result['data'], result['category']]) {
      if (source is Map && source['id'] != null) {
        return int.tryParse(source['id'].toString());
      }
    }
    return null;
  }

  Future<void> addRootCategory() async {
    if (categoryNameController.text.trim().isEmpty) return;
    try {
      isLoading(true);
      final parentId = selectedParentId.value;
      final Map<String, dynamic> result;
      if (parentId != null) {
        // Brand mapping lives on the parent; a sub-category uses it automatically.
        final city = cityFor(parentId);
        result = await SellerServices.createSubCategory(
          parentId,
          categoryNameController.text.trim(),
          city: city,
        );
        // More subcategories under the same existing category.
        for (final name in subcategoryNames) {
          if (name.toLowerCase() == categoryNameController.text.trim().toLowerCase()) continue;
          await SellerServices.createSubCategory(parentId, name, city: city);
        }
      } else {
        result = await SellerServices.createCategory({
          "category_name": categoryNameController.text.trim(),
          "is_active": "true",
          "brand_ids": selectedBrandIds.toList(),
          // The main category goes for approval together with its subcategories.
          "subcategory_names": subcategoryNames,
          // Its city (from the company registration): the same name may exist for another city.
          if (selectedCity.value != null) "city": selectedCity.value,
        });
      }
      final imagePath = pickedImagePath.value;
      final newId = _createdId(result);
      String? imageNote;
      if (imagePath != null && newId != null) {
        try {
          await SellerServices.uploadCategoryImage(newId, imagePath);
        } catch (_) {
          imageNote = " The image could not be uploaded - add it again from the category.";
        }
      }
      resetAddForm();
      await fetchAllData();
      Get.back();
      AppSnackbar.snackbar(
        "Success",
        "${_savedMessage(result, parentId != null ? "Sub-category" : "Category")}${imageNote ?? ''}",
      );
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading(false);
    }
  }

  /// A rejected category, corrected, goes back to the admin; the earlier rejection stays in the history.
  Future<void> resubmitCategory(int id) async {
    try {
      isLoading(true);
      final result = await SellerServices.resubmitCategory(id);
      await fetchAllData();
      AppSnackbar.snackbar("Success", '${result['message'] ?? 'Sent for approval again.'}');
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading(false);
    }
  }

  Future<void> addSubCategory(int parentId) async {
    if (categoryNameController.text.isEmpty) return;
    try {
      isLoading(true);
      final result = await SellerServices.createSubCategory(
        parentId,
        categoryNameController.text.trim(),
        city: cityFor(parentId),
      );
      categoryNameController.clear();
      await fetchAllData();
      Get.back();
      AppSnackbar.snackbar("Success", _savedMessage(result, "Sub-category"));
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading(false);
    }
  }

  Future<void> updateCategory(int id) async {
    if (categoryNameController.text.isEmpty) return;
    try {
      isLoading(true);
      await SellerServices.updateCategory(
        id,
        categoryNameController.text.trim(),
      );
      categoryNameController.clear();
      await fetchAllData();
      Get.back();
      AppSnackbar.snackbar("Success", "Category updated successfully");
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading(false);
    }
  }

  Future<void> deleteCategory(int id, {bool force = false}) async {
    try {
      isLoading(true);
      await SellerServices.deleteCategory(id, deleteSubcategories: force);
      AppSnackbar.snackbar("Success", "Category deleted successfully");
      fetchAllData();
    } catch (e) {
      String errorMsg = e.toString();
      if (errorMsg.contains("has subcategories")) {
        _showForceDeleteConfirm(id);
      } else {
        AppSnackbar.snackbar("Error", errorMsg.replaceAll("Exception: ", ""));
      }
    } finally {
      isLoading(false);
    }
  }

  void _showForceDeleteConfirm(int id) {
    Get.defaultDialog(
      title: "Confirm Full Delete",
      middleText:
          "This category has sub-categories. Do you want to delete the full category tree?",
      actions: confirmActions(
        confirmText: "DELETE ALL",
        color: Colors.red,
        onConfirm: () {
        Get.back();
        deleteCategory(id, force: true);
      },
        cancelText: "CANCEL",
      ),
    );
  }

  Future<void> uploadImage(int id) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      try {
        isLoading(true);
        await SellerServices.uploadCategoryImage(id, image.path);
        AppSnackbar.snackbar("Success", "Image uploaded successfully");
        fetchAllData();
      } catch (e) {
        AppSnackbar.snackbar("Error", e.toString());
      } finally {
        isLoading(false);
      }
    }
  }

  void toggleBrandSelection(int brandId) {
    if (selectedBrandIds.contains(brandId)) {
      selectedBrandIds.remove(brandId);
    } else {
      selectedBrandIds.add(brandId);
    }
  }

  @override
  void onClose() {
    searchController.dispose();
    categoryNameController.dispose();
    super.onClose();
  }
}
