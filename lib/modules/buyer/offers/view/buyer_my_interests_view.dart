import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../../../../theme/glass_widgets.dart';
import '../../../../utils/app_snackbar.dart';
import '../controller/buyer_offers_controller.dart';
import '../model/buyer_offer_model.dart';
import 'buyer_offer_details_view.dart';
import 'buyer_negotiation_view.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

class BuyerMyInterestsView extends StatelessWidget {
  final bool showAppBar;

  /// Only the interests that are not a deal yet: the buyer dashboard's Active Orders.
  final bool openOnly;
  const BuyerMyInterestsView({super.key, this.showAppBar = true, this.openOnly = false});

  String get _type => openOnly ? 'interests_open' : 'interests';

  void _openDetails(BuyerOfferModel offer) {
    final pId = offer.productId ?? offer.id;
    if (pId != null) {
      Get.to(
        () => BuyerOfferDetailsView(
          offerId: pId,
          productId: offer.productId,
          interestId: offer.interestId,
        ),
      );
    } else if (offer.id != null) {
      Get.to(
        () => BuyerOfferDetailsView(
          offerId: offer.id!,
          productId: offer.productId,
          interestId: offer.interestId,
        ),
      );
    }
  }

  void _openNegotiation(BuyerOfferModel offer) {
    Get.to(() => BuyerNegotiationView(offer: offer));
  }

  Future<void> _cancelInterest(
    BuildContext context,
    BuyerOffersController controller,
    BuyerOfferModel offer,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Cancel interest?'.tr),
        content: Text(
          'This interest will be closed and cannot be edited afterward.'.tr,
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text('Keep'.tr),
            ),
            primary: FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Cancel interest'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await controller.cancelInterest(
      offer.productId ?? offer.id ?? 0,
      offer.interestId ?? 0,
    );
  }

  void _showEditDialog(
    BuildContext context,
    BuyerOffersController controller,
    BuyerOfferModel offer,
  ) {
    final priceCandidate = (offer.requestedAmount?.isNotEmpty == true)
        ? offer.requestedAmount!
        : (offer.displayPrice ?? '');
    final cleanPrice = priceCandidate
        .replaceAll('₹', '')
        .replaceAll(RegExp(r'[^\d.]'), '')
        .trim();
    final cleanQty =
        (offer.requestedQuantity?.isNotEmpty == true
                ? offer.requestedQuantity!
                : (offer.displayQuantity ?? ''))
            .replaceAll(RegExp(r'[^\d.]'), '')
            .trim();

    final loadingFromText = (offer.pickupFrom?.isNotEmpty == true)
        ? offer.pickupFrom!
        : (offer.location?.isNotEmpty == true
            ? offer.location!
            : "Shop no 12, krishna mandir, Bhopal, Bhopal, Madhya Pradesh, India");

    final initialLoadingTo = buyerDeliveryLocationDefault(offer);

    final priceCtrl = TextEditingController(text: cleanPrice);
    final qtyCtrl = TextEditingController(text: cleanQty);
    final locationCtrl = TextEditingController(text: initialLoadingTo);
    final remarkCtrl = TextEditingController();

    DateTime? deliveryFrom = DeliveryPeriodPicker.parseUpcoming(
      offer.myDeliveryFrom ?? offer.deliveryFrom,
    );
    DateTime? deliveryTo = DeliveryPeriodPicker.parseUpcoming(
          offer.myDeliveryTo ?? offer.myDeliveryFrom ?? offer.deliveryTo,
        ) ??
        deliveryFrom;
    final offerPeriodText = DeliveryPeriodPicker.rangeText(offer.deliveryFrom, offer.deliveryTo);

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final theme = Theme.of(dialogContext);
            return Container(
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.3),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        decoration: const BoxDecoration(
                          color: Color(0xFFE65100),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Edit Offer / Interest",
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: Colors.white,
                              ),
                            ),
                            InkWell(
                              onTap: () => Get.back(),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Offered Amount (Rate)
                            Text(
                              "Offered Amount (Rate) (₹) *",
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            GlassTextField(
                              controller: priceCtrl,
                              hintText: "Enter rate per unit",
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Required Quantity (QTL)
                            Text(
                              "Required Quantity (QTL) *",
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            GlassTextField(
                              controller: qtyCtrl,
                              hintText: "Enter required quantity",
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Loading From (Read-only matching web)
                            Text(
                              "Loading From",
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: theme.disabledColor.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: theme.dividerColor.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                loadingFromText,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Loading To
                            Text(
                              "Loading To *",
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            GlassTextField(
                              controller: locationCtrl,
                              hintText: "Enter destination address",
                            ),
                            const SizedBox(height: 14),

// Delivery Period
                            DeliveryPeriodPicker(
                              from: deliveryFrom,
                              to: deliveryTo,
                              hint: offerPeriodText.isEmpty
                                  ? null
                                  : 'Seller delivery period: $offerPeriodText',
                              onChanged: (from, to) => setDialogState(() {
                                deliveryFrom = from;
                                deliveryTo = to;
                              }),
                            ),
                            const SizedBox(height: 14),

                            // Buyer Remark
                            Text(
                              "Buyer Remark",
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            GlassTextField(
                              controller: remarkCtrl,
                              hintText: "Add remarks or instructions",
                              maxLines: 3,
                            ),
                            const SizedBox(height: 24),

                            // Actions
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                ElevatedButton(
                                  onPressed: () async {
                                    if (qtyCtrl.text.trim().isEmpty ||
                                        priceCtrl.text.trim().isEmpty) {
                                      AppSnackbar.showWarning(
                                        title: "Required",
                                        message: "Please enter quantity and price",
                                      );
                                      return;
                                    }
                                    if (deliveryFrom == null || deliveryTo == null) {
                                      AppSnackbar.showWarning(
                                        title: "Required",
                                        message: "Please select the delivery period",
                                      );
                                      return;
                                    }
                                    final prodId = (offer.productId != null && offer.productId! > 0)
                                        ? offer.productId!
                                        : ((offer.id != null && offer.id != offer.interestId)
                                            ? offer.id!
                                            : (offer.interestId ?? 0));
                                    final intId = (offer.interestId != null && offer.interestId! > 0)
                                        ? offer.interestId!
                                        : (offer.id ?? 0);

                                    if (locationCtrl.text.trim().isEmpty) {
                                      AppSnackbar.showWarning(
                                        title: "Required",
                                        message: "Please enter your delivery location",
                                      );
                                      return;
                                    }
                                    Get.back();
                                    await controller.submitInterest(
                                      prodId,
                                      priceCtrl.text.trim(),
                                      qtyCtrl.text.trim(),
                                      remarkCtrl.text.trim(),
                                      deliveryDate: DeliveryPeriodPicker.apiDate(deliveryFrom!),
                                      deliveryDateTo: DeliveryPeriodPicker.apiDate(deliveryTo!),
                                      loadingTo: locationCtrl.text.trim(),
                                      condition: remarkCtrl.text.trim(),
                                      interestId: intId,
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFC0392B),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text("Save Changes"),
                                ),
                                const SizedBox(width: 12),
                                OutlinedButton(
                                  onPressed: () => Get.back(),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text("Cancel"),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: () => Get.find<BuyerOffersController>(tag: _type).fetchOffers(silent: true),
    tabIndex: showAppBar ? null : 0,
    child: _buildPageContent(context),
  );

  Widget _buildPageContent(BuildContext context) {
    final theme = Theme.of(context);
    final controller = Get.put(
      BuyerOffersController(offerType: _type),
      tag: _type,
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: showAppBar
          ? HeroHeader(
              leading: AppBarLeading(
                child: Navigator.canPop(context)
                    ? IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: 20,
                        ),
                        onPressed: () => Get.back(),
                      )
                    : null,
              ),
              title: openOnly ? "Active Orders".tr : "My Interests".tr,
              subtitle: "Submitted commodity interests & negotiation status".tr,
            )
          : null,
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.isError.value) {
          return Center(
            child: Text(
              controller.errorMessage.value.replaceAll("Exception: ", ""),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          );
        }

        final offers = controller.offersList;

        if (offers.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => controller.fetchOffers(),
            child: ListView(
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                Center(
                  child: Text(
                    "No interests found.",
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.fetchOffers(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 200),
            itemCount: offers.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final isDark = theme.brightness == Brightness.dark;
              final offer = offers[index];
              final isConfirmed = offer.isConfirmed;
              final isRejected = offer.isRejected;
              final status = offer.displayStatus ?? 'Interested';
              final isInterestedStatus =
                  status.trim().toLowerCase() == 'interested' ||
                  (offer.status ?? '').trim().toLowerCase() == 'interested';
              final isInterestedCard =
                  isInterestedStatus ||
                  offer.isInterested ||
                  offer.canEditInterest;
              Color badgeColor = const Color(0xFFFFB300);
              if (isConfirmed) badgeColor = Colors.green;
              if (isRejected) badgeColor = Colors.red;

              // Display quantity
              final displayQty =
                  (offer.displayQuantity != null &&
                      offer.displayQuantity!.isNotEmpty &&
                      offer.displayQuantity != 'N/A')
                  ? offer.displayQuantity!
                  : (offer.requestedQuantity?.isNotEmpty == true
                        ? "${offer.requestedQuantity} ${offer.quantityUnit ?? 'QTL'}"
                        : (offer.availableQuantity?.isNotEmpty == true
                              ? "${offer.availableQuantity} ${offer.quantityUnit ?? 'QTL'}"
                              : (offer.bagCount?.isNotEmpty == true
                                    ? "${offer.bagCount} Bags"
                                    : "0.000 QTL")));

              // Display price
              final displayPrice = offer.displayPrice?.isNotEmpty == true
                  ? offer.displayPrice!
                  : (offer.requestedAmount?.isNotEmpty == true
                        ? "₹${offer.requestedAmount}"
                        : "Open");

              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openNegotiation(offer),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? theme.cardColor : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFCBD5E1),
                      width: 1.3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: Transaction ID & Status Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (offer.transactionId != null &&
                                  offer.transactionId!.isNotEmpty) ...[
                                Text(
                                  offer.transactionId!,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                              ],
                              Text(
                                offer.displayTitle ?? 'Offer',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: theme.textTheme.bodyLarge?.color,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: badgeColor.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            status,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Category, Brand & Seller chips
                    if (offer.category != null ||
                        offer.brand != null ||
                        offer.sellerName != null) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (offer.category != null &&
                              offer.category!.isNotEmpty &&
                              offer.category != offer.displayTitle)
                            _buildMetaChip(theme, Icons.grain, offer.category!),
                          if (offer.brand != null && offer.brand!.isNotEmpty)
                            _buildMetaChip(
                              theme,
                              Icons.branding_watermark_outlined,
                              offer.brand!,
                            ),
                          if (offer.sellerName != null &&
                              offer.sellerName!.isNotEmpty &&
                              offer.sellerName != '-')
                            _buildMetaChip(
                              theme,
                              IconlyLight.profile,
                              "Seller: ${offer.sellerName!}",
                            ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 12),

                    // Stats Grid Card matching website columns
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: theme.cardColor.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF475569)
                              : const Color(0xFFCBD5E1),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Offered Amount".tr,
                                  style: GoogleFonts.inter(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  displayPrice,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 32,
                            color: theme.dividerColor.withValues(alpha: 0.4),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Required Qty".tr,
                                  style: GoogleFonts.inter(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  displayQty,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: theme.textTheme.bodyLarge?.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (offer.bagCount != null &&
                              offer.bagCount!.isNotEmpty) ...[
                            Container(
                              width: 1,
                              height: 32,
                              color: theme.dividerColor.withValues(alpha: 0.4),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Bags",
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "${offer.bagCount} (${offer.packingWeight ?? '30'} kg)",
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: theme.textTheme.bodyLarge?.color,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Date & Timestamp
                    if (offer.createdAt != null &&
                        offer.createdAt!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            IconlyLight.time_circle,
                            size: 13,
                            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "${'Interest Date:'.tr} ${offer.createdAt!}",
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const Divider(height: 12),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _openDetails(offer),
                          icon: Icon(
                            IconlyLight.show,
                            size: 15,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                          label: Text(
                            "View".tr,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            minimumSize: const Size(0, 36),
                            side: BorderSide(
                              color: isDark
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFF94A3B8),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        if (isInterestedCard)
                          OutlinedButton.icon(
                            onPressed: () =>
                                _showEditDialog(context, controller, offer),
                            icon: const Icon(
                              IconlyLight.edit,
                              size: 15,
                              color: Color(0xFFE65100),
                            ),
                            label: Text(
                              "Edit",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                                color: const Color(0xFFE65100),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 36),
                              side: const BorderSide(
                                color: Color(0xFFF57C00),
                                width: 1.2,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        if (offer.canCancelInterest && !isInterestedStatus)
                          OutlinedButton.icon(
                            onPressed: () =>
                                _cancelInterest(context, controller, offer),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: theme.colorScheme.error,
                            ),
                            label: Text(
                              "Cancel",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                                color: theme.colorScheme.error,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 36),
                              foregroundColor: theme.colorScheme.error,
                              side: BorderSide(
                                color: theme.colorScheme.error.withValues(alpha: 0.6),
                                width: 1.2,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        if (!offer.isConfirmed && !isRejected)
                          ElevatedButton.icon(
                            onPressed: () => _openNegotiation(offer),
                            icon: const Icon(
                              IconlyLight.chat,
                              size: 15,
                              color: Colors.white,
                            ),
                            label: Text(
                              "Negotiation",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE65100),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 36),
                              elevation: 1,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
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
          ),
        );
      }),
    );
  }

  Widget _buildMetaChip(ThemeData theme, IconData icon, String label) {
    if (label.trim().isEmpty ||
        (label.startsWith('{') && label.endsWith('}'))) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.cardColor.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: Colors.grey),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );
  }
}
