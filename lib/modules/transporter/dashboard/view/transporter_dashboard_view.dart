import 'package:daalsetu/widgets/chart_tooltips.dart';
import 'package:daalsetu/widgets/dashboard_period_bar.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import 'package:fl_chart/fl_chart.dart';

import '../controller/transporter_dashboard_controller.dart';
import '../../company/controller/transporter_company_controller.dart';
import '../../bidding/view/transporter_bidding_view.dart';
import '../../../../services/notification_services.dart';
import '../../../../theme/glass_widgets.dart';
import '../../../../routes/app_routes.dart';
import '../../../../widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/account_status_card.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import 'package:daalsetu/widgets/dashboard_today.dart';
import 'package:daalsetu/widgets/dashboard_identity.dart';
import 'package:daalsetu/widgets/language_picker_sheet.dart';

/// Mirrors the web transporter dashboard: KPIs, trend, delivery status and routes.
/// The web menu items (shipment offers, my deals, drivers, vehicles, company,
/// branches) live in the side drawer, like the buyer and admin panels.
class TransporterDashboardView extends StatelessWidget {
  TransporterDashboardView({super.key});

  final TransporterDashboardController controller = Get.put(
    TransporterDashboardController(),
  );
  final TransporterCompanyController companyController = Get.put(
    TransporterCompanyController(),
  );

  static const Color _gold = Color(0xFFFFB300);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: _buildAppBar(context),
      body: Obx(() {
        if (controller.isLoading.value && controller.kpis.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: _gold));
        }
        return RefreshIndicator(
          color: _gold,
          onRefresh: () async {
            await Future.wait([
              controller.fetchDashboardOverview(),
              DashboardTodayController.reload('transporter'),
              companyController.fetchCompanies(),
              KycStatusGate.refreshAccount(),
            ]);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              // KYC / company / branch message: inside the dashboard, under the header.
              const AccountStatusCard(padding: EdgeInsets.only(top: 4, bottom: 12)),
              _buildHero(context),
              const SizedBox(height: 12),
              const DashboardQuickActions(role: 'transporter'),
              const SizedBox(height: 10),
              const DashboardTodayBoard(role: 'transporter'),
              const SizedBox(height: 18),
              _sectionTitle(context, "Business summary"),
              const SizedBox(height: 8),
              DashboardPeriodBar(onChanged: controller.fetchDashboardOverview),
              if (controller.errorMessage.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  controller.errorMessage.value,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              _sectionTitle(context, "Overview KPIs"),
              const SizedBox(height: 12),
              _buildKpiGrid(context),
              const SizedBox(height: 24),
              _sectionTitle(context, "Analytics Overview"),
              const SizedBox(height: 12),
              _buildTrendCard(context),
              const SizedBox(height: 16),
              _buildDeliveryStatusCard(context),
              const SizedBox(height: 16),
              _buildTransportTypesCard(context),
              const SizedBox(height: 16),
              _buildTopRoutesCard(context),
            ],
          ),
        );
      }),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return HeroHeader(
      leading: Builder(
        builder: (ctx) => IconButton(
          tooltip: 'Open navigation menu',
          icon: const Icon(Icons.menu_rounded, color: Colors.white),
          onPressed: () => AppShell.openDrawer(activeKey: 'dashboard'),
        ),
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
          StatefulBuilder(
            builder: (context, setState) => FutureBuilder<int>(
              future: NotificationServices.getUnreadCount(
                silent: true,
              ).catchError((_) => 0),
              builder: (context, snapshot) {
                final unread = snapshot.data ?? 0;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(
                        IconlyLight.notification,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: () async {
                        await Get.toNamed(AppRoutes.transporterNotifications);
                        setState(() {});
                      },
                    ),
                    if (unread > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            unread > 99 ? '99+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final name = controller.username.value.isEmpty
        ? 'Transporter'.tr
        : controller.username.value;
    final kyc = controller.kycStatus.value.trim();
    // Branch name and code from the profile; any other branches the account has follow by code.
    final branch = approvedBranch();
    final otherCodes = controller.branchCodes.where((code) => code != branch.code).join(', ');
    final branchText = branch.name.isEmpty
        ? (controller.branchCodes.isEmpty ? '' : '${'Code'.tr}: ${controller.branchCodes.join(', ')}')
        : [branchLine(branch.name, branch.code), if (otherCodes.isNotEmpty) '${'Also'.tr}: $otherCodes'].join(' • ');

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black26
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "${'Hello'.tr}, ",
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: theme.textTheme.titleMedium?.color,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            name,
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFE65100),
                            ),
                          ),
                        ),
                        const Text(" 👋", style: TextStyle(fontSize: 20)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Fleet Operations & Transit Overview".tr,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF282828)
                        : const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFFFB300).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        IconlyBold.home,
                        size: 14,
                        color: Color(0xFFE65100),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          branchText.isEmpty ? 'No branch assigned'.tr : '${'Branch'.tr}: $branchText',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.grey.shade300
                                : const Color(0xFF5D4037),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (kyc.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: kyc.toLowerCase() == 'approved'
                        ? const Color(0xFF2E7D32).withValues(alpha: 0.12)
                        : const Color(0xFFE65100).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: kyc.toLowerCase() == 'approved'
                          ? const Color(0xFF2E7D32).withValues(alpha: 0.3)
                          : const Color(0xFFE65100).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    "${'KYC'.tr}: ${kyc.toUpperCase().replaceAll('_', ' ').tr}",
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: kyc.toLowerCase() == 'approved'
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFFE65100),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: _gold,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text.tr,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
      ],
    );
  }

  Widget _buildKpiGrid(BuildContext context) {
    final k = controller.kpis;
    String v(String key, [String fallback = '—']) =>
        k[key] == null ? fallback : '${k[key]}';
    final cards = <(String, String, String, IconData, VoidCallback?)>[
      (
        "Earnings (MTD)".tr,
        v('earn', '₹0.00'),
        v('earnDelta', ''),
        Icons.currency_rupee,
        // Same targets as the web dashboard KPIs (My Contract Bids page).
        () => Get.to(
          () => const TransporterBiddingView(
            myBidsOnly: true,
            initialStatus: 'all',
          ),
        ),
      ),
      (
        "Active Shipments".tr,
        v('active', '0'),
        "${'Pickup due'.tr}: ${v('pickupDue', '0')}",
        IconlyLight.bag,
        () => Get.to(
          () => const TransporterBiddingView(
            myBidsOnly: true,
            initialStatus: 'active',
          ),
        ),
      ),
      (
        "Bids Waiting".tr,
        v('pendingBids', '0'),
        "",
        IconlyLight.time_circle,
        () => Get.to(
          () => const TransporterBiddingView(
            myBidsOnly: true,
            initialStatus: 'pending',
          ),
        ),
      ),
      (
        "Delivered (MTD)".tr,
        v('delivered', '0'),
        "${'Of dispatched loads'.tr}: ${v('onTime')}",
        IconlyLight.tick_square,
        () => Get.to(
          () => const TransporterBiddingView(
            myBidsOnly: true,
            initialStatus: 'delivered',
          ),
        ),
      ),
      (
        "In Transit".tr,
        v('inTransit', '0'),
        "${'Avg delivery time'.tr}: ${v('avgTime')}",
        Icons.local_shipping_outlined,
        () => Get.to(
          () => const TransporterBiddingView(
            myBidsOnly: true,
            initialStatus: 'in_transit',
          ),
        ),
      ),
      (
        "Fleet Utilization".tr,
        v('util', '0%'),
        "${'Vehicles'.tr}: ${v('vehicles', '0')}",
        IconlyLight.chart,
        () => Get.toNamed(AppRoutes.transporterVehicles),
      ),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: cards
            .map(
              (c) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SizedBox(
                  width: 145,
                  height: 132,
                  child: _kpiCard(context, c.$1, c.$2, c.$3, c.$4, onTap: c.$5),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _kpiCard(
    BuildContext context,
    String title,
    String value,
    String subtitle,
    IconData icon, {
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black26
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB300).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 18, color: const Color(0xFFE65100)),
                ),
                const Spacer(),
                Text(
                  title.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF2E1500),
                    ),
                  ),
                ),
                FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                  ),
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrendCard(BuildContext context) {
    final theme = Theme.of(context);
    final range = controller.currentRange;
    final earnings = range['earnings'] ?? const ChartSeries([], []);
    final shipments = range['shipments'] ?? const ChartSeries([], []);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Earnings & Shipments Trend".tr,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: ['7D', '1M', '3M', '1Y']
                .map(
                  (key) => ChoiceChip(
                    label: Text(key),
                    selected: controller.selectedRange.value == key,
                    selectedColor: _gold,
                    onSelected: (_) => controller.selectedRange.value = key,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          // An all-zero period still shows the chart (zero line, 0-1.0 axes) like the web;
          // the message is only for a period with no buckets at all.
          if (earnings.labels.isEmpty && shipments.labels.isEmpty)
            _buildAnalyticsEmptyState(
              context: context,
              icon: Icons.trending_up_rounded,
              title: "No accepted shipments in this period".tr,
              subtitle: "Earnings and shipment activity will be plotted here.".tr,
              height: 140,
            )
          else ...[
            const SizedBox(height: 16),
            // Legends matching the web application
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.deepOrange, width: 2.5),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "Earnings (₹ Lakhs)".tr,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
                const SizedBox(width: 20),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _gold.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "Shipments".tr,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Combined Chart with Dual Axis (Left: Earnings, Right: Shipments)
            SizedBox(
              height: 220,
              child: _buildCombinedChart(context, earnings, shipments),
            ),
          ],
        ],
      ),
    );
  }

  static ({double max, double interval, int decimals}) _calculateScale(
    double maxRaw,
    int divisions, {
    bool isInteger = false,
    double fallbackMax = 1.0,
  }) {
    if (maxRaw <= 0) {
      // Empty period: 0, 0.2 ... 1.0 on both axes, as on the web chart.
      return (max: 1.0, interval: 0.2, decimals: 1);
    }

    if (isInteger) {
      // Clean integer shipment scales matching web panel
      if (maxRaw <= 2.0) {
        return (max: 2.0, interval: 0.4, decimals: 1);
      } else if (maxRaw <= 5.0) {
        return (max: 5.0, interval: 1.0, decimals: 0);
      } else if (maxRaw <= 10.0) {
        return (max: 10.0, interval: 2.0, decimals: 0);
      }
    }

    final rawInterval = maxRaw / divisions;
    final exponent = (log(rawInterval) / ln10).floor();
    final fraction = rawInterval / pow(10, exponent);

    double niceFraction;
    if (fraction <= 1.0) {
      niceFraction = 1.0;
    } else if (fraction <= 2.0) {
      niceFraction = 2.0;
    } else if (fraction <= 2.5) {
      niceFraction = 2.5;
    } else if (fraction <= 4.0) {
      niceFraction = 4.0;
    } else if (fraction <= 5.0) {
      niceFraction = 5.0;
    } else {
      niceFraction = 10.0;
    }

    var interval = double.parse(
      (niceFraction * pow(10, exponent)).toStringAsFixed(4),
    );
    var max = double.parse(
      ((maxRaw / interval).ceil() * interval).toStringAsFixed(4),
    );
    while (max < maxRaw) {
      max = double.parse((max + interval).toStringAsFixed(4));
    }

    int decimals = 0;
    if (interval < 1.0) {
      if ((interval * 10).roundToDouble() == (interval * 10)) {
        decimals = 1;
      } else if ((interval * 100).roundToDouble() == (interval * 100)) {
        decimals = 2;
      } else {
        decimals = 3;
      }
    }

    return (max: max, interval: interval, decimals: decimals);
  }

  Widget _buildCombinedChart(
    BuildContext context,
    ChartSeries earnings,
    ChartSeries shipments,
  ) {
    final theme = Theme.of(context);
    final labels = earnings.labels.isNotEmpty
        ? earnings.labels
        : shipments.labels;
    final int count = labels.length;

    // Use 6 intervals matching the Web Transporter Dashboard grid
    const int divisions = 6;

    final maxEarnRaw = earnings.values.isEmpty
        ? 0.0
        : earnings.values.reduce((a, b) => a > b ? a : b);
    final earnScale = _calculateScale(maxEarnRaw, divisions, fallbackMax: 0.12);

    final maxShipRaw = shipments.values.isEmpty
        ? 0.0
        : shipments.values.reduce((a, b) => a > b ? a : b);
    final shipScale = _calculateScale(
      maxShipRaw,
      divisions,
      isInteger: true,
      fallbackMax: 2.0,
    );

    final double barWidth = count <= 3
        ? 42.0
        : (count <= 7 ? 22.0 : (count <= 12 ? 14.0 : 8.0));

    final axisTextStyle = TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w500,
      color: theme.textTheme.bodySmall?.color ?? Colors.grey.shade600,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            // Layer 1: Background grid, Bottom X-Axis labels, and Right Axis (Shipments)
            Positioned.fill(
              child: BarChart(
                BarChartData(
                  barTouchData: cleanNumberBarTouch(),
                  // Bar centres at (i + 0.5) / count, matching the line's x range below.
                  alignment: BarChartAlignment.spaceAround,
                  minY: 0,
                  maxY: shipScale.max,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: shipScale.interval,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: theme.dividerColor.withValues(alpha: 0.35),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      bottom: BorderSide(
                        color: theme.dividerColor.withValues(alpha: 0.5),
                        width: 1,
                      ),
                      left: BorderSide.none,
                      right: BorderSide.none,
                      top: BorderSide.none,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize:
                            46, // Reserved for Earnings scale on the left
                        getTitlesWidget: _emptyTitleWidget,
                      ),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        interval: shipScale.interval,
                        getTitlesWidget: (value, meta) {
                          if (value < 0 || value > shipScale.max + 0.001) {
                            return const SizedBox.shrink();
                          }
                          final formatted = value == value.roundToDouble()
                              ? value.toInt().toString()
                              : value.toStringAsFixed(1);
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Text(formatted, style: axisTextStyle),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 26,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= count || value != i.toDouble()) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(labels[i], style: axisTextStyle),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (int i = 0; i < count; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: i < shipments.values.length
                                ? shipments.values[i]
                                : 0.0,
                            color: _gold.withValues(alpha: 0.85),
                            width: barWidth,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(4),
                              topRight: Radius.circular(4),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            // Layer 2: Foreground Smooth Curved Line (Earnings in ₹ Lakhs) with Left Axis
            Positioned.fill(
              child: LineChart(
                LineChartData(
                  // -0.5 .. count-0.5 puts each point over its bar (it used to run
                  // edge to edge, so points and bars did not line up).
                  minX: -0.5,
                  maxX: count - 0.5,
                  minY: 0,
                  maxY: earnScale.max,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize:
                            36, // Reserve same width as Right Axis to match coordinates
                        getTitlesWidget: _emptyTitleWidget,
                      ),
                    ),
                    bottomTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 26, // Reserve same width as Bottom Axis
                        getTitlesWidget: _emptyTitleWidget,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 46,
                        interval: earnScale.interval,
                        getTitlesWidget: (value, meta) {
                          if (value < 0 || value > earnScale.max + 0.0001) {
                            return const SizedBox.shrink();
                          }
                          final formatted = value == 0
                              ? "0"
                              : value.toStringAsFixed(earnScale.decimals);
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              formatted,
                              textAlign: TextAlign.right,
                              style: axisTextStyle,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (int i = 0; i < count; i++)
                          FlSpot(
                            i.toDouble(),
                            i < earnings.values.length
                                ? earnings.values[i]
                                : 0.0,
                          ),
                      ],
                      isCurved: true,
                      curveSmoothness: 0.25,
                      preventCurveOverShooting: true,
                      preventCurveOvershootingThreshold: 0.0,
                      color: Colors.deepOrange,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) =>
                            FlDotCirclePainter(
                              radius: 4,
                              color: Colors.deepOrange,
                              strokeWidth: 2,
                              strokeColor: Colors.white,
                            ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.deepOrange.withValues(alpha: 0.08),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static Widget _emptyTitleWidget(double value, TitleMeta meta) {
    return const SizedBox.shrink();
  }

  Widget _buildAnalyticsEmptyState({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    double height = 120,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SizedBox(
      height: height,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          // On a narrow phone the wrapped text is taller than the box: scale it down instead of overflowing.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(
                        0xFFE65100,
                      ).withValues(alpha: isDark ? 0.18 : 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 22, color: const Color(0xFFE65100)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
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
                      color: theme.textTheme.bodyMedium?.color?.withValues(
                        alpha: 0.7,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeliveryStatusCard(BuildContext context) {
    final status = controller.deliveryStatus.value;
    const colors = [Colors.green, Color(0xFFFFC107), Colors.blue, Colors.red];
    final total = status.values.fold<double>(0, (a, b) => a + b);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Delivery Status".tr,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          if (total == 0)
            _buildAnalyticsEmptyState(
              context: context,
              icon: Icons.local_shipping_outlined,
              title: "No deliveries yet".tr,
              subtitle:
                  "Completed and active delivery statuses will appear here.".tr,
              height: 130,
            )
          else
            Row(
              children: [
                SizedBox(
                  height: 130,
                  width: 130,
                  child: PieChart(
                    PieChartData(
                      centerSpaceRadius: 34,
                      sectionsSpace: 2,
                      sections: [
                        for (var i = 0; i < status.values.length; i++)
                          if (status.values[i] > 0)
                            valuePieSection(
                              value: status.values[i],
                              total: status.values.fold<double>(
                                0,
                                (a, b) => a + b,
                              ),
                              color: colors[i % colors.length],
                              radius: 26,
                              fontSize: 10,
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < status.labels.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: colors[i % colors.length],
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  status.labels[i].tr,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Text(
                                status.values.length > i
                                    ? status.values[i].toInt().toString()
                                    : '0',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildTransportTypesCard(BuildContext context) {
    final theme = Theme.of(context);
    final series = controller.transportTypes.value;
    final totalVehicles = series.values.fold<double>(0, (a, b) => a + b);

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  IconlyLight.discovery,
                  size: 16,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "Transport Types".tr,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (series.labels.isEmpty)
            _buildAnalyticsEmptyState(
              context: context,
              icon: Icons.directions_bus_outlined,
              title: "No vehicle fleet data yet".tr,
              subtitle:
                  "Vehicle fleet breakdown will appear once vehicles are assigned.".tr,
              height: 120,
            )
          else ...[
            for (var i = 0; i < series.labels.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        series.labels[i].capitalizeFirst ?? series.labels[i],
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "${series.values.length > i ? series.values[i].toInt() : 0} ${'vehicles'.tr}",
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: totalVehicles > 0 && series.values.length > i
                          ? (series.values[i] / totalVehicles).clamp(0.0, 1.0)
                          : 1.0,
                      minHeight: 6,
                      backgroundColor: theme.dividerColor.withValues(
                        alpha: 0.15,
                      ),
                      valueColor: const AlwaysStoppedAnimation<Color>(_gold),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildTopRoutesCard(BuildContext context) {
    final theme = Theme.of(context);
    final series = controller.topRoutes.value;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  IconlyLight.location,
                  size: 16,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "Top Routes (Trips)".tr,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (series.labels.isEmpty)
            _buildAnalyticsEmptyState(
              context: context,
              icon: Icons.alt_route_rounded,
              title: "No route trips completed yet".tr,
              subtitle:
                  "Frequent transit routes will be listed as shipments complete.".tr,
              height: 120,
            )
          else ...[
            for (var i = 0; i < series.labels.length; i++) ...[
              if (i > 0) const Divider(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.route_outlined,
                    size: 18,
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      series.labels[i],
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      "${series.values.length > i ? series.values[i].toInt() : 0} ${'trips'.tr}",
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
