import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/widgets/dashboard_period_bar.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../../../../theme/glass_widgets.dart';
import '../../../../widgets/hero_header.dart';
import '../controller/buyer_dashboard_controller.dart';
import '../../../profile/controller/profile_controller.dart';
import '../../../category/model/category_model.dart';
import '../../../category/view/category_page.dart';
import '../../orders/view/buyer_orders_view.dart';
import '../../offers/view/buyer_offers_view.dart';
import '../../offers/view/buyer_my_interests_view.dart';
// import '../../delivery_challan/view/buyer_delivery_challan_view.dart';
// import '../../consignment/view/buyer_consignment_view.dart';
import '../../../contracts/view/contract_view.dart';
// import '../../../seller/company/view/seller_company_view.dart';
import '../../../seller/notifications/view/seller_notification_view.dart';
import '../../../../services/realtime_notification_service.dart';
import 'buyer_dashboard_analytics.dart';
import '../../../../widgets/app_shell.dart';
import '../../offers/model/buyer_offer_model.dart';
import '../../offers/view/add_buyer_offer_view.dart';
import '../../offers/view/buyer_offer_details_view.dart';
import '../../../products/view/product_detail.dart';
import 'package:daalsetu/widgets/account_status_card.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import 'package:daalsetu/widgets/dashboard_today.dart';
import 'package:daalsetu/widgets/dashboard_identity.dart';
import 'package:daalsetu/widgets/app_tour_overlay.dart';
import 'package:daalsetu/widgets/language_picker_sheet.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/modules/nav_bar/view/nav_page.dart';

class BuyerDashboardView extends StatelessWidget {
  BuyerDashboardView({super.key});

  final BuyerDashboardController controller = Get.put(
    BuyerDashboardController(),
  );
  final ProfileController profileController = Get.put(ProfileController());

  static final GlobalKey _menuKey = GlobalKey();
  static final GlobalKey _addReqFabKey = GlobalKey();
  static final GlobalKey _todayBoardKey = GlobalKey();
  static final GlobalKey _categoriesSectionKey = GlobalKey();
  static final GlobalKey _businessSummaryKey = GlobalKey();
  static final GlobalKey _analyticsSectionKey = GlobalKey();
  static final GlobalKey _recentReqsKey = GlobalKey();
  static final GlobalKey _recentOrdersKey = GlobalKey();
  static int _lastTourSessionVersion = -1;

  static void resetTourSession() {
    _lastTourSessionVersion = -1;
  }

  void _maybeStartTour(BuildContext context) {
    if (_lastTourSessionVersion == AppPreferences.sessionVersion) return;
    _lastTourSessionVersion = AppPreferences.sessionVersion;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!context.mounted) return;
      final done = await AppPreferences.isBuyerTourCompleted();
      if (done || !context.mounted) return;
      await AppTourController.promptAndStart(
        context: context,
        steps: [
          AppTourStep(
            targetKey: _menuKey,
            titleKey: 'Side Menu',
            descriptionKey:
                'Open the menu anytime to access My Categories, Contracts, Consignments, Analytics, and Language Settings.',
            borderRadius: 12,
          ),
          AppTourStep(
            targetKey: _addReqFabKey,
            titleKey: 'Post a Requirement',
            descriptionKey:
                'Tap here to post your commodity requirement and receive quotes from verified sellers.',
            borderRadius: 28,
          ),
          AppTourStep(
            targetKey: _todayBoardKey,
            titleKey: "Today's To-Do Board",
            descriptionKey:
                'Track pending offer replies, quotes on your requirements, and goods waiting to be confirmed.',
          ),
          AppTourStep(
            targetKey: _businessSummaryKey,
            titleKey: 'Business Summary',
            descriptionKey:
                'Monitor your spend, active orders, contracts, and filter by any date range.',
          ),
          AppTourStep(
            targetKey: _categoriesSectionKey,
            titleKey: 'Shop by Category',
            descriptionKey:
                'Browse commodities by category and tap any item to view live seller lots.',
          ),
          AppTourStep(
            targetKey: _analyticsSectionKey,
            titleKey: 'Buyer Analytics',
            descriptionKey:
                'Track your spend trends, top suppliers, and order/transport status at a glance.',
          ),
          AppTourStep(
            targetKey: _recentReqsKey,
            titleKey: 'Recent Requirements & Negotiations',
            descriptionKey:
                'View your latest posted requirements and ongoing price negotiations.',
          ),
          AppTourStep(
            targetKey: _recentOrdersKey,
            titleKey: 'Recent Deals & Orders',
            descriptionKey:
                'Check your confirmed deals and recent purchase orders.',
          ),
          AppTourStep(
            targetKey: GlassNavBar.buyerTabKeys[0],
            titleKey: 'Dashboard Tab',
            descriptionKey:
                'Your home screen with today’s to-do board, categories, KPIs, and analytics.',
            borderRadius: 14,
          ),
          AppTourStep(
            targetKey: GlassNavBar.buyerTabKeys[1],
            titleKey: 'Products Tab',
            descriptionKey:
                'Explore live seller offers, manage your interests, and post new requirements.',
            borderRadius: 14,
          ),
          AppTourStep(
            targetKey: GlassNavBar.buyerTabKeys[2],
            titleKey: 'Challan Tab',
            descriptionKey:
                'View delivery challans, truck details, and confirm goods received.',
            borderRadius: 14,
          ),
          AppTourStep(
            targetKey: GlassNavBar.buyerTabKeys[3],
            titleKey: 'Branch Tab',
            descriptionKey:
                'Manage your primary and additional branches or request access to a new branch.',
            borderRadius: 14,
          ),
        ],
        onCompleteOrSkip: () => AppPreferences.setBuyerTourCompleted(true),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84),
        child: FloatingActionButton.extended(
          key: _addReqFabKey,
          heroTag: 'buyer_dashboard_add_requirement_fab',
          onPressed: () => Get.to(() => const AddBuyerOfferScreen()),
          icon: const Icon(IconlyLight.plus, color: Colors.white, size: 18),
          label: Text(
            "Add Requirement".tr,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          backgroundColor: theme.colorScheme.primary,
          elevation: 4,
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.isError.value) {
          return RefreshIndicator(
            onRefresh: controller.fetchDashboardData,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                SizedBox(height: MediaQuery.sizeOf(context).height * .2),
                Icon(
                  Icons.cloud_off_outlined,
                  size: 52,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Dashboard could not be loaded'.tr,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  controller.errorMessage.value,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                Center(
                  child: FilledButton.icon(
                    onPressed: controller.fetchDashboardData,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text('Try Again'.tr),
                  ),
                ),
              ],
            ),
          );
        }

        final data = controller.dashboardData.value;
        if (data == null) {
          return Center(child: Text("No Data Found".tr));
        }

        _maybeStartTour(context);

        return RefreshIndicator(
          onRefresh: () => Future.wait([
            controller.fetchDashboardData(),
            DashboardTodayController.reload('buyer'),
            KycStatusGate.refreshAccount(),
          ]),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroHeader(context),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // KYC / company / branch message: inside the dashboard, under the header.
                      const AccountStatusCard(),
                      _buildBannerSlider(context, data.recentRfqs),
                      const SizedBox(height: 12),
                      const DashboardQuickActions(role: 'buyer'),
                      const SizedBox(height: 10),
                      Container(
                        key: _todayBoardKey,
                        child: const DashboardTodayBoard(role: 'buyer'),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        key: _categoriesSectionKey,
                        child: _buildSectionHeader(
                          context,
                          "Shop by Category".tr,
                          "View All".tr,
                          onTap: () {
                            Get.to(() => CategoryPageView());
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildCategoriesList(context, controller.categories),
                      const SizedBox(height: 18),
                      Text(
                        "Business summary".tr,
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DashboardPeriodBar(
                        key: _businessSummaryKey,
                        margin: EdgeInsets.zero,
                        onChanged: () => controller.fetchDashboardData(),
                      ),
                      const SizedBox(height: 16),
                      _buildKPIGrid(context, data.kpis),
                      const SizedBox(height: 20),
                      Obx(
                        () => Container(
                          key: _analyticsSectionKey,
                          child: BuyerDashboardAnalytics(
                            charts: data.charts,
                            transportTracking: data.transportTracking,
                            selectedRange: controller.selectedRange.value,
                            isRangeLoading: controller.isRangeLoading.value,
                            onRangeChanged: controller.setRange,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        key: _recentReqsKey,
                        child: _buildSectionHeader(
                          context,
                          "Recent Requirements & Negotiations".tr,
                          "View All".tr,
                          onTap: () {
                            Get.to(() => const BuyerOffersView(initialIndex: 2));
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildRecentRequirementsList(context, data.recentRfqs),
                      const SizedBox(height: 16),
                      Container(
                        key: _recentOrdersKey,
                        child: _buildSectionHeader(
                          context,
                          "Recent Deals & Orders".tr,
                          "View All".tr,
                          onTap: () {
                            Get.to(() => const BuyerOrdersView());
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildRecentOrdersList(context, data.recentOrders),
                      const SizedBox(height: 115),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildHeroHeader(BuildContext context) {
    return Obx(() {
      final profile = profileController.profile.value;
      final fullName = profile == null
          ? ''
          : '${profile.firstName} ${profile.lastName}'.trim();
      final branch = approvedBranch();
      final branchText = branchLine(branch.name, branch.code);
      final count = Get.isRegistered<RealtimeNotificationService>()
          ? RealtimeNotificationService.to.unreadCount.value
          : 0;

      return HeroHeader(
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBarLeading(key: _menuKey),
            const SizedBox(width: 48),
          ],
        ),
        centerTitle: true,
        titleWidget: Center(
          child: SizedBox(
            width: 120,
            height: 32,
            child: Image.asset(
              'assets/images/app_name.png',
              fit: BoxFit.contain,
              color: Colors.white,
            ),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(
                Icons.translate_rounded,
                size: 22,
                color: Colors.white,
              ),
              tooltip: 'App Language'.tr,
              onPressed: () => showLanguagePickerSheet(context),
            ),
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(
                    IconlyLight.notification,
                    size: 26,
                    color: Colors.white,
                  ),
                  onPressed: () => Get.to(() => const SellerNotificationView()),
                ),
                if (count > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.all(Radius.circular(10)),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        bottom: DashboardIdentity(
          name: fullName.isEmpty ? 'Buyer'.tr : fullName,
          details: profile == null
              ? ''
              : (branchText.isEmpty ? 'No branch assigned' : branchText),
        ),
      );
    });
  }

  @visibleForTesting
  Widget buildBannerSlider(BuildContext context, List<dynamic> rfqs) =>
      _buildBannerSlider(context, rfqs);

  Widget _buildBannerSlider(BuildContext context, List<dynamic> rfqs) {
    return Obx(() {
      // Re-check expiry on every build: a deal can expire while the dashboard is open.
      final activeList =
          (controller.activeOffers.isNotEmpty
                  ? controller.activeOffers.toList()
                  : BuyerDashboardController.filterValidOffers(rfqs))
              .where((offer) => !offer.hasExpired)
              .toList();

      return BuyerOffersCarouselSlider(
        offers: activeList,
        onPostRequirementTap: () => Get.to(() => const AddBuyerOfferScreen()),
        onViewAllOffersTap: () =>
            Get.to(() => const BuyerOffersView(initialIndex: 0)),
      );
    });
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    String action, {
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onTap,
          child: Text(
            action,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptySectionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: const Color(0xFFE65100).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: const Color(0xFFE65100)),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFE65100),
                side: const BorderSide(color: Color(0xFFE65100), width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _categoryAssetFor(String categoryName) {
    final name = categoryName.toLowerCase();
    if (name.contains('chana')) return 'assets/images/cat_chana_dal.jpg';
    if (name.contains('masoor')) return 'assets/images/cat_masoor_dal.jpg';
    if (name.contains('moong') || name.contains('mung')) {
      return 'assets/images/cat_moong_dal.jpg';
    }
    if (name.contains('toor') ||
        name.contains('arhar') ||
        name.contains('tuar')) {
      return 'assets/images/cat_toor_dal.jpg';
    }
    if (name.contains('urad')) return 'assets/images/cat_urad_dal.jpg';
    return 'assets/images/cat_default_dal.jpg';
  }

  @visibleForTesting
  Widget buildCategoriesList(BuildContext context) => _buildCategoriesList(context, controller.categories);

  Widget _buildCategoriesList(
    BuildContext context,
    List<CategoryModel> categories,
  ) {
    if (categories.isEmpty) {
      if (!controller.categoriesLoaded.value) {
        return const Center(child: CircularProgressIndicator());
      }
      return _buildEmptySectionCard(
        context: context,
        icon: Icons.category_outlined,
        title: "No categories assigned yet".tr,
        subtitle: "Request commodities from admin to browse available lots.".tr,
        actionLabel: "View All Categories".tr,
        onAction: () => Get.to(() => CategoryPageView()),
      );
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final displayCategories = categories.take(6).toList();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: displayCategories.map((cat) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              key: Key('shop-category-${cat.id}'),
              borderRadius: BorderRadius.circular(18),
              onTap: () => Get.to(() => BuyerCategoryOffersView(category: cat)),
              child: SizedBox(
                width: 78,
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.25 : 0.05,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          _categoryAssetFor(cat.categoryName),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
                      cat.categoryName,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    )),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @visibleForTesting
  Widget buildKPIGrid(BuildContext context, Map<String, dynamic> kpis) =>
      _buildKPIGrid(context, kpis);

  Widget _buildKPIGrid(BuildContext context, Map<String, dynamic> kpis) {
    // 1. SPENT (MTD)
    String spentVal =
        kpis['spent_mtd']?.toString() ??
        kpis['spent']?.toString() ??
        kpis['total_spent']?.toString() ??
        "0.00";
    if (!spentVal.startsWith("₹") && spentVal.isNotEmpty) {
      spentVal = "₹$spentVal";
    }
    String spentDelta =
        kpis['spent_delta']?.toString() ??
        kpis['spent_change']?.toString() ??
        "—";
    if (!spentDelta.contains("↑") &&
        !spentDelta.contains("↓") &&
        spentDelta.isNotEmpty) {
      spentDelta = "↑ $spentDelta";
    }

    // 2. ACTIVE ORDERS
    String activeOrders =
        kpis['active_orders']?.toString() ?? kpis['orders']?.toString() ?? "0";
    String openReq =
        kpis['open_rfq']?.toString() ??
        kpis['open_requirements']?.toString() ??
        kpis['active_requirements']?.toString() ??
        "0";

    // 3. ACTIVE CONTRACTS
    String activeContracts =
        kpis['active_contracts']?.toString() ??
        kpis['contracts']?.toString() ??
        kpis['total_contracts']?.toString() ??
        "0";
    String signedThisMonth =
        kpis['signed_this_month']?.toString() ??
        kpis['contracts_signed_mtd']?.toString() ??
        kpis['signed_contracts']?.toString() ??
        "0";

    // 4. IN TRANSIT
    String inTransit =
        kpis['in_transit']?.toString() ??
        kpis['transport_active']?.toString() ??
        kpis['active_transports']?.toString() ??
        "0";
    String avgEta =
        kpis['avg_eta']?.toString() ?? kpis['eta']?.toString() ?? "—";

    final topSupplier = kpis['top_supplier']?.toString() ?? '—';
    final supplierShare = kpis['top_supplier_share']?.toString() ?? '—';
    final rawAvgPrice =
        kpis['avg_price'] ??
        kpis['avg_purchase_price'] ??
        kpis['average_purchase_price'] ??
        kpis['average_price'];
    String averagePrice = '₹0.00';
    if (rawAvgPrice != null) {
      final s = rawAvgPrice.toString().trim();
      if (s.isNotEmpty && s != 'null') {
        if (s.startsWith('₹') || s.toLowerCase().contains('/qtl')) {
          averagePrice = s;
        } else {
          final numVal = double.tryParse(s.replaceAll(RegExp(r'[^\d.]'), ''));
          if (numVal != null) {
            averagePrice = '₹${numVal.toStringAsFixed(2)}/qtl';
          } else {
            averagePrice = '₹$s/qtl';
          }
        }
      }
    }
    final rawDelta =
        kpis['avg_price_delta'] ??
        kpis['avg_purchase_price_delta'] ??
        kpis['vs_last_month'] ??
        '—';
    final rawDeltaStr = rawDelta.toString().trim();
    final averagePriceDelta =
        rawDeltaStr.toLowerCase().startsWith('vs last month')
        ? rawDeltaStr
        : '${'Vs last month: '.tr}$rawDeltaStr';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildKPICard(
                context,
                title: "SPENT (MTD)".tr,
                value: spentVal,
                subtitle: spentDelta,
                icon: Icons.currency_rupee_rounded,
                isTrend: true,
                onTap: () => Get.to(() => const ContractsScreen()),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildKPICard(
                context,
                title: "ACTIVE ORDERS".tr,
                value: activeOrders,
                subtitle: "${'Open Requirements: '.tr}$openReq",
                icon: IconlyBold.buy,
                // Active Orders counts the interests that are not a deal yet.
                onTap: () =>
                    Get.to(() => const BuyerMyInterestsView(openOnly: true)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _buildKPICard(
                context,
                title: "ACTIVE CONTRACTS".tr,
                value: activeContracts,
                subtitle: "${'Signed this month: '.tr}$signedThisMonth",
                icon: IconlyBold.document,
                onTap: () => Get.to(() => const ContractsScreen()),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildKPICard(
                context,
                title: "IN TRANSIT".tr,
                value: inTransit,
                subtitle: "${'Avg ETA: '.tr}$avgEta",
                icon: Icons.local_shipping_rounded,
                onTap: () => Get.to(
                  () => const ContractsScreen(initialFilter: 'In Transit'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _buildKPICard(
                context,
                title: "TOP SUPPLIER (MTD)".tr,
                value: topSupplier,
                subtitle: supplierShare,
                icon: Icons.storefront_outlined,
                onTap: () =>
                    Get.to(() => const BuyerOffersView(initialIndex: 0)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _buildKPICard(
                context,
                title: "AVG PURCHASE PRICE".tr,
                value: averagePrice,
                subtitle: averagePriceDelta,
                icon: Icons.currency_rupee_rounded,
                onTap: () =>
                    Get.to(() => const BuyerOffersView(initialIndex: 0)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKPICard(
    BuildContext context, {
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    bool isTrend = false,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Distinct vibrant color accents for each metric
    Color iconColor;
    Color iconBg;
    if (title.contains("SPENT")) {
      iconColor = const Color(0xFF059669); // Emerald Green
      iconBg = isDark
          ? const Color(0xFF064E3B).withValues(alpha: 0.4)
          : const Color(0xFFECFDF5);
    } else if (title.contains("ACTIVE ORDERS") ||
        title.contains("REQUIREMENT")) {
      iconColor = const Color(0xFFEA580C); // Warm Orange
      iconBg = isDark
          ? const Color(0xFF7C2D12).withValues(alpha: 0.4)
          : const Color(0xFFFFF7ED);
    } else if (title.contains("CONTRACT")) {
      iconColor = const Color(0xFF2563EB); // Royal Blue
      iconBg = isDark
          ? const Color(0xFF1E3A8A).withValues(alpha: 0.4)
          : const Color(0xFFEFF6FF);
    } else if (title.contains("TRANSIT")) {
      iconColor = const Color(0xFF7C3AED); // Purple
      iconBg = isDark
          ? const Color(0xFF4C1D95).withValues(alpha: 0.4)
          : const Color(0xFFFAF5FF);
    } else if (title.contains("PAYMENT") ||
        title.contains("COMPLAINT") ||
        title.contains("ISSUE")) {
      iconColor = const Color(0xFFDC2626); // Red
      iconBg = isDark
          ? const Color(0xFF7F1D1D).withValues(alpha: 0.4)
          : const Color(0xFFFEF2F2);
    } else {
      iconColor = const Color(0xFFD97706); // Amber
      iconBg = isDark
          ? const Color(0xFF78350F).withValues(alpha: 0.4)
          : const Color(0xFFFFFBEB);
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? const Color(0xFF2C394F) : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 19),
                ),
                if (onTap != null)
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: const Color(0xFF94A3B8),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: const Color(0xFF64748B),
              ),
            )),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
              AppTranslations.localizeDigits(value),
              style: GoogleFonts.poppins(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF0A0F1D),
              ),
            )),
            const SizedBox(height: 4),
            if (isTrend && subtitle.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF064E3B).withValues(alpha: 0.4)
                      : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.trending_up_rounded,
                      size: 13,
                      color: isDark
                          ? const Color(0xFF34D399)
                          : const Color(0xFF059669),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        AppTranslations.localizeDigits(subtitle),
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFF34D399)
                              : const Color(0xFF059669),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
                AppTranslations.localizeDigits(subtitle),
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                ),
              )),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentRequirementsList(
    BuildContext context,
    List<dynamic> requirements,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (requirements.isEmpty) {
      return _buildEmptySectionCard(
        context: context,
        icon: IconlyLight.swap,
        title: "No active requirements or negotiations".tr,
        subtitle:
            "Post a buy requirement to receive quotes from verified sellers.".tr,
        actionLabel: "Post Requirement".tr,
        onAction: () => Get.to(() => const AddBuyerOfferScreen()),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: requirements.length > 5 ? 5 : requirements.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final item = requirements[index] is Map
            ? Map<String, dynamic>.from(requirements[index] as Map)
            : <String, dynamic>{};

        // Reference ID (e.g., #INT-20261017-1686, #RFQ-20261016-7770)
        final trackingId =
            (item['reference_id'] ??
                    item['tracking_id'] ??
                    item['rfq_id'] ??
                    item['interest_id'] ??
                    item['code'] ??
                    item['id'] ??
                    '')
                .toString()
                .trim();
        final formattedTrackingId = trackingId.isNotEmpty
            ? (trackingId.startsWith('#') ? trackingId : '#$trackingId')
            : '';

        // Product / Item name
        final itemTitle =
            (item['title'] ??
                    item['commodity'] ??
                    item['product'] ??
                    item['name'] ??
                    'Requirement')
                .toString()
                .trim();

        // Quantity
        final rawQty = (item['quantity'] ?? item['qty'] ?? '')
            .toString()
            .trim();
        final qtyStr = rawQty.isNotEmpty
            ? (rawQty.toLowerCase().contains('qtl') ? rawQty : '$rawQty qtl')
            : '';

        // Assemble Header: e.g. "#INT-20261017-1686 • teat • 50.000 qtl"
        final headerParts = [
          if (formattedTrackingId.isNotEmpty) formattedTrackingId,
          if (itemTitle.isNotEmpty) itemTitle,
          if (qtyStr.isNotEmpty) qtyStr,
        ];
        final headerTitle = headerParts.isNotEmpty
            ? headerParts.join(' • ')
            : itemTitle;

        // Best quote
        final rawPrice =
            (item['best_quote'] ??
                    item['price'] ??
                    item['rate'] ??
                    item['target_price'] ??
                    '')
                .toString()
                .trim();
        String quoteStr = '';
        if (rawPrice.isNotEmpty && rawPrice != '-' && rawPrice != '0') {
          if (rawPrice.startsWith('₹') ||
              rawPrice.toLowerCase().contains('/qtl')) {
            quoteStr = rawPrice;
          } else {
            final numVal = double.tryParse(
              rawPrice.replaceAll(RegExp(r'[^\d.]'), ''),
            );
            if (numVal != null) {
              quoteStr =
                  '₹${numVal == numVal.roundToDouble() ? numVal.toInt().toString() : numVal.toStringAsFixed(1)}/qtl';
            } else {
              quoteStr = '₹$rawPrice/qtl';
            }
          }
        }

        // Seller
        final sellerVal =
            (item['seller_name'] ??
                    item['seller'] ??
                    item['seller_id'] ??
                    'Broadcast')
                .toString()
                .trim();
        final sellerStr = sellerVal.isNotEmpty ? sellerVal : 'Broadcast';

        // Sub-details string
        final subParts = [
          if (quoteStr.isNotEmpty) 'Best quote: $quoteStr',
          'Seller: $sellerStr',
        ];
        final subDetails = subParts.join(' • ');

        // Status & badge color
        final status = (item['status_label'] ?? item['status'] ?? 'Pending')
            .toString()
            .trim();
        final statusLower = status.toLowerCase();

        Color statusColor = const Color(0xFFEAB308); // Yellow/Amber Negotiation
        Color statusBg = const Color(0xFFFEF9C3);
        if (statusLower.contains('lock') ||
            statusLower.contains('deal locked')) {
          statusColor = const Color(0xFF8B5CF6); // Purple Deal Locked
          statusBg = const Color(0xFFEDE9FE);
        } else if (statusLower.contains('confirm') ||
            statusLower.contains('accepted') ||
            statusLower.contains('closed')) {
          statusColor = const Color(0xFF10B981); // Green Confirmed
          statusBg = const Color(0xFFD1FAE5);
        } else if (statusLower.contains('open')) {
          statusColor = const Color(0xFF06B6D4); // Cyan/Teal Open
          statusBg = const Color(0xFFCFFAFE);
        } else if (statusLower.contains('reject') ||
            statusLower.contains('cancel')) {
          statusColor = const Color(0xFFEF4444); // Red
          statusBg = const Color(0xFFFEE2E2);
        }

        // Timestamp with 'Updated' prefix formatted cleanly
        final rawUpdated =
            (item['updated_at'] ?? item['updated'] ?? item['date'] ?? '')
                .toString()
                .trim();
        String updatedText = '';
        if (rawUpdated.isNotEmpty) {
          final cleanUpdated = rawUpdated.replaceAll(
            RegExp(r'^Updated\s*', caseSensitive: false),
            '',
          );
          // If it is an ISO string like 2026-10-17T06:00:36.437967Z
          final parsedDate = DateTime.tryParse(cleanUpdated);
          if (parsedDate != null) {
            final months = [
              '',
              'Jan',
              'Feb',
              'Mar',
              'Apr',
              'May',
              'Jun',
              'Jul',
              'Aug',
              'Sep',
              'Oct',
              'Nov',
              'Dec',
            ];
            final monthStr = months[parsedDate.month];
            final hour = parsedDate.hour.toString().padLeft(2, '0');
            final minute = parsedDate.minute.toString().padLeft(2, '0');
            updatedText = 'Updated ${parsedDate.day} $monthStr, $hour:$minute';
          } else {
            updatedText = 'Updated $cleanUpdated';
          }
        }

        final rawId =
            item['id'] ??
            item['requirement_id'] ??
            item['rfq_id'] ??
            item['offer_id'];
        final reqId = rawId is int
            ? rawId
            : int.tryParse(rawId?.toString() ?? '');

        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (reqId != null) {
              Get.to(
                () => BuyerOfferDetailsView(
                  offerId: reqId,
                  preferBuyerRequirement: true,
                ),
              );
            } else {
              Get.to(() => const BuyerOffersView(initialIndex: 2));
            }
          },
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        headerTitle,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                    if (updatedText.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        updatedText,
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : Colors.grey.shade600,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  subDetails,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : Colors.grey.shade600,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.25),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        status,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecentOrdersList(BuildContext context, List<dynamic> orders) {
    if (orders.isEmpty) {
      return _buildEmptySectionCard(
        context: context,
        icon: IconlyLight.buy,
        title: "No recent orders".tr,
        subtitle:
            "Confirmed purchases and trade contracts will be listed here.".tr,
        actionLabel: "Browse Offers".tr,
        onAction: () => Get.to(() => const BuyerOffersView()),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: orders.length > 5 ? 5 : orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        final theme = Theme.of(context);

        String status = order['transport_status'] ?? 'Pending';
        Color statusColor = Colors.orange;
        if (status.toLowerCase().contains("transit")) {
          statusColor = Colors.blue;
        }
        if (status.toLowerCase().contains("completed") ||
            status.toLowerCase().contains("delivered")) {
          statusColor = Colors.green;
        }

        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.to(() => const BuyerOrdersView()),
          child: GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.amber[100],
                  child: Icon(
                    IconlyBold.bag,
                    color: Colors.amber[800],
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order['commodity']?.toString() ?? "Commodity",
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order['seller_name']?.toString() ??
                            order['brand']?.toString() ??
                            order['contract_number']?.toString() ??
                            'Confirmed Order',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            IconlyLight.bag,
                            size: 12,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              order['quantity']?.toString() ?? "-",
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Icon(
                            IconlyLight.calendar,
                            size: 12,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Today",
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "₹${order['value'] ?? '0'}",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "per Qtl",
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        status,
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class BuyerOffersCarouselSlider extends StatefulWidget {
  final List<BuyerOfferModel> offers;
  final VoidCallback? onPostRequirementTap;
  final VoidCallback? onViewAllOffersTap;

  const BuyerOffersCarouselSlider({
    super.key,
    required this.offers,
    this.onPostRequirementTap,
    this.onViewAllOffersTap,
  });

  @override
  State<BuyerOffersCarouselSlider> createState() =>
      _BuyerOffersCarouselSliderState();
}

class _BuyerOffersCarouselSliderState extends State<BuyerOffersCarouselSlider> {
  static const _autoSlideInterval = Duration(seconds: 4);

  late final PageController _pageController;
  int _currentPage = 0;
  Timer? _autoSlideTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startAutoSlide();
  }

  @override
  void didUpdateWidget(covariant BuyerOffersCarouselSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.offers.length != widget.offers.length) {
      // A refresh can shrink the list; never point past the last slide.
      if (_currentPage >= widget.offers.length) {
        _currentPage = 0;
        if (_pageController.hasClients) _pageController.jumpToPage(0);
      }
      _startAutoSlide();
    }
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoSlide() {
    _autoSlideTimer?.cancel();
    if (widget.offers.length < 2) return;
    _autoSlideTimer = Timer.periodic(_autoSlideInterval, (_) {
      if (!mounted || !_pageController.hasClients) return;
      if (MediaQuery.of(context).disableAnimations) return;
      final next = (_currentPage + 1) % widget.offers.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.offers.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary.withValues(alpha: 0.08),
              theme.colorScheme.primary.withValues(alpha: 0.18),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  IconlyBold.discount,
                  size: 13,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "ACTIVE REQUIREMENTS & DEALS".tr,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              "Looking for Bulk Supplies?".tr,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyLarge?.color,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              "Explore live offers or post your requirement to get quotes from verified sellers instantly.".tr,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
            const SizedBox(height: 10),
            // Both buttons share one row, equal width; labels shrink on very narrow phones.
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed:
                        widget.onPostRequirementTap ??
                        () => Get.to(() => const AddBuyerOfferScreen()),
                    icon: const Icon(IconlyLight.plus, size: 14),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        "Post Requirement".tr,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        widget.onViewAllOffersTap ??
                        () => Get.to(
                          () => const BuyerOffersView(initialIndex: 0),
                        ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      side: BorderSide(color: theme.colorScheme.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        "Browse Offers".tr,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (widget.offers.length == 1) {
      return SizedBox(
        height: 148,
        child: _buildOfferCard(context, widget.offers.first, 0, 1),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 124,
          // Pause auto-slide while the user is touching the carousel.
          child: Listener(
            onPointerDown: (_) => _autoSlideTimer?.cancel(),
            onPointerUp: (_) => _startAutoSlide(),
            onPointerCancel: (_) => _startAutoSlide(),
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.offers.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                return _buildOfferCard(
                  context,
                  widget.offers[index],
                  index,
                  widget.offers.length,
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.offers.length, (index) {
            final isCurrent = index == _currentPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: isCurrent ? 18 : 5,
              height: 5,
              decoration: BoxDecoration(
                color: isCurrent
                    ? theme.colorScheme.primary
                    : theme.colorScheme.primary.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildOfferCard(
    BuildContext context,
    BuyerOfferModel offer,
    int index,
    int totalCount,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String title = offer.displayTitle ?? offer.title ?? "Special Deal";
    if (title.contains("API-DOC")) {
      title = title.split(" ").skip(1).join(" ");
    }
    final price = (offer.displayPrice ?? offer.requestedAmount ?? '').trim();
    final qty = (offer.displayQuantity ?? offer.availableQuantity ?? '').trim();
    final isRfq = offer.isRfq;
    final badgeLabel = isRfq ? "ACTIVE REQUIREMENT" : "ACTIVE OFFER";
    final cardRadius = BorderRadius.circular(18);

    void navigateToDetails() {
      if (isRfq) {
        // The banner shows the buyer's live requirement/interest: open Offers on
        // "My Interests" (tab 1), not "My Requirements".
        Get.to(() => const BuyerOffersView(initialIndex: 1));
      } else {
        final pId = offer.productId ?? offer.id;
        if (pId != null) {
          Get.to(
            () => ProductDetailScreen(
              productId: pId,
              onSubmitOffer: buyerSubmitOfferCallback(offer),
              isOfferSubmitted: buyerOfferSubmittedCheck(offer),
            ),
          );
        } else if (offer.id != null) {
          Get.to(() => BuyerOfferDetailsView(offerId: offer.id!));
        } else {
          Get.to(() => const BuyerOffersView(initialIndex: 0));
        }
      }
    }

    return SizedBox(
      height: 100,
      child: Material(
        color: Colors.transparent,
        borderRadius: cardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('buyer_dashboard_offer_card_${offer.id ?? index}'),
          borderRadius: cardRadius,
          onTap: navigateToDetails,
          child: Container(
            width: double.infinity,
            height: 100,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: isDark
                  ? const LinearGradient(
                      colors: [
                        Color(0xFF1E293B), // Sleek Dark Slate surface
                        Color(0xFF161F2E), // Deep Dark Navy
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : const LinearGradient(
                      colors: [
                        Color(0xFFE65100), // Deep rich saffron
                        Color(0xFFF57C00), // Vibrant amber orange
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius: cardRadius,
              border: isDark
                  ? Border.all(
                      color: const Color(0xFFEA580C).withValues(alpha: 0.45),
                      width: 1.2,
                    )
                  : Border.all(
                      color: Colors.white.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? const Color(0xFFEA580C).withValues(alpha: 0.12)
                      : const Color(0xFFE65100).withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFFEA580C).withValues(alpha: 0.15)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: isDark
                            ? Border.all(
                                color: const Color(
                                  0xFFEA580C,
                                ).withValues(alpha: 0.4),
                              )
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isRfq ? IconlyBold.document : IconlyBold.discount,
                            size: 11,
                            color: isDark
                                ? const Color(0xFFFB923C)
                                : const Color(0xFFE65100),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            badgeLabel,
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? const Color(0xFFFB923C)
                                  : const Color(0xFFE65100),
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (totalCount > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF334155)
                              : Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "${index + 1} / $totalCount",
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? const Color(0xFFCBD5E1)
                                : Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (price.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Text(
                        price.startsWith('₹') ? price : '₹$price',
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: isDark
                              ? const Color(0xFFFB923C)
                              : Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: qty.isNotEmpty
                          ? Text(
                              isRfq ? "Needed: $qty" : "Available: $qty",
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : Colors.white.withValues(alpha: 0.92),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: navigateToDetails,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFFEA580C)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "View Details",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFFE65100),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              IconlyLight.arrow_right_2,
                              size: 11,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFFE65100),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
