import 'package:daalsetu/widgets/offer_media_viewer.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconly/iconly.dart';
import '../controller/seller_product_controller.dart';
import '../model/seller_product_model.dart';
import '../../../products/view/product_detail.dart';
import 'add_product_view.dart';
import 'seller_stock_update_dialog.dart';
import 'seller_offer_interests_view.dart';
import 'edit_offer_view.dart';
import 'offer_stock_history_view.dart';
import '../../../../routes/app_routes.dart';
import '../../../../widgets/authenticated_network_image.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/offer_card_parts.dart';
import 'package:daalsetu/widgets/app_shell.dart';

class SellerProductView extends StatelessWidget {
  const SellerProductView({super.key});

  static const Color primaryColor = Color(0xFFFFB300);

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: () =>
        Get.find<SellerProductController>().fetchProducts(silent: true),
    child: _buildPageContent(context),
  );

  Widget _buildPageContent(BuildContext context) {
    final controller = Get.put(SellerProductController());
    final theme = Theme.of(context);
    // An extendBody navigation shell includes its bar height in body padding.
    // Reserve that space only when this screen is embedded in that shell.
    final navigationInset =
        Scaffold.maybeOf(context)?.widget.bottomNavigationBar != null
        ? MediaQuery.paddingOf(context).bottom
        : 0.0;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: "My Products",
        subtitle: "Active listings & stock inventory",
        leading: const AppBarLeading(showBack: false),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => Get.toNamed(AppRoutes.sellerNotifications),
              icon: const Icon(
                IconlyLight.notification,
                color: Colors.white,
                size: 22,
              ),
            ),
            IconButton(
              tooltip: 'Share offers',
              onPressed: controller.shareProducts,
              icon: const Icon(
                Icons.share_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
            IconButton(
              tooltip: 'Download offers',
              onPressed: controller.exportProducts,
              icon: const Icon(
                IconlyLight.download,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: controller.fetchProducts,
        color: primaryColor,
        child: Obx(() {
          if (controller.isLoading.value && controller.products.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          if (controller.products.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(IconlyLight.bag, size: 64, color: theme.disabledColor),
                  const SizedBox(height: 16),
                  Text(
                    "No products listed yet",
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 100 + navigationInset),
            itemCount: controller.products.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final product = controller.products[index];
              return _buildProductCard(context, controller, product);
            },
          );
        }),
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: navigationInset),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE65100), Color(0xFFF57C00), Color(0xFFFFA000)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFE65100).withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: FloatingActionButton.extended(
            key: const Key('seller-add-product-button'),
            heroTag: null,
            onPressed: () => Get.to(() => const AddProductView()),
            backgroundColor: Colors.transparent,
            elevation: 0,
            focusElevation: 0,
            hoverElevation: 0,
            highlightElevation: 0,
            icon: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
            label: const Text(
              "Add Product",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Clean, modern card layout matching the Buyer Offers screen:
  /// thumbnail, title, status with check icon, key metric box (Offer Price vs Available Quantity & bags),
  /// clean single-line info rows, and full-width styled action buttons.
  Widget _buildProductCard(
    BuildContext context,
    SellerProductController controller,
    SellerProductModel product,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final status = _statusPresentation(product);
    final cardRadius = BorderRadius.circular(18);
    final categoryBrand = _categoryBrandLabel(product);
    final created =
        '${product.createdAt.day.toString().padLeft(2, '0')} '
        '${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][product.createdAt.month - 1]} '
        '${product.createdAt.year}';

    final hasBags = product.bagCount > 0;
    final hasPacking = product.packingWeight > 0;
    final bagsPackingText = (hasBags || hasPacking)
        ? [
            if (hasBags) "${product.bagCount} Bags",
            if (hasPacking) "${product.packingWeight} KG",
          ].join(" × ")
        : null;

    return InkWell(
      key: Key('seller_product_card_${product.id}'),
      borderRadius: cardRadius,
      onTap: () => _openDetails(controller, product),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? theme.cardColor : Colors.white,
          borderRadius: cardRadius,
          border: Border.all(
            color: isDark ? const Color(0xFF2C394F) : const Color(0xFFE2E8F0),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Top Header: Thumbnail + Title & Status / Menu
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  key: Key('seller_product_media_${product.id}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    final opened = openOfferMedia(
                      imageUrls: product.imageUrls,
                      videoUrls: product.videoUrls,
                      title: product.title,
                    );
                    if (!opened) _openDetails(controller, product);
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: product.imageUrls.isNotEmpty
                                ? AuthenticatedNetworkImage(
                                    url: product.imageUrls.first,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                    fallback: product.videoUrls.isNotEmpty
                                        ? const Center(
                                            child: Icon(
                                              IconlyLight.video,
                                              color: primaryColor,
                                              size: 24,
                                            ),
                                          )
                                        : const OfferNoMedia(),
                                  )
                                : (product.videoUrls.isNotEmpty
                                      ? const Center(
                                          child: Icon(
                                            IconlyLight.video,
                                            color: primaryColor,
                                            size: 24,
                                          ),
                                        )
                                      : const OfferNoMedia()),
                          ),
                          if (product.imageUrls.isNotEmpty &&
                              product.videoUrls.isNotEmpty)
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              product.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          OfferHeartBadge(count: '${product.interestCount}'),
                          PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 24,
                            ),
                            icon: Icon(
                              Icons.more_vert,
                              size: 18,
                              color: theme.iconTheme.color,
                            ),
                            onSelected: (value) async {
                              switch (value) {
                                case 'edit':
                                  final updated = await Get.to(
                                    () => EditOfferView(productId: product.id),
                                  );
                                  if (updated == true)
                                    controller.fetchProducts();
                                  break;
                                case 'toggle':
                                  controller.toggleOffer(product);
                                  break;
                                case 'history':
                                  Get.to(
                                    () => OfferStockHistoryView(
                                      productId: product.id,
                                      title: product.title,
                                    ),
                                  );
                                  break;
                                case 'delete':
                                  controller.deleteOffer(product);
                                  break;
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text("Edit Offer"),
                              ),
                              PopupMenuItem(
                                value: 'toggle',
                                child: Text(
                                  product.isActive ? "Deactivate" : "Activate",
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'history',
                                child: Text("Stock History"),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  "Delete",
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          OfferStatusBadge(
                            label: status.label,
                            color: status.color,
                          ),
                          if (categoryBrand.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                categoryBrand,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // 2. High-contrast Key Metric Box (Offer Price | Available)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B).withValues(alpha: 0.6)
                    : const Color(0xFFFFFBF5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFFF57C00).withValues(alpha: 0.3)
                      : const Color(0xFFFFD8A8),
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  // Left: Offer Price
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Offer Price:",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "₹${product.amount} / ${product.unit}",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Divider
                  Container(
                    width: 1,
                    height: 36,
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                  const SizedBox(width: 14),
                  // Right: Available Quantity & Bags/Packing
                  Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Available:",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _quantityLabel(product),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (bagsPackingText != null) ...[
                          const SizedBox(height: 1),
                          Text(
                            bagsPackingText,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 3. Clean Key-Value Details Rows (Location, Posted On)
            if (product.loadingLocation.isNotEmpty) ...[
              _buildSellerInfoLine(
                isDark: isDark,
                icon: IconlyLight.location,
                label: "Location: ",
                value: product.loadingLocation,
              ),
              const SizedBox(height: 6),
            ],
            _buildSellerInfoLine(
              isDark: isDark,
              icon: IconlyLight.time_circle,
              label: "Posted On: ",
              value: created,
            ),
            const SizedBox(height: 14),

            // 4. Action Buttons: "View Details" (full-width pill) + "Interests" & "Update Stock" (half-width pills)
            InkWell(
              onTap: () => _openDetails(controller, product),
              borderRadius: BorderRadius.circular(22),
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                    width: 1.2,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      IconlyLight.show,
                      size: 16,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF475569),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'View Details',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: InkWell(
                    onTap: () => Get.to(
                      () => const SellerOfferInterestsView(),
                      arguments: product.id,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        border: Border.all(
                          color: const Color(0xFFFDBA74),
                          width: 1.0,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            IconlyLight.chat,
                            size: 14,
                            color: Color(0xFFEA580C),
                          ),
                          const SizedBox(width: 5),
                          // Flexible: on a narrow card the label scales down instead of overflowing.
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Interests (${product.interestCount})',
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFEA580C),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: InkWell(
                    onTap: () => SellerStockUpdateDialog.show(
                      context,
                      product.id,
                      onSuccess: controller.fetchProducts,
                      currentStock: _quantityLabel(product),
                      currentUnit: product.quantityUnit,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFF8FAFC),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                          width: 1.0,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            IconlyLight.work,
                            size: 14,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF475569),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              "Stock",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildSellerInfoLine({
    required bool isDark,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 15, color: const Color(0xFFC2410C)),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w400,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  /// The seller's own offer page, with "Edit Offer"; the list refreshes after an edit.
  Future<void> _openDetails(
    SellerProductController controller,
    SellerProductModel product,
  ) async {
    final edited = await Get.to(
      () => ProductDetailScreen(productId: product.id, canEditOffer: true),
    );
    if (edited == true) controller.fetchProducts(silent: true);
  }

  /// Stock left, e.g. "16.700 QTL"; falls back to bags x packing when the server sends none.
  String _quantityLabel(SellerProductModel product) {
    final unit = product.quantityUnit.trim().isEmpty
        ? 'qtl'
        : product.quantityUnit.trim();
    final stock = double.tryParse(
      product.quantity.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    if (stock != null && stock > 0)
      return '${stock.toStringAsFixed(3)} ${unit.toUpperCase()}';
    if (product.bagCount > 0 && product.packingWeight > 0) {
      return '${(product.bagCount * product.packingWeight / 100).toStringAsFixed(3)} QTL';
    }
    return '0.000 ${unit.toUpperCase()}';
  }

  String _categoryBrandLabel(SellerProductModel product) {
    final labels = <String>[
      if ((product.categoryName ?? '').trim().isNotEmpty)
        product.categoryName!.trim(),
      if ((product.brandName ?? '').trim().isNotEmpty)
        product.brandName!.trim(),
    ];
    return labels.isEmpty ? 'Category not specified' : labels.join(' | ');
  }

  _ProductStatusPresentation _statusPresentation(SellerProductModel product) {
    if (!product.isActive) {
      return const _ProductStatusPresentation('INACTIVE', Colors.blueGrey);
    }
    final normalized = product.status.trim().toLowerCase();
    if (product.isExpired || normalized.contains('expired')) {
      return const _ProductStatusPresentation(
        'DEAL EXPIRED',
        Colors.deepOrange,
      );
    }
    if (normalized == 'out_of_stock' || normalized == 'out of stock') {
      return const _ProductStatusPresentation('OUT OF STOCK', Colors.red);
    }
    if (normalized == 'active' || normalized == 'available') {
      return const _ProductStatusPresentation('AVAILABLE', Colors.green);
    }
    if (normalized == 'sold') {
      return const _ProductStatusPresentation('SOLD', Colors.redAccent);
    }
    if (normalized == 'sold_pending_confirmation' ||
        normalized.contains('pending')) {
      return const _ProductStatusPresentation(
        'PENDING CONFIRMATION',
        Colors.orange,
      );
    }
    if (normalized == 'inactive') {
      return const _ProductStatusPresentation('INACTIVE', Colors.blueGrey);
    }
    return _ProductStatusPresentation(
      normalized.isEmpty
          ? 'STATUS UNKNOWN'
          : normalized.replaceAll('_', ' ').toUpperCase(),
      Colors.orange,
    );
  }
}

class _ProductStatusPresentation {
  const _ProductStatusPresentation(this.label, this.color);

  final String label;
  final Color color;
}
