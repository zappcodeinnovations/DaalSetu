import 'package:daalsetu/utils/app_snackbar.dart';
import 'package:daalsetu/utils/price_unit_rules.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../../categories/model/seller_category_model.dart';
import '../../company/model/seller_company_model.dart';
import '../../branches/model/seller_branch_model.dart';
import '../model/seller_product_model.dart';
import '../service/seller_offer_export_service.dart';
import '../../../../services/seller_services.dart';
import '../../../../utils/app_preferences.dart';
import '../../../../network/api_client.dart';
import '../../../../comman/api_url.dart';
import '../../common/seller_ui.dart';
import '../offer_date_defaults.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../routes/app_routes.dart';
import '../../../../services/realtime_notification_service.dart';
import '../../../nav_bar/controller/nav_controller.dart';
import 'package:daalsetu/widgets/offer_image_picker.dart';
import 'package:daalsetu/services/realtime_socket.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';

/// Every branch the seller belongs to: the API lists the primary branch apart from `my_branches` (the others),
/// so an offer form needs both - with only `my_branches` the primary branch was missing from the choice.
List<SellerBranchModel> allSellerBranches(Map<String, dynamic> data) {
  final rows = <Map<String, dynamic>>[
    if (data['primary_branch'] is Map<String, dynamic>)
      data['primary_branch'] as Map<String, dynamic>,
    ...(data['my_branches'] as List? ?? []).whereType<Map<String, dynamic>>(),
  ];
  final seen = <int>{};
  return rows
      .map(SellerBranchModel.fromJson)
      .where((b) => b.id != null && seen.add(b.id!))
      .toList();
}

class SellerProductController extends GetxController with RealtimeRefresh {
  var isLoading = true.obs;
  var isSaving = false.obs;
  var products = <SellerProductModel>[].obs;

  // For Add Product (same fields as the web "Create Offer" form)
  var categories = <CategoryTreeModel>[].obs;

  /// Category -> Subcategory -> Product Quality: the approved tree, and the id chosen at each step.
  final categoryRoots = <CategoryTreeModel>[].obs;
  final categoryPath = <int>[].obs;

  /// True once the seller's categories were read (so "no category yet" is not shown while loading).
  final categoriesLoaded = false.obs;
  final isSupportDataLoading = false.obs;

  /// An Admin creating an offer: a category made here is approved at once and shared with every seller (a
  /// seller's waits for the admin), and brands are only added by sellers (an admin cannot create one).
  final approvesCategoriesAtOnce = false.obs;
  final canCreateBrand = true.obs;
  var categoryLabels = <int, String>{}.obs;
  var brands = <BrandModel>[].obs;
  var isBrandsLoading = false.obs;
  var companies = <SellerCompanyModel>[].obs;

  /// True once the company list has really been read (so "no company" is not shown while it is still loading
  /// or when the request failed).
  var companiesLoaded = false.obs;

  /// The seller has a company waiting for Admin / Super Admin approval (and none approved yet, when the
  /// list is empty).
  var companiesWaitingApproval = false.obs;
  var branches = <SellerBranchModel>[].obs;
  var selectedCategoryId = Rxn<int>();
  var selectedBrandId = Rxn<int>();

  /// Product tags the offer can carry (id -> name) and the ones ticked; a picked brand ticks its own tags.
  final productTags = <int, String>{}.obs;
  final selectedTagIds = <int>{}.obs;
  final Map<int, List<int>> _brandTagIds = {};

  void selectBrand(int? brandId) {
    selectedBrandId.value = brandId;
    final brandTags = brandId == null
        ? const <int>[]
        : (_brandTagIds[brandId] ?? const <int>[]);
    if (brandTags.isNotEmpty) {
      selectedTagIds.assignAll(brandTags.where(productTags.containsKey));
    }
  }

  void toggleTag(int tagId) {
    if (!selectedTagIds.remove(tagId)) selectedTagIds.add(tagId);
  }

  var selectedCompanyId = Rxn<int>();
  var selectedBranchIds = <int>{}.obs;
  var amountUnit = 'qtl'.obs;
  var quantityUnit = 'qtl'.obs;
  var selectedImagePath = RxnString();

  /// Offer images chosen with multi-select (max 10).
  final selectedImagePaths = <String>[].obs;
  var selectedVideoPath = RxnString();
  var sellerName = '-'.obs;
  var loadingFrom = Rxn<DateTime>();
  var loadingTo = Rxn<DateTime>();
  // Delivery Period offered to buyers (MoM point 8).
  var deliveryFrom = Rxn<DateTime>();
  var deliveryTo = Rxn<DateTime>();
  var dealExpiry = Rxn<DateTime>();

  /// Delivery From / To and Deal Expiry follow the loading dates until the seller changes them.
  final dateDefaults = OfferDateDefaults();

  void _applyDateDefaults(Map<String, DateTime> updates) {
    updates.forEach((field, value) {
      switch (field) {
        case 'delivery_from':
          deliveryFrom.value = value;
          break;
        case 'delivery_to':
          deliveryTo.value = value;
          break;
        case 'deal_expiry_datetime':
          dealExpiry.value = value;
          break;
        case 'loading_from':
          loadingFrom.value = value;
          break;
        case 'loading_to':
          loadingTo.value = value;
          break;
      }
    });
  }

  void setLoadingFrom(DateTime value) {
    loadingFrom.value = value;
    _applyDateDefaults(dateDefaults.follow('loading_from', value));
  }

  void setLoadingTo(DateTime value) {
    loadingTo.value = value;
    _applyDateDefaults(dateDefaults.follow('loading_to', value));
  }

  void setDeliveryPeriod(DateTime? from, DateTime? to) {
    deliveryFrom.value = from;
    deliveryTo.value = to;
    dateDefaults.markUserChange('delivery_from', from);
    dateDefaults.markUserChange('delivery_to', to);
  }

  void setDealExpiry(DateTime? value) {
    dealExpiry.value = value;
    dateDefaults.markUserChange('deal_expiry_datetime', value);
  }

  final descController = TextEditingController();
  final amountController = TextEditingController();
  final quantityController = TextEditingController();
  final packingWeightController = TextEditingController(text: '30');
  final locationController = TextEditingController();
  final remarkController = TextEditingController();

  static const Map<String, double> unitKg = {'kg': 1, 'qtl': 100, 'ton': 1000};

  /// Price and quantity are whole numbers (no decimals, no paise).
  static bool isWholeNumber(double value) =>
      (value - value.roundToDouble()).abs() < 1e-9;

  /// Why a unit change was not made (it would have produced a decimal).
  final wholeNumberHint = ''.obs;

  /// The package weight has its own unit (kg / quintal / ton); it may be a decimal (0.5 quintal).
  final packingUnit = 'kg'.obs;

  void setPackingUnit(String? value) {
    // The unit says what the typed number means (30 Kg -> 30 Quintal is a bigger package): the number is not
    // converted, Total Bags are calculated again.
    packingUnit.value = value ?? 'kg';
    updateBags();
  }

  /// MoM point 7: the rate unit is chosen on its own. The rate is converted so the offer keeps its value
  /// (Rs 4,000 / QTL -> Rs 40,000 / TON).
  void setRateUnit(String? value) {
    final unit = value ?? 'qtl';
    // The price unit can never be bigger than the quantity unit.
    if (!PriceUnitRules.isAllowed(unit, quantityUnit.value)) {
      amountUnit.refresh();
      return;
    }
    final rate = parseDecimalInput(amountController.text);
    if (rate != null && rate > 0 && unit != amountUnit.value) {
      final converted = rate * unitKg[unit]! / unitKg[amountUnit.value]!;
      if (!isWholeNumber(converted)) {
        wholeNumberHint.value =
            'Please keep the price in whole rupees — switching to this unit would result in a decimal value.';
        amountUnit.refresh();
        return;
      }
      amountController.text = '${converted.round()}';
    }
    wholeNumberHint.value = '';
    amountUnit.value = unit;
  }

  /// MoM point 7: the quantity unit is chosen on its own. The quantity is converted, the goods stay the same
  /// (10 TON -> 100 QTL); bags and packing are unchanged.
  void setQuantityUnit(String? value) {
    final unit = value ?? 'qtl';
    final quantity = parseDecimalInput(quantityController.text);
    if (quantity != null && quantity > 0 && unit != quantityUnit.value) {
      final converted = quantity * unitKg[quantityUnit.value]! / unitKg[unit]!;
      if (!isWholeNumber(converted)) {
        wholeNumberHint.value =
            'The quantity must be a whole number; this unit would give a decimal.';
        quantityUnit.refresh();
        return;
      }
      quantityController.text = '${converted.round()}';
    }
    wholeNumberHint.value = '';
    quantityUnit.value = unit;
    _keepRateUnitAllowed();
    updateBags();
  }

  /// After the quantity unit changed: a price unit that is no longer allowed (bigger than the quantity unit) is
  /// reset to the quantity unit and the price is converted, so the offer stays the same.
  void _keepRateUnitAllowed() {
    if (PriceUnitRules.isAllowed(amountUnit.value, quantityUnit.value)) return;
    final fallback = PriceUnitRules.fallback(quantityUnit.value);
    final rate = parseDecimalInput(amountController.text);
    var note = 'Price unit set to ${fallback.toUpperCase()}, the largest unit allowed for this quantity unit.';
    if (rate != null && rate > 0) {
      final converted = rate * unitKg[fallback]! / unitKg[amountUnit.value]!;
      if (isWholeNumber(converted)) {
        amountController.text = '${converted.round()}';
      } else {
        amountController.clear();
        note += ' Enter the price again in this unit.';
      }
    }
    amountUnit.value = fallback;
    wholeNumberHint.value = note;
  }

  /// "Equivalent: Rs 4,000 per QTL · Total: Rs 4,00,000" for the entered rate and quantity.
  static String priceSummary({
    required String rateText,
    required String rateUnit,
    required String quantityText,
    required String quantityUnit,
  }) {
    final rate = parseDecimalInput(rateText);
    if (rate == null || rate <= 0) return '';
    final kgRate = unitKg[rateUnit] ?? 100, kgQty = unitKg[quantityUnit] ?? 100;
    final money = NumberFormat.decimalPattern('en_IN');
    final parts = <String>[];
    if (rateUnit != quantityUnit) {
      parts.add(
        'Equivalent: \u20B9${money.format(rate * kgQty / kgRate)} per ${quantityUnit.toUpperCase()}',
      );
    }
    final quantity = parseDecimalInput(quantityText);
    if (quantity != null && quantity > 0) {
      parts.add(
        'Total: \u20B9${money.format(rate * quantity * kgQty / kgRate)}',
      );
    }
    return parts.join('  \u00B7  ');
  }

  /// Sets both units together (kept for callers that want one trading unit).
  void setOfferUnit(String? value) {
    final unit = value ?? 'qtl';
    amountUnit.value = unit;
    quantityUnit.value = unit;
    updateBags();
  }

  /// A typed number. iOS keypads in some regions type "12,5" (comma): that is 12.5, not "not a number".
  static double? parseDecimalInput(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  /// Total Bags (calculated, never typed) and the reason when the quantity is not a whole number of bags.
  final totalBags = ''.obs;
  final bagsError = ''.obs;

  static const Map<String, String> _unitNames = {
    'kg': 'Kg',
    'qtl': 'Quintal',
    'ton': 'Ton',
  };

  /// Total Bags = Total Quantity (kg) / Package Weight (kg). Null when the quantity is a whole number of
  /// bags (the count is [wholeBags]); otherwise the message with the nearest valid quantities - the bag
  /// count is never rounded silently.
  static String? bagsProblem({
    required double quantity,
    required String unit,
    required double packingKg,
  }) {
    final bags = quantity * (unitKg[unit] ?? 1) / packingKg;
    if ((bags - bags.roundToDouble()).abs() < 1e-6) return null;
    final number = NumberFormat('#,##0.###', 'en_IN');
    final name = _unitNames[unit] ?? unit;
    final whole = bags.floor();
    String valid(int count) =>
        '${number.format(count * packingKg / (unitKg[unit] ?? 1))} $name ($count ${count == 1 ? 'bag' : 'bags'})';
    final nearest = whole >= 1
        ? '${valid(whole)} or ${valid(whole + 1)}'
        : valid(whole + 1);
    return '${number.format(quantity * (unitKg[unit] ?? 1))} kg is ${number.format(bags)} bags of '
        '${number.format(packingKg)} kg, but bags must be full. Use $nearest.';
  }

  static int? wholeBags({
    required double quantity,
    required String unit,
    required double packingKg,
  }) {
    final bags = quantity * (unitKg[unit] ?? 1) / packingKg;
    return (bags - bags.roundToDouble()).abs() < 1e-6 ? bags.round() : null;
  }

  void updateBags() {
    final quantity = parseDecimalInput(quantityController.text);
    final packingRaw = parseDecimalInput(packingWeightController.text);
    final packing = packingRaw == null
        ? null
        : packingRaw * (unitKg[packingUnit.value] ?? 1);
    bagsError.value = '';
    if (quantity == null || quantity <= 0 || packing == null || packing <= 0) {
      totalBags.value = '';
      return;
    }
    final problem = bagsProblem(
      quantity: quantity,
      unit: quantityUnit.value,
      packingKg: packing,
    );
    if (problem != null) {
      totalBags.value = '';
      bagsError.value = problem;
      return;
    }
    totalBags.value =
        '${wholeBags(quantity: quantity, unit: quantityUnit.value, packingKg: packing)}';
  }

  void attachCalculationListeners() {
    quantityController.removeListener(updateBags);
    packingWeightController.removeListener(updateBags);
    quantityController.addListener(updateBags);
    packingWeightController.addListener(updateBags);
  }

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({
      RealtimeSocket.offerCreated,
      RealtimeSocket.offerUpdated,
      RealtimeSocket.negotiationUpdated,
    }, () => fetchProducts(silent: true));
    attachCalculationListeners();

    fetchProducts();
    fetchSupportData();
    dateDefaults.load();
  }

  bool _fetchInProgress = false;

  Future<void> fetchProducts({bool silent = false}) async {
    // Background refresh runs every 10s; skip it while a request is still open.
    if (_fetchInProgress || isClosed || (silent && isSaving.value)) return;
    _fetchInProgress = true;
    try {
      if (!silent) isLoading(true);
      final data = await SellerServices.getProducts(silent: silent);
      if (isClosed) return;
      // Every product: Total Listings counts them all and the web list shows them all.
      products.assignAll(
        data.map((e) => SellerProductModel.fromJson(e)).toList(),
      );
    } catch (e) {
      if (!silent) SellerUi.error(e);
    } finally {
      _fetchInProgress = false;
      if (!silent) isLoading(false);
    }
  }

  /// Generates a professionally formatted Excel workbook and opens the
  /// platform share/save sheet.
  Future<void> exportProducts() async {
    if (products.isEmpty) {
      SellerUi.error('There are no offers available to export.');
      return;
    }

    try {
      await SellerOfferExportService.exportToDownloads(products: products);
      SellerUi.success('Offers Excel saved to Downloads.');
    } catch (error) {
      SellerUi.error(error);
    }
  }

  Future<void> shareProducts() async {
    if (products.isEmpty) {
      SellerUi.error('There are no offers available to share.');
      return;
    }

    try {
      await SellerOfferExportService.share(products: products);
    } catch (error) {
      SellerUi.error(error);
    }
  }

  /// Reads the approved categories a new offer can use (the seller's own and the admins' shared ones).
  Future<void> loadCategoryTree() async {
    try {
      // Create Offer: only the seller's own approved categories (not the admins' or another seller's).
      final catData = await SellerServices.getCategoriesTree(forOffer: true);
      final roots = catData.map((e) => CategoryTreeModel.fromJson(e)).toList();
      final flat = <CategoryTreeModel>[];
      final labels = <int, String>{};
      void addNodes(List<CategoryTreeModel> nodes, String parentPath) {
        for (final node in nodes) {
          // Only approved categories can carry an offer: Pending / Rejected / Inactive ones (and what is
          // under them) stay out of the picker until an admin approves them.
          if (node.status.toLowerCase() != 'active') continue;
          // "Chana Dal (NAG) > Kali Chana": the city code tells same-named categories apart.
          final path = parentPath.isEmpty
              ? node.displayName
              : '$parentPath > ${node.displayName}';
          flat.add(node);
          labels[node.id] = path;
          addNodes(node.children, path);
        }
      }

      addNodes(roots, '');
      categoryRoots.assignAll(
        roots.where((node) => node.status.toLowerCase() == 'active'),
      );
      categories.assignAll(flat);
      categoryLabels.assignAll(labels);
      categoriesLoaded.value = true;
    } catch (e) {
      debugPrint("Error fetching support data: $e");
    }
  }

  Future<void> fetchSupportData() async {
    final showLoader = !categoriesLoaded.value;
    if (showLoader) isSupportDataLoading.value = true;
    try {
      applyLocationDefault();
      final role = (await AppPreferences.getRole() ?? '').trim().toLowerCase();
      final isAdmin = role == 'admin' || role == 'super_admin' || role == 'sub_admin';
      approvesCategoriesAtOnce.value = role == 'admin' || role == 'super_admin';
      canCreateBrand.value = !isAdmin;
      final sellerNameFuture = _loadSellerName();
      final categoryFuture = loadCategoryTree();
      final tagsFuture = () async {
        try {
          // Sellers get the active product tags (Dhadha, Polish ...).
          final tags = await SellerServices.getTagsList();
          productTags.assignAll({
            for (final t in tags.whereType<Map>())
              if (int.tryParse('${t['id']}') != null)
                int.parse('${t['id']}'): '${t['tag_name'] ?? t['name'] ?? ''}',
          });
        } catch (e) {
          debugPrint("Error fetching product tags: $e");
        }
      }();
      final companiesFuture = () async {
        try {
          // Only an approved company can go on an offer (one waiting for approval is not offered).
          final all = await SellerServices.getCompanies();
          companies.assignAll(all.where((c) => c.isUsable));
          companiesWaitingApproval.value = all.any((c) => c.isPending);
          companiesLoaded.value = true;
          if (selectedCompanyId.value == null && companies.isNotEmpty) {
            final primary = companies.firstWhere(
              (c) => c.isPrimary,
              orElse: () => companies.first,
            );
            selectedCompanyId.value = primary.id;
          }
        } catch (e) {
          debugPrint("Error fetching companies: $e");
        }
      }();
      final branchesFuture = () async {
        try {
          final res = await SellerServices.getSellerBranches();
          final data = res['data'] is Map<String, dynamic>
              ? res['data'] as Map<String, dynamic>
              : <String, dynamic>{};
          branches.assignAll(allSellerBranches(data));
          // Default: visible in every branch the seller belongs to (backend default too).
          if (selectedBranchIds.isEmpty) {
            selectedBranchIds.addAll(branches.map((b) => b.id!));
          }
        } catch (e) {
          debugPrint("Error fetching branches: $e");
        }
      }();

      // Load categories, tags, seller name, companies, and branches concurrently
      // so the initial form renders completely populated in one pass.
      await Future.wait<void>([
        categoryFuture,
        tagsFuture,
        sellerNameFuture,
        companiesFuture,
        branchesFuture,
      ]);
    } finally {
      if (showLoader) isSupportDataLoading.value = false;
    }
  }

  /// The seller's own name, as on the web Create Offer (the company has its own picker). The login id
  /// is a mobile number, so it is never shown as the name.
  Future<void> _loadSellerName() async {
    try {
      final res = await ApiClient.get(endpoint: ApiUrls.profile, requireAuth: true, suppressErrorDialog: true);
      if (res is! Map) return;
      final user = res['data'] is Map ? res['data'] as Map : res;
      final name = sellerDisplayName(user);
      if (name.isNotEmpty) sellerName.value = name;
    } catch (e) {
      debugPrint("Error fetching the seller's name: $e");
    }
  }

  static String sellerDisplayName(Map user) {
    String read(String key) => (user[key] ?? '').toString().trim();
    final own = '${read('first_name')} ${read('last_name')}'.trim();
    if (own.isNotEmpty) return own;
    final company = read('company_display_name');
    return RegExp(r'^\+?\d+$').hasMatch(company) ? '' : company;
  }

  String categoryLabel(CategoryTreeModel category) =>
      categoryLabels[category.id] ?? category.displayName;

  // ---- Category -> Subcategory -> Product Quality, one step at a time ----

  static String stepLabel(int level) =>
      const ['Category', 'Subcategory', 'Product Quality'][level.clamp(0, 2)];

  static CategoryTreeModel? _findNode(
    Iterable<CategoryTreeModel> nodes,
    int id,
  ) {
    for (final node in nodes) {
      if (node.id == id) return node;
      final inside = _findNode(node.children, id);
      if (inside != null) return inside;
    }
    return null;
  }

  /// The approved children of a step (null: the top-level categories). A step without any is skipped.
  List<CategoryTreeModel> childrenFor(int? parentId) {
    final nodes = parentId == null
        ? categoryRoots
        : (_findNode(categoryRoots, parentId)?.children ??
              const <CategoryTreeModel>[]);
    return nodes.where((node) => node.status.toLowerCase() == 'active').toList()
      ..sort((a, b) => a.displayName.compareTo(b.displayName));
  }

  /// Picks [categoryId] at [level]; whatever was chosen under it is cleared (a changed parent invalidates
  /// its children). The offer's category is the last step chosen, and the brands follow it.
  Future<void> pickCategoryStep(int level, int? categoryId) async {
    final path = categoryPath.take(level).toList();
    if (categoryId != null) path.add(categoryId);
    categoryPath.assignAll(path);
    await selectCategory(path.isEmpty ? null : path.last);
  }

  /// The category chosen above [level] (null: a top-level category).
  int? stepParent(int level) =>
      level == 0 || categoryPath.length < level ? null : categoryPath[level - 1];

  /// After the Add Category form saved from Create Offer: the tree reloads, and a category that is new at this
  /// step ([before] is what it offered until now) is picked. A seller's waits for the admin, so it is not there.
  Future<void> pickNewCategory(int level, Set<int> before) async {
    final parentId = stepParent(level);
    await loadCategoryTree();
    final fresh = childrenFor(parentId).where((node) => !before.contains(node.id));
    if (fresh.isNotEmpty) await pickCategoryStep(level, fresh.first.id);
  }

  /// "+ Create New Brand" (no admin approval): belongs to the chosen top-level category; selected afterwards.
  Future<void> createBrandFromForm(String name) async {
    if (categoryPath.isEmpty) {
      throw Exception(
        'Choose a category first. A brand belongs to a category.',
      );
    }
    final result = await SellerServices.createBrand(
      name,
      categoryIds: [categoryPath.first],
    );
    final data = result['data'] is Map
        ? result['data'] as Map
        : (result['brand'] is Map ? result['brand'] as Map : const {});
    final newId = int.tryParse('${data['id']}');
    await selectCategory(selectedCategoryId.value);
    if (newId != null && brands.any((brand) => brand.id == newId)) {
      selectBrand(newId);
    }
  }

  /// "+ Add Tag": the seller's own product tag, usable at once and ticked on this offer.
  Future<void> createTagFromForm(String name) async {
    final result = await SellerServices.createTag(name);
    final data = result['data'] is Map ? result['data'] as Map : const {};
    final newId = int.tryParse('${data['id']}');
    if (newId == null) {
      throw Exception('${result['message'] ?? 'Could not add the tag.'}');
    }
    productTags[newId] = '${data['tag_name'] ?? name.trim()}';
    selectedTagIds.add(newId);
  }

  Future<void> selectCategory(int? categoryId) async {
    selectedCategoryId.value = categoryId;
    selectedBrandId.value = null;
    brands.clear();
    if (categoryId == null) return;

    try {
      isBrandsLoading(true);
      final brandData = await SellerServices.getCategoryBrands(categoryId);
      _brandTagIds.clear();
      for (final item in brandData.whereType<Map>()) {
        final id = int.tryParse('${item['id']}');
        final tags = item['tags'];
        if (id != null && tags is List) {
          _brandTagIds[id] = [
            for (final t in tags)
              if (t is Map && int.tryParse('${t['id']}') != null)
                int.parse('${t['id']}'),
          ];
        }
      }
      brands.assignAll(
        brandData
            .whereType<Map>()
            .map((item) => BrandModel.fromJson(Map<String, dynamic>.from(item)))
            .toList(),
      );
    } catch (e) {
      debugPrint("Error fetching category brands: $e");
      SellerUi.error("Unable to load brands for the selected category.");
    } finally {
      isBrandsLoading(false);
    }
  }

  /// Adds images with multi-select, up to 10 in total.
  Future<void> pickOfferImage() async {
    final room = maxOfferImages - selectedImagePaths.length;
    if (room <= 0) {
      SellerUi.error("You can add up to $maxOfferImages images.");
      return;
    }
    final paths = await pickOfferImages(room: room);
    if (paths.isEmpty) return;
    selectedImagePaths.addAll(paths);
    selectedImagePath.value = selectedImagePaths.first;
  }

  void removeOfferImage(String path) {
    selectedImagePaths.remove(path);
    selectedImagePath.value = selectedImagePaths.isEmpty
        ? null
        : selectedImagePaths.first;
  }

  Future<void> pickOfferVideo() async {
    final video = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (video != null) selectedVideoPath.value = video.path;
  }

  String fileName(String? path) {
    if (path == null || path.isEmpty) return '';
    return path.split(RegExp(r'[\\/]')).last;
  }

  String _ymd(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String? _validate() {
    if (selectedCategoryId.value == null) return "Please select a category.";
    if (amountController.text.trim().isEmpty) return "Price is required.";
    if (quantityController.text.trim().isEmpty) return "Enter the quantity.";
    if (packingWeightController.text.trim().isEmpty) {
      return "Enter the package weight.";
    }
    final price = parseDecimalInput(amountController.text);
    if (price != null && !isWholeNumber(price)) {
      return "The price must be a whole number (no decimals).";
    }
    final qty = parseDecimalInput(quantityController.text);
    if (qty != null && !isWholeNumber(qty)) {
      return "The quantity must be a whole number (no decimals).";
    }
    updateBags();
    if (bagsError.value.isNotEmpty) return bagsError.value;
    if (loadingFrom.value == null || loadingTo.value == null) {
      return "Loading from and to dates are required.";
    }
    if (loadingTo.value!.isBefore(loadingFrom.value!)) {
      return "Loading to cannot be before loading from.";
    }
    if (deliveryFrom.value == null || deliveryTo.value == null) {
      return "Delivery period (from and to) is required.";
    }
    if (deliveryTo.value!.isBefore(deliveryFrom.value!)) {
      return "Delivery To cannot be before Delivery From.";
    }
    if (dealExpiry.value == null) return "Deal expiry is required.";
    if (!dealExpiry.value!.isAfter(DateTime.now())) {
      return "Deal expiry time must be in the future.";
    }
    if (companiesLoaded.value && companies.isEmpty) {
      if (companiesWaitingApproval.value) {
        return "Your company submission is pending approval. Please wait for Admin/Super Admin approval.";
      }
      return "Register your company first (an offer needs a registered company and approved KYC).";
    }
    if (branches.isEmpty) {
      return "You are not in any branch yet. Join a branch first, then create the offer.";
    }
    if (selectedBranchIds.isEmpty) return "Select at least one branch.";
    return null;
  }

  /// Creates the offer through /api/offers/create/ (same rules as the web form).
  Future<void> createProduct() async {
    final error = _validate();
    if (error != null) {
      if (error == bagsError.value) {
        AppSnackbar.showValidation(heading: 'Check the quantity', message: error);
      } else {
        SellerUi.error(error);
      }
      return;
    }
    final expiry = dealExpiry.value!;
    final body = <String, dynamic>{
      // No title: the offer is titled by its category (the server does that).
      "description": descController.text.trim(),
      "category_id": selectedCategoryId.value,
      if (selectedBrandId.value != null) "brand_id": selectedBrandId.value,
      // Always sent, so an offer can also be saved without any tag.
      "tag_ids": selectedTagIds.toList(),
      "amount": amountController.text.trim(),
      "amount_unit": amountUnit.value,
      "quantity_unit": quantityUnit.value,
      // Total Bags are calculated (quantity / package weight), here for the seller and again by the server.
      "quantity": quantityController.text.trim(),
      "packing_weight_kg": packingWeightController.text.trim(),
      "packing_unit": packingUnit.value,
      "loading_from": _ymd(loadingFrom.value!),
      "loading_to": _ymd(loadingTo.value!),
      "delivery_from": _ymd(deliveryFrom.value!),
      "delivery_to": _ymd(deliveryTo.value!),
      "loading_location": locationController.text.trim(),
      "deal_expiry_datetime":
          "${_ymd(expiry)}T${expiry.hour.toString().padLeft(2, '0')}:${expiry.minute.toString().padLeft(2, '0')}",
      "remark": remarkController.text.trim(),
      if (selectedCompanyId.value != null)
        "seller_company_id": selectedCompanyId.value,
      if (selectedBranchIds.isNotEmpty)
        "visible_branch_ids": selectedBranchIds.toList(),
    };

    try {
      isSaving(true);
      final imagesToUpload = selectedImagePaths.toList();
      final videoToUpload = selectedVideoPath.value;

      final result = await SellerServices.createOffer(
        body,
        imagePaths: imagesToUpload,
        videoPath: videoToUpload,
      );
      // /api/offers/create/ returns the new offer under "product".
      final data = result['product'] ?? result['data'];
      final productId = data is Map ? int.tryParse('${data['id']}') : null;
      var mediaFailed = false;

      // Resilient fallback: If the backend did not attach media during offer creation,
      // upload via dedicated endpoints.
      if (productId != null) {
        final existingImages = (data is Map && data['images'] is List)
            ? (data['images'] as List)
            : [];
        final existingVideos =
            (data is Map &&
                (data['product_videos'] is List || data['videos'] is List))
            ? ((data['product_videos'] ?? data['videos']) as List)
            : [];

        if (imagesToUpload.isNotEmpty && existingImages.isEmpty) {
          for (var i = 0; i < imagesToUpload.length; i++) {
            try {
              await SellerServices.uploadProductImage(
                productId,
                imagesToUpload[i],
                isPrimary: i == 0,
              );
            } catch (_) {
              mediaFailed = true;
            }
          }
        }
        if (videoToUpload != null && existingVideos.isEmpty) {
          try {
            await SellerServices.uploadProductVideo(
              productId,
              videoToUpload,
              'Offer Video',
            );
          } catch (_) {
            mediaFailed = true;
          }
        }
      }
      if (Get.isRegistered<BottomNavController>()) {
        Get.find<BottomNavController>().changeIndex(1);
      }
      Get.until(
        (route) =>
            route.settings.name == AppRoutes.sellerProducts ||
            route.settings.name == AppRoutes.mainNav ||
            route.isFirst,
      );
      SellerUi.success(
        mediaFailed
            ? "Offer created, but one or more media files could not be uploaded."
            : result['message']?.toString() ?? "Offer created successfully",
      );
      fetchProducts();
      clearForm();
      if (Get.isRegistered<RealtimeNotificationService>()) {
        RealtimeNotificationService.to.refreshNow();
      }
    } catch (e) {
      SellerUi.error(e);
    } finally {
      isSaving(false);
    }
  }

  Future<void> toggleOffer(SellerProductModel product) async {
    final activate = !product.isActive;
    final confirmed = await SellerUi.confirm(
      activate ? "Activate Offer" : "Deactivate Offer",
      activate
          ? "Buyers will be able to see this offer again."
          : "Buyers will no longer see this offer.",
      confirmText: activate ? "Activate" : "Deactivate",
    );
    if (!confirmed) return;
    final result = await SellerUi.run(
      () => SellerServices.toggleOfferStatus(product.id, activate),
    );
    if (result != null) {
      // Optimistically update the item in the reactive list for instant UI feedback
      final index = products.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        final current = products[index];
        products[index] = SellerProductModel(
          id: current.id,
          title: current.title,
          description: current.description,
          categoryId: current.categoryId,
          categoryName: current.categoryName,
          brandName: current.brandName,
          amount: current.amount,
          unit: current.unit,
          status: activate ? 'active' : 'inactive',
          isActive: activate,
          isExpired: current.isExpired,
          interestCount: current.interestCount,
          bagCount: current.bagCount,
          packingWeight: current.packingWeight,
          loadingLocation: current.loadingLocation,
          imageUrls: current.imageUrls,
          videoUrls: current.videoUrls,
          createdAt: current.createdAt,
          isBuyerOffer: current.isBuyerOffer,
          quantity: current.quantity,
          quantityUnit: current.quantityUnit,
        );
      }
      fetchProducts();
    }
  }

  Future<void> deleteOffer(SellerProductModel product) async {
    final confirmed = await SellerUi.confirm(
      "Delete Offer",
      "Delete \"${product.title}\" permanently? This cannot be undone.",
      confirmText: "Delete",
      color: Colors.red,
    );
    if (!confirmed) return;
    final result = await SellerUi.run(
      () => SellerServices.deleteOffer(product.id),
    );
    if (result != null) products.removeWhere((item) => item.id == product.id);
  }

  void clearForm() {
    for (final c in [
      descController,
      amountController,
      quantityController,
      packingWeightController,
      locationController,
      remarkController,
    ]) {
      c.clear();
    }
    categoryPath.clear();
    totalBags.value = '';
    bagsError.value = '';
    selectedCategoryId.value = null;
    selectedBrandId.value = null;
    brands.clear();
    amountUnit.value = 'qtl';
    quantityUnit.value = 'qtl';
    packingWeightController.text = '30';
    packingUnit.value = 'kg';
    wholeNumberHint.value = '';
    selectedImagePath.value = null;
    selectedImagePaths.clear();
    selectedVideoPath.value = null;
    loadingFrom.value = null;
    loadingTo.value = null;
    deliveryFrom.value = null;
    deliveryTo.value = null;
    dealExpiry.value = null;
    dateDefaults.reset();
    selectedBranchIds.clear();
    if (branches.isNotEmpty) {
      selectedBranchIds.addAll(branches.map((b) => b.id!));
    }
    applyLocationDefault();
  }

  /// A new offer's loading location starts with the seller's company location (the seller can change it).
  void applyLocationDefault() {
    if (locationController.text.trim().isNotEmpty ||
        !Get.isRegistered<ProfileController>()) {
      return;
    }
    locationController.text =
        Get.find<ProfileController>().profile.value?.companyLocation ?? '';
  }

  @override
  void onClose() {
    for (final c in [
      descController,
      amountController,
      quantityController,
      packingWeightController,
      locationController,
      remarkController,
    ]) {
      c.dispose();
    }
    super.onClose();
  }
}
