import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/widgets/offer_media_viewer.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:daalsetu/modules/products/model/product_model.dart';
import 'package:daalsetu/modules/admin_catalog/controller/admin_offers_controller.dart';
import 'package:daalsetu/modules/admin_guide/admin_task_guide.dart';
import 'package:daalsetu/widgets/load_more.dart';
import 'package:daalsetu/modules/admin_catalog/view/offer_interests_dialog.dart';
import 'package:daalsetu/modules/admin_catalog/view/stock_history_dialog.dart';
import 'package:daalsetu/widgets/authenticated_network_image.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/modules/products/view/edit_product.dart';
import 'package:daalsetu/modules/products/view/product_detail.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

class AdminOffersListScreen extends StatefulWidget {
  const AdminOffersListScreen({super.key});

  @override
  State<AdminOffersListScreen> createState() => _AdminOffersListScreenState();
}

class _AdminOffersListScreenState extends State<AdminOffersListScreen> {
  final AdminOffersController controller = Get.put(AdminOffersController());

  // Dynamic theme-adaptive colors
  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get bgColor => isDark ? AppTheme.bgDarkNavy : AppTheme.bgLight;
  Color get cardColor => isDark ? AppTheme.cardColor : AppTheme.cardLight;
  Color get borderColor => isDark ? AppTheme.borderColor : AppTheme.borderLight;
  Color get textPrimary => isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
  Color get textSecondary => isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight;
  Color get textMuted => isDark ? AppTheme.textMuted : AppTheme.textMutedLight;

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: () => controller.fetchOffers(silent: true),
    child: AdminTaskTourHost(
      task: AdminTask.approveDeal,
      whenReady: () => AdminTaskGuide.loaded(controller.isLoading),
      nothingToWorkOn: () => controller.offers.isEmpty,
      builder: _buildPageContent,
    ),
  );

  Widget _buildPageContent(BuildContext context, AdminTaskTour tour) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: IconButton(
          tooltip: 'Open menu'.tr,
          icon: const Icon(Icons.menu_rounded, color: Colors.white),
          onPressed: () => AppShell.openDrawer(activeKey: 'offers'),
        ),
        title: 'Seller Products'.tr,
        subtitle: 'Live commodity trading offers & deal approvals'.tr,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            tour.helpButton(color: Colors.white),
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              tooltip: 'Refresh'.tr,
              onPressed: controller.fetchOffers,
            ),
          ],
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.primaryGold));
        }
        if (controller.hasError.value) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.errorMessage.value.isEmpty ? 'Seller products could not be loaded.'.tr : controller.errorMessage.value,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.errorRed, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: controller.fetchOffers, child: Text('Try again'.tr)),
                ],
              ),
            ),
          );
        }
        final hasMore = controller.hasMore.value;
        final loadingMore = controller.isLoadingMore.value;
        if (controller.offers.isEmpty && !hasMore) {
          return Center(
            child: Text(
              key: tour.key('empty'),
              "No seller products yet".tr,
              style: TextStyle(color: textSecondary),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.fetchOffers,
          color: Colors.white,
          backgroundColor: cardColor,
          child: LoadMoreOnScroll(
            onLoadMore: controller.loadMore,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              itemCount: controller.offers.length + (hasMore ? 1 : 0),
              separatorBuilder: (context, index) => const SizedBox(height: 14),
              itemBuilder: (context, index) => index == controller.offers.length
                  ? LoadMoreFooter(loading: loadingMore, onLoadMore: controller.loadMore)
                  : _buildOfferCard(controller.offers[index], index == 0 ? tour : null),
            ),
          ),
        );
      }),
    );
  }

  /// [tour]: on the first card, whose parts the guide points at.
  Widget _buildOfferCard(ProductModel offer, AdminTaskTour? tour) {
    final cardRadius = BorderRadius.circular(16);
    final lineColor = isDark ? AppTheme.borderColor : const Color(0xFFFFE0B2);
    final kind = [
      if ((offer.category?.name ?? '').trim().isNotEmpty) offer.category!.name.trim(),
      if ((offer.brand?.name ?? '').trim().isNotEmpty) offer.brand!.name.trim(),
    ].join(', ');

    return Material(
      color: isDark ? AppTheme.cardColor : Colors.white,
      borderRadius: cardRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('admin_offer_card_${offer.id}'),
        borderRadius: cardRadius,
        onTap: () => Get.to(() => ProductDetailScreen(productId: offer.id)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: cardRadius,
            border: Border.all(color: lineColor, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The offer: photo, name, category and brand, and where it stands.
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildOfferThumb(offer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            offer.title,
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: textPrimary,
                              height: 1.25,
                            ),
                          ),
                          if (kind.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              kind,
                              style: TextStyle(fontSize: 12.5, color: textSecondary),
                            ),
                          ],
                          const SizedBox(height: 8),
                          // An expired deal reads "Expired", not its last stock status.
                          _buildStatusBadge(offer.isExpired ? 'expired' : offer.stockStatus),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // The deal in numbers: rate, bags and quantity left.
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.bgSecondary : const Color(0xFFFFF8EC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      _buildFigure('Rate'.tr, '₹${offer.amount}', '/${trUnits(offer.amountUnit.toUpperCase())}', AppTheme.successGreen),
                      VerticalDivider(width: 1, thickness: 1, color: lineColor, indent: 10, endIndent: 10),
                      _buildFigure('Bags'.tr, (offer.remainingBagCount ?? offer.originalBagCount)?.toString() ?? '-', '', textPrimary),
                      VerticalDivider(width: 1, thickness: 1, color: lineColor, indent: 10, endIndent: 10),
                      _buildFigure('Quantity'.tr, offer.availableQuantity.toString(), 'QTL'.tr, AppTheme.accentDeepSaffron),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                child: Column(
                  children: [
                    _buildAttributeRow(Icons.storefront_outlined, 'Seller'.tr, offer.seller?.displayName ?? '-'),
                    // Without a real location the backend stores the date range here; the
                    // Date row already shows it, so skip this row instead of repeating it.
                    if (!_isDateRangeText(offer.loadingLocation))
                      _buildAttributeRow(
                        Icons.location_on_outlined,
                        'Loading'.tr,
                        offer.loadingLocation.isNotEmpty ? offer.loadingLocation : '-',
                      ),
                    _buildDateRow(offer),
                  ],
                ),
              ),

              // Visible to buyers, and the buyers' interests.
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                child: Row(
                  children: [
                    Text('Visible'.tr, style: TextStyle(color: textSecondary, fontSize: 13)),
                    const SizedBox(width: 6),
                    SizedBox(
                      height: 24,
                      width: 40,
                      child: FittedBox(
                        fit: BoxFit.fill,
                        child: Switch(
                          value: offer.isActive,
                          onChanged: (val) => controller.toggleVisibility(offer.id, offer.isActive),
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppTheme.successGreen,
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: isDark ? AppTheme.borderColor : Colors.grey.shade400,
                        ),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      key: tour?.key('interests'),
                      onTap: () => _showInterestsDialog(offer.id, offer.title),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: lineColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.favorite, color: Colors.redAccent, size: 15),
                            const SizedBox(width: 6),
                            Text(
                              (offer.interestCount == 1 ? '@count interest' : '@count interests').trParams({'count': '${offer.interestCount}'}),
                              style: TextStyle(color: textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _ManageStockRow(
                  offerId: offer.id,
                  initialPackingKg: (double.tryParse(offer.packingWeightKg) ?? 0) > 0
                      ? (double.tryParse(offer.packingWeightKg) ?? 0)
                      : ((offer.originalBagCount != null &&
                              offer.originalBagCount! > 0 &&
                              (double.tryParse(offer.availableQuantity) ?? 0) > 0)
                          ? ((double.tryParse(offer.availableQuantity) ?? 0) * 100) / offer.originalBagCount!
                          : 50.0),
                  onSave: (action, qty, bags, packingKg) {
                    controller.manageStock(
                      offer.id,
                      action: action,
                      quantity: qty,
                      bags: bags,
                      packingKg: packingKg,
                    );
                  },
                ),
              ),

              // Actions: the bids first, then edit, stock history and delete.
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  children: [
                    SizedBox(
                      key: tour?.key('bids'),
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _showInterestsDialog(offer.id, offer.title),
                        icon: const Icon(Icons.handshake_outlined, size: 18),
                        label: Text(
                          'Manage Bids (@count)'.trParams({'count': '${offer.interestCount}'}),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.secondaryOrange,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildOutlinedButton(
                            icon: Icons.edit_outlined,
                            label: 'Edit'.tr,
                            color: isDark ? AppTheme.primaryGold : const Color(0xFFB37E00),
                            onPressed: () async {
                              final saved = await Get.to(() => EditProductScreen(product: offer));
                              if (saved == true) controller.fetchOffers();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildOutlinedButton(
                            icon: Icons.history,
                            label: 'History'.tr,
                            color: AppTheme.secondaryOrange,
                            onPressed: () => _showStockHistoryDialog(offer),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildOutlinedButton(
                            icon: Icons.delete_outline,
                            label: 'Delete'.tr,
                            color: AppTheme.errorRed,
                            onPressed: () => _confirmDelete(offer.id, offer.title),
                          ),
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
  }

  Widget _buildOfferThumb(ProductModel offer) {
    final placeholder = Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: isDark ? Colors.black26 : const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(offer.images.isEmpty ? Icons.image_outlined : Icons.broken_image, color: textMuted),
    );
    if (offer.images.isEmpty) return placeholder;
    return GestureDetector(
      key: Key('admin_offer_media_${offer.id}'),
      behavior: HitTestBehavior.opaque,
      // Tap = open the photo / video right away (both: split screen).
      onTap: () => openOfferMedia(
        imageUrls: offer.images.map((i) => i.imageUrl).toList(),
        videoUrls: offer.videos.map((v) => v.videoUrl).toList(),
        title: offer.title,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AuthenticatedNetworkImage(
          url: offer.images.first.imageUrl,
          width: 72,
          height: 72,
          fit: BoxFit.cover,
          fallback: placeholder,
        ),
      ),
    );
  }

  Widget _buildFigure(String label, String value, String unit, Color color) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Column(
          children: [
            Text(label, style: TextStyle(color: textSecondary, fontSize: 11.5)),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: value,
                      style: GoogleFonts.poppins(
                        color: color,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (unit.isNotEmpty)
                      TextSpan(
                        text: ' $unit',
                        style: TextStyle(color: textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttributeRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: textSecondary),
          const SizedBox(width: 8),
          SizedBox(width: 64, child: Text(label, style: TextStyle(color: textSecondary, fontSize: 13))),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  static bool _isDateRangeText(String text) =>
      RegExp(r'^\s*\d{4}-\d{2}-\d{2}').hasMatch(text) && text.contains('->');

  /// "2026-07-29T00:00:00+05:30" -> "29 Jul 2026"; other text is kept as is.
  static String _shortDate(String raw) {
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final local = parsed.isUtc ? parsed.toLocal() : parsed;
    return trMonths('${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}');
  }

  Widget _buildDateRow(ProductModel offer) {
    String dateStr = '-';
    if (offer.loadingFrom.isNotEmpty && offer.loadingTo.isNotEmpty) {
      dateStr = '${_shortDate(offer.loadingFrom)} → ${_shortDate(offer.loadingTo)}';
    } else if (offer.createdAt.toString().isNotEmpty) {
      dateStr = offer.createdAt.toString().split(' ').first;
    }

    return _buildAttributeRow(Icons.calendar_today_outlined, 'Date'.tr, dateStr);
  }

  Widget _buildStatusBadge(String status) {
    Color color = AppTheme.successGreen;
    if (status.toLowerCase() == 'expired') {
      color = Colors.deepOrange;
    } else if (status.toLowerCase().contains('out_of_stock')) {
      color = isDark ? Colors.grey.shade400 : Colors.grey.shade700;
    } else if (status.toLowerCase().contains('active') || status.toLowerCase().contains('available')) {
      color = AppTheme.successGreen; // Bright green
    } else {
      color = AppTheme.secondaryOrange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        trServer(status
            .split('_')
            .map((w) => w.isEmpty || w.toLowerCase() == 'of' ? w.toLowerCase() : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
            .join(' ')),
        style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildOutlinedButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.5)),
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showInterestsDialog(int offerId, String title) {
    showDialog(context: context, builder: (_) => OfferInterestsDialog(offerId: offerId.toString(), offerTitle: title));
  }

  void _showStockHistoryDialog(ProductModel offer) {
    showDialog(
      context: context,
      builder: (_) => StockHistoryDialog(
        productId: offer.id.toString(),
        productTitle: offer.title,
        sellerName: offer.seller?.displayName ?? '-',
        currentStock: '${offer.availableQuantity} QTL',
      ),
    );
  }

  void _confirmDelete(int offerId, String title) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: cardColor,
        title: Text("Delete Offer".tr, style: TextStyle(color: textPrimary)),
        content: Text("Are you sure you want to delete '@title'?".trParams({'title': title}), style: TextStyle(color: textSecondary)),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Cancel".tr, style: TextStyle(color: textSecondary)),
            ),
            primary: FilledButton(
            onPressed: () {
              Navigator.pop(context);
              controller.deleteOffer(offerId);
            },
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
              child: Text("Delete".tr),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManageStockRow extends StatefulWidget {
  const _ManageStockRow({
    required this.offerId,
    required this.initialPackingKg,
    required this.onSave,
  });

  final int offerId;
  final double initialPackingKg;
  final void Function(String action, String quantity, String bags, String packingKg) onSave;

  @override
  State<_ManageStockRow> createState() => _ManageStockRowState();
}

class _ManageStockRowState extends State<_ManageStockRow> {
  String _action = 'Remove';
  final _quantityCtrl = TextEditingController();
  final _bagsCtrl = TextEditingController();
  final _packingKgCtrl = TextEditingController();
  bool _isExpanded = false;

  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get bgSubCard => isDark ? AppTheme.bgSecondary : const Color(0xFFF1F5F9);
  Color get fieldBg => isDark ? AppTheme.cardColor : Colors.white;
  Color get borderColor => isDark ? AppTheme.borderColor : AppTheme.borderLight;
  Color get textPrimary => isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
  Color get textSecondary => isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight;

  @override
  void initState() {
    super.initState();
    _isExpanded = false; 
    if (widget.initialPackingKg > 0) {
      final val = widget.initialPackingKg;
      _packingKgCtrl.text = val == val.toInt() ? val.toInt().toString() : val.toString();
    }
  }

  void _syncBagsFromQuantity(String val) {
    final qty = double.tryParse(val) ?? 0;
    var pKg = double.tryParse(_packingKgCtrl.text) ?? 0;
    if (pKg <= 0) {
      final defaultKg = widget.initialPackingKg > 0 ? widget.initialPackingKg : 50.0;
      _packingKgCtrl.text = defaultKg == defaultKg.toInt() ? defaultKg.toInt().toString() : defaultKg.toString();
      pKg = defaultKg;
    }
    if (qty > 0 && pKg > 0) {
      final totalKg = qty * 100;
      final bags = (totalKg / pKg).round();
      _bagsCtrl.text = bags.toString();
    } else {
      _bagsCtrl.clear();
    }
  }

  void _syncQuantityFromBags(String val) {
    final bags = double.tryParse(val) ?? 0;
    var pKg = double.tryParse(_packingKgCtrl.text) ?? 0;
    if (pKg <= 0) {
      final defaultKg = widget.initialPackingKg > 0 ? widget.initialPackingKg : 50.0;
      _packingKgCtrl.text = defaultKg == defaultKg.toInt() ? defaultKg.toInt().toString() : defaultKg.toString();
      pKg = defaultKg;
    }
    if (bags > 0 && pKg > 0) {
      final totalKg = bags * pKg;
      final qty = totalKg / 100;
      _quantityCtrl.text = qty.toStringAsFixed(3);
    } else {
      _quantityCtrl.clear();
    }
  }

  void _onRefreshOrRecalculate() {
    var pKg = double.tryParse(_packingKgCtrl.text.trim()) ?? 0;
    if (pKg <= 0) {
      final defaultKg = widget.initialPackingKg > 0 ? widget.initialPackingKg : 50.0;
      _packingKgCtrl.text = defaultKg == defaultKg.toInt()
          ? defaultKg.toInt().toString()
          : defaultKg.toString();
      pKg = defaultKg;
    }

    if (_quantityCtrl.text.trim().isNotEmpty) {
      _syncBagsFromQuantity(_quantityCtrl.text.trim());
    } else if (_bagsCtrl.text.trim().isNotEmpty) {
      _syncQuantityFromBags(_bagsCtrl.text.trim());
    } else {
      final defaultKg = widget.initialPackingKg > 0 ? widget.initialPackingKg : 50.0;
      _packingKgCtrl.text = defaultKg == defaultKg.toInt()
          ? defaultKg.toInt().toString()
          : defaultKg.toString();
    }
  }

  @override
  void dispose() {
    _quantityCtrl.dispose();
    _bagsCtrl.dispose();
    _packingKgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: bgSubCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          // Header
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.inventory_2_outlined, color: textPrimary, size: 20),
                  const SizedBox(width: 8),
                  Text('Manage Stock'.tr, style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                  const Spacer(),
                  Icon(_isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: textPrimary, size: 20),
                ],
              ),
            ),
          ),
          
          if (_isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: Column(
                children: [
                  // Form Fields
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Action Dropdown
                      Expanded(
                        flex: 3,
                        child: _buildLabeledWidget('Action'.tr, 
                          Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: fieldBg,
                              border: Border.all(color: borderColor),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _action,
                                dropdownColor: fieldBg,
                                icon: Icon(Icons.keyboard_arrow_down, color: textPrimary),
                                isExpanded: true,
                                style: TextStyle(color: textPrimary, fontSize: 13),
                                items: [
                                  DropdownMenuItem(value: 'Add', child: Text('Add'.tr, style: TextStyle(color: textPrimary))),
                                  DropdownMenuItem(value: 'Remove', child: Text('Remove'.tr, style: TextStyle(color: textPrimary))),
                                ],
                                onChanged: (v) {
                                  if (v != null) setState(() => _action = v);
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Qty Field
                      Expanded(
                        flex: 3,
                        child: _buildLabeledWidget('Qty (QTL)'.tr, 
                          _buildTextField('Enter qty'.tr, _quantityCtrl, _syncBagsFromQuantity),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Bags Field
                      Expanded(
                        flex: 3,
                        child: _buildLabeledWidget('Bags'.tr, 
                          _buildTextField('Enter bags'.tr, _bagsCtrl, _syncQuantityFromBags, isHighlight: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Pkg KG & Submit
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: 70,
                        child: _buildLabeledWidget('Pkg KG'.tr, 
                          _buildTextField('KG'.tr, _packingKgCtrl, (v) {
                            if (_quantityCtrl.text.isNotEmpty) _syncBagsFromQuantity(_quantityCtrl.text);
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: fieldBg,
                          border: Border.all(color: borderColor),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: IconButton(
                          tooltip: 'Recalculate Bags & Qty'.tr,
                          icon: const Icon(Icons.sync_rounded, color: AppTheme.primaryGold, size: 18),
                          onPressed: _onRefreshOrRecalculate,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Full width submit button
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: FilledButton.icon(
                      onPressed: () {
                        widget.onSave(_action, _quantityCtrl.text, _bagsCtrl.text, _packingKgCtrl.text);
                        _quantityCtrl.clear();
                        _bagsCtrl.clear();
                        _packingKgCtrl.clear();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryGold,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.send_outlined, size: 16),
                      label: Text('Submit'.tr, style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLabeledWidget(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: textSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        child,
      ],
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller, void Function(String) onChanged, {bool isHighlight = false}) {
    return SizedBox(
      height: 40,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        maxLength: 10,
        onChanged: onChanged,
        style: TextStyle(color: textPrimary, fontSize: 13),
        decoration: InputDecoration(
          counterText: '',
          hintText: hint,
          hintStyle: TextStyle(color: textSecondary, fontSize: 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
          filled: true,
          fillColor: fieldBg,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: isHighlight ? AppTheme.primaryGold.withValues(alpha: 0.5) : borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: isHighlight ? AppTheme.primaryGold : AppTheme.secondaryOrange),
          ),
        ),
      ),
    );
  }
}
