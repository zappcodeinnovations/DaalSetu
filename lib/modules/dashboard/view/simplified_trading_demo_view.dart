import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/app_shell.dart';

/// Complete, full-scale interactive prototype demonstrating the simplified
/// architecture for DaalSetu. Shows where ALL 15+ cards, metrics, charts,
/// and workflows live in an organized, beautiful, consumer-grade hierarchy.
class SimplifiedTradingDemoView extends StatefulWidget {
  const SimplifiedTradingDemoView({super.key});

  @override
  State<SimplifiedTradingDemoView> createState() => _SimplifiedTradingDemoViewState();
}

class _SimplifiedTradingDemoViewState extends State<SimplifiedTradingDemoView> {
  bool isBuyerMode = true;
  int currentTab = 0; // 0: Home, 1: Live Market, 2: Negotiations/Deals, 3: Analytics & Reports, 4: Logistics

  // Analytics filter tab
  String selectedPeriod = "MTD";

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(136),
        child: HeroHeader(
          leading: const AppBarLeading(),
          titleWidget: Row(
            children: [
              Image.asset(
                'assets/images/app_name.png',
                height: 28,
                fit: BoxFit.contain,
                color: Colors.white,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: Text(
                  "COMPLETE PROTOTYPE",
                  style: GoogleFonts.inter(
                    fontSize: 8.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFFFD54F),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          trailing: Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  setState(() => isBuyerMode = !isBuyerMode);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isBuyerMode ? Icons.shopping_bag_outlined : Icons.storefront_outlined,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isBuyerMode ? "Buyer View" : "Seller View",
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.swap_horiz, size: 16, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ),
          title: "Namaste, Umesh Rathor 🙏",
          subtitle: isBuyerMode
              ? "Akola Pulse Market • 3 Deliveries Pending"
              : "Shree Ganesh Dall Mill • 5 Inquiries Received",
          bottomSpacing: 6,
          preferredHeight: 136,
        ),
      ),
      body: _buildCurrentTabBody(context, isDark),
      bottomNavigationBar: _buildBottomNavigationBar(context, isDark),
    );
  }

  Widget _buildCurrentTabBody(BuildContext context, bool isDark) {
    switch (currentTab) {
      case 0:
        return _buildHomeTab(context, isDark);
      case 1:
        return _buildMarketTab(context, isDark);
      case 2:
        return _buildNegotiationsTab(context, isDark);
      case 3:
        return _buildAnalyticsTab(context, isDark);
      case 4:
        return _buildLogisticsTab(context, isDark);
      default:
        return _buildHomeTab(context, isDark);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 1. HOME TAB (Trading Desk, Live Status, Essential KPIs & Smart Navigation)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildHomeTab(BuildContext context, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Quick Trading Action Desk ─────────────────────────────────────
          _buildHeroActionDesk(context, isDark),
          const SizedBox(height: 16),

          // ── 4 Essential KPIs (Always Front & Center) ──────────────────────
          _buildEssentialKPIs(context, isDark),
          const SizedBox(height: 20),

          // ── Urgent Action Required (Negotiations) ─────────────────────────
          _buildSectionHeader(
            context,
            title: isBuyerMode ? "Active Negotiations & Deals" : "Incoming Buyer RFQs",
            badge: "2 Action Required",
            actionText: "View All (4)",
            onActionTap: () => setState(() => currentTab = 2),
          ),
          const SizedBox(height: 10),
          _buildUrgentDealCard(context, isDark),
          const SizedBox(height: 20),

          // ── Live Dispatch / Logistics Snapshot ────────────────────────────
          _buildSectionHeader(
            context,
            title: "Live Dispatches (Challans)",
            badge: "1 In Transit",
            actionText: "Track All",
            onActionTap: () => setState(() => currentTab = 4),
          ),
          const SizedBox(height: 10),
          _buildLiveTrackingSnapshot(context, isDark),
          const SizedBox(height: 20),

          // ── Quick Business Health & Analytics Teaser ───────────────────────
          _buildSectionHeader(
            context,
            title: isBuyerMode ? "Procurement Analytics" : "Sales Performance",
            badge: "Live Charts",
            actionText: "Full Analytics 📊",
            onActionTap: () => setState(() => currentTab = 3),
          ),
          const SizedBox(height: 10),
          _buildAnalyticsTeaserCard(context, isDark),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildHeroActionDesk(BuildContext context, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isBuyerMode
              ? [const Color(0xFF0F766E), const Color(0xFF115E59)]
              : [const Color(0xFFEA580C), const Color(0xFFC2410C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isBuyerMode ? const Color(0xFF0F766E) : const Color(0xFFEA580C))
                .withValues(alpha: 0.35),
            blurRadius: 14,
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isBuyerMode ? Icons.storefront_outlined : Icons.inventory_2_outlined,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isBuyerMode ? "BUYER TRADING DESK" : "SELLER TRADING DESK",
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white.withValues(alpha: 0.95),
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "KYC: VERIFIED",
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isBuyerMode
                ? "Looking for bulk pulses & dal lots?"
                : "Ready to supply to verified buyer networks?",
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isBuyerMode
                ? "Post your requirement in 30 seconds to receive competitive counter-offers."
                : "List your available lots or submit direct offers to open buyer requirements.",
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.add_circle, size: 18),
                    label: Text(
                      isBuyerMode ? "+ Post Requirement" : "+ Post Commodity Offer",
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: isBuyerMode ? const Color(0xFF0F766E) : const Color(0xFFC2410C),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: () => setState(() => currentTab = 1),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white, width: 1.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      isBuyerMode ? "Browse Market" : "View RFQs",
                      style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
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

  Widget _buildEssentialKPIs(BuildContext context, bool isDark) {
    final kpis = isBuyerMode
        ? [
            {
              'title': 'Total Spent (MTD)',
              'value': '₹48.60 L',
              'sub': '+12.4% vs last mo',
              'icon': Icons.currency_rupee,
              'color': const Color(0xFF0D9488),
            },
            {
              'title': 'Active Orders',
              'value': '7 Orders',
              'sub': '3 Awaiting Dispatch',
              'icon': Icons.receipt_long,
              'color': const Color(0xFF0284C7),
            },
            {
              'title': 'Signed Contracts',
              'value': '14 Deals',
              'sub': '2 pending signature',
              'icon': Icons.handshake_outlined,
              'color': const Color(0xFFE65100),
            },
            {
              'title': 'Lots In Transit',
              'value': '3 Trucks',
              'sub': '75 MT En Route',
              'icon': Icons.local_shipping_outlined,
              'color': const Color(0xFF16A34A),
            },
          ]
        : [
            {
              'title': 'Revenue (MTD)',
              'value': '₹1.01 Cr',
              'sub': '+24.5% vs last mo',
              'icon': Icons.account_balance_wallet,
              'color': const Color(0xFF16A34A),
            },
            {
              'title': 'Active Deals',
              'value': '13 Deals',
              'sub': '5 Under Negotiation',
              'icon': Icons.swap_horiz,
              'color': const Color(0xFFE65100),
            },
            {
              'title': 'Mill Stock (Ready)',
              'value': '1,450 Qtl',
              'sub': '3 Commodity Lots',
              'icon': Icons.inventory,
              'color': const Color(0xFF0284C7),
            },
            {
              'title': 'Payment Due',
              'value': '₹18.2 L',
              'sub': 'From 4 Buyers',
              'icon': Icons.pending_actions,
              'color': const Color(0xFFDC2626),
            },
          ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 4,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.55,
      ),
      itemBuilder: (context, index) {
        final kpi = kpis[index];
        final color = kpi['color'] as Color;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    kpi['title'] as String,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(kpi['icon'] as IconData, size: 14, color: color),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kpi['value'] as String,
                    style: GoogleFonts.poppins(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  Text(
                    kpi['sub'] as String,
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUrgentDealCard(BuildContext context, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE65100).withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "Chana Dal (Grade A Polished)",
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE65100).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "COUNTER OFFER RECEIVED",
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFFE65100),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            "Shree Ganesh Dall Mill • Akola, Maharashtra",
            style: GoogleFonts.inter(fontSize: 11, color: Colors.grey),
          ),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Quantity", style: GoogleFonts.inter(fontSize: 10, color: Colors.grey)),
                  Text("250 Quintals (1 Truck)", style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Counter Rate", style: GoogleFonts.inter(fontSize: 10, color: Colors.grey)),
                  Text("₹6,720 / Qtl", style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFFE65100))),
                ],
              ),
              FilledButton(
                onPressed: () => setState(() => currentTab = 2),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE65100),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text("Accept / Counter", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveTrackingSnapshot(BuildContext context, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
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
                      color: Colors.green.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.local_shipping, color: Colors.green, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "CHALLAN #DL-8821",
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "EN ROUTE (ETA: 4 PM)",
                  style: GoogleFonts.inter(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.green),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "Toor Dal Fatka • 500 Bags (25 MT) • RJ-14-GA-9921",
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: 0.65,
            backgroundColor: isDark ? Colors.black26 : Colors.grey.shade200,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Dispatched from Akola", style: GoogleFonts.inter(fontSize: 10, color: Colors.grey)),
              Text("65% Journey Covered", style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green)),
              Text("Destination: Delhi", style: GoogleFonts.inter(fontSize: 10, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTeaserCard(BuildContext context, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0284C7).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.bar_chart_rounded, color: Color(0xFF0284C7), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Spend Trend, Supplier Mix & Price Averages",
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12.5),
                ),
                Text(
                  "Clean charts for Top Suppliers, Commodity Mix & Monthly Volumes",
                  style: GoogleFonts.inter(fontSize: 10.5, color: Colors.grey),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 14),
            onPressed: () => setState(() => currentTab = 3),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 2. LIVE MARKET TAB (Discovery, Mandi Rates, Available Lots & RFQ Demands)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildMarketTab(BuildContext context, bool isDark) {
    final commodities = [
      {'title': 'Chana Dal', 'active': '42 Offers', 'icon': Icons.grain},
      {'title': 'Toor Dal', 'active': '28 Offers', 'icon': Icons.spa},
      {'title': 'Moong Dal', 'active': '35 Offers', 'icon': Icons.eco},
      {'title': 'Urad Dal', 'active': '19 Offers', 'icon': Icons.circle},
      {'title': 'Masoor Dal', 'active': '24 Offers', 'icon': Icons.lens},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search & Filter Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            height: 48,
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: isBuyerMode ? "Search dal, mandi, seller or grade..." : "Search buyer demand by city...",
                      border: InputBorder.none,
                      hintStyle: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ),
                const Icon(Icons.tune, color: Color(0xFFE65100), size: 20),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Commodity Category Chips
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: commodities.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final isSelected = index == 0;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFE65100) : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? const Color(0xFFE65100) : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(commodities[index]['icon'] as IconData, size: 14, color: isSelected ? Colors.white : Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                        commodities[index]['title'] as String,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          Text(
            isBuyerMode ? "Live Mandi Lots (Ready to Buy)" : "Live Buyer Requirements (RFQs)",
            style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          // Detailed Marketplace Listings
          _buildMarketLotItem(
            context,
            isDark: isDark,
            title: "Moong Mogar (Special Polished)",
            mandi: "Bikaner Mandi, Rajasthan",
            price: "₹8,450 / Qtl",
            qty: "300 Quintals Available",
            seller: "Rajasthan Agro Processors (Rating: 4.8 ★)",
            badge: "VERIFIED MILL",
          ),
          const SizedBox(height: 12),
          _buildMarketLotItem(
            context,
            isDark: isDark,
            title: "Toor Dal Fatka (Latur Special)",
            mandi: "Latur Mandi, Maharashtra",
            price: "₹14,200 / Qtl",
            qty: "500 Quintals Available",
            seller: "Mahalaxmi Pulses Ltd (Rating: 4.9 ★)",
            badge: "READY STOCK",
          ),
          const SizedBox(height: 12),
          _buildMarketLotItem(
            context,
            isDark: isDark,
            title: "Masoor Malka Red (Unpolished)",
            mandi: "Indore Mandi, MP",
            price: "₹6,150 / Qtl",
            qty: "450 Quintals Available",
            seller: "Malwa Grain Millers (Rating: 4.7 ★)",
            badge: "SAMPLE AVAILABLE",
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildMarketLotItem(
    BuildContext context, {
    required bool isDark,
    required String title,
    required String mandi,
    required String price,
    required String qty,
    required String seller,
    required String badge,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.bold, color: const Color(0xFF0F766E)),
                ),
              ),
            ],
          ),
          Text(mandi, style: GoogleFonts.inter(fontSize: 11, color: Colors.grey)),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Rate", style: GoogleFonts.inter(fontSize: 10, color: Colors.grey)),
                  Text(price, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFFE65100))),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Available Lot", style: GoogleFonts.inter(fontSize: 10, color: Colors.grey)),
                  Text(qty, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
              FilledButton(
                onPressed: () {},
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(isBuyerMode ? "Place Bid" : "Send Offer", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text("Seller: $seller", style: GoogleFonts.inter(fontSize: 10.5, color: Colors.grey)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 3. NEGOTIATIONS & DEALS TAB (Consolidated "Activity", "RFQ", "Contracts")
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildNegotiationsTab(BuildContext context, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Negotiation Desk & Contracts",
            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Text(
            "Track live price discussions, counter-offers, and sign official contracts.",
            style: GoogleFonts.inter(fontSize: 11.5, color: Colors.grey),
          ),
          const SizedBox(height: 16),

          // Negotiation Stage Filter Chips
          Row(
            children: [
              _buildFilterBadge("Active Negotiations (3)", isSelected: true),
              const SizedBox(width: 8),
              _buildFilterBadge("Signed Contracts (14)", isSelected: false),
            ],
          ),
          const SizedBox(height: 16),

          // Negotiation Item with Chat-style Counter Offer Flow
          _buildDetailedNegotiationThread(
            context,
            isDark: isDark,
            commodity: "Chana Dal Premium (Akola)",
            partner: "Shree Ganesh Dall Mill",
            origPrice: "₹6,850",
            counterPrice: "₹6,720",
            qty: "250 Quintals",
            step: "Seller countered your bid with ₹6,720 / Qtl (₹130 reduction)",
            isYourTurn: true,
          ),
          const SizedBox(height: 14),
          _buildDetailedNegotiationThread(
            context,
            isDark: isDark,
            commodity: "Toor Dal Fatka (500 MT)",
            partner: "Mahalaxmi Pulses",
            origPrice: "₹14,500",
            counterPrice: "₹14,200",
            qty: "500 Quintals",
            step: "You offered ₹14,200 / Qtl. Awaiting mill owner acceptance.",
            isYourTurn: false,
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildDetailedNegotiationThread(
    BuildContext context, {
    required bool isDark,
    required String commodity,
    required String partner,
    required String origPrice,
    required String counterPrice,
    required String qty,
    required String step,
    required bool isYourTurn,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isYourTurn ? const Color(0xFFE65100) : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
          width: isYourTurn ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(commodity, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isYourTurn ? const Color(0xFFE65100) : const Color(0xFF0284C7)).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isYourTurn ? "ACTION REQUIRED" : "IN REVIEW",
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: isYourTurn ? const Color(0xFFE65100) : const Color(0xFF0284C7),
                  ),
                ),
              ),
            ],
          ),
          Text(partner, style: GoogleFonts.inter(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? Colors.black26 : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline, size: 16, color: Color(0xFFE65100)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    step,
                    style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Lot Size: $qty", style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600)),
              Text("Latest Price: $counterPrice/Qtl", style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFFE65100))),
            ],
          ),
          const SizedBox(height: 12),
          if (isYourTurn)
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text("Accept Deal", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      side: const BorderSide(color: Color(0xFFE65100)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text("Counter Offer", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFE65100))),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 4. ANALYTICS & REPORTS TAB (All 8+ Charts: Spend, Supplier, Mix, Prices)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildAnalyticsTab(BuildContext context, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Analytics & Reports",
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Row(
                children: ["7D", "MTD", "YTD"].map((p) {
                  final isSel = selectedPeriod == p;
                  return GestureDetector(
                    onTap: () => setState(() => selectedPeriod = p),
                    child: Container(
                      margin: const EdgeInsets.only(left: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSel ? const Color(0xFFE65100) : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        p,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSel ? Colors.white : Colors.grey,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 1. Spend & Order Trend Card
          _buildChartContainer(
            context,
            isDark: isDark,
            title: isBuyerMode ? "Spend & Order Trend" : "Revenue & Deal Volume Trend",
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Total Volume: 1,840 Quintals", style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600)),
                    Text("+18.4% growth", style: GoogleFonts.inter(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  height: 120,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black26 : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _bar(30, "Mon"),
                      _bar(55, "Tue"),
                      _bar(40, "Wed"),
                      _bar(85, "Thu"),
                      _bar(65, "Fri"),
                      _bar(95, "Sat"),
                      _bar(70, "Sun"),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Top Suppliers & Volume Breakdown
          _buildChartContainer(
            context,
            isDark: isDark,
            title: isBuyerMode ? "Top Pulse Suppliers (By Spend)" : "Top Buyers (By Volume)",
            child: Column(
              children: [
                _supplierRow("Shree Ganesh Dall Mill", "₹18.4 L", 0.78, Colors.amber),
                const SizedBox(height: 10),
                _supplierRow("Mahalaxmi Agro Products", "₹12.2 L", 0.52, Colors.teal),
                const SizedBox(height: 10),
                _supplierRow("Bikaner Pulse Processors", "₹8.8 L", 0.38, Colors.blue),
                const SizedBox(height: 10),
                _supplierRow("Malwa Agro Industries", "₹5.4 L", 0.22, Colors.purple),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Commodity Mix Distribution
          _buildChartContainer(
            context,
            isDark: isDark,
            title: "Commodity Mix (Volume Breakdown)",
            child: Row(
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE65100), width: 12),
                  ),
                  alignment: Alignment.center,
                  child: Text("100%", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _legendDot(const Color(0xFFE65100), "Chana Dal (45%)"),
                      const SizedBox(height: 6),
                      _legendDot(const Color(0xFF0F766E), "Toor Dal (30%)"),
                      const SizedBox(height: 6),
                      _legendDot(const Color(0xFF0284C7), "Moong Dal (15%)"),
                      const SizedBox(height: 6),
                      _legendDot(Colors.purple, "Others (10%)"),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildChartContainer(
    BuildContext context, {
    required bool isDark,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold)),
          const Divider(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _bar(double height, String label) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          width: 20,
          height: height,
          decoration: BoxDecoration(
            color: const Color(0xFFE65100),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey)),
      ],
    );
  }

  Widget _supplierRow(String name, String amount, double ratio, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name, style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600)),
            Text(amount, style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: ratio,
          backgroundColor: Colors.grey.withValues(alpha: 0.15),
          valueColor: AlwaysStoppedAnimation<Color>(color),
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String text) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: GoogleFonts.inter(fontSize: 11)),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 5. LOGISTICS TAB (Deliveries, Truck Tracking & Delivery Challans)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildLogisticsTab(BuildContext context, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Dispatches & Logistics (Challans)",
            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Text(
            "Live transport tracking, driver contacts, and gate pass inspection.",
            style: GoogleFonts.inter(fontSize: 11.5, color: Colors.grey),
          ),
          const SizedBox(height: 16),

          _buildChallanDetailCard(
            context,
            isDark: isDark,
            challanNo: "CH-AKL-2026-904",
            truckNo: "RJ-14-GA-9921",
            driver: "Sukhwinder Singh (+91 98765 43210)",
            commodity: "Toor Dal Fatka (25 MT / 500 Bags)",
            status: "IN TRANSIT",
            statusColor: Colors.green,
            origin: "Akola, Maharashtra",
            dest: "Narela Mandi, Delhi",
            eta: "Tomorrow, 4:00 PM",
          ),
          const SizedBox(height: 14),
          _buildChallanDetailCard(
            context,
            isDark: isDark,
            challanNo: "CH-BKN-2026-312",
            truckNo: "MP-09-HH-4512",
            driver: "Ramesh Sharma (+91 94140 12345)",
            commodity: "Moong Mogar (15 MT / 300 Bags)",
            status: "DISPATCH SCHEDULED",
            statusColor: const Color(0xFF0284C7),
            origin: "Bikaner, Rajasthan",
            dest: "Vashi APMC, Mumbai",
            eta: "Loading at Mill",
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildChallanDetailCard(
    BuildContext context, {
    required bool isDark,
    required String challanNo,
    required String truckNo,
    required String driver,
    required String commodity,
    required String status,
    required Color statusColor,
    required String origin,
    required String dest,
    required String eta,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(challanNo, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13.5)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(status, style: GoogleFonts.inter(fontSize: 9.5, fontWeight: FontWeight.bold, color: statusColor)),
              ),
            ],
          ),
          const Divider(height: 16),
          Text(commodity, style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12.5)),
          const SizedBox(height: 4),
          Text("Truck: $truckNo • Driver: $driver", style: GoogleFonts.inter(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? Colors.black26 : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Route", style: GoogleFonts.inter(fontSize: 9.5, color: Colors.grey)),
                    Text("$origin ➔ $dest", style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text("Status", style: GoogleFonts.inter(fontSize: 9.5, color: Colors.grey)),
                    Text(eta, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SHARED BOTTOM NAV & UTILITY HELPERS
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildBottomNavigationBar(BuildContext context, bool isDark) {
    final tabs = [
      {'icon': IconlyLight.home, 'active': IconlyBold.home, 'label': 'Home'},
      {'icon': IconlyLight.search, 'active': IconlyBold.search, 'label': 'Market'},
      {'icon': IconlyLight.chat, 'active': IconlyBold.chat, 'label': 'Trades'},
      {'icon': IconlyLight.chart, 'active': IconlyBold.chart, 'label': 'Analytics'},
      {'icon': IconlyLight.location, 'active': IconlyBold.location, 'label': 'Delivery'},
    ];

    return Container(
      height: 68,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(tabs.length, (index) {
          final isSelected = currentTab == index;
          final tab = tabs[index];
          return InkWell(
            onTap: () => setState(() => currentTab = index),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected ? (tab['active'] as IconData) : (tab['icon'] as IconData),
                    color: isSelected ? const Color(0xFFE65100) : Colors.grey,
                    size: 22,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tab['label'] as String,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? const Color(0xFFE65100) : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    String? badge,
    required String actionText,
    required VoidCallback onActionTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(title, style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.bold)),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE65100).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge,
                  style: GoogleFonts.inter(fontSize: 9.5, fontWeight: FontWeight.bold, color: const Color(0xFFE65100)),
                ),
              ),
            ],
          ],
        ),
        GestureDetector(
          onTap: onActionTap,
          child: Text(
            actionText,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFFE65100)),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterBadge(String label, {required bool isSelected}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFE65100) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isSelected ? const Color(0xFFE65100) : Colors.grey.shade400),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isSelected ? Colors.white : Colors.grey,
        ),
      ),
    );
  }
}
