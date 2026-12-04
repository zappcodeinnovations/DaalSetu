import 'package:daalsetu/comman/api_url.dart';
import 'package:daalsetu/modules/admin_catalog/model/drawer_menu_model.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/modules/seller/company/model/seller_company_model.dart';
import 'package:daalsetu/services/seller_services.dart';
import 'package:daalsetu/utils/background_refresh.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:get/get.dart';

import '../repository/drawer_menu_repository.dart';
import '../repository/drawer_menu_service.dart';

class DrawerController extends GetxController {
  late final DrawerMenuRepository repository;

  DrawerController() {
    repository = DrawerMenuRepository(DrawerMenuService());
  }

  var isLoading = true.obs;
  var hasError = false.obs;
  var errorMessage = ''.obs;
  var menuSections = <DrawerMenuSection>[].obs;

  var mastersExpanded = true.obs;
  var offersExpanded = true.obs;

  var userRole = ''.obs;
  /// A Sub Admin's permission codes (from /api/user/); its menu shows only the items they allow.
  final permissionCodes = <String>{}.obs;

  bool canSee(DrawerMenuItem item) => item.isVisibleFor(userRole.value, permissionCodes);

  /// A seller / buyer / transporter's Sub Admin: it works in its parent's panel, with its own roles.
  final actingSubAdmin = false.obs;

  /// Permission codes a parent-panel menu item needs from an acting Sub Admin (any one of them).
  static const _offerCodes = ['view_offers', 'create_offers', 'edit_offers', 'delete_offers', 'manage_offers',
      'view_products', 'create_products', 'edit_products', 'delete_products'];
  static const _dealCodes = ['view_contracts', 'manage_contracts', 'view_orders'];
  static const _challanCodes = ['view_challans', 'create_challans', 'edit_challans', 'delete_challans', 'manage_challans'];
  static const _transportCodes = ['view_transport', 'manage_transport', 'view_shipments', 'manage_shipments'];
  static const Map<String, List<String>> actingMenuPermissions = {
    'categories': _offerCodes,
    'masters': _offerCodes,
    'offers': _offerCodes,
    'my_interests': _offerCodes,
    'today_offers': _offerCodes,
    'products': _offerCodes,
    'buyer_requirements': _offerCodes,
    'create_offer': ['create_offers', 'create_products', 'manage_offers'],
    'deals': _dealCodes,
    'contracts': _dealCodes,
    'consignments': _dealCodes,
    'delivery_challans': _challanCodes,
    'my_deals': _transportCodes,
    'shipment_offers': _transportCodes,
    'drivers': ['view_drivers', 'manage_drivers'],
    'vehicles': ['view_vehicles', 'manage_vehicles'],
    'branches': ['view_branches', 'manage_branches'],
    'company': ['view_registered_companies', 'manage_registered_companies'],
    'registered_company': ['view_registered_companies', 'manage_registered_companies'],
    'my_kyc': [], // the parent's KYC is not the Sub Admin's to change
  };

  /// A parent-panel menu item: shown unless an acting Sub Admin lacks its permission.
  bool canSeeKey(String key) {
    if (!actingSubAdmin.value) return true;
    final needed = actingMenuPermissions[key];
    if (needed == null) return true; // dashboard, notifications, downloads, switch panel, logout
    return needed.any(permissionCodes.contains);
  }

  /// Where a menu item opens. A Sub Admin's Buyer Requirements is its Deal Approvals tab, as on the web.
  String routeFor(DrawerMenuItem item) =>
      item.key == 'buyer_requirements' && userRole.value.toLowerCase() == 'sub_admin'
          ? AppRoutes.adminModule('buyer_offers')
          : item.route;
  /// Buyer & Seller account: shows the "Switch panel" item.
  var isCombinedAccount = false.obs;

  /// AppPreferences.sessionVersion the role/menu were loaded for; a mismatch
  /// means someone else signed in since (show a spinner, then reload).
  int loadedSession = -1;

  bool get isStale => loadedSession != AppPreferences.sessionVersion;

  /// The user's primary company, the name at the top of the menu ('' while unknown or when there is none).
  final companyName = ''.obs;
  bool _loadingCompany = false;

  /// The primary company first; an approved one before one waiting for approval; a rejected one never.
  static String primaryCompanyName(List<SellerCompanyModel> companies) {
    int rank(SellerCompanyModel c) => (c.isPrimary ? 0 : 2) + (c.isUsable ? 0 : 1);
    SellerCompanyModel? best;
    for (final c in companies) {
      if (c.isRejected || c.legalName.trim().isEmpty) continue;
      if (best == null || rank(c) < rank(best)) best = c;
    }
    return best?.legalName.trim() ?? '';
  }

  /// Asked each time the menu opens, quietly: a failure keeps the name already shown.
  Future<void> loadCompanyName() async {
    if (_loadingCompany) return;
    _loadingCompany = true;
    final session = AppPreferences.sessionVersion;
    try {
      List<SellerCompanyModel>? companies;
      await BackgroundRefresh.run(() async => companies = await SellerServices.getCompanies());
      if (!isClosed && session == AppPreferences.sessionVersion && companies != null) {
        companyName.value = primaryCompanyName(companies!);
      }
    } catch (_) {
      // Quiet: the menu keeps the last name it had.
    } finally {
      _loadingCompany = false;
    }
  }

  @override
  void onInit() {
    super.onInit();
    _loadRoleAndMenu();
    loadCompanyName();
  }

  Future<void> _loadRoleAndMenu() async {
    try {
      isLoading.value = true;
      hasError.value = false;
      loadedSession = AppPreferences.sessionVersion;
      menuSections.clear();
      companyName.value = '';

      final role = await AppPreferences.getRole() ?? 'buyer';
      userRole.value = role.toLowerCase();
      isCombinedAccount.value = await AppPreferences.isCombinedAccount();
      permissionCodes.clear();
      actingSubAdmin.value = false;
      if (userRole.value == 'sub_admin') {
        permissionCodes.assignAll(await _loadPermissionCodes());
      } else if (!const ['super_admin', 'admin'].contains(userRole.value)) {
        // A seller / buyer / transporter's Sub Admin logs in to its parent's panel; its codes filter the menu.
        permissionCodes.assignAll(await _loadPermissionCodes());
      }

      final isAdmin = const ['super_admin', 'admin', 'sub_admin']
          .contains(userRole.value);
      if (isAdmin) {
        final sections = await repository.getMenu();
        menuSections.assignAll(sections);
      }
    } catch (e) {
      hasError.value = true;
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  /// Quiet: without an answer a Sub Admin sees only the items that need no permission.
  Future<Set<String>> _loadPermissionCodes() async {
    try {
      final response = await ApiClient.get(endpoint: ApiUrls.profile, requireAuth: true, suppressErrorDialog: true);
      dynamic body = response;
      if (body is Map && body['body'] is Map) body = body['body'];
      if (body is Map && body['data'] is Map) body = body['data'];
      if (body is Map) actingSubAdmin.value = body['acting_sub_admin'] is Map;
      final codes = body is Map ? body['permission_codes'] : null;
      if (codes is List) return codes.map((code) => code.toString()).toSet();
    } catch (_) {}
    return <String>{};
  }

  void toggleMasters() {
    mastersExpanded.value = !mastersExpanded.value;
  }

  void toggleOffers() {
    offersExpanded.value = !offersExpanded.value;
  }

  void refreshMenu() {
    repository.clearCache();
    _loadRoleAndMenu().then((_) => loadCompanyName());
  }

  void handleNavigation(String route) {
    if (Get.currentRoute != route) {
      Get.toNamed(route);
    }
  }
}
