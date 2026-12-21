import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/network/api_client.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/utils/background_refresh.dart';

class CategoryTreeModel {
  final int id;
  final String name;
  final int level;
  final int? parentId;
  final String? image;
  final String status;
  final List<CategoryTreeModel> children;
  final List<Map<String, dynamic>> brands;
  // Why the admin rejected it (shown to the seller and kept in the history).
  final String rejectionReason;
  // The approver sees who sent a seller's category and when.
  final String seller;
  final String submittedAt;
  final bool isMine;
  final bool canEdit;
  // "Chana Dal (NAG)": a seller's category carries the city of the seller's company registration, so
  // same-named categories of different sellers / cities stay apart. [name] stays the plain name (for editing).
  final String displayName;
  final String city;
  final String cityCode;

  CategoryTreeModel({
    required this.id,
    required this.name,
    required this.level,
    this.parentId,
    this.image,
    required this.status,
    required this.children,
    required this.brands,
    this.rejectionReason = '',
    this.seller = '',
    this.submittedAt = '',
    this.isMine = false,
    this.canEdit = true,
    String? displayName,
    this.city = '',
    this.cityCode = '',
  }) : displayName = (displayName == null || displayName.isEmpty) ? name : displayName;

  factory CategoryTreeModel.fromJson(Map<String, dynamic> json) {
    return CategoryTreeModel(
      id: json['id'] as int,
      name: json['name'] as String,
      level: json['level'] as int,
      parentId: json['parent_id'] as int?,
      image: json['image'] as String?,
      status: json['status'] as String? ?? 'active',
      children: (json['children'] as List? ?? [])
          .map((c) => CategoryTreeModel.fromJson(c as Map<String, dynamic>))
          .toList(),
      brands: List<Map<String, dynamic>>.from(json['brands'] ?? []),
      rejectionReason: (json['rejection_reason'] ?? '').toString(),
      seller: (json['seller'] ?? '').toString(),
      submittedAt: (json['submitted_at'] ?? '').toString(),
      isMine: json['is_mine'] == true,
      canEdit: json['can_edit'] != false,
      displayName: (json['display_name'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      cityCode: (json['city_code'] ?? '').toString(),
    );
  }

  CategoryTreeModel withChildren(List<CategoryTreeModel> kids) => CategoryTreeModel(
        id: id,
        name: name,
        level: level,
        parentId: parentId,
        image: image,
        status: status,
        children: kids,
        brands: brands,
        rejectionReason: rejectionReason,
        seller: seller,
        submittedAt: submittedAt,
        isMine: isMine,
        canEdit: canEdit,
        displayName: displayName,
        city: city,
        cityCode: cityCode,
      );

  /// What the status is called on screen (the web says Approved for an active category).
  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'active':
        return 'Approved'.tr;
      case 'pending':
        return 'Pending'.tr;
      case 'rejected':
        return 'Rejected'.tr;
      case 'inactive':
        return 'Inactive'.tr;
      default:
        return status;
    }
  }
}

class AdminCategoryMasterController extends GetxController {
  var isLoading = false.obs;
  var isSubmitting = false.obs;
  // The categories arrived at least once: until then their counts are unknown, not 0.
  var hasLoaded = false.obs;
  // The first request for the brands has ended (the form says it is loading until then).
  var brandsChecked = false.obs;

  // The last list, shown at once when the page is opened again. Only for the same login, and only for a
  // few minutes.
  static const _keepFor = Duration(minutes: 5);
  static ({int session, DateTime at, List<CategoryTreeModel> tree})? _keptTree;
  static ({int session, DateTime at, List<Map<String, dynamic>> brands})? _keptBrands;

  static bool _usable(int session, DateTime at) =>
      session == AppPreferences.sessionVersion && DateTime.now().difference(at) < _keepFor;
  
  // Data
  var treeCategories = <CategoryTreeModel>[].obs;
  var rootCategories = <CategoryTreeModel>[].obs;
  var allBrands = <Map<String, dynamic>>[].obs;
  
  // Stats
  var totalCount = 0.obs;
  var rootCount = 0.obs;
  var subCount = 0.obs;
  var activeCount = 0.obs;
  var inactiveCount = 0.obs;
  var pendingCount = 0.obs;
  var rejectedCount = 0.obs;
  // The category an Approve / Reject is running for (its buttons wait).
  var decidingId = Rxn<int>();

  // Search & Filter State
  var searchQuery = ''.obs;
  var filterLevel = Rxn<int>();
  var filterStatus = Rxn<String>();
  var filterHasImage = Rxn<bool>();
  var brandSearchQuery = ''.obs;

  // Form State
  final nameCtrl = TextEditingController();
  var selectedParentId = Rxn<int>();
  var selectedStatus = 'active'.obs;
  var selectedBrandIds = <int>[].obs;
  var selectedImagePath = RxnString();
  var editingCategoryId = Rxn<int>();
  // Rejecting (from the Reject action or the status in the edit form) needs a reason.
  final rejectionReasonCtrl = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    // Opened from the dashboard's approvals list: show that status first (for example pending).
    final args = Get.arguments;
    final status = args is Map ? '${args['category_status'] ?? ''}' : '';
    if (status.isNotEmpty) filterStatus.value = status;
    final brands = _keptBrands;
    if (brands != null && _usable(brands.session, brands.at)) {
      allBrands.assignAll(brands.brands);
      brandsChecked(true);
    }
    final tree = _keptTree;
    if (tree != null && _usable(tree.session, tree.at)) {
      _showTree(tree.tree);
      BackgroundRefresh.run(fetchData);
    } else {
      fetchData();
    }
  }

  Future<void> fetchData() async {
    if (!BackgroundRefresh.active) isLoading(true);
    Object? error;
    // Only the form needs the brands: the list does not wait for them.
    final brands = _fetchBrands().catchError((Object e) {
      error ??= e;
    }).whenComplete(() => brandsChecked(true));
    try {
      await _fetchCategoriesTree();
    } catch (e) {
      error = e;
    } finally {
      isLoading(false);
    }
    await brands;
    if (error != null) {
      AppSnackbar.snackbar('Error', 'Failed to load data: @error', params: {'error': '$error'}, 
        backgroundColor: Colors.red.shade100, colorText: Colors.red.shade900);
    }
  }

  Future<void> _fetchCategoriesTree() async {
    final session = AppPreferences.sessionVersion;
    final dynamic response = await ApiClient.get(
      endpoint: '/api/categories/tree/',
      requireAuth: true,
    );

    if (response is Map && response['success'] == true) {
      final list = (response['data'] as List)
          .map((item) => CategoryTreeModel.fromJson(item))
          .toList();
      _keptTree = (session: session, at: DateTime.now(), tree: list);
      _showTree(list);
    }
  }

  void _showTree(List<CategoryTreeModel> list) {
    treeCategories.assignAll(list);
    rootCategories.assignAll(list.where((c) => c.level == 0));
    
    // Calculate Stats
    int total = 0;
    int active = 0;
    int inactive = 0;
    int pending = 0;
    int rejected = 0;
    int root = rootCategories.length;
    int sub = 0;
    
    void countNodes(List<CategoryTreeModel> nodes) {
      for (var node in nodes) {
        total++;
        if (node.level > 0) sub++;
        final nodeStatus = node.status.toLowerCase();
        if (nodeStatus == 'active') {
          active++;
        } else if (nodeStatus == 'pending') {
          pending++;
        } else if (nodeStatus == 'rejected') {
          rejected++;
        } else {
          inactive++;
        }
        countNodes(node.children);
      }
    }
    countNodes(list);
    
    totalCount.value = total;
    rootCount.value = root;
    subCount.value = sub;
    activeCount.value = active;
    inactiveCount.value = inactive;
    pendingCount.value = pending;
    rejectedCount.value = rejected;
    hasLoaded(true);
  }

  /// A count as shown on screen: a dash until it is known.
  String countText(int count) => hasLoaded.value || totalCount.value > 0 ? '$count' : '\u2013';

  Future<void> _fetchBrands() async {
    final session = AppPreferences.sessionVersion;
    final dynamic response = await ApiClient.get(
      endpoint: '/api/brands/',
      requireAuth: true,
    );

    if (response is Map && response['success'] == true) {
      final dataList = response['data'] as List? ?? [];
      final brands = dataList.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _keptBrands = (session: session, at: DateTime.now(), brands: brands);
      allBrands.assignAll(brands);
    }
  }

  List<Map<String, dynamic>> get filteredBrands {
    if (brandSearchQuery.isEmpty) return allBrands;
    final q = brandSearchQuery.value.toLowerCase();
    return allBrands.where((b) {
      final name = (b['brand_name'] ?? '').toString().toLowerCase();
      return name.contains(q);
    }).toList();
  }

  void selectAllBrands() {
    selectedBrandIds.assignAll(filteredBrands.map((b) => b['id'] as int).toList());
  }

  void deselectAllBrands() {
    final filteredIds = filteredBrands.map((b) => b['id'] as int).toSet();
    selectedBrandIds.removeWhere((id) => filteredIds.contains(id));
  }

  // Local Filtering Logic
  List<CategoryTreeModel> get filteredTree {
    if (searchQuery.isEmpty && filterLevel.value == null && filterStatus.value == null && filterHasImage.value == null) {
      return treeCategories;
    }

    List<CategoryTreeModel> filterNodes(List<CategoryTreeModel> nodes) {
      List<CategoryTreeModel> result = [];
      for (var node in nodes) {
        // Recursively filter children
        final filteredChildren = filterNodes(node.children);

        // Check if node matches criteria
        bool matches = true;
        
        if (searchQuery.isNotEmpty) {
          final q = searchQuery.value.toLowerCase();
          bool matchesName = node.name.toLowerCase().contains(q) || node.displayName.toLowerCase().contains(q);
          bool matchesBrand = node.brands.any((b) => (b['brand_name'] ?? '').toString().toLowerCase().contains(q));
          if (!matchesName && !matchesBrand) matches = false;
        }
        
        if (filterLevel.value != null && node.level != filterLevel.value) {
          matches = false;
        }

        if (filterStatus.value != null && filterStatus.value != 'All') {
          if (node.status.toLowerCase() != filterStatus.value!.toLowerCase()) matches = false;
        }

        if (filterHasImage.value != null) {
          if (filterHasImage.value == true && node.image == null) matches = false;
          if (filterHasImage.value == false && node.image != null) matches = false;
        }

        // Keep node if it matches OR if any of its children match
        if (matches || filteredChildren.isNotEmpty) {
          result.add(node.withChildren(filteredChildren)); // Only show matched children
        }
      }
      return result;
    }

    return filterNodes(treeCategories);
  }

  void toggleBrandSelection(int brandId) {
    if (selectedBrandIds.contains(brandId)) {
      selectedBrandIds.remove(brandId);
    } else {
      selectedBrandIds.add(brandId);
    }
  }

  void clearFilters() {
    searchQuery.value = '';
    filterLevel.value = null;
    filterStatus.value = null;
    filterHasImage.value = null;
  }

  void openForm({CategoryTreeModel? category, int? defaultParentId}) {
    if (category != null) {
      // Edit Mode
      editingCategoryId.value = category.id;
      nameCtrl.text = category.name;
      selectedParentId.value = category.parentId;
      selectedStatus.value = category.status;
      selectedBrandIds.assignAll(category.brands.map((b) => b['id'] as int).toList());
      selectedImagePath.value = null; // Don't pre-fill path as it requires re-upload if changed
      rejectionReasonCtrl.text = category.rejectionReason;
    } else {
      // Add Mode
      editingCategoryId.value = null;
      nameCtrl.clear();
      selectedParentId.value = defaultParentId;
      selectedStatus.value = 'active';
      selectedBrandIds.clear();
      selectedImagePath.value = null;
      rejectionReasonCtrl.clear();
    }
  }

  /// Brands belong to the main category: a subcategory shows (read-only) the ones of its main category.
  List<Map<String, dynamic>> brandsOfMainCategory(int? parentId) {
    if (parentId == null) return const [];
    for (final root in rootCategories) {
      if (root.id == parentId) return root.brands;
    }
    return const [];
  }

  /// Approve, or reject with a reason, a seller's category request (the main category and the
  /// subcategories sent with it). Returns true when the server accepted the decision.
  Future<bool> decideCategory(CategoryTreeModel node, {required bool approve, String reason = ''}) async {
    if (!approve && reason.trim().isEmpty) {
      AppSnackbar.snackbar('Validation', 'Please give a reason for rejecting the category.',
          backgroundColor: Colors.orange.shade100);
      return false;
    }
    decidingId.value = node.id;
    try {
      final response = await ApiClient.post(
        endpoint: '/api/categories/${node.id}/decision/',
        body: {
          'action': approve ? 'approve' : 'reject',
          if (!approve) 'reason': reason.trim(),
        },
        requireAuth: true,
      );
      await _fetchCategoriesTree();
      AppSnackbar.snackbar(
        approve ? 'Approved' : 'Rejected',
        (response['message'] ?? (approve ? 'Category approved.' : 'Category rejected.')).toString(),
        backgroundColor: approve ? Colors.green.shade600 : Colors.red.shade100,
        colorText: approve ? Colors.white : null,
      );
      return true;
    } catch (e) {
      AppSnackbar.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
      return false;
    } finally {
      decidingId.value = null;
    }
  }

  Future<void> deleteCategory(int id) async {
    try {
      final response = await ApiClient.delete(
        endpoint: '/api/categories/$id/',
        requireAuth: true,
      );
      if (response['success'] == true) {
        AppSnackbar.snackbar('Success', 'Category deleted successfully.', backgroundColor: Colors.green.shade100);
        await _fetchCategoriesTree();
      }
    } catch (e) {
      AppSnackbar.snackbar('Error', 'Failed to delete category: @error', params: {'error': '$e'}, backgroundColor: Colors.red.shade100);
    }
  }

  Future<void> submitCategory() async {
    if (nameCtrl.text.trim().isEmpty) {
      AppSnackbar.snackbar('Validation', 'Category Name is required.', backgroundColor: Colors.orange.shade100);
      return;
    }
    if (selectedStatus.value.toLowerCase() == 'rejected' && rejectionReasonCtrl.text.trim().isEmpty) {
      AppSnackbar.snackbar('Validation', 'Please give a reason for rejecting the category.',
          backgroundColor: Colors.orange.shade100);
      return;
    }

    isSubmitting(true);
    try {
      final body = {
        'category_name': nameCtrl.text.trim(),
        // The server derives is_active from the status (Pending / Inactive / Rejected are not active).
        'status': selectedStatus.value.toLowerCase(),
        if (selectedStatus.value.toLowerCase() == 'rejected') 'rejection_reason': rejectionReasonCtrl.text.trim(),
        // An edit always names the parent (null = main category); the server keeps it when none is named.
        if (selectedParentId.value != null || editingCategoryId.value != null) 'parent': selectedParentId.value,
        // The backend links brand_ids to top-level categories only (same as the web form).
        if (selectedParentId.value == null) 'brand_ids': selectedBrandIds.toList(),
      };

      int categoryId;

      final bool isEditing = editingCategoryId.value != null;

      if (isEditing) {
        // Update
        await ApiClient.patch(
          endpoint: '/api/categories/${editingCategoryId.value}/',
          data: body,
          requireAuth: true,
        );
        categoryId = editingCategoryId.value!;
      } else {
        // Create
        final response = await ApiClient.post(
          endpoint: '/api/categories/',
          body: body,
          requireAuth: true,
        );
        // POST /api/categories/ returns the category itself, not wrapped in "data".
        final created = response['data'] is Map ? response['data'] : response;
        categoryId = int.parse('${created['id']}');
      }

      // Upload image if selected
      if (selectedImagePath.value != null && selectedImagePath.value!.isNotEmpty) {
        try {
          await ApiClient.postMultipart(
            endpoint: '/api/categories/$categoryId/image/',
            fields: {},
            files: {'image': selectedImagePath.value!},
            requireAuth: true,
          );
        } catch (imgErr) {
          AppSnackbar.snackbar(
            'Warning',
            'Category saved but image upload failed: @error',
            params: {'error': '$imgErr'},
            backgroundColor: Colors.orange.shade100,
            duration: const Duration(seconds: 3),
          );
        }
      }

      await _fetchCategoriesTree();
      Get.back(); // Close form bottom sheet first

      AppSnackbar.snackbar(
        'Success',
        isEditing
            ? 'Category updated successfully.'
            : 'Category added successfully.',
        backgroundColor: Colors.green.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.check_circle_outline, color: Colors.white),
      );
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        'Failed to save category: @error',
        params: {'error': '$e'},
        backgroundColor: Colors.red.shade100,
        duration: const Duration(seconds: 3),
      );
    } finally {
      isSubmitting(false);
    }
  }
}
