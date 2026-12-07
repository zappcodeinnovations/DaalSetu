import 'package:daalsetu/widgets/confirm_actions.dart';
import '../model/category_dashboard_model.dart';
import '../model/seller_category_model.dart';
import '../../../../services/seller_services.dart';
import '../../../../network/api_client.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../../utils/close_dialog.dart';
import 'package:daalsetu/utils/background_refresh.dart';

class SellerCategoryController extends GetxController {
  var isLoading = true.obs;
  var dashboardData = Rxn<CategoryDashboardModel>();
  var categoryTree = <CategoryTreeModel>[].obs;
  var searchResults = <CategoryDetailModel>[].obs;
  var isSearching = false.obs;

  /// The tab of the Category Master: all, active (Approved), pending, rejected, available or mine.
  final statusTab = 'all'.obs;

  /// Every category of the tree, whatever its level (the counts on top).
  List<CategoryTreeModel> get allCategories {
    final all = <CategoryTreeModel>[];
    void walk(Iterable<CategoryTreeModel> nodes) {
      for (final node in nodes) {
        all.add(node);
        walk(node.children);
      }
    }
    walk(categoryTree);
    return all;
  }

  int statusCount(String status) => allCategories.where((node) => node.status.toLowerCase() == status).length;

  /// Same rule as the web page: a status tab also keeps a main category that has such a subcategory.
  bool inTab(CategoryTreeModel node) {
    switch (statusTab.value) {
      case 'all':
        return true;
      case 'available':
        return !node.isMine && node.ownerType == 'admin';
      case 'mine':
        return node.isMine;
      default:
        return node.status.toLowerCase() == statusTab.value || node.children.any(inTab);
    }
  }

  var brandsList = <BrandModel>[].obs;
  var selectedBrandIds = <int>[].obs;
  var isBrandsLoading = false.obs;

  /// A SAVE is on its way to the server: the dialog's button waits, so it cannot be sent twice.
  final isSaving = false.obs;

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

  /// The sub-subcategory boxes of each subcategory, in the same order as [subcategoryControllers]
  /// (Toor Dal > Kali Toor > Polished, Unpolished) - as on the web Create Category page.
  final subSubcategoryControllers = <RxList<TextEditingController>>[].obs;

  void addSubcategoryField() {
    subcategoryControllers.add(TextEditingController());
    subSubcategoryControllers.add(<TextEditingController>[].obs);
  }

  void removeSubcategoryField(int index) {
    if (index < 0 || index >= subcategoryControllers.length) return;
    subcategoryControllers.removeAt(index).dispose();
    if (index < subSubcategoryControllers.length) {
      for (final field in subSubcategoryControllers.removeAt(index)) {
        field.dispose();
      }
    }
  }

  void addSubSubcategoryField(int subIndex) {
    if (subIndex < 0 || subIndex >= subSubcategoryControllers.length) return;
    subSubcategoryControllers[subIndex].add(TextEditingController());
  }

  void removeSubSubcategoryField(int subIndex, int index) {
    if (subIndex < 0 || subIndex >= subSubcategoryControllers.length) return;
    final fields = subSubcategoryControllers[subIndex];
    if (index < 0 || index >= fields.length) return;
    fields.removeAt(index).dispose();
  }

  /// What the form sends, as the web does: [{name, children: [..]}]. Blank boxes are left out and a name
  /// typed twice (any case) counts once.
  List<Map<String, dynamic>> get subcategoryTree {
    final seen = <String>{};
    final tree = <Map<String, dynamic>>[];
    for (var i = 0; i < subcategoryControllers.length; i++) {
      final name = subcategoryControllers[i].text.trim();
      if (name.isEmpty || !seen.add(name.toLowerCase())) continue;
      final seenKids = <String>{};
      final kids = i < subSubcategoryControllers.length
          ? subSubcategoryControllers[i]
          : const <TextEditingController>[];
      tree.add({
        'name': name,
        'children': kids
            .map((field) => field.text.trim())
            .where((kid) => kid.isNotEmpty && seenKids.add(kid.toLowerCase()))
            .toList(),
      });
    }
    return tree;
  }

  List<String> get subcategoryNames => [for (final sub in subcategoryTree) '${sub['name']}'];

  /// "Add under" on Create Category: an approved category of the first two levels, shown with its path
  /// ("Toor Dal (NAG) > Kali Toor") - the same choices as the web page.
  List<MapEntry<int, String>> get parentOptions {
    final options = <MapEntry<int, String>>[];
    void walk(Iterable<CategoryTreeModel> nodes, String path, int depth) {
      for (final node in nodes) {
        final label = path.isEmpty ? node.displayName : '$path > ${node.displayName}';
        if (node.status.toLowerCase() == 'active') options.add(MapEntry(node.id, label));
        if (depth == 0) walk(node.children, label, 1);
      }
    }
    walk(categoryTree, '', 0);
    options.sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));
    return options;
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
    return !(findNode(parentId)?.isMine ?? false);
  }

  CategoryTreeModel? findNode(int? id) {
    CategoryTreeModel? find(Iterable<CategoryTreeModel> nodes) {
      for (final node in nodes) {
        if (node.id == id) return node;
        final inside = find(node.children);
        if (inside != null) return inside;
      }
      return null;
    }
    return find(categoryTree);
  }

  /// Edit Category opens filled in with what the category has now.
  void prepareEdit(int id, String name) {
    categoryNameController.text = name;
    pickedImagePath.value = null;
    selectedBrandIds.assignAll(findNode(id)?.brands.map((brand) => brand.id) ?? const <int>[]);
  }

  String? cityFor(int? parentId) => needsCity(parentId) ? selectedCity.value : null;

  Future<void> fetchAllData() async {
    try {
      if (!BackgroundRefresh.active) isLoading(true);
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
      closeTopDialog();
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
    for (final fields in subSubcategoryControllers) {
      for (final field in fields) {
        field.dispose();
      }
    }
    subcategoryControllers.assignAll([TextEditingController()]);
    subSubcategoryControllers.assignAll([<TextEditingController>[].obs]);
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

  /// Create Category, as on the web: a new main category (or subcategories under an existing one, "Add under")
  /// with its subcategories and their sub-subcategories, sent in one request. A seller's go for admin approval.
  Future<void> addRootCategory() async {
    final parentId = selectedParentId.value;
    final name = categoryNameController.text.trim();
    final subs = subcategoryTree;
    if (parentId == null && name.isEmpty) {
      AppSnackbar.snackbar("Validation", "Please enter the Main Category name.");
      return;
    }
    if (parentId != null && subs.isEmpty) {
      AppSnackbar.snackbar("Validation", "Please enter a subcategory to add under this category.");
      return;
    }
    if (isSaving.value) return;
    var saved = false;
    try {
      isSaving(true);
      final city = cityFor(parentId);
      final result = await SellerServices.createCategoryTree({
        // Under an existing category only the subcategories are new (its brands stay as they are).
        "category_name": parentId == null ? name : "",
        "parent_id": parentId,
        "subcategories": subs,
        if (parentId == null) "brand_ids": selectedBrandIds.toList(),
        // The city of the company registration: the same name may exist for another city or seller.
        if (city != null) "city": city,
      });
      final imagePath = pickedImagePath.value;
      final newId = parentId == null ? int.tryParse('${result['category_id'] ?? ''}') ?? _createdId(result) : null;
      String? imageNote;
      if (imagePath != null && newId != null) {
        try {
          await SellerServices.uploadCategoryImage(newId, imagePath);
        } catch (_) {
          imageNote = " The image could not be uploaded - add it again from the category.";
        }
      }
      // Saved: the form closes at once, the list refreshes behind it.
      saved = true;
      closeTopDialog();
      resetAddForm();
      final message = '${result['message'] ?? ''}'.trim();
      AppSnackbar.snackbar(
        "Success",
        "${message.isNotEmpty ? message : _savedMessage(result, "Category")}${imageNote ?? ''}",
      );
    } catch (e) {
      AppSnackbar.snackbar("Error", ApiClient.userFriendlyErrorMessage(e.toString().replaceFirst('Exception: ', '')));
    } finally {
      isSaving(false);
    }
    if (saved) await fetchAllData();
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
    if (categoryNameController.text.isEmpty || isSaving.value) return;
    var saved = false;
    try {
      isSaving(true);
      final result = await SellerServices.createSubCategory(
        parentId,
        categoryNameController.text.trim(),
        city: cityFor(parentId),
      );
      saved = true;
      closeTopDialog();
      categoryNameController.clear();
      AppSnackbar.snackbar("Success", _savedMessage(result, "Sub-category"));
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isSaving(false);
    }
    if (saved) await fetchAllData();
  }

  /// The web's Edit Category: name, the brands of a main category (a subcategory uses its main category's)
  /// and the image.
  Future<void> updateCategory(int id) async {
    final name = categoryNameController.text.trim();
    if (name.isEmpty || isSaving.value) return;
    final node = findNode(id);
    var saved = false;
    try {
      isSaving(true);
      await SellerServices.updateCategory(
        id,
        name,
        brandIds: node != null && node.parentId == null ? selectedBrandIds.toList() : null,
      );
      final imagePath = pickedImagePath.value;
      String? imageNote;
      if (imagePath != null) {
        try {
          await SellerServices.uploadCategoryImage(id, imagePath);
        } catch (_) {
          imageNote = " The image could not be uploaded - add it again.";
        }
      }
      saved = true;
      closeTopDialog();
      categoryNameController.clear();
      pickedImagePath.value = null;
      AppSnackbar.snackbar("Success", "Category updated successfully${imageNote == null ? '' : '.$imageNote'}");
    } catch (e) {
      AppSnackbar.snackbar("Error", ApiClient.userFriendlyErrorMessage(e.toString().replaceFirst('Exception: ', '')));
    } finally {
      isSaving(false);
    }
    if (saved) await fetchAllData();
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
        closeTopDialog();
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
