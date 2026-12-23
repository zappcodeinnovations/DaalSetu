import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/chart_tooltips.dart';
import 'package:daalsetu/widgets/dashboard_period_bar.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import 'package:fl_chart/fl_chart.dart';

import '../controller/dashboard_controller.dart';
import '../model/dashboard_model.dart';
import '../../profile/controller/profile_controller.dart';
import '../../../theme/glass_widgets.dart';
import '../../../l10n/server_text.dart';
import '../../../routes/app_routes.dart';
import '../../admin_notifications/controller/admin_notification_controller.dart';
import '../../admin_guide/admin_task_guide.dart';
import '../../contracts/view/contract_view.dart';
import '../../nav_bar/controller/nav_controller.dart';
import 'admin_overview_kpis_view.dart';
import 'admin_deals_in_negotiation_view.dart';
import 'admin_dashboard_sections.dart';
import 'admin_global_search.dart';
import '../../../utils/app_preferences.dart';
import '../../../utils/money_format.dart';
import '../../../widgets/app_shell.dart';
import '../../../widgets/app_tour_overlay.dart';
import '../../../widgets/hero_header.dart';
import '../../../widgets/language_picker_sheet.dart';
import 'package:daalsetu/modules/dashboard/view/my_branches_sheet.dart';

/// A chart axis for values up to [peak]: a round step (1, 2 or 5 x 10^n, about five of them) and the first
/// step at or above the peak as the top. [whole]: counts, never a fraction of a deal.
({double top, double step}) chartAxis(double peak, {bool whole = false}) {
  if (peak <= 0) return (top: 1, step: whole ? 1 : 0.2);
  final raw = peak / 5;
  final magnitude = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final fraction = raw / magnitude;
  var step = (fraction <= 1 ? 1 : fraction <= 2 ? 2 : fraction <= 5 ? 5 : 10) * magnitude;
  if (whole && step < 1) step = 1;
  return (top: (peak / step - 1e-9).ceil() * step, step: step);
}

class AdminDashboardScreen extends StatelessWidget {
  AdminDashboardScreen({super.key});

  final DashboardController controller = Get.put(DashboardController());
  final ProfileController profileController = Get.put(ProfileController());

  static final GlobalKey _menuKey = GlobalKey();
  static final GlobalKey _languageKey = GlobalKey();
  static final GlobalKey _notificationsKey = GlobalKey();
  static final GlobalKey _overviewKey = GlobalKey();
  static final GlobalKey _kpiKey = GlobalKey();
  static final GlobalKey _activityKey = GlobalKey();
  static final GlobalKey _learnKey = GlobalKey();
  static int _lastTourSessionVersion = -1;
  static final RxInt _replayTrigger = 0.obs;

  static void resetTourSession() {
    _lastTourSessionVersion = -1;
    _replayTrigger.value++;
  }

  void _maybeStartTour(BuildContext context) {
    if (_lastTourSessionVersion == AppPreferences.sessionVersion) return;
    _lastTourSessionVersion = AppPreferences.sessionVersion;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!context.mounted) return;
      final done = await AppPreferences.isAdminTourCompleted();
      if (done || !context.mounted) return;
      await AppTourController.promptAndStart(
        context: context,
        subtitleKey:
            'Take a quick 30-second tour of the Admin Dashboard to see where everything lives.',
        steps: [
          AppTourStep(
            targetKey: _menuKey,
            titleKey: 'Admin Menu',
            descriptionKey:
                'Open the side drawer to access users, offers, brokerage bills, reports, roles, and branch settings.',
            borderRadius: 12,
          ),
          AppTourStep(
            targetKey: _languageKey,
            titleKey: 'Switch App Language',
            descriptionKey:
                'Switch between English, Hindi, Marathi, and Gujarati at any time.',
            borderRadius: 12,
          ),
          AppTourStep(
            targetKey: _notificationsKey,
            titleKey: 'Admin Notifications',
            descriptionKey:
                'Stay updated on new registrations, deal approvals, and dispatch alerts.',
            borderRadius: 12,
          ),
          AppTourStep(
            targetKey: _overviewKey,
            titleKey: 'Platform Overview',
            descriptionKey:
                'Monitor total users, active companies, live offers, and pending approvals at a glance.',
          ),
          AppTourStep(
            targetKey: _kpiKey,
            titleKey: 'Trading KPIs',
            descriptionKey:
                'See key numbers at a glance: active contracts, trade value, brokerage, pending dispatches, and active sellers and buyers.',
          ),
          AppTourStep(
            targetKey: _activityKey,
            titleKey: 'Recent Activity',
            descriptionKey:
                'View recent platform activity, approvals, and admin actions.',
          ),
          AppTourStep(
            targetKey: _learnKey,
            titleKey: 'Learn the work',
            descriptionKey: 'Learn from here how to do your work.',
            leadsToKey: 'Show the work',
          ),
        ],
        showLanguageSwitcher: true,
        skipKey: 'Close',
        // The tour goes on through the screens where the work is done, unless the user hid the work card.
        onEnd: (end) {
          if (end == TourEnd.finished && _learnKey.currentContext != null) AdminTaskGuide.openAll();
        },
        onCompleteOrSkip: () => AppPreferences.setAdminTourCompleted(true),
      );
    });
  }

  static void _navigateToContracts() {
    if (Get.isRegistered<BottomNavController>()) {
      Get.find<BottomNavController>().changeIndex(1);
    } else {
      Get.to(() => const ContractsScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageAutoRefresh(
      refreshOnOpen: false,
      events: const {}, // DashboardController already handles live updates.
      onRefresh: () => controller.fetchDashboard(silent: true),
      child: _page(context),
    );
  }

  Widget _page(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      resizeToAvoidBottomInset: false,
      appBar: _buildAppBar(context),
      body: Obx(() {
        _replayTrigger.value;
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.isError.value && controller.dashboardData.value == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 54,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Unable to load dashboard".tr,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    controller.errorMessage.value.isNotEmpty
                        ? controller.errorMessage.value
                        : "Something went wrong while fetching data.".tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.color
                          ?.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: controller.fetchDashboard,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text("Retry".tr),
                  ),
                ],
              ),
            ),
          );
        }

        final data = controller.dashboardData.value;
        if (data == null) return Center(child: Text("No Data Found".tr));

        _maybeStartTour(context);

        return RefreshIndicator(
          onRefresh: controller.fetchDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildGreeting(context, data),
                const SizedBox(height: 14),
                DashboardPeriodBar(
                  onChanged: controller.fetchDashboard,
                  margin: EdgeInsets.zero,
                ),
                const SizedBox(height: 10),

                LearnTasksCard(targetKey: _learnKey),

                if (data.approvals.isNotEmpty) ...[
                  ApprovalsPanel(
                    items: data.approvals,
                    onOpened: () => controller.fetchDashboard(silent: true),
                  ),
                  const SizedBox(height: 16),
                ],

                if (data.hasOverview) ...[
                  KeyedSubtree(
                    key: _overviewKey,
                    child: PlatformOverviewPanel(
                      overview: data.overview,
                      onOpen: _openOverview,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                _buildSectionHeader(context, "Trading KPIs".tr),
                const SizedBox(height: 12),
                KeyedSubtree(
                  key: _kpiKey,
                  child: _buildKpiGrid(context, data.kpis),
                ),

                if (data.hasOverview) ...[
                  const SizedBox(height: 24),
                  GrowthPanel(growth: data.growth),
                ],

                const SizedBox(height: 24),
                _buildWebGtvDealsSection(context, controller, data),

                const SizedBox(height: 24),
                _buildAnalyticsGrid(context, data.charts),

                const SizedBox(height: 24),
                BranchPerformancePanel(
                  branches: data.branchPerformance,
                  onViewAll: () => Get.toNamed(AppRoutes.adminBranchReports),
                ),

                const SizedBox(height: 24),
                KeyedSubtree(
                  key: _activityKey,
                  child: ActivityPanel(
                    activities: data.recentActivities,
                    adminActions: data.adminActions,
                  ),
                ),

                const SizedBox(height: 24),
                _buildWebPaymentsChart(
                  context,
                  data.charts.paymentsReceivables,
                ),

                const SizedBox(height: 24),
                _buildWebUserDistributionChart(
                  context,
                  data.charts.userDistribution,
                ),

                const SizedBox(height: 24),
                RecentContractsPanel(
                  contracts: data.recentContracts,
                  onViewAll: _navigateToContracts,
                ),

                const SizedBox(height: 100),
              ],
            ),
          ),
        );
      }),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return HeroHeader(
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Builder(
            builder: (ctx) => IconButton(
              key: _menuKey,
              tooltip: 'Open navigation menu'.tr,
              icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 24),
              onPressed: () => AppShell.openDrawer(activeKey: 'dashboard'),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
      titleWidget: SizedBox(
        width: 120,
        height: 32,
        child: Image.asset(
          'assets/images/app_name.png',
          fit: BoxFit.contain,
          color: Colors.white,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Search pages and users'.tr,
            icon: const Icon(IconlyLight.search, color: Colors.white),
            onPressed: () => Get.to(() => const AdminGlobalSearchScreen()),
          ),
          IconButton(
            key: _languageKey,
            tooltip: 'App Language'.tr,
            icon: const Icon(Icons.translate_rounded, color: Colors.white),
            onPressed: () => showLanguagePickerSheet(context),
          ),
          GetBuilder<AdminNotificationController>(
            init: AdminNotificationController(),
            builder: (notifCtrl) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    key: _notificationsKey,
                    tooltip: 'Notifications'.tr,
                    icon: const Icon(IconlyLight.notification, color: Colors.white),
                    onPressed: () => Get.toNamed(AppRoutes.notifications),
                  ),
                  Obx(() {
                    final count = notifCtrl.unreadCount.value;
                    if (count <= 0) return const SizedBox.shrink();
                    return Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          count > 99 ? '99+' : '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  /// Branch Master is the Super Admin's page. Everyone else sees the branches the card counts
  /// (their own), with the way on to Branch Requests.
  Future<void> _openBranches() async {
    var role = '';
    try {
      role = (await AppPreferences.getRole() ?? '').trim().toLowerCase();
    } catch (_) {}
    if (role.isEmpty || role == 'super_admin') {
      Get.toNamed(AppRoutes.adminModule('branches'));
      return;
    }
    Get.bottomSheet(const MyBranchesSheet(), isScrollControlled: true);
  }

  /// Name, role and branch (the web dashboard's identity line), with the admin's most used shortcuts.
  Widget _buildGreeting(BuildContext context, DashboardModel data) {
    return Obx(() {
      final profile = profileController.profile.value;
      final profileName = profile == null ? '' : "${profile.firstName} ${profile.lastName}".trim();
      final name = data.identityName.isNotEmpty ? data.identityName : (profileName.isEmpty ? 'Admin'.tr : profileName);
      final role = (profile?.role ?? '').trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
      return AdminGreeting(
        name: name,
        roleLabel: role == 'super_admin' ? 'Super Admin'.tr : role == 'sub_admin' ? 'Sub Admin'.tr : 'Admin'.tr,
        isSuperAdmin: role == 'super_admin' || data.isSuperAdmin,
        branchName: data.branchName,
        branchCode: data.branchCode,
        location: data.branchLocation,
        quickActions: role == 'sub_admin'
            ? const []
            : [
                QuickAction('Create offer'.tr, Icons.add_rounded, () => Get.toNamed(AppRoutes.adminCreateOffer)),
                QuickAction('Create challan'.tr, Icons.local_shipping_outlined,
                    () => Get.toNamed(AppRoutes.adminCreateManualDC)),
                QuickAction('Users'.tr, Icons.people_alt_outlined, () => Get.toNamed(AppRoutes.users)),
                QuickAction('Contracts'.tr, Icons.description_outlined, _navigateToContracts),
                QuickAction('Brokerage bills'.tr, Icons.receipt_long_outlined,
                    () => Get.toNamed(AppRoutes.adminBrokerageBills)),
              ],
      );
    });
  }

  /// Where each Platform overview figure opens.
  void _openOverview(String key) {
    switch (key) {
      case 'users':
        Get.toNamed(AppRoutes.users);
      case 'buyers':
        Get.toNamed(AppRoutes.users, arguments: {'role': 'buyer'});
      case 'sellers':
        Get.toNamed(AppRoutes.users, arguments: {'role': 'seller'});
      case 'transporters':
        Get.toNamed(AppRoutes.users, arguments: {'role': 'transporter'});
      case 'companies':
        Get.toNamed(AppRoutes.sellerCompany, arguments: {'approval_status': 'approved'});
      case 'kyc':
        Get.toNamed(AppRoutes.adminModule('kyc'), arguments: {'kyc_status': 'pending'})
            ?.then((_) => controller.fetchDashboard(silent: true));
      case 'transactions':
        _navigateToContracts();
      case 'revenue':
        Get.toNamed(AppRoutes.adminBrokerageBills);
    }
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title, {
    String? trailingText,
    VoidCallback? onTrailingTap,
  }) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: dashTitle(context)),
        if (trailingText != null)
          InkWell(
            onTap: onTrailingTap,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                trailingText,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAnalyticsEmptyState({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    double? height,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget content = Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFE65100).withValues(alpha: isDark ? 0.18 : 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: const Color(0xFFE65100),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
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
                fontWeight: FontWeight.w400,
                color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );

    if (height != null) {
      return Container(
        constraints: BoxConstraints(minHeight: height),
        child: content,
      );
    }
    return content;
  }

  /// Numbers as the web dashboard prints them (JavaScript): 20.0 -> "20", 2.4 -> "2.4".
  static String _webNum(num value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return double.parse(value.toStringAsFixed(2)).toString();
  }

  // Same cards, sub-lines and number formats as the web admin dashboard.
  Widget _buildKpiGrid(BuildContext context, KpiModel kpis) {
    final metrics =
        <
          ({
            String title,
            String value,
            String subtitle,
            IconData icon,
            VoidCallback? onTap,
          })
        >[
          (
            title: 'Active Contracts'.tr,
            value: '${kpis.activeContracts}',
            subtitle: 'In negotiation: @count'.trParams({'count': '${kpis.dealsInNegotiation}'}),
            icon: IconlyLight.document,
            onTap: _navigateToContracts,
          ),
          (
            title: 'Gross Trade Value (MTD)'.tr,
            value: formatInr(kpis.gtvMtd),
            subtitle: 'Finalized deals: @count'.trParams({'count': '${kpis.finalDealsMtd}'}),
            icon: IconlyLight.graph,
            onTap: _navigateToContracts,
          ),
          (
            title: 'Brokerage Earned (MTD)'.tr,
            value: formatInr(kpis.brokerageEarnedMtd),
            subtitle: 'Avg brokerage: @value%'.trParams({'value': _webNum(kpis.brokerageRate)}),
            icon: IconlyLight.wallet,
            onTap: () => Get.toNamed(AppRoutes.adminBrokerageBills),
          ),
          (
            title: 'Pending Dispatches'.tr,
            value: '${kpis.pendingDispatches}',
            subtitle: 'On-time delivery: @value%'.trParams({'value': _webNum(kpis.otdPercent)}),
            icon: IconlyLight.time_circle,
            onTap: () => Get.toNamed(AppRoutes.adminDeliveryChallans, arguments: {'status': 'pending'}),
          ),
          (
            title: 'Active Sellers'.tr,
            value: '${kpis.activeSellers}',
            subtitle: 'Commodities listed: @count'.trParams({'count': '${kpis.listedSkus}'}),
            icon: IconlyLight.bag,
            onTap: () => Get.to(
              () =>
                  AdminOverviewKpisView(kpis: kpis, initialCategory: 'Network'),
            ),
          ),
          (
            title: 'Active Buyers'.tr,
            value: '${kpis.activeBuyers}',
            subtitle: 'Finalized deals (MTD): @count'.trParams({'count': '${kpis.finalDealsMtd}'}),
            icon: IconlyLight.user_1,
            onTap: () => Get.to(
              () =>
                  AdminOverviewKpisView(kpis: kpis, initialCategory: 'Network'),
            ),
          ),
          // Open Complaints is switched off (kept, commented out, in case it comes back).
          // (
          //   title: 'Open Complaints',
          //   value: '${kpis.openComplaints}',
          //   subtitle: 'Escalations: ${kpis.escalations}',
          //   icon: IconlyLight.info_circle,
          //   onTap: () => Get.toNamed(AppRoutes.adminComplaints),
          // ),
          (
            title: 'On-time Delivery %'.tr,
            value: '${_webNum(kpis.otdPercent)}%',
            subtitle: 'Avg transit: @value days'.trParams({'value': _webNum(kpis.avgTransitDays)}),
            icon: IconlyLight.send,
            onTap: () => Get.to(
              () => AdminOverviewKpisView(
                kpis: kpis,
                initialCategory: 'Logistics',
              ),
            ),
          ),
          (
            title: 'Payments Overdue'.tr,
            value: '${kpis.paymentsOverdue}',
            subtitle: '₹ at risk: ₹@valueL'.trParams({'valueL': '${(kpis.atRiskAmount / 100000).toStringAsFixed(1)}${'L'.tr}'}),
            icon: IconlyLight.paper,
            onTap: () => Get.toNamed(AppRoutes.adminBrokerageBills),
          ),
          (
            title: 'Active Transporters'.tr,
            value: '${kpis.activeTransporters}',
            subtitle: 'Capacity utilized: @value%'.trParams({'value': _webNum(kpis.capacityUtilized)}),
            icon: IconlyLight.location,
            onTap: () => Get.to(
              () => AdminOverviewKpisView(
                kpis: kpis,
                initialCategory: 'Logistics',
              ),
            ),
          ),
          (
            title: 'Branches'.tr,
            value: '${kpis.branches}',
            subtitle: 'Admins active: @count'.trParams({'count': '${kpis.adminsActive}'}),
            icon: IconlyLight.category,
            onTap: _openBranches,
          ),
          (
            title: 'Deals in Negotiation'.tr,
            value: '${kpis.dealsInNegotiation}',
            subtitle: 'Avg time-to-close: @value days'.trParams({'value': _webNum(kpis.avgTtcDays)}),
            icon: IconlyLight.swap,
            onTap: () => Get.to(() => const AdminDealsInNegotiationView()),
          ),
        ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720
            ? 4
            : constraints.maxWidth >= 480
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: metrics.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            // Fixed height that fits the modernized card's content comfortably
            mainAxisExtent: 144,
          ),
          itemBuilder: (context, index) {
            final metric = metrics[index];
            return _buildDynamicMetricCard(
              context,
              metric.title,
              metric.value,
              metric.subtitle,
              metric.icon,
              width: double.infinity,
              onTap: metric.onTap,
            );
          },
        );
      },
    );
  }

  Widget _buildPerformanceInsights(BuildContext context, KpiModel kpis) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _buildPerformanceCard(
            context,
            "Sellers".tr,
            kpis.activeSellers.toString(),
            "Active".tr,
            true,
            onTap: () => Get.to(
              () =>
                  AdminOverviewKpisView(kpis: kpis, initialCategory: 'Network'),
            ),
          ),
          const SizedBox(width: 12),
          _buildPerformanceCard(
            context,
            "Buyers".tr,
            kpis.activeBuyers.toString(),
            "Active".tr,
            true,
            onTap: () => Get.to(
              () =>
                  AdminOverviewKpisView(kpis: kpis, initialCategory: 'Network'),
            ),
          ),
          const SizedBox(width: 12),
          _buildPerformanceCard(
            context,
            "Transporters".tr,
            kpis.activeTransporters.toString(),
            "Active".tr,
            true,
            onTap: () => Get.to(
              () => AdminOverviewKpisView(
                kpis: kpis,
                initialCategory: 'Logistics',
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildPerformanceCard(
            context,
            "OTD %".tr,
            "${kpis.otdPercent % 1 == 0 ? kpis.otdPercent.toInt() : kpis.otdPercent}%",
            "On-Time".tr,
            true,
            onTap: () => Get.to(
              () => AdminOverviewKpisView(
                kpis: kpis,
                initialCategory: 'Logistics',
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildPerformanceCard(
            context,
            "Transit".tr,
            "${kpis.avgTransitDays}",
            "Avg Days".tr,
            false,
            onTap: () => Get.to(
              () => AdminOverviewKpisView(
                kpis: kpis,
                initialCategory: 'Logistics',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @visibleForTesting
  Widget buildPerformanceInsights(BuildContext context, KpiModel kpis) =>
      _buildPerformanceInsights(context, kpis);

  Widget _buildPerformanceCard(
    BuildContext context,
    String title,
    String value,
    String change,
    bool isPositive, {
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          width: 100,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 8,
                  color: theme.textTheme.bodyMedium?.color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    isPositive ? IconlyBold.arrow_up : IconlyBold.arrow_down,
                    size: 8,
                    color: isPositive ? Colors.green : Colors.red,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    change,
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      color: isPositive ? Colors.green : Colors.red,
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

  Widget _buildDynamicMetricCard(
    BuildContext context,
    String title,
    String value,
    String subtitle,
    IconData icon, {
    double width = 120,
    VoidCallback? onTap,
  }) {
    final p = DashPalette.of(context);
    return Material(
      color: p.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: width,
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 16, color: p.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: p.muted,
                      ),
                    )),
                  ),
                  if (onTap != null) Icon(Icons.chevron_right_rounded, size: 18, color: p.muted),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: p.muted,
                ),
              )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsGrid(BuildContext context, ChartsModel charts) {
    // The server's stage counts as they are, so the chart matches the web one. (The Deals in Negotiation
    // card counts more than the Negotiation stage: it includes the seller-confirmed ones.)
    final pipelineLabels = charts.pipelineByStage.labels;
    final pipelineValues = charts.pipelineByStage.values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1 & 2: Pipeline by Stage & Commodity Mix (Responsive column for phone, row for tablet/desktop)
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;
            if (isNarrow) {
              return Column(
                children: [
                  _buildDonutCard(
                    context,
                    "Pipeline by Stage".tr,
                    "Deals in negotiation & signed".tr,
                    pipelineLabels,
                    pipelineValues,
                    colorResolver: resolvePipelineStageColor,
                    showValues: true,
                  ),
                  const SizedBox(height: 12),
                  _buildDonutCard(
                    context,
                    "Commodity Mix (Volume)".tr,
                    "Volume distribution by crop".tr,
                    charts.commodityMix.labels,
                    charts.commodityMix.volumes,
                    colorResolver: resolveCommodityColor,
                    showValues: true,
                  ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildDonutCard(
                    context,
                    "Pipeline by Stage".tr,
                    "Deals in negotiation & signed".tr,
                    pipelineLabels,
                    pipelineValues,
                    colorResolver: resolvePipelineStageColor,
                    showValues: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildDonutCard(
                    context,
                    "Commodity Mix (Volume)".tr,
                    "Volume distribution by crop".tr,
                    charts.commodityMix.labels,
                    charts.commodityMix.volumes,
                    colorResolver: resolveCommodityColor,
                    showValues: true,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        // 3: Top Buyers (GTV)
        _buildWebTopBuyersChart(context, charts.topBuyers),
        const SizedBox(height: 14),

        // 4: Transporter SLA
        _buildWebTransporterSlaChart(context, charts.transporterSla),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildWebTopBuyersChart(
    BuildContext context,
    TopBuyersChart topBuyers,
  ) {
    final theme = Theme.of(context);
    final count = math.min(topBuyers.labels.length, topBuyers.gtvValues.length);
    final values = topBuyers.gtvValues.take(count).map((v) => v / 100000).toList();
    final maxValue = values.isEmpty ? 1.0 : values.reduce(math.max);
    final axisMax = math.max(1.0, (maxValue * 1.2).ceilToDouble());

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top Buyers (GTV)'.tr,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: theme.dividerColor.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          if (count == 0)
            _buildAnalyticsEmptyState(
              context: context,
              icon: Icons.bar_chart_rounded,
              title: "No buyer trade data available".tr,
              subtitle: "Top purchasing buyers will appear here once deals close.".tr,
              height: 150,
            )
          else
            ...List.generate(count, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 88,
                      child: Text(
                        topBuyers.labels[index],
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              Container(
                                height: 54,
                                decoration: BoxDecoration(
                                  color: theme.dividerColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              FractionallySizedBox(
                                widthFactor: (values[index] / axisMax).clamp(0.03, 1.0),
                                child: Container(
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9C83E),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹${values[index].toStringAsFixed(2)}${'L'.tr}', // l10n-ignore: amount
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildWebTransporterSlaChart(
    BuildContext context,
    TransporterSlaChart sla,
  ) {
    final theme = Theme.of(context);
    final count = math.min(sla.labels.length, sla.otdPercentages.length);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Transporter SLA'.tr,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: theme.dividerColor.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: count == 0
                ? _buildAnalyticsEmptyState(
                    context: context,
                    icon: Icons.local_shipping_outlined,
                    title: "No transporter SLA data available".tr,
                    subtitle: "On-time delivery performance will appear here.".tr,
                    height: 180,
                  )
                : BarChart(
                    BarChartData(
                      minY: 0,
                      maxY: 100,
                      alignment: BarChartAlignment.spaceAround,
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            return BarTooltipItem(
                              '@value% on-time'.trParams({'value': slaPercentText(sla.otdPercentages[groupIndex])}),
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30,
                            getTitlesWidget: (value, meta) => Text(
                              value.toInt().toString(),
                              style: GoogleFonts.inter(
                                fontSize: 8,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 38,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= count) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SizedBox(
                                  width: 76,
                                  child: Text(
                                    sla.labels[index].tr,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      fontSize: 8,
                                      color: theme.textTheme.bodySmall?.color,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: theme.dividerColor.withValues(alpha: 0.45),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(count, (index) {
                        return BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY: sla.otdPercentages[index].clamp(0.0, 100.0),
                              width: count > 4 ? 20 : 48,
                              color: const Color(0xFF4CC9A6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget buildTopBuyersSummary(BuildContext context, TopBuyersChart topBuyers) {
    final theme = Theme.of(context);
    final labels = topBuyers.labels;
    final values = topBuyers.gtvValues;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.leaderboard_rounded,
                      size: 16,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Top Buyers (GTV)".tr,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      Text(
                        "Highest volume trading partners".tr,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "@count Buyers".trParams({"count": "${labels.length}"}),
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (labels.isEmpty || values.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  "No buyer trade data available".tr,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
              ),
            )
          else ...[
            ...List.generate(labels.length, (index) {
              final buyerName = labels[index];
              final gtv = values[index];
              final maxVal = values.fold<double>(
                0.0,
                (prev, val) => math.max(prev, val),
              );
              final progress = maxVal > 0
                  ? (gtv / maxVal).clamp(0.05, 1.0)
                  : 0.05;

              final gtvText = gtv >= 100000
                  ? "₹${(gtv / 100000).toStringAsFixed(2)} L"
                  : "₹${gtv.toStringAsFixed(0)}";

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: index == 0
                                    ? Colors.amber.withValues(alpha: 0.2)
                                    : (theme.textTheme.bodyMedium?.color ??
                                              Colors.grey)
                                          .withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                "#${index + 1}",
                                style: GoogleFonts.inter(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: index == 0
                                      ? Colors.amber[800]
                                      : theme.textTheme.bodyMedium?.color,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 160),
                              child: Text(
                                buyerName,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textTheme.bodyLarge?.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          gtvText,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor:
                            (theme.textTheme.bodyMedium?.color ?? Colors.grey)
                                .withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          index == 0 ? Colors.amber : theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget buildTransporterSlaSummary(
    BuildContext context,
    TransporterSlaChart transporterSla,
  ) {
    final theme = Theme.of(context);
    final labels = transporterSla.labels;
    final otdList = transporterSla.otdPercentages;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.local_shipping_rounded,
                      size: 16,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Transporter SLA".tr,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      Text(
                        "On-time delivery performance".tr,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "SLA Target: 90%".tr,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (labels.isEmpty || otdList.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  "No transporter SLA data recorded".tr,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
              ),
            )
          else ...[
            ...List.generate(labels.length, (index) {
              final name = labels[index];
              final otd = otdList[index];
              final progress = (otd / 100.0).clamp(0.0, 1.0);
              final isTargetMet = otd >= 90;
              final slaColor = isTargetMet
                  ? const Color(0xFF10B981)
                  : (otd >= 70 ? Colors.orange : Colors.redAccent);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: slaColor,
                            ),
                            const SizedBox(width: 6),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 180),
                              child: Text(
                                name,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textTheme.bodyLarge?.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: slaColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "@value% On-Time".trParams({"value": slaPercentText(otd)}),
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: slaColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor:
                            (theme.textTheme.bodyMedium?.color ?? Colors.grey)
                                .withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(slaColor),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildWebPaymentsChart(
    BuildContext context,
    PaymentsReceivablesChart payments,
  ) {
    final theme = Theme.of(context);
    const receivedColor = Color(0xFF4CC9A6);
    const outstandingColor = Color(0xFFF5B342);
    final labels = payments.labels;
    final values = List<double>.generate(labels.length, (index) {
      final received = index < payments.received.length
          ? payments.received[index] / 100000
          : 0.0;
      final outstanding = index < payments.outstanding.length
          ? payments.outstanding[index] / 100000
          : 0.0;
      return received + outstanding;
    });
    final highest = values.isEmpty
        ? 1.0
        : values.fold<double>(1.0, (max, value) => math.max(max, value));

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payments & Receivables'.tr,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: theme.dividerColor.withValues(alpha: 0.6)),
          const SizedBox(height: 10),
          _chartLegend([
            ('Received (₹ Lakhs)'.tr, receivedColor),
            ('Outstanding (₹ Lakhs)'.tr, outstandingColor),
          ], theme),
          const SizedBox(height: 14),
          SizedBox(
            height: 210,
            child: labels.isEmpty
                ? _buildAnalyticsEmptyState(
                    context: context,
                    icon: Icons.account_balance_wallet_outlined,
                    title: "No payment data available".tr,
                    subtitle: "Received and outstanding payments will appear here.".tr,
                    height: 180,
                  )
                : BarChart(
                    BarChartData(
                      maxY: highest * 1.2,
                      alignment: BarChartAlignment.spaceAround,
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final received = groupIndex < payments.received.length
                                ? payments.received[groupIndex] / 100000
                                : 0.0;
                            final outstanding = groupIndex < payments.outstanding.length
                                ? payments.outstanding[groupIndex] / 100000
                                : 0.0;
                            return BarTooltipItem(
                              'Received: ₹@receivedL\nOutstanding: ₹@outstandingL'.trParams({
                                'receivedL': '${received.toStringAsFixed(2)}${'L'.tr}',
                                'outstandingL': '${outstanding.toStringAsFixed(2)}${'L'.tr}',
                              }),
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            getTitlesWidget: (value, meta) => Text(
                              value.toStringAsFixed(value % 1 == 0 ? 0 : 1),
                              style: GoogleFonts.inter(
                                fontSize: 9,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 34,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= labels.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SizedBox(
                                  width: 58,
                                  child: Text(
                                    trMonths(labels[index].tr),
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      fontSize: 8,
                                      color: theme.textTheme.bodySmall?.color,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: theme.dividerColor.withValues(alpha: 0.45),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: List.generate(labels.length, (index) {
                        final received = index < payments.received.length
                            ? payments.received[index] / 100000
                            : 0.0;
                        final outstanding = index < payments.outstanding.length
                            ? payments.outstanding[index] / 100000
                            : 0.0;
                        return BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY: received + outstanding,
                              width: labels.length > 6 ? 12 : 22,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(7),
                              ),
                              rodStackItems: [
                                BarChartRodStackItem(0, received, receivedColor),
                                BarChartRodStackItem(
                                  received,
                                  received + outstanding,
                                  outstandingColor,
                                ),
                              ],
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebUserDistributionChart(
    BuildContext context,
    UserDistributionChart users,
  ) {
    final theme = Theme.of(context);
    const colors = [
      Color(0xFFF4B400),
      Color(0xFF3BAA4A),
      Color(0xFFFFC107),
      Color(0xFFF05A28),
      Color(0xFF2C2C2C),
    ];
    final itemCount = math.min(users.labels.length, users.counts.length);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'User Distribution'.tr,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: theme.dividerColor.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          if (itemCount == 0)
            _buildAnalyticsEmptyState(
              context: context,
              icon: Icons.group_outlined,
              title: "No user distribution data available".tr,
              subtitle: "Registered users by role will appear here.".tr,
              height: 180,
            )
          else ...[
            Center(
              child: SizedBox(
                width: 190,
                height: 190,
                child: PieChart(
                  PieChartData(
                    centerSpaceRadius: 48,
                    sectionsSpace: 0,
                    sections: List.generate(itemCount, (index) {
                      return PieChartSectionData(
                        value: users.counts[index].toDouble(),
                        color: colors[index % colors.length],
                        radius: 38,
                        showTitle: false,
                      );
                    }),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _chartLegend(
              List.generate(
                itemCount,
                (index) => (
                  users.labels[index].tr,
                  colors[index % colors.length],
                ),
              ),
              theme,
            ),
          ],
        ],
      ),
    );
  }

  Widget _chartLegend(
    List<(String, Color)> items,
    ThemeData theme,
  ) {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: items.map((item) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: item.$2,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              item.$1,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget buildPaymentsReceivablesSummary(
    BuildContext context,
    PaymentsReceivablesChart payments,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final labels = payments.labels.isNotEmpty
        ? payments.labels
        : ['Current (0-15D)', '16-30 Days', '31-60 Days', 'Overdue 60D+'];
    final received = payments.received.isNotEmpty
        ? payments.received
        : [540000.0, 180000.0, 0.0, 0.0];
    final outstanding = payments.outstanding.isNotEmpty
        ? payments.outstanding
        : [180000.0, 0.0, 0.0, 0.0];

    final totalReceived = received.fold(0.0, (sum, val) => sum + val);
    final totalOutstanding = outstanding.fold(0.0, (sum, val) => sum + val);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      IconlyLight.wallet,
                      size: 16,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Payments & Receivables".tr,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      Text(
                        "Aging analysis & cashflow health".tr,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "Cashflow Active".tr,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Total Stats Comparison Row
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(
                      0xFF10B981,
                    ).withValues(alpha: isDark ? 0.15 : 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Total Settled / Received".tr,
                        style: TextStyle(
                          fontSize: 9,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        trMeasure("₹${(totalReceived / 100000).toStringAsFixed(2)} L"),
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(
                      0xFFF59E0B,
                    ).withValues(alpha: isDark ? 0.15 : 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Total Pending / Aging".tr,
                        style: TextStyle(
                          fontSize: 9,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        trMeasure("₹${(totalOutstanding / 100000).toStringAsFixed(2)} L"),
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Aging Buckets Breakdown
          ...List.generate(labels.length, (index) {
            final label = labels[index].tr;
            final recVal = index < received.length ? received[index] : 0.0;
            final outVal = index < outstanding.length
                ? outstanding[index]
                : 0.0;
            final bracketTotal = recVal + outVal;
            final progress = bracketTotal > 0
                ? (recVal / bracketTotal).clamp(0.0, 1.0)
                : 1.0;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        label,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      Text(
                        "Rec: ₹@receivedk  |  Out: ₹@outstandingk".trParams({"received": "${(recVal / 1000).toInt()}", "outstanding": "${(outVal / 1000).toInt()}"}),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: const Color(
                        0xFFF59E0B,
                      ).withValues(alpha: 0.35),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF10B981),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget buildUserDistributionSummary(
    BuildContext context,
    UserDistributionChart userDist,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final labels = userDist.labels.isNotEmpty
        ? userDist.labels
        : ['Sellers', 'Buyers', 'Transporters'];
    final counts = userDist.counts.isNotEmpty ? userDist.counts : [1, 1, 1];
    final total = counts.fold<int>(0, (sum, count) => sum + count);

    final roleColors = [
      const Color(0xFFF59E0B), // Sellers - Amber
      const Color(0xFF3B82F6), // Buyers - Blue
      const Color(0xFFA855F7), // Transporters - Purple
    ];

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      IconlyLight.user,
                      size: 16,
                      color: Color(0xFF3B82F6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Stakeholder Ecosystem".tr,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      Text(
                        "User distribution by trading role".tr,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "@count Total Users".trParams({"count": "$total"}),
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF3B82F6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Multi-Segment Bar
          if (total > 0)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: List.generate(labels.length, (index) {
                    final count = index < counts.length ? counts[index] : 0;
                    final flex = count > 0 ? count : 1;
                    final color = roleColors[index % roleColors.length];
                    return Expanded(
                      flex: flex,
                      child: Container(color: color),
                    );
                  }),
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Role Badges & Details Grid
          Row(
            children: List.generate(labels.length, (index) {
              final label = labels[index].tr;
              final count = index < counts.length ? counts[index] : 0;
              final percent = total > 0
                  ? ((count / total) * 100).toStringAsFixed(0)
                  : "0";
              final color = roleColors[index % roleColors.length];

              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(
                    right: index < labels.length - 1 ? 8 : 0,
                  ),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.15 : 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: color.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              label,
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: theme.textTheme.bodyMedium?.color,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "$count",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      Text(
                        "@value% Share".trParams({"value": percent}),
                        style: TextStyle(
                          fontSize: 9,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  static Color resolvePipelineStageColor(String label, int index) {
    final lower = label.toLowerCase().trim();
    // The four admin pipeline stages use the web dashboard's colours, so both match.
    if (lower.contains('negotiat')) {
      return const Color(0xFFF4B400); // Amber
    } else if (lower.contains('seller') && lower.contains('confirm')) {
      return const Color(0xFFF05A28); // Orange-red (was green, a copy of Deal Confirmed)
    } else if (lower.contains('buyer') && lower.contains('confirm')) {
      return const Color(0xFF8B5CF6); // Violet
    } else if (lower == 'deal confirmed') {
      return const Color(0xFF3BAA4A); // Green
    } else if (lower.contains('sign') || lower.contains('contract')) {
      return const Color(0xFF2563EB); // Royal Blue
    } else if (lower.contains('buyer') || lower.contains('pending')) {
      return const Color(0xFF6366F1); // Indigo
    } else if (lower.contains('deal') || lower.contains('confirm') || lower.contains('won') || lower.contains('close')) {
      return const Color(0xFF10B981); // Emerald Green (Success)
    } else if (lower.contains('dispatch') || lower.contains('transit')) {
      return const Color(0xFF06B6D4); // Cyan
    } else if (lower.contains('cancel') || lower.contains('lost') || lower.contains('reject')) {
      return const Color(0xFFEF4444); // Crimson Red
    }
    const fallbackPipelineColors = [
      Color(0xFFF59E0B), // Amber
      Color(0xFF2563EB), // Royal Blue
      Color(0xFF10B981), // Emerald Green
      Color(0xFF6366F1), // Indigo
      Color(0xFF06B6D4), // Cyan
      Color(0xFF8B5CF6), // Violet
    ];
    return fallbackPipelineColors[index % fallbackPipelineColors.length];
  }

  static Color resolveCommodityColor(String label, int index) {
    final lower = label.toLowerCase().trim();
    if (lower.contains('split') || lower.contains('yellow') || lower.contains('chana')) {
      return const Color(0xFFCA8A04); // Golden Mustard
    } else if (lower.contains('chilka') || lower.contains('moong')) {
      return const Color(0xFF0F766E); // Deep Teal / Sea Green
    } else if (lower.contains('organic')) {
      return const Color(0xFFC2410C); // Terracotta Rust
    } else if (lower.contains('polish')) {
      return const Color(0xFF7E22CE); // Deep Amethyst Purple
    } else if (lower.contains('toor') || lower.contains('arhar')) {
      return const Color(0xFFE11D48); // Rose Crimson
    } else if (lower.contains('urad') || lower.contains('black')) {
      return const Color(0xFF334155); // Slate Charcoal
    } else if (lower.contains('masoor') || lower.contains('red')) {
      return const Color(0xFFEA580C); // Warm Orange
    }
    // Dedicated commodity palette - distinct from pipeline stages
    const fallbackCommodityColors = [
      Color(0xFF0F766E), // Deep Teal
      Color(0xFF7E22CE), // Purple
      Color(0xFFCA8A04), // Mustard
      Color(0xFFC2410C), // Terracotta
      Color(0xFFE11D48), // Rose
      Color(0xFF334155), // Slate Charcoal
      Color(0xFF059669), // Emerald
      Color(0xFFD97706), // Amber
      Color(0xFF9333EA), // Violet
      Color(0xFF0284C7), // Sky Blue
      Color(0xFF475569), // Cool Grey
    ];
    return fallbackCommodityColors[index % fallbackCommodityColors.length];
  }

  Widget _buildDonutCard(
    BuildContext context,
    String title,
    String subtitle,
    List<String> labels,
    List<num> values, {
    List<Color>? customColors,
    Color Function(String label, int index)? colorResolver,
    // true: the legend shows each slice's real figure (e.g. 327), like the web card, not its percentage.
    bool showValues = false,
  }) {
    final theme = Theme.of(context);
    final fallbackColors = customColors ?? [
      theme.colorScheme.primary,
      Colors.orangeAccent,
      Colors.blueAccent,
      Colors.purpleAccent,
      Colors.teal,
      Colors.indigo,
    ];

    Color getColor(int index) {
      if (colorResolver != null && index < labels.length) {
        return colorResolver(labels[index], index);
      }
      return fallbackColors[index % fallbackColors.length];
    }
    if (labels.isEmpty || values.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)),
            Text(subtitle, style: GoogleFonts.inter(fontSize: 10, color: theme.textTheme.bodyMedium?.color)),
            const SizedBox(height: 8),
            _buildAnalyticsEmptyState(
              context: context,
              icon: Icons.pie_chart_outline_rounded,
              title: "No data available".tr,
              subtitle: "Breakdown will appear as trading activity is recorded.".tr,
            ),
          ],
        ),
      );
    }

    final total = values.fold<double>(0, (sum, item) => sum + item);

    // Compute normalized integer percentages that strictly sum to 100% (Largest Remainder Method)
    final List<int> roundedPercentages = List<int>.filled(labels.length, 0);
    if (total > 0) {
      final List<double> remainders = [];
      int currentSum = 0;
      for (int i = 0; i < values.length; i++) {
        final p = (values[i] / total) * 100.0;
        final floorVal = p.floor();
        roundedPercentages[i] = floorVal;
        remainders.add(p - floorVal);
        currentSum += floorVal;
      }
      int diff = 100 - currentSum;
      if (diff > 0) {
        final order = List<int>.generate(values.length, (i) => i);
        order.sort((a, b) => remainders[b].compareTo(remainders[a]));
        for (int i = 0; i < diff && i < order.length; i++) {
          roundedPercentages[order[i]]++;
        }
      }
    }

    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color)),
          Text(subtitle, style: GoogleFonts.inter(fontSize: 10, color: theme.textTheme.bodyMedium?.color)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                height: 90,
                width: 90,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 20,
                    // Each slice shows its number on the chart, as the web does (QA: point value missing).
                    sections: List.generate(labels.length, (index) {
                      return valuePieSection(
                        value: values[index].toDouble(),
                        total: total,
                        color: getColor(index),
                        radius: 22,
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(labels.length, (index) {
                    final itemColor = getColor(index);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: itemColor, shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              trMonths(labels[index].tr),
                              softWrap: true,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: theme.textTheme.bodyLarge?.color,
                                height: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            showValues ? chartValueLabel(values[index].toDouble()) : "${roundedPercentages[index]}%",
                            style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: itemColor),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWebGtvDealsSection(
    BuildContext context,
    DashboardController controller,
    DashboardModel data,
  ) {
    return Obx(() {
      if (controller.isUpdatingTrend.value) {
        return const GlassCard(
          padding: EdgeInsets.all(16),
          child: SizedBox(
            height: 260,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        );
      }
      final charts = controller.dashboardData.value?.charts ?? data.charts;
      // The selected filter's series; older servers only send the monthly one.
      final period = controller.selectedGtvPeriod.value.toUpperCase();
      final rangeKey = charts.gtvDealsRanges.keys
          .where(period.startsWith)
          .firstOrNull;
      final trend = rangeKey != null ? charts.gtvDealsRanges[rangeKey]! : charts.gtvDeals;
      return _buildWebGtvDealsChart(context, trend, controller);
    });
  }

  Widget buildLegacyGtvDealsSection(
    BuildContext context,
    DashboardController controller,
    DashboardModel data,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "GTV & Deals Trend".tr,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
            Obx(
              () => InkWell(
                onTap: () => _showPeriodFilterDialog(context, controller),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        controller.selectedGtvPeriod.value,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Obx(() {
          if (controller.isUpdatingTrend.value) {
            return const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          final gtvDeals =
              controller.dashboardData.value?.charts.gtvDeals ??
              data.charts.gtvDeals;
          return buildLegacyGtvDealsChart(
            context,
            gtvDeals,
          );
        }),
      ],
    );
  }

  void _showPeriodFilterDialog(
    BuildContext context,
    DashboardController controller,
  ) {
    final periods = [
      '7D (Week)',
      '1M (This Month)',
      '3M (Quarter)',
      '1Y (Year)',
    ];
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    "Select Time Period".tr,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                ),
                const Divider(),
                ...periods.map((p) {
                  return Obx(() {
                    final currentVal = controller.selectedGtvPeriod.value;
                    final isSelected =
                        currentVal == p ||
                        (p.contains('1M') &&
                            (currentVal == 'This Month' ||
                                currentVal == '1M')) ||
                        (p.contains('7D') &&
                            (currentVal == 'This Week' ||
                                currentVal == '7D')) ||
                        (p.contains('3M') &&
                            (currentVal == 'This Quarter' ||
                                currentVal == '3M')) ||
                        (p.contains('1Y') &&
                            (currentVal == 'This Year' || currentVal == '1Y'));
                    return ListTile(
                      title: Text(
                        p.tr,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle,
                              color: theme.colorScheme.primary,
                              size: 20,
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        controller.updateGtvPeriod(p);
                      },
                    );
                  });
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @visibleForTesting
  Widget buildWebGtvDealsChartForTesting(
    BuildContext context,
    GtvDealsChart data,
    DashboardController controller,
  ) =>
      _buildWebGtvDealsChart(context, data, controller);

  static Widget _emptyAxisLabel(double value, TitleMeta meta) => const SizedBox.shrink();

  Widget _buildWebGtvDealsChart(
    BuildContext context,
    GtvDealsChart data,
    DashboardController controller,
  ) {
    final theme = Theme.of(context);
    final count = math.min(
      data.labels.length,
      math.min(data.gtvValues.length, data.dealsValues.length),
    );
    if (count == 0) {
      return GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gross Trade Value & Deals'.tr,
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
            const SizedBox(height: 10),
            Divider(color: theme.dividerColor.withValues(alpha: 0.6)),
            const SizedBox(height: 10),
            _buildAnalyticsEmptyState(
              context: context,
              icon: Icons.trending_up_rounded,
              title: "No trade trend data available".tr,
              subtitle: "Gross trade value and deal volume trends will appear here.".tr,
              height: 180,
            ),
          ],
        ),
      );
    }

    final labels = data.labels.take(count).toList();
    final gtvLakhs = data.gtvValues.take(count).map((value) => value / 100000).toList();
    final deals = data.dealsValues.take(count).map((value) => value.toDouble()).toList();

    // Round axis steps from the data, as the web chart's ticks.
    final gtvAxis = chartAxis(gtvLakhs.fold<double>(0, math.max));
    final dealsAxis = chartAxis(deals.fold<double>(0, math.max), whole: true);
    final gtvTop = gtvAxis.top;
    final gtvInterval = gtvAxis.step;
    final dealsTop = dealsAxis.top;
    final dealsInterval = dealsAxis.step;
    final gtvDecimals = gtvInterval >= 1 ? 0 : (-(math.log(gtvInterval) / math.ln10).floor()).clamp(1, 4);

    String lakhsLabel(double v) => v.abs() < gtvInterval / 100 ? '0' : v.toStringAsFixed(gtvDecimals);
    const gtvColor = Color(0xFFEA7C1C);
    const dealsColor = Color(0xFF4CC9A6);
    // Axis text must stay readable on the dark card.
    final axisColor = theme.brightness == Brightness.dark ? const Color(0xFFE2E8F0) : theme.textTheme.bodySmall?.color;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      child: Column(
        children: [
          // Side by side when both fit, else the range buttons go under the title (longer words in Hindi / Gujarati).
          SizedBox(
            width: double.infinity,
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.start,
              overflowSpacing: 8,
              children: [
                Text(
                  'Gross Trade Value & Deals'.tr,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
                Wrap(
                  runSpacing: 6,
                  children: [
              for (final range in const ['7D', '1M', '3M', '1Y'])
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: InkWell(
                    onTap: () => controller.updateGtvPeriod(range),
                    borderRadius: BorderRadius.circular(7),
                    child: Obx(() {
                      final selected = controller.selectedGtvPeriod.value
                          .toUpperCase()
                          .startsWith(range);
                      return Container(
                        constraints: const BoxConstraints(minWidth: 38),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFFF05A28)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFFF05A28)
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.55,
                                  ),
                          ),
                        ),
                        child: Text(
                          range.tr,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: theme.dividerColor.withValues(alpha: 0.6)),
          const SizedBox(height: 10),
          _chartLegend([
            ('GTV (₹ Lakhs)'.tr, gtvColor),
            ('Deals Closed'.tr, dealsColor),
          ], theme),
          const SizedBox(height: 12),
          SizedBox(
            height: 230,
            child: LayoutBuilder(builder: (context, box) {
              // About 42 px per date inside the plot (the two side axes take about 90).
              final labelStep = math.max(1, (labels.length / math.max(1, ((box.maxWidth - 90) / 42).floor())).ceil());
              return Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: LineChart(
                      LineChartData(
                        minY: 0,
                        maxY: gtvTop,
                        minX: -0.5,
                        maxX: count - 0.5,
                        lineTouchData: const LineTouchData(enabled: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          // Mirror BarChart right axis layout for identical plot rectangle
                          rightTitles: AxisTitles(
                            axisNameWidget: Text(
                              'Deals'.tr,
                              style: GoogleFonts.inter(
                                fontSize: 9,
                                color: Colors.transparent,
                              ),
                            ),
                            sideTitles: const SideTitles(
                              showTitles: true,
                              reservedSize: 32,
                              getTitlesWidget: _emptyAxisLabel,
                            ),
                          ),
                          bottomTitles: const AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 28,
                              getTitlesWidget: _emptyAxisLabel,
                            ),
                          ),
                          leftTitles: AxisTitles(
                            axisNameWidget: Text(
                              '₹ Lakhs'.tr,
                              style: GoogleFonts.inter(fontSize: 9, color: axisColor),
                            ),
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 34,
                              interval: gtvInterval,
                              getTitlesWidget: (value, meta) => Text(
                                lakhsLabel(value),
                                style: GoogleFonts.inter(
                                  fontSize: 8,
                                  color: axisColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        gridData: FlGridData(
                          drawVerticalLine: false,
                          horizontalInterval: gtvInterval,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: theme.dividerColor.withValues(alpha: 0.45),
                            strokeWidth: 1,
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: List.generate(
                              count,
                              (index) => FlSpot(index.toDouble(), gtvLakhs[index]),
                            ),
                            isCurved: true,
                            curveSmoothness: 0.25,
                            color: gtvColor,
                            barWidth: 3,
                            dotData: const FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              color: gtvColor.withValues(alpha: 0.10),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                BarChart(
                  BarChartData(
                    maxY: dealsTop,
                    alignment: BarChartAlignment.spaceAround,
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          return BarTooltipItem(
                            '@count deals'.trParams({'count': '${deals[groupIndex].toInt()}'}),
                            const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),
                    ),
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      // Mirror the LineChart's left axis layout for pixel-perfect plot synchronization
                      leftTitles: AxisTitles(
                        axisNameWidget: Text(
                          '₹ Lakhs'.tr,
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            color: Colors.transparent,
                          ),
                        ),
                        sideTitles: const SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                          getTitlesWidget: _emptyAxisLabel,
                        ),
                      ),
                      rightTitles: AxisTitles(
                        axisNameWidget: Text(
                          'Deals'.tr,
                          style: GoogleFonts.inter(fontSize: 9, color: axisColor),
                        ),
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          interval: dealsInterval,
                          getTitlesWidget: (value, meta) {
                            if (value < -0.01 || value > dealsTop + 0.01) {
                              return const SizedBox.shrink();
                            }
                            return value % 1 != 0
                                ? const SizedBox.shrink()
                                : Text(
                                    value.toInt().toString(),
                                    style: GoogleFonts.inter(
                                      fontSize: 8,
                                      color: axisColor,
                                    ),
                                  );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            // Every [labelStep]th date (counted back from the latest), so they never collide.
                            if (index < 0 || index >= labels.length || (labels.length - 1 - index) % labelStep != 0) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Text(
                                trMonths(labels[index].tr),
                                style: GoogleFonts.inter(
                                  fontSize: 9,
                                  color: axisColor,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(count, (index) {
                      return BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: deals[index],
                            width: count > 8 ? 10 : 18,
                            color: dealsColor.withValues(alpha: 0.62),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget buildLegacyGtvDealsChart(
    BuildContext context,
    GtvDealsChart data, [
    String period = '1M (This Month)',
  ]) {
    final theme = Theme.of(context);
    if (data.labels.isEmpty) return const SizedBox();

    List<String> labels = List<String>.from(data.labels);
    List<double> gtvValues = List<double>.from(data.gtvValues);

    final norm = period.toLowerCase();
    if (norm.contains('7d') || norm.contains('week')) {
      final now = DateTime.now();
      labels = List.generate(7, (i) {
        final d = now.subtract(Duration(days: 6 - i));
        return "${d.day}/${d.month}";
      });
      final total = gtvValues.isNotEmpty ? gtvValues.last : 720000.0;
      gtvValues = [
        total * 0.05,
        total * 0.10,
        total * 0.15,
        total * 0.20,
        total * 0.25,
        total * 0.15,
        total * 0.10,
      ];
    } else if (norm.contains('1m') || norm.contains('this month')) {
      labels = ['Wk 1'.tr, 'Wk 2'.tr, 'Wk 3'.tr, 'Wk 4'.tr];
      final total = gtvValues.isNotEmpty ? gtvValues.last : 720000.0;
      gtvValues = [total * 0.15, total * 0.25, total * 0.35, total * 0.25];
    } else if (norm.contains('3m') || norm.contains('quarter')) {
      if (labels.length >= 3) {
        labels = labels.sublist(labels.length - 3);
        gtvValues = gtvValues.sublist(gtvValues.length - 3);
      }
    } else if (norm.contains('1y') || norm.contains('year')) {
      // 1 Year: full months list from API
    }

    double maxY = gtvValues.isNotEmpty
        ? gtvValues.reduce((a, b) => a > b ? a : b)
        : 10;
    if (maxY == 0) maxY = 10;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        height: 180,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: maxY * 1.25,
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  return BarTooltipItem(
                    "₹${rod.toY.toInt()}",
                    const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  );
                },
              ),
            ),
            titlesData: FlTitlesData(
              show: true,
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    if (value.toInt() >= 0 && value.toInt() < labels.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          trMonths(labels[value.toInt()].tr),
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w600,
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      );
                    }
                    return const Text('');
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  interval: maxY / 4 > 0 ? maxY / 4 : 10,
                  getTitlesWidget: (value, meta) {
                    if (value == 0) return const Text('');
                    // Small values used to all read "0k".
                    return Text(
                      compactInr(value),
                      style: TextStyle(
                        fontSize: 8,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    );
                  },
                ),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (val) => FlLine(
                color: theme.dividerColor.withValues(alpha: 0.3),
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
            ),
            borderData: FlBorderData(show: false),
            barGroups: List.generate(labels.length, (index) {
              return BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: gtvValues[index],
                    color: theme.colorScheme.primary,
                    width: labels.length > 7 ? 6 : 12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// An on-time % as the web dashboard shows it: one decimal (76.9), no ".0" on whole numbers (100).
String slaPercentText(double value) {
  final text = value.toStringAsFixed(1);
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}
