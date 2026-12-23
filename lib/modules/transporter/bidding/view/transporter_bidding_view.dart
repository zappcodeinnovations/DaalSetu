import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../controller/transporter_bidding_controller.dart';
import '../model/transporter_bid_model.dart';
import '../../../seller/contracts/view/seller_contract_detail_view.dart';
import '../../../../routes/app_routes.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:daalsetu/widgets/dispatch_bills_section.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

const _gold = Color(0xFFFFB300);

Widget _statusChip(String status) {
  final s = status.toLowerCase();
  final color = s == 'accepted'
      ? Colors.green
      : s == 'rejected'
      ? Colors.red
      : Colors.orange;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      s.toUpperCase(),
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
    ),
  );
}

Widget _row(String label, String value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 3),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 110,
        child: Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  ),
);

/// Web "Shipment": Active Shipment Offer's (tab 0) and My Deals (tab 1).
class TransporterBiddingView extends StatelessWidget {
  final int initialTab;
  final String? initialStatus;

  /// The web's "My Contract Bids" page: only the transporter's bids, no offers tab
  /// (opened from the dashboard KPI cards).
  final bool myBidsOnly;

  /// True when opened on top of another page (Browse Contracts), so the header has a back button.
  final bool showBack;
  const TransporterBiddingView({
    super.key,
    this.initialTab = 0,
    this.initialStatus,
    this.myBidsOnly = false,
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(TransporterBiddingController());
    if (initialStatus != null && initialStatus!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.setBidStatus(initialStatus!);
      });
    }
    final theme = Theme.of(context);
    if (myBidsOnly) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: HeroHeader(
          title: "My Contract Bids".tr,
          subtitle: "Freight bids & submitted quotes".tr,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
            onPressed: () => goBackOrHome(context),
          ),
          trailing: IconButton(
            tooltip: "Refresh".tr,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: controller.fetchMyBids,
          ),
        ),
        body: Column(
          children: [
            // Web "My Contract Bids": Browse Contracts opens the shipment offers.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Get.to(() => const TransporterBiddingView(showBack: true), preventDuplicates: false),
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: Text('Browse Contracts'.tr),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE65100),
                    side: const BorderSide(color: Color(0xFFFFB300), width: 1.2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageAutoRefresh(
                onRefresh: () => controller.fetchMyBids(silent: true),
                child: _MyDealsTab(controller),
              ),
            ),
          ],
        ),
      );
    }
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: HeroHeader(
          title: "Shipments".tr,
          subtitle: "Active shipment offers & live freight bids".tr,
          leading: AppBarLeading(showBack: showBack),
          trailing: IconButton(
            tooltip: "Refresh".tr,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: () {
              controller.fetchOffers();
              controller.fetchMyBids();
            },
          ),
          bottom: TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withValues(alpha: 0.75),
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelPadding: const EdgeInsets.symmetric(horizontal: 16),
            labelStyle: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            unselectedLabelStyle: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            tabs: [
              Tab(text: "Active Shipment Offers".tr),
              Tab(text: "My Deals".tr),
            ],
          ),
        ),
        body: TabBarView(
          // Both tabs refresh themselves every few seconds while they are the one on screen.
          children: [
            PageAutoRefresh(
              tabIndex: 0,
              onRefresh: () => controller.fetchOffers(silent: true),
              child: _OffersTab(controller),
            ),
            PageAutoRefresh(
              tabIndex: 1,
              onRefresh: () => controller.fetchMyBids(silent: true),
              child: _MyDealsTab(controller),
            ),
          ],
        ),
      ),
    );
  }

  /// Displays the Place/Update Bid dialog styled with DaalSetu's primary orange/yellow theme.
  static void showBidDialog(
    BuildContext context,
    ShipmentOfferModel offer, {
    TransporterBiddingController? controller,
  }) {
    final TransporterBiddingController biddingController = controller ??
        (Get.isRegistered<TransporterBiddingController>()
            ? Get.find<TransporterBiddingController>()
            : Get.put(TransporterBiddingController()));
    final amount = TextEditingController(text: offer.myBid ?? '');
    final note = TextEditingController();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Admin price / counter offer box with an accept button (MoM 16).
    Widget acceptBox(String title, String value, String subtitle, String buttonText, String action, Color color) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("$title: ₹$value", style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13, color: color)),
            if (subtitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(subtitle, style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey.shade700)),
              ),
            const SizedBox(height: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, elevation: 0),
              onPressed: () {
                Get.back();
                biddingController.acceptAdminAmount(offer, action);
              },
              child: Text(buttonText),
            ),
          ],
        ),
      );
    }

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 420),
          color: theme.cardColor,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header bar styled with primary orange/yellow brand theme
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_gold, Color(0xFFF57C00)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        offer.myBid != null ? "Update Bid" : "Place Bid",
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      splashRadius: 18,
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
              ),
              // Body: scrolls when the keyboard leaves little room; dragging it closes the keyboard.
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Contract Title
                      Text(
                        offer.productTitle.trim().isNotEmpty
                            ? offer.productTitle.trim()
                            : "Deal Contract",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.grey.shade800,
                        ),
                      ),
                      // Contract number (like the web bid modal) so the transporter knows which deal this is.
                      if (offer.contractId.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          "Contract ID: ${offer.contractId}",
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white60 : Colors.grey.shade600,
                          ),
                        ),
                      ],
                      if (offer.currentLowestBid != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          "Current lowest bid: ₹${offer.currentLowestBid}",
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.white60 : Colors.grey.shade600,
                          ),
                        ),
                      ],
                      // The admin's latest word counts: an open counter offer replaces the admin price.
                      if (offer.hasAdminPrice && !offer.hasCounterOffer)
                        acceptBox("Admin price", offer.maxBid!, "Accept this price or negotiate below.",
                            "Accept ₹${offer.maxBid}", "accept_max", Colors.green.shade700),
                      if (offer.hasCounterOffer)
                        acceptBox("Admin counter offer", offer.counterAmount!, offer.counterNote,
                            "Accept ₹${offer.counterAmount}", "accept_counter", Colors.blue.shade700),
                      const SizedBox(height: 16),
                      // Field label: "Bid Amount"
                      Text(
                        offer.hasAdminPrice ? "Or negotiate: your price" : "Bid Amount",
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Input field matching primary theme accents
                      TextField(
                        controller: amount,
                        cursorColor: _gold,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                        decoration: InputDecoration(
                          hintText: "Enter bid amount",
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white38 : Colors.grey.shade400,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: isDark ? Colors.white24 : Colors.grey.shade300,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: isDark ? Colors.white24 : Colors.grey.shade300,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: _gold,
                              width: 1.8,
                            ),
                          ),
                        ),
                      ),
                      if (offer.hasAdminPrice) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: note,
                          maxLength: 500,
                          // The limit still applies; the "n/500" counter under the field is not shown.
                          buildCounter: (context, {required currentLength, required isFocused, required maxLength}) => null,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: "Note for admin (optional)",
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // Action Buttons stay below the scrolling body, so the keyboard never hides them.
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: () {
                        final value = double.tryParse(amount.text.trim());
                        if (value == null || value <= 0) {
                          AppSnackbar.snackbar(
                            "Error",
                            "Enter a valid bid amount",
                            snackPosition: SnackPosition.BOTTOM,
                          );
                          return;
                        }
                        Get.back();
                        biddingController.placeBid(
                          offer,
                          amount.text.trim(),
                          action: offer.hasAdminPrice ? "negotiate" : null,
                          note: note.text,
                        );
                      },
                      child: Text(
                        offer.hasAdminPrice ? "Negotiate" : "Submit",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            isDark ? Colors.white70 : Colors.grey.shade700,
                        side: BorderSide(
                          color: isDark ? Colors.white24 : Colors.grey.shade300,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OffersTab extends StatelessWidget {
  final TransporterBiddingController controller;
  const _OffersTab(this.controller);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            onChanged: (v) => controller.offerSearch.value = v,
            decoration: InputDecoration(
              hintText: "Search contract or product".tr,
              prefixIcon: const Icon(IconlyLight.search, color: _gold),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Theme.of(context).cardColor,
            ),
          ),
        ),
        Expanded(
          child: Obx(() {
            if (controller.isLoadingOffers.value && controller.offers.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: _gold),
              );
            }
            return RefreshIndicator(
              color: _gold,
              onRefresh: controller.fetchOffers,
              child: controller.offers.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 100),
                        Icon(
                          IconlyLight.ticket_star,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              controller.offersError.value.isNotEmpty
                                  ? controller.offersError.value
                                  : "No shipments open for bidding right now".tr,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ),
                        if (controller.offersError.value.isNotEmpty)
                          Center(
                            child: TextButton(
                              onPressed: () =>
                                  Get.toNamed(AppRoutes.transporterCompany),
                              child: Text("Complete Company Profile".tr),
                            ),
                          ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 180),
                      itemCount: controller.offers.length,
                      itemBuilder: (context, i) =>
                          _offerCard(context, controller.offers[i]),
                    ),
            );
          }),
        ),
      ],
    );
  }

  Widget _offerCard(BuildContext context, ShipmentOfferModel offer) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasBid = offer.myBid != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    offer.productTitle.trim().isNotEmpty
                        ? offer.productTitle.trim()
                        : "Deal Contract".tr,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                ),
                if (hasBid) _statusChip(offer.myBidStatus ?? 'pending'),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              offer.productTitle,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            const SizedBox(height: 10),
            // Route visualization pod
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF282828) : const Color(0xFFFFF8E1).withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFFB300).withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.route_outlined, size: 16, color: Color(0xFFE65100)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "${offer.pickupLocation} → ${offer.deliveryLocation}",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.grey.shade200 : const Color(0xFF5D4037),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 20),
            _row("Loading".tr, offer.loadingDateRange),
            _row(
              "Quantity".tr,
              "${offer.dealQuantity} ${offer.quantityUnit}${offer.bagCount != null ? ' • ${offer.bagCount} ${'bags'.tr}' : ''}",
            ),
            _row(
              "Lowest Bid".tr,
              offer.currentLowestBid != null
                  ? "₹${offer.currentLowestBid}"
                  : "No bids yet".tr,
            ),
            _row("Total Bids".tr, "${offer.activeBidCount}"),
            if (hasBid)
              _row(
                "My Bid".tr,
                "₹${offer.myBid}${offer.myBidPosition != null ? '  (${'Rank'.tr} #${offer.myBidPosition})' : ''}",
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showCompetingBids(context, offer),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFE65100),
                      side: const BorderSide(color: Color(0xFFFFB300), width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      "VIEW BIDS".tr,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF9800), Color(0xFFF57C00)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF9800).withValues(alpha: 0.35),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () => _showBidDialog(context, offer),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        offer.hasCounterOffer
                            ? "${'COUNTER'.tr} ₹${offer.counterAmount}"
                            : offer.hasAdminPrice
                                ? "ACCEPT / NEGOTIATE".tr
                                : (hasBid ? "UPDATE BID".tr : "PLACE BID".tr),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showBidDialog(BuildContext context, ShipmentOfferModel offer) =>
      TransporterBiddingView.showBidDialog(context, offer, controller: controller);

  Future<void> _showCompetingBids(
    BuildContext context,
    ShipmentOfferModel offer,
  ) async {
    final bids = await controller.fetchContractBids(offer.id);
    if (!context.mounted) return;

    Get.bottomSheet(
      SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.75,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top drag handle indicator
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Bids on ${offer.productTitle.trim().isNotEmpty ? offer.productTitle.trim() : 'Contract'}",
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "Transporter identities are hidden.",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      splashRadius: 20,
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: bids.isEmpty
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 36,
                          horizontal: 20,
                        ),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.gavel_outlined,
                              size: 40,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "No bids yet",
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Be the first transporter to place a bid on this shipment.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        itemCount: bids.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final b = bids[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${b['transporter_unique_id'] ?? 'Transporter'}",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (b['bid_date'] != null &&
                                          b['bid_date'].toString().isNotEmpty)
                                        Text(
                                          "${b['bid_date']}",
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      "₹${b['bid_amount']}",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    _statusChip('${b['status'] ?? 'pending'}'),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }
}

class _MyDealsTab extends StatelessWidget {
  final TransporterBiddingController controller;
  const _MyDealsTab(this.controller);

  static const _filters = {
    'all': 'All',
    'pending': 'Pending',
    'accepted': 'Accepted',
    'rejected': 'Rejected',
    // The dashboard cards' filters (as on the web My Contract Bids page).
    'active': 'Active Shipments',
    'in_transit': 'In Transit',
    'delivered': 'Delivered',
    'delayed': 'Delayed',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        // The web page's search (contract ID or location), above the status filter.
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextFormField(
            key: const ValueKey('my-bids-search'),
            initialValue: controller.bidSearch.value,
            onChanged: (v) => controller.bidSearch.value = v,
            decoration: InputDecoration(
              hintText: "Search contracts".tr,
              prefixIcon: const Icon(IconlyLight.search, color: _gold),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: theme.cardColor,
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: Obx(
            () => ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: _filters.entries.map((e) {
                final isSelected = controller.bidStatus.value == e.key;
                return GestureDetector(
                  onTap: () => controller.setBidStatus(e.key),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? _gold : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? _gold : theme.dividerColor,
                      ),
                    ),
                    child: Text(
                      e.value.tr,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: Obx(() {
            if (controller.isLoadingBids.value && controller.myBids.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: _gold),
              );
            }
            return RefreshIndicator(
              color: _gold,
              onRefresh: controller.fetchMyBids,
              child: controller.myBids.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 120),
                        Icon(
                          IconlyLight.document,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            controller.bidSearch.value.trim().isEmpty ? "No bids yet".tr : "No bids found".tr,
                            style: GoogleFonts.poppins(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 180),
                      itemCount: controller.myBids.length,
                      itemBuilder: (context, i) =>
                          _bidCard(context, controller.myBids[i]),
                    ),
            );
          }),
        ),
      ],
    );
  }

  Widget _bidCard(BuildContext context, MyBidModel bid) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final a = bid.assignment;
    final hasAssignment =
        (a['truck_number'] ?? '').isNotEmpty ||
        (a['driver_name'] ?? '').isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF333333) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Contract #${bid.contractId}",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.textTheme.titleMedium?.color,
                    ),
                  ),
                ),
                _statusChip(bid.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              bid.productTitle,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            const SizedBox(height: 10),
            // Route visualization pod
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF282828) : const Color(0xFFFFF8E1).withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFFB300).withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.route_outlined, size: 16, color: Color(0xFFE65100)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "${bid.loadingFrom} → ${bid.loadingTo}",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.grey.shade200 : const Color(0xFF5D4037),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 20),
            _row("My Bid", "₹${bid.bidAmount}"),
            // MoM 20: cities only until the admin accepts the bid.
            if (bid.contractData['details_after_acceptance'] == true)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Text(
                  "Full address and party details are shown after the admin accepts your bid.",
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                ),
              ),
            _row("Quantity", "${bid.dealQuantity} ${bid.quantityUnit}"),
            // Brand and the deal's remarks, as in the web page's bid details.
            for (final entry in const {
              'product_brand_name': 'Brand',
              'buyer_remark': 'Buyer Remark',
              'seller_remark': 'Seller Remark',
              'admin_remark': 'Deal Remark',
            }.entries)
              if ('${bid.contractData[entry.key] ?? ''}'.trim().isNotEmpty)
                _row(entry.value, '${bid.contractData[entry.key]}'.trim()),
            if (bid.adminRemark != null) _row("Admin Remark", bid.adminRemark!),
            if (hasAssignment) ...[
              _row(
                "Vehicle",
                a['truck_number']?.isNotEmpty == true
                    ? a['truck_number']!
                    : '-',
              ),
              _row(
                "Driver",
                "${a['driver_name'] ?? '-'} ${a['driver_mobile']?.isNotEmpty == true ? '• ${a['driver_mobile']}' : ''}",
              ),
            ],
            if (bid.assignmentLocked)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  "Dispatched — vehicle/driver can no longer be changed.",
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ),
            const SizedBox(height: 14),
            // Bills the seller attached at dispatch, to download (MoM point 23).
            if (bid.dispatchBills.isNotEmpty)
              DispatchBillsSection(
                key: ValueKey('bid-bills-${bid.bidId}-${bid.dispatchBills.length}'),
                bills: bid.dispatchBills,
              ),
            Row(
              children: [
                // Buyer/seller details only for won (accepted) bids, as on the web;
                // pending and rejected bids have no deal to show.
                if (bid.status.toLowerCase() == 'accepted')
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: bid.contractPk > 0
                        ? () {
                            final initialMap = Map<String, dynamic>.from(bid.contractData);
                            // Ensure key contract fields are populated in case contractData was partial
                            initialMap['id'] ??= bid.contractPk;
                            initialMap['contract_id'] ??= bid.contractId;
                            initialMap['product_title'] ??= bid.productTitle;
                            initialMap['loading_from'] ??= bid.loadingFrom;
                            initialMap['loading_to'] ??= bid.loadingTo;
                            initialMap['deal_quantity'] ??= bid.dealQuantity;
                            initialMap['quantity_unit'] ??= bid.quantityUnit;
                            initialMap['status'] ??= bid.contractStatus.isNotEmpty ? bid.contractStatus : bid.status;
                            Get.to(() => SellerContractDetailView(
                              contractId: bid.contractPk,
                              initialData: initialMap,
                            ));
                          }
                        : null,
                    icon: const Icon(IconlyLight.show, size: 16),
                    label: const Text("VIEW DETAILS"),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFE65100),
                      side: const BorderSide(color: Color(0xFFFFB300), width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                if (bid.canAssignDriver) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF9800), Color(0xFFF57C00)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF9800).withValues(alpha: 0.35),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => _showAssignDialog(context, bid),
                        icon: const Icon(
                          Icons.local_shipping,
                          color: Colors.white,
                          size: 16,
                        ),
                        label: Text(
                          hasAssignment ? "CHANGE DRIVER" : "ASSIGN DRIVER",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// One fleet row: name and its status (Available / Busy - contract / Assigned here).
  Widget _fleetRow(String label, String status) {
    final free = status == 'Available' || status == 'Free' || status == 'Assigned here';
    return Row(
      children: [
        Expanded(child: Text(label,)),
        if (status.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(left: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: (free ? Colors.green : Colors.orange).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              status,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: free ? Colors.green.shade800 : Colors.orange.shade900),
            ),
          ),
      ],
    );
  }

  /// The vehicles that cannot be picked now, and why (busy on another contract, maintenance).
  Widget _busyNote(Iterable<FleetOption> busy, String what) {
    final list = busy.toList();
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        'Not available: ${list.map((o) => '${o.label} (${o.status})').join(', ')}',
        style: const TextStyle(fontSize: 11.5, color: Colors.black54),
      ),
    );
  }

  /// No free vehicle / driver: say so and offer to create one.
  void _showNoFleetDialog({required bool noVehicle, required bool noDriver}) {
    final what = noVehicle && noDriver ? 'vehicle or driver' : (noVehicle ? 'vehicle' : 'driver');
    Get.dialog(
      AlertDialog(
        key: const Key('no-fleet-dialog'),
        title: Text('No $what available', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Text(
          'Every $what of yours is on another running contract (or under maintenance). '
          'One vehicle and one driver serve one contract at a time. Create a new one to assign it here.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Close')),
          if (noDriver)
            OutlinedButton.icon(
              key: const Key('no-fleet-create-driver'),
              onPressed: () async {
                Get.back();
                await Get.toNamed(AppRoutes.transporterDrivers);
                controller.fetchMyBids(silent: true);
              },
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: const Text('Create Driver'),
            ),
          if (noVehicle)
            ElevatedButton.icon(
              key: const Key('no-fleet-create-vehicle'),
              style: ElevatedButton.styleFrom(backgroundColor: _gold, foregroundColor: Colors.white),
              onPressed: () async {
                Get.back();
                await Get.toNamed(AppRoutes.transporterVehicles);
                controller.fetchMyBids(silent: true);
              },
              icon: const Icon(Icons.local_shipping_outlined, size: 18),
              label: const Text('Create Vehicle'),
            ),
        ],
      ),
    );
  }

  /// Free vehicles / drivers, plus the ones already on this contract (so they can stay).
  List<FleetOption> _usable(List<FleetOption> options, int? current) =>
      options.where((o) => o.available || o.id == current).toList();

  void _showAssignDialog(BuildContext context, MyBidModel bid) {
    final freeVehicles = _usable(controller.vehicles, bid.assignedVehicleId);
    final freeDrivers = _usable(controller.drivers, bid.assignedDriverId);
    if (freeVehicles.isEmpty || freeDrivers.isEmpty) {
      _showNoFleetDialog(noVehicle: freeVehicles.isEmpty, noDriver: freeDrivers.isEmpty);
      return;
    }
    // As on the web: a driver who already has a vehicle brings it, and it cannot be changed here.
    int? linkedVehicleOf(int? driver) {
      final linked = controller.drivers.firstWhereOrNull((d) => d.id == driver)?.linkedVehicleId;
      return linked != null && freeVehicles.any((v) => v.id == linked) ? linked : null;
    }

    int? driverId = bid.assignedDriverId;
    int? vehicleId = linkedVehicleOf(driverId) ?? bid.assignedVehicleId;
    void pickDriver(int? driver) {
      final wasAutomatic = linkedVehicleOf(driverId) != null;
      driverId = driver;
      vehicleId = linkedVehicleOf(driver) ?? (wasAutomatic ? null : vehicleId);
    }

    final phoneSearch = TextEditingController();
    String searchMessage = '';
    Get.dialog(
      StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          title: Text(
            "Assign Vehicle & Driver",
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Find a driver by phone number and fill in their details (MoM 22).
              TextField(
                controller: phoneSearch,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: InputDecoration(
                  labelText: "Search driver by phone",
                  labelStyle: const TextStyle(fontSize: 13.5),
                  counterText: '',
                  contentPadding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
                  suffixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: () => setState(() {
                      if (phoneSearch.text.replaceAll(RegExp(r'\D'), '').length < 4) {
                        searchMessage = "Enter at least 4 digits.";
                        return;
                      }
                      // Only a driver who can be picked in the list below.
                      final matches = FleetOption.matchByPhone(freeDrivers, phoneSearch.text);
                      if (matches.isEmpty) {
                        searchMessage = FleetOption.matchByPhone(controller.drivers, phoneSearch.text).isEmpty
                            ? "No active driver found with this phone number."
                            : "This driver is busy on another contract.";
                        return;
                      }
                      pickDriver(matches.first.id);
                      searchMessage = matches.length > 1
                          ? "${matches.length} drivers match; the first is selected."
                          : "Driver found and selected.";
                    }),
                  ),
                ),
              ),
              if (searchMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(searchMessage, style: const TextStyle(fontSize: 12)),
                ),
              Builder(builder: (_) {
                final selected = controller.drivers.firstWhereOrNull((d) => d.id == driverId);
                if (selected == null || selected.details.isEmpty) return const SizedBox(height: 12);
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: selected.details.entries
                        .map((e) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1),
                              child: Text("${e.key}: ${e.value}", style: const TextStyle(fontSize: 12)),
                            ))
                        .toList(),
                  ),
                );
              }),
              // Driver first (name and phone); their vehicle follows.
              DropdownButtonFormField<int>(
                key: ValueKey('driver-$driverId'),
                initialValue: freeDrivers.any((d) => d.id == driverId) ? driverId : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: "Driver",
                  border: OutlineInputBorder(),
                ),
                // Only drivers free for a new contract (one driver drives one vehicle at a time).
                items: freeDrivers
                    .map(
                      (d) => DropdownMenuItem(
                        value: d.id,
                        child: _fleetRow(d.label, d.id == bid.assignedDriverId ? 'Assigned here' : d.status),
                      ),
                    )
                    .toList(),
                onChanged: (d) => setState(() => pickDriver(d)),
              ),
              const SizedBox(height: 12),
              if (linkedVehicleOf(driverId) != null)
                InputDecorator(
                  key: const ValueKey('vehicle-from-driver'),
                  decoration: const InputDecoration(
                    labelText: "Vehicle (from the driver)",
                    border: OutlineInputBorder(),
                    filled: true,
                  ),
                  child: Text(freeVehicles.firstWhere((v) => v.id == vehicleId).label),
                )
              else
                // Only vehicles free for a new contract (one vehicle serves one contract at a time).
                DropdownButtonFormField<int>(
                  key: ValueKey('vehicle-$vehicleId'),
                  initialValue: freeVehicles.any((v) => v.id == vehicleId) ? vehicleId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: "Vehicle (available)",
                    border: OutlineInputBorder(),
                  ),
                  items: freeVehicles
                      .map(
                        (v) => DropdownMenuItem(
                          value: v.id,
                          child: _fleetRow(v.label, v.id == bid.assignedVehicleId ? 'Assigned here' : v.status),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => vehicleId = v),
                ),
              _busyNote(controller.vehicles.where((v) => !v.available && v.id != bid.assignedVehicleId), 'vehicle'),
            ],
          ),
          ),
          actions: [
            DialogActionPair(
              cancel: OutlinedButton(onPressed: () => Get.back(), child: const Text("CANCEL")),
              primary: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _gold),
                onPressed: () {
                  if (vehicleId == null || driverId == null) {
                    AppSnackbar.snackbar(
                      "Error",
                      "Please select both vehicle and driver.",
                      snackPosition: SnackPosition.BOTTOM,
                    );
                    return;
                  }
                  Get.back();
                  controller.assignDriver(bid, vehicleId!, driverId!);
                },
                child: const Text("ASSIGN", style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
