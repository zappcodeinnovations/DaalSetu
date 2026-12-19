import 'package:daalsetu/modules/kyc/view/my_kyc_view.dart';
import 'package:daalsetu/utils/kyc_lock.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:daalsetu/modules/admin_catalog/model/drawer_menu_model.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/theme/app_theme.dart';
import '../controller/drawer_controller.dart' as admin;

// Buyer views & dependencies
import 'package:daalsetu/modules/buyer/branch/view/buyer_branch_view.dart';
import 'package:daalsetu/modules/buyer/consignment/view/buyer_consignment_view.dart';
import 'package:daalsetu/modules/buyer/delivery_challan/view/buyer_delivery_challan_view.dart';
import 'package:daalsetu/modules/buyer/offers/view/buyer_my_interests_view.dart';
import 'package:daalsetu/modules/buyer/offers/view/buyer_offers_view.dart';
import 'package:daalsetu/modules/buyer/offers/view/buyer_request_management_view.dart';
import 'package:daalsetu/modules/buyer/offers/view/buyer_today_offers_view.dart';
import 'package:daalsetu/modules/category/view/category_page.dart';
import 'package:daalsetu/modules/contracts/view/contract_view.dart';
import 'package:daalsetu/modules/nav_bar/controller/nav_controller.dart';
import 'package:daalsetu/modules/seller/company/view/seller_company_view.dart';
import 'package:daalsetu/widgets/language_picker_sheet.dart';
import 'package:daalsetu/modules/settings/view/settings_page.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/services/realtime_notification_service.dart';
import 'package:daalsetu/utils/app_preferences.dart';

// Seller & Transporter views
import 'package:daalsetu/modules/seller/products/view/seller_product_view.dart';
import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:daalsetu/modules/seller/products/view/add_product_view.dart';
import 'package:daalsetu/modules/seller/rfq/view/seller_rfq_list_view.dart';
import 'package:daalsetu/modules/seller/masters/view/seller_master_management_view.dart';
import 'package:daalsetu/modules/seller/consignments/view/seller_consignments_view.dart';
import 'package:daalsetu/modules/seller/contracts/view/seller_contracts_view.dart';
import 'package:daalsetu/modules/seller/branches/view/seller_branches_view.dart';
import 'package:daalsetu/modules/seller/challans/view/seller_delivery_challan_view.dart';
import 'package:daalsetu/modules/transporter/bidding/view/transporter_bidding_view.dart';
import 'package:daalsetu/widgets/header_profile_avatar.dart';
import 'package:iconly/iconly.dart';
import 'package:daalsetu/services/panel_service.dart';
import 'package:daalsetu/utils/app_snackbar.dart';

class AdminDrawer extends StatelessWidget {
  const AdminDrawer({super.key, this.activeKey});
  final String? activeKey;

  static double widthFor(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 700 ? 340 : 306;

  @override
  Widget build(BuildContext context) {
    // Inject Controller
    final controller = Get.put(admin.DrawerController());
    if (controller.isStale) {
      // Another user signed in since this menu was loaded: reload after this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.refreshMenu());
    } else {
      // The primary company can change on the Company page: ask again each time the menu opens.
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadCompanyName());
    }
    final theme = Theme.of(context);

    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      width: 265,
      // Straight edges: set here because Material's own drawer shape is rounded.
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            _buildHeader(context, controller),

            // ── Nav List ─────────────────────────────────────────────────────
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value || controller.isStale) {
                  return const Center(child: CircularProgressIndicator());
                }

                final role = controller.userRole.value.toLowerCase();
                final isAdmin = const ['super_admin', 'admin', 'sub_admin']
                    .contains(role);

                // Role-based Drawer Routing
                if (isAdmin) {
                  return _buildAdminMenu(context, controller);
                } else if (role == 'seller' || role == 'both_sellerandbuyer') {
                  return _buildSellerMenu(context, controller);
                } else if (role == 'transporter') {
                  return _buildTransporterMenu(context, controller);
                } else {
                  return _buildBuyerMenu(context, controller);
                }
              }),
            ),
          ],
        ),
      ),
    );
  }

  // ── HEADER ─────────────────────────────────────────────────────────────────
  Widget _buildHeader(
      BuildContext context, admin.DrawerController controller) {
    final topInset = MediaQuery.of(context).padding.top;

    return Obx(() {
      final role = controller.userRole.value.toLowerCase();
      final isAdmin =
          const ['super_admin', 'admin', 'sub_admin'].contains(role);
      final subtitle = controller.isLoading.value || controller.isStale
          ? ''
          : isAdmin
              ? 'ADMIN PANEL'.tr
              : (role == 'seller'
                  ? 'SELLER PANEL'.tr
                  : (role == 'transporter'
                      ? 'TRANSPORTER PANEL'.tr
                      : 'BUYER PANEL'.tr));

      String title = 'DaalSetu';
      if (Get.isRegistered<ProfileController>()) {
        final profile = Get.find<ProfileController>().profile.value;
        if (profile != null) {
          final fullName = '${profile.firstName} ${profile.lastName}'.trim();
          if (fullName.isNotEmpty) {
            title = fullName;
          } else if (profile.username.isNotEmpty) {
            title = profile.username;
          }
        }
      }
      if (title == 'DaalSetu' && controller.companyName.value.isNotEmpty) {
        title = controller.companyName.value;
      }

      return Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFFE65100), // Deep rich saffron
              Color(0xFFF57C00), // Vibrant amber orange
              Color(0xFFFFA000), // Warm gold highlight
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: EdgeInsets.fromLTRB(18, topInset + 14, 14, 18),
        child: Row(
          children: [
            const HeaderProfileAvatar(radius: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The whole name, on as many lines as it needs: never cut or ended with "...".
                  Text(
                    title,
                    key: const Key('drawer-company-name'),
                    softWrap: true,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Material(
              color: Colors.white.withValues(alpha: 0.2),
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                tooltip: 'Settings'.tr,
                iconSize: 20,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
                onPressed: () {
                  _closeDrawer(context);
                  Get.to(() => SettingsScreen());
                },
                icon: const Icon(IconlyLight.setting, color: Colors.white),
              ),
            ),
          ],
        ),
      );
    });
  }

  ({Color color, Color bg}) _adminIconPalette(String key) {
    switch (key.toLowerCase()) {
      case 'dashboard':
        return (color: const Color(0xFFD97706), bg: const Color(0xFFFEF3C7));
      case 'notifications':
        return (color: const Color(0xFFEA580C), bg: const Color(0xFFFFF7ED));
      case 'complaints':
        return (color: const Color(0xFFDC2626), bg: const Color(0xFFFEF2F2));
      case 'registered_company':
        return (color: const Color(0xFF4F46E5), bg: const Color(0xFFEEF2FF));
      case 'users':
        return (color: const Color(0xFF0284C7), bg: const Color(0xFFE0F2FE));
      case 'kyc':
        return (color: const Color(0xFF059669), bg: const Color(0xFFECFDF5));
      case 'category_requests':
        return (color: const Color(0xFF7C3AED), bg: const Color(0xFFF5F3FF));
      case 'categories':
        return (color: const Color(0xFF0891B2), bg: const Color(0xFFECFEFF));
      case 'sub_categories':
        return (color: const Color(0xFF2563EB), bg: const Color(0xFFEFF6FF));
      case 'brands':
        return (color: const Color(0xFFD97706), bg: const Color(0xFFFEF3C7));
      case 'tags':
      case 'product_tags':
      case 'user_tags':
        return (color: const Color(0xFF9333EA), bg: const Color(0xFFFAF5FF));
      case 'drivers':
        return (color: const Color(0xFF0D9488), bg: const Color(0xFFF0FDFA));
      case 'vehicles':
        return (color: const Color(0xFF4338CA), bg: const Color(0xFFEEF2FF));
      case 'branch_requests':
      case 'branches':
      case 'branch_settings':
        return (color: const Color(0xFF0F766E), bg: const Color(0xFFCCFBF1));
      case 'offers':
      case 'products':
        return (color: const Color(0xFFE65100), bg: const Color(0xFFFFF7ED));
      case 'delivery_challans':
      case 'challans':
        return (color: const Color(0xFF2563EB), bg: const Color(0xFFEFF6FF));
      case 'brokerage_bills':
      case 'bills':
        return (color: const Color(0xFF059669), bg: const Color(0xFFECFDF5));
      case 'branch_reports':
      case 'reports':
        return (color: const Color(0xFF0284C7), bg: const Color(0xFFE0F2FE));
      case 'roles':
      case 'permissions':
      case 'sub_admin_permissions':
        return (color: const Color(0xFF7C3AED), bg: const Color(0xFFF5F3FF));
      case 'downloads':
        return (color: const Color(0xFF475569), bg: const Color(0xFFF1F5F9));
      case 'settings':
        return (color: const Color(0xFF64748B), bg: const Color(0xFFF1F5F9));
      case 'logout':
        return (color: const Color(0xFFDC2626), bg: const Color(0xFFFEF2F2));
      default:
        return (color: const Color(0xFFEA580C), bg: const Color(0xFFFFF7ED));
    }
  }

  IconData _sectionIcon(String title) {
    switch (title.toUpperCase()) {
      case 'GENERAL':
        return Icons.dashboard_customize_outlined;
      case 'MASTERS':
        return Icons.folder_shared_outlined;
      case 'BRANCHES':
        return Icons.store_mall_directory_outlined;
      case 'OFFER':
        return Icons.local_offer_outlined;
      case 'DELIVERY CHALLAN':
        return Icons.local_shipping_outlined;
      case 'BILLING & REPORTS':
        return Icons.receipt_long_outlined;
      case 'GOVERNANCE':
        return Icons.security_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  // ── ADMIN MENU ─────────────────────────────────────────────────────────────
  Widget _buildAdminMenu(
      BuildContext context, admin.DrawerController controller) {
    if (controller.hasError.value) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Failed to load menu.\n@error'.trParams({'error': controller.errorMessage.value}),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (controller.menuSections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('No menu items available'.tr),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        // Same order as the web sidebar: the top items (Dashboard first) without a title, then the sections;
        // Downloads, Settings and Logout close the SETTINGS section.
        for (var section in controller.menuSections)
          if (section.sectionTitle.isEmpty)
            _buyerCardGroup(
              context,
              children: [
                _buyerMenuItem(
                  context: context,
                  key: 'dashboard',
                  title: 'Dashboard', // l10n-ignore: translated inside _buyerMenuItem
                  icon: Icons.dashboard_outlined,
                  iconColor: const Color(0xFFD97706),
                  iconBgColor: const Color(0xFFFEF3C7),
                  onTap: _goToDashboard,
                ),
                for (final item in section.items.where(controller.canSee)) ...[
                  _buyerDivider(context),
                  _adminMenuItemWidget(context, item, controller),
                ],
              ],
            )
          else
            _buildSection(
              context,
              section,
              controller,
              trailing: section.sectionTitle == 'SETTINGS' ? _adminAccountItems(context) : const [],
            ),
      ],
    );
  }

  /// Downloads, Settings and Logout: the end of an admin's SETTINGS section.
  List<Widget> _adminAccountItems(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return [
      _buyerMenuItem(
        context: context,
        key: 'downloads',
        title: 'Downloads', // l10n-ignore: translated inside _buyerMenuItem
        icon: Icons.download_rounded,
        iconColor: dark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
        iconBgColor: dark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
        onTap: () => Get.toNamed(AppRoutes.downloads),
      ),
      _buyerMenuItem(
        context: context,
        key: 'settings',
        title: 'Settings', // l10n-ignore: translated inside _buyerMenuItem
        icon: Icons.settings_outlined,
        iconColor: dark ? const Color(0xFFCBD5E1) : const Color(0xFF6366F1),
        iconBgColor: dark ? const Color(0xFF334155) : const Color(0xFFEEF2FF),
        onTap: () => Get.to(() => SettingsScreen()),
      ),
      _buyerMenuItem(
        context: context,
        key: 'logout',
        title: 'Logout', // l10n-ignore: translated inside _buyerMenuItem
        icon: Icons.logout_rounded,
        iconColor: const Color(0xFFDC2626),
        iconBgColor: const Color(0xFFFEF2F2),
        onTap: _logout,
      ),
    ];
  }

  Widget _buildSection(
    BuildContext context,
    DrawerMenuSection section,
    admin.DrawerController controller, {
    List<Widget> trailing = const [],
  }) {
    final visibleItems = section.items
        .where(controller.canSee)
        .toList();

    if (visibleItems.isEmpty && trailing.isEmpty) return const SizedBox.shrink();

    final isMasters = section.sectionTitle == 'MASTERS';
    final isOffers = section.sectionTitle == 'OFFER';
    final isCollapsible = isMasters || isOffers;
    final isExpanded = isMasters
        ? controller.mastersExpanded.value
        : isOffers
            ? controller.offersExpanded.value
            : true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isCollapsible)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              if (isMasters) controller.toggleMasters();
              if (isOffers) controller.toggleOffers();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    _sectionIcon(section.sectionTitle),
                    size: 15,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      section.sectionTitle.tr,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                    color: Theme.of(context).iconTheme.color,
                  ),
                ],
              ),
            ),
          )
        else
          _buyerSectionHeader(
            context,
            section.sectionTitle,
            _sectionIcon(section.sectionTitle),
          ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 180),
          crossFadeState: isExpanded
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          firstChild: _buyerCardGroup(
            context,
            children: [
              for (int i = 0; i < visibleItems.length; i++) ...[
                if (i > 0) _buyerDivider(context),
                _adminMenuItemWidget(context, visibleItems[i], controller),
              ],
              for (final item in trailing) ...[
                if (visibleItems.isNotEmpty || item != trailing.first) _buyerDivider(context),
                item,
              ],
            ],
          ),
          secondChild: const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _adminMenuItemWidget(
    BuildContext context,
    DrawerMenuItem item,
    admin.DrawerController controller,
  ) {
    final palette = _adminIconPalette(item.key);
    return _buyerMenuItem(
      context: context,
      key: item.key,
      title: item.title,
      icon: item.icon,
      iconColor: palette.color,
      iconBgColor: palette.bg,
      onTap: () => controller.handleNavigation(controller.routeFor(item)),
    );
  }

  // ── BUYER MENU ─────────────────────────────────────────────────────────────
  // ── ROLE MENUS (buyer / seller / transporter) ─────────────────────────────
  // Same names and the same order as the web sidebar: the top items, then Masters, Offer, Branches,
  // Deals (Shipment for a transporter) and Settings. Items only the app has sit at the end of their group.

  _MenuEntry _dashboardEntry() => const _MenuEntry(
        'dashboard', 'Dashboard', Icons.dashboard_outlined, Color(0xFFD97706), Color(0xFFFEF3C7), _goToDashboard);

  _MenuEntry _analyticsEntry(String key) => _MenuEntry(key, 'My Analytic Dashboard', Icons.insights_outlined,
      const Color(0xFFE11D48), const Color(0xFFFFF1F2), () => Get.toNamed(AppRoutes.myAnalytics));

  _MenuEntry _notificationsEntry(String route) => _MenuEntry('notifications', 'Notifications',
      Icons.notifications_none_rounded, const Color(0xFFEA580C), const Color(0xFFFFF7ED), () => Get.toNamed(route));

  _MenuEntry _kycEntry() => _MenuEntry('my_kyc', 'My KYC', Icons.badge_outlined, const Color(0xFF059669),
      const Color(0xFFECFDF5), () => Get.to(() => const MyKycView()));

  _MenuEntry _branchesEntry(VoidCallback open) => _MenuEntry('branches', 'My Branches',
      Icons.store_mall_directory_outlined, const Color(0xFF0D9488), const Color(0xFFCCFBF1), open);

  List<_MenuEntry> _settingsEntries(BuildContext context, admin.DrawerController controller, {String? switchTo}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return [
      _MenuEntry('downloads', 'Downloads', Icons.folder_open_outlined, const Color(0xFF0284C7),
          const Color(0xFFF0F9FF), () => Get.toNamed(AppRoutes.downloads)),
      _MenuEntry(
        'settings',
        'Settings',
        Icons.settings_outlined,
        dark ? const Color(0xFFCBD5E1) : const Color(0xFF6366F1),
        dark ? const Color(0xFF334155) : const Color(0xFFEEF2FF),
        () => Get.to(() => SettingsScreen()),
      ),
      _MenuEntry(
        'language',
        'App Language',
        Icons.translate_rounded,
        const Color(0xFF0D9488),
        const Color(0xFFF0FDFA),
        () {
          final ctx = Get.context;
          if (ctx != null) showLanguagePickerSheet(ctx);
        },
      ),
      if (switchTo != null && controller.isCombinedAccount.value)
        _MenuEntry('switch_panel', 'Switch to ${switchTo == 'buyer' ? 'Buyer' : 'Seller'} panel',
            Icons.swap_horiz_rounded, const Color(0xFFEA580C), const Color(0xFFFFF7ED),
            () => switchPanelFromMenu(switchTo)),
      _MenuEntry('logout', 'Logout', Icons.logout_rounded, const Color(0xFFDC2626), const Color(0xFFFEF2F2), _logout),
    ];
  }

  /// The groups one after the other; a group without a title is the top of the menu.
  Widget _roleMenu(BuildContext context, admin.DrawerController controller, List<_MenuGroup> allGroups) {
    // An acting Sub Admin sees only the items its roles allow (DrawerController.actingMenuPermissions).
    final groups = [
      for (final group in allGroups)
        _MenuGroup(group.title, group.icon, group.entries.where((entry) => controller.canSeeKey(entry.key)).toList()),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        for (final group in groups)
          if (group.entries.isNotEmpty) ...[
            if (group.title.isNotEmpty) _buyerSectionHeader(context, group.title, group.icon),
            _buyerCardGroup(
              context,
              children: [
                for (int i = 0; i < group.entries.length; i++) ...[
                  if (i > 0) _buyerDivider(context),
                  _buyerMenuItem(
                    context: context,
                    key: group.entries[i].key,
                    title: group.entries[i].title,
                    icon: group.entries[i].icon,
                    iconColor: group.entries[i].color,
                    iconBgColor: group.entries[i].background,
                    onTap: group.entries[i].onTap,
                  ),
                ],
              ],
            ),
          ],
      ],
    );
  }

  Widget _buildBuyerMenu(BuildContext context, admin.DrawerController controller) {
    return _roleMenu(context, controller, [
      _MenuGroup('', Icons.home_outlined, [
        _dashboardEntry(),
        _analyticsEntry('my_analytics'),
        _MenuEntry('categories', 'My Categories', Icons.category_outlined, const Color(0xFF0891B2),
            const Color(0xFFECFEFF), () => Get.to(() => const CategoryPageView())),
        _notificationsEntry(AppRoutes.sellerNotifications),
        _kycEntry(),
        _MenuEntry('registered_company', 'Registered Company', Icons.apartment_rounded, const Color(0xFF4F46E5),
            const Color(0xFFEEF2FF), () => Get.to(() => const SellerCompanyView())),
      ]),
      _MenuGroup('OFFER', Icons.storefront_outlined, [
        _MenuEntry('offers', 'Seller Products', Icons.local_offer_outlined, const Color(0xFFEA580C),
            const Color(0xFFFFF7ED), () => Get.to(() => const BuyerOffersView(initialIndex: 0))),
        _MenuEntry('my_interests', 'My Interests', Icons.favorite_border_rounded, const Color(0xFFE11D48),
            const Color(0xFFFFF1F2), () => Get.to(() => const BuyerMyInterestsView())),
        _MenuEntry(
          'buyer_requirements',
          'My Requirements',
          Icons.assignment_outlined,
          const Color(0xFF4F46E5),
          const Color(0xFFEEF2FF),
          () => Get.to(() => const BuyerRequestManagementView(mode: BuyerRequestMode.requirements, wrapInScaffold: true)),
        ),
        _MenuEntry('today_offers', "Today's Offers", Icons.today_outlined, const Color(0xFFD97706),
            const Color(0xFFFEF3C7), () => Get.to(() => const BuyerTodayOffersView())),
      ]),
      _MenuGroup('BRANCHES', Icons.store_mall_directory_outlined, [
        _branchesEntry(() => Get.to(() => const BuyerBranchView())),
      ]),
      _MenuGroup('DEALS', Icons.handshake_outlined, [
        _MenuEntry('deals', 'Contracts', Icons.handshake_outlined, const Color(0xFF059669), const Color(0xFFECFDF5),
            () => Get.to(() => const ContractsScreen())),
        _MenuEntry('consignments', 'Consignment Management', Icons.inventory_2_outlined, const Color(0xFF0D9488),
            const Color(0xFFF0FDFA), () => Get.to(() => const BuyerConsignmentView())),
        _MenuEntry('delivery_challans', 'Delivery Challans', Icons.local_shipping_outlined, const Color(0xFF2563EB),
            const Color(0xFFEFF6FF), () => Get.to(() => const BuyerDeliveryChallanView())),
      ]),
      _MenuGroup('SETTINGS', Icons.tune_rounded, _settingsEntries(context, controller, switchTo: 'seller')),
    ]);
  }

  Widget _buildSellerMenu(BuildContext context, admin.DrawerController controller) {
    return _roleMenu(context, controller, [
      _MenuGroup('', Icons.home_outlined, [
        _dashboardEntry(),
        _analyticsEntry('analytics'),
        _notificationsEntry(AppRoutes.sellerNotifications),
        _kycEntry(),
        _MenuEntry('company', 'Registered Company', Icons.apartment_rounded, const Color(0xFF4F46E5),
            const Color(0xFFEEF2FF), () => Get.to(() => const SellerCompanyView())),
      ]),
      _MenuGroup('MASTERS', Icons.layers_outlined, [
        _MenuEntry('categories', 'Category Master', Icons.category_outlined, const Color(0xFF0891B2),
            const Color(0xFFECFEFF), () => Get.toNamed(AppRoutes.sellerCategory)),
        _MenuEntry('masters', 'Brand & Tag Master', Icons.bookmarks_outlined, const Color(0xFFDB2777),
            const Color(0xFFFDF2F8), () => Get.to(() => const SellerMasterManagementView())),
      ]),
      _MenuGroup('OFFER', Icons.storefront_outlined, [
        _MenuEntry('create_offer', 'Create Offer', Icons.add_circle_outline_rounded, const Color(0xFFEA580C),
            const Color(0xFFFFF7ED), () {
          if (!Get.isRegistered<SellerProductController>()) {
            Get.put(SellerProductController());
          }
          Get.to(() => const AddProductView());
        }),
        _MenuEntry('products', 'My Products', Icons.inventory_2_outlined, const Color(0xFF2563EB),
            const Color(0xFFEFF6FF), () => Get.to(() => const SellerProductView())),
        _MenuEntry('buyer_requirements', 'Buyer Requirements', Icons.request_quote_outlined, const Color(0xFF7C3AED),
            const Color(0xFFF5F3FF), () => Get.to(() => const SellerRfqListView())),
      ]),
      _MenuGroup('BRANCHES', Icons.store_mall_directory_outlined, [
        _branchesEntry(() => Get.to(() => const SellerBranchesView())),
      ]),
      _MenuGroup('DEALS', Icons.handshake_outlined, [
        _MenuEntry('contracts', 'Contracts', Icons.handshake_outlined, const Color(0xFFD97706), const Color(0xFFFEF3C7),
            () => Get.to(() => const SellerContractsView())),
        _MenuEntry('consignments', 'Consignment Management', Icons.inventory_outlined, const Color(0xFF0284C7),
            const Color(0xFFE0F2FE), () => Get.to(() => const SellerConsignmentsView())),
        _MenuEntry('delivery_challans', 'Delivery Challans', Icons.local_shipping_outlined, const Color(0xFF059669),
            const Color(0xFFECFDF5), () => Get.to(() => const SellerDeliveryChallanView())),
      ]),
      _MenuGroup('SETTINGS', Icons.tune_rounded, _settingsEntries(context, controller, switchTo: 'buyer')),
    ]);
  }

  Widget _buildTransporterMenu(BuildContext context, admin.DrawerController controller) {
    return _roleMenu(context, controller, [
      _MenuGroup('', Icons.home_outlined, [
        _dashboardEntry(),
        _analyticsEntry('my_analytics'),
        _notificationsEntry(AppRoutes.transporterNotifications),
        _kycEntry(),
        _MenuEntry('company', 'Registered Company', Icons.apartment_rounded, const Color(0xFF4F46E5),
            const Color(0xFFEEF2FF), () => Get.toNamed(AppRoutes.transporterCompany)),
      ]),
      _MenuGroup('MASTERS', Icons.layers_outlined, [
        _MenuEntry('drivers', 'Registered Drivers', Icons.badge_outlined, const Color(0xFF0891B2),
            const Color(0xFFECFEFF), () => Get.toNamed(AppRoutes.transporterDrivers)),
        _MenuEntry('vehicles', 'Registered Vehicles', Icons.directions_bus_outlined, const Color(0xFF2563EB),
            const Color(0xFFEFF6FF), () => Get.toNamed(AppRoutes.transporterVehicles)),
      ]),
      _MenuGroup('BRANCHES', Icons.store_mall_directory_outlined, [
        _branchesEntry(() => Get.to(() => const SellerBranchesView())),
      ]),
      _MenuGroup('SHIPMENT', Icons.local_shipping_outlined, [
        _MenuEntry('shipment_offers', 'Active Shipment Offers', Icons.local_shipping_outlined, const Color(0xFFEA580C),
            const Color(0xFFFFF7ED), () => Get.to(() => const TransporterBiddingView())),
        _MenuEntry('my_deals', 'My Deals', Icons.assignment_turned_in_outlined, const Color(0xFF059669),
            const Color(0xFFECFDF5), () => Get.to(() => const TransporterBiddingView(initialTab: 1))),
      ]),
      _MenuGroup('SETTINGS', Icons.tune_rounded, _settingsEntries(context, controller)),
    ]);
  }

  Future<void> _logout() async {
    final theme = Get.theme;
    final isDark = theme.brightness == Brightness.dark;
    Get.dialog(
      Dialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide.none,
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFFEF4444),
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Log Out".tr,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Are you sure you want to log out of your account?".tr,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  height: 1.4,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Get.back(),
                      style: TextButton.styleFrom(
                        backgroundColor: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFF1F5F9),
                        foregroundColor:
                            isDark ? Colors.white : const Color(0xFF0F172A),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          "Stay Logged In".tr,
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Get.back();
                        await AppPreferences.logout();
                        if (Get.isRegistered<RealtimeNotificationService>()) {
                          RealtimeNotificationService.to.clearOnLogout();
                        }
                        Get.offAllNamed(AppRoutes.login);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF4D3D),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Text(
                        "Log Out".tr,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── SELLER MENU ────────────────────────────────────────────────────────────
  /// Back to the role's dashboard tab from anywhere in the app.
  static void _goToDashboard() {
    if (Get.isRegistered<BottomNavController>()) {
      Get.find<BottomNavController>().changeIndex(0);
      Get.until((route) => route.settings.name == AppRoutes.mainNav || route.isFirst);
    } else {
      Get.offAllNamed(AppRoutes.mainNav);
    }
  }

  /// Closes a page's own Scaffold drawer, or pops the app-wide drawer route
  /// (AppShell.openDrawer).
  static void _closeDrawer(BuildContext context) {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.isDrawerOpen) {
      scaffold.closeDrawer();
    } else {
      Navigator.maybeOf(context)?.maybePop();
    }
  }

  // ── BUYER REDESIGNED HELPERS ───────────────────────────────────────────────
  Widget _buyerCardGroup(BuildContext context,
      {required List<Widget> children}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buyerSectionHeader(
      BuildContext context, String text, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 6, top: 12),
      child: Row(
        children: [
          Icon(
            icon,
            size: 13,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text.tr,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w800,
                color:
                    isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buyerDivider(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Divider(
      height: 1,
      thickness: 0.8,
      indent: 58,
      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
    );
  }

  Widget _buyerMenuItem({
    required BuildContext context,
    required String key,
    required String title,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required VoidCallback onTap,
    Widget? trailingBadge,
  }) {
    // KYC pending: business sections are locked (Dashboard, Company, Branches stay open).
    final locked = KycLock.locks(key);
    final active = activeKey == key ||
        (activeKey == 'deals' && (key == 'deals' || key == 'contracts')) ||
        (activeKey == 'buyer_offers' &&
            (key == 'deals' || key == 'offers' || key == 'today_offers'));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: active
          ? (isDark
              ? AppTheme.secondaryOrange.withValues(alpha: 0.18)
              : const Color(0xFFFFF7ED))
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          if (locked) {
            KycLock.explain(context);
            return;
          }
          _closeDrawer(context);
          onTap();
        },
        splashColor: AppTheme.secondaryOrange.withValues(alpha: 0.12),
        highlightColor: AppTheme.secondaryOrange.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              if (active)
                Container(
                  width: 3.5,
                  height: 22,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryOrange,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: active
                      ? AppTheme.secondaryOrange.withValues(alpha: 0.15)
                      : (isDark
                          ? iconBgColor.withValues(alpha: 0.15)
                          : iconBgColor),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: active ? AppTheme.secondaryOrange : iconColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title.tr,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                    color: active
                        ? AppTheme.secondaryOrange
                        : (isDark
                            ? const Color(0xFFF1F5F9)
                            : const Color(0xFF1E293B)),
                  ),
                ),
              ),
              if (trailingBadge != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: trailingBadge,
                ),
              if (locked)
                const Icon(Icons.lock_outline_rounded, size: 18, color: Color(0xFFB45309)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Drawer / settings "Switch panel" action for Buyer & Seller accounts.
Future<void> switchPanelFromMenu(String panel) async {
  try {
    await PanelService.activate(panel);
  } catch (error) {
    AppSnackbar.showError(message: error.toString().replaceFirst('Exception: ', ''));
  }
}

/// One line of a role menu.
class _MenuEntry {
  const _MenuEntry(this.key, this.title, this.icon, this.color, this.background, this.onTap);

  final String key; // the same key the KYC lock and the active highlight read
  final String title;
  final IconData icon;
  final Color color;
  final Color background;
  final VoidCallback onTap;
}

/// A titled group of a role menu ('' = the top of the menu, without a title).
class _MenuGroup {
  const _MenuGroup(this.title, this.icon, this.entries);

  final String title;
  final IconData icon;
  final List<_MenuEntry> entries;
}
