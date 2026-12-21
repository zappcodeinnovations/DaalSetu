import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';

import '../../../theme/app_theme.dart';
import '../../../routes/app_routes.dart';
import '../../contracts/view/contract_view.dart';
import '../../nav_bar/controller/nav_controller.dart';
import '../model/dashboard_model.dart';
import 'admin_deals_in_negotiation_view.dart';
import '../../../utils/money_format.dart';
import 'package:daalsetu/widgets/app_shell.dart';

class AdminOverviewKpisView extends StatefulWidget {
  final KpiModel kpis;
  final String initialCategory;

  const AdminOverviewKpisView({
    super.key,
    required this.kpis,
    this.initialCategory = 'All',
  });

  @override
  State<AdminOverviewKpisView> createState() => _AdminOverviewKpisViewState();
}

class _AdminOverviewKpisViewState extends State<AdminOverviewKpisView> {
  late String _selectedCategory;

  void _openContracts() {
    if (Get.isRegistered<BottomNavController>()) {
      Get.back();
      Get.find<BottomNavController>().changeIndex(1);
    } else {
      Get.to(() => const ContractsScreen());
    }
  }

  final List<String> _categories = const [
    'All',
    'Trading & Finance',
    'Contracts',
    'Logistics',
    'Network',
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final k = widget.kpis;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          "Overview KPIs & Metrics".tr,
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: AppBarLeading(child: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Get.back(),
        )), leadingWidth: AppBarLeading.widthFor(context, hasChild: true),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Summary Header Card ──────────────────────────────────────
            _buildHeaderBanner(context, isDark),
            const SizedBox(height: 18),

            // ── Category Filter Chips ────────────────────────────────────────
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: _categories.map((cat) {
                  final isSelected = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        cat.tr, // display only; _selectedCategory keeps the English value
                        style: TextStyle(
                          color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 12,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppTheme.primaryGold,
                      backgroundColor: isDark ? const Color(0xFF1E2638) : Colors.grey.shade200,
                      onSelected: (val) {
                        if (val) setState(() => _selectedCategory = cat);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // ── Category 1: Trading & Finance ────────────────────────────────
            if (_selectedCategory == 'All' || _selectedCategory == 'Trading & Finance') ...[
              _buildSectionTitle(context, "Trading & Finance".tr),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Gross Trade Value (GTV MTD)".tr,
                value: formatInr(k.gtvMtd),
                subtitle: "Total turnover across executed deals this month".tr,
                icon: IconlyLight.graph,
                accentColor: const Color(0xFF2563EB),
                isDark: isDark,
                actionLabel: "View Contracts".tr,
                onActionTap: _openContracts,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Brokerage Earned (MTD)".tr,
                value: formatInr(k.brokerageEarnedMtd),
                subtitle: "Platform brokerage revenue earned MTD".tr,
                icon: IconlyLight.wallet,
                accentColor: const Color(0xFF059669),
                isDark: isDark,
                actionLabel: "View Brokerage Bills".tr,
                onActionTap: () => Get.toNamed(AppRoutes.adminBrokerageBills),
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Average Brokerage Rate".tr,
                value: '₹@brokerageRate / Qtl'.trParams({'brokerageRate': '${k.brokerageRate}'}),
                subtitle: "Weighted commission yield per quintal traded".tr,
                icon: IconlyLight.discount,
                accentColor: const Color(0xFFD97706),
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Payments Overdue".tr,
                value: '@count Accounts'.trParams({'count': '${k.paymentsOverdue}'}),
                subtitle: "Parties with settlement delays beyond SLA terms".tr,
                icon: IconlyLight.danger,
                accentColor: const Color(0xFFDC2626),
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "At-Risk Financial Volume".tr,
                value: formatInr(k.atRiskAmount),
                subtitle: "Total deal value currently flag-marked for delayed payment".tr,
                icon: IconlyLight.shield_fail,
                accentColor: const Color(0xFFE11D48),
                isDark: isDark,
              ),
              const SizedBox(height: 22),
            ],

            // ── Category 2: Contracts & Deals ────────────────────────────────
            if (_selectedCategory == 'All' || _selectedCategory == 'Contracts') ...[
              _buildSectionTitle(context, "Contracts & Deals".tr),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Active Contracts".tr,
                value: "${k.activeContracts}",
                subtitle: "B2B trading contracts currently open or in-progress".tr,
                icon: IconlyLight.document,
                accentColor: AppTheme.primaryGold,
                isDark: isDark,
                actionLabel: "View All Contracts".tr,
                onActionTap: _openContracts,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Pending Dispatches".tr,
                value: "${k.pendingDispatches}",
                subtitle: "Shipments awaiting truck loading or delivery challan release".tr,
                icon: IconlyLight.time_circle,
                accentColor: const Color(0xFFF59E0B),
                isDark: isDark,
                actionLabel: "View Delivery Challans".tr,
                onActionTap: () => Get.toNamed(AppRoutes.adminDeliveryChallans, arguments: {'status': 'pending'}),
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Final Deals Closed (MTD)".tr,
                value: "${k.finalDealsMtd}",
                subtitle: "Fully signed and verified deals this month".tr,
                icon: IconlyLight.tick_square,
                accentColor: const Color(0xFF10B981),
                isDark: isDark,
                actionLabel: "View Contract History".tr,
                onActionTap: () => Get.toNamed(AppRoutes.adminContractHistory),
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Deals in Negotiation".tr,
                value: "${k.dealsInNegotiation}",
                subtitle: "Live counter-offers between buyers and sellers".tr,
                icon: IconlyLight.swap,
                accentColor: const Color(0xFF8B5CF6),
                isDark: isDark,
                actionLabel: "View Deals in Negotiation".tr,
                onActionTap: () => Get.to(() => const AdminDealsInNegotiationView()),
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Avg Time to Contract (TTC)".tr,
                value: '@count Days'.trParams({'count': '${k.avgTtcDays}'}),
                subtitle: "Average turnaround from offer placement to contract signature".tr,
                icon: IconlyLight.calendar,
                accentColor: const Color(0xFF0284C7),
                isDark: isDark,
              ),
              const SizedBox(height: 22),
            ],

            // ── Category 3: Logistics & Operations ───────────────────────────
            if (_selectedCategory == 'All' || _selectedCategory == 'Logistics') ...[
              _buildSectionTitle(context, "Logistics & Operations".tr),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "On-Time Delivery (OTD %)".tr,
                value: "${k.otdPercent % 1 == 0 ? k.otdPercent.toInt() : k.otdPercent}%",
                subtitle: "Percentage of shipments delivered within scheduled SLA".tr,
                icon: IconlyLight.send,
                accentColor: const Color(0xFF059669),
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Average Transit Time".tr,
                value: '@count Days'.trParams({'count': '${k.avgTransitDays}'}),
                subtitle: "Mean transit duration between dispatch and warehouse receipt".tr,
                icon: IconlyLight.location,
                accentColor: const Color(0xFF6366F1),
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Fleet Capacity Utilized".tr,
                value: "${k.capacityUtilized % 1 == 0 ? k.capacityUtilized.toInt() : k.capacityUtilized}%",
                subtitle: "Percentage of contracted transport tonnage utilized".tr,
                icon: IconlyLight.chart,
                accentColor: const Color(0xFF3B82F6),
                isDark: isDark,
              ),
              // Open Complaints & Issues is switched off (kept, commented out, in case it comes back).
              // const SizedBox(height: 10),
              // _buildDetailedKpiCard(
              //   context,
              //   title: "Open Complaints & Issues",
              //   value: "${k.openComplaints}",
              //   subtitle: "Active tickets regarding quality, logistics or weight mismatch",
              //   icon: IconlyLight.info_circle,
              //   accentColor: const Color(0xFFEF4444),
              //   isDark: isDark,
              //   actionLabel: "View Complaints",
              //   onActionTap: () => Get.toNamed(AppRoutes.adminComplaints),
              // ),
              const SizedBox(height: 22),
            ],

            // ── Category 4: Network & Ecosystem ──────────────────────────────
            if (_selectedCategory == 'All' || _selectedCategory == 'Network') ...[
              _buildSectionTitle(context, "Network & Ecosystem".tr),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Active Sellers".tr,
                value: "${k.activeSellers}",
                subtitle: "Verified agro-processors, millers & stockists trading actively".tr,
                icon: IconlyLight.user,
                accentColor: AppTheme.primaryGold,
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Active Buyers".tr,
                value: "${k.activeBuyers}",
                subtitle: "Procurement entities, distributors & FMCG buyers".tr,
                icon: IconlyLight.user,
                accentColor: const Color(0xFF0284C7),
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Active Transporters".tr,
                value: "${k.activeTransporters}",
                subtitle: "Vetted freight operators and logistics fleet partners".tr,
                icon: IconlyLight.work,
                accentColor: const Color(0xFF10B981),
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Operating Branches".tr,
                value: "${k.branches}",
                subtitle: "Company regional branches & trading mandi desks".tr,
                icon: IconlyLight.home,
                accentColor: const Color(0xFF8B5CF6),
                isDark: isDark,
                actionLabel: "Branch Performance".tr,
                onActionTap: () => Get.toNamed(AppRoutes.adminBranchReports),
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Active Sub-Admins".tr,
                value: "${k.adminsActive}",
                subtitle: "Team members with operational role privileges".tr,
                icon: IconlyLight.profile,
                accentColor: const Color(0xFF64748B),
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildDetailedKpiCard(
                context,
                title: "Listed Commodity SKUs".tr,
                value: "${k.listedSkus}",
                subtitle: "Active pulses, grains & graded items on the board".tr,
                icon: IconlyLight.category,
                accentColor: const Color(0xFFEC4899),
                isDark: isDark,
              ),
              const SizedBox(height: 22),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBanner(BuildContext context, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E2638), const Color(0xFF111827)]
              : [const Color(0xFFFFFBEB), const Color(0xFFFEF3C7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryGold.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGold.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(IconlyBold.chart, color: AppTheme.primaryGold, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Key Performance Indicators".tr,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      "Real-time operational & business health metrics".tr,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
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

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title.tr,
      style: GoogleFonts.poppins(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).textTheme.bodyLarge?.color,
      ),
    );
  }

  Widget _buildDetailedKpiCard(
    BuildContext context, {
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required bool isDark,
    String? actionLabel,
    VoidCallback? onActionTap,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2638) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF2C394F) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (actionLabel != null && onActionTap != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onActionTap,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                // Flexible + ellipsis: long labels (and Hindi/Gujarati words) overflowed the card.
                icon: Flexible(
                  child: Text(
                    actionLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ),
                label: Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
