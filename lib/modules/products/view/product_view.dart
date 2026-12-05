import 'package:daalsetu/widgets/offer_media_viewer.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/authenticated_network_image.dart';
import '../../../utils/money_format.dart';
import '../../../widgets/rfq_terms.dart';
import '../../admin_catalog/view/offer_interests_dialog.dart';
import '../controller/product_controller.dart';
import '../model/product_model.dart';
import './add_product.dart';
import './edit_product.dart';
import './product_detail.dart';
import './product_filter_bar.dart';
import '../model/product_filters.dart';

class ProductScreen extends StatelessWidget {
  ProductScreen({super.key});

  final ProductController controller = Get.put(ProductController());

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: () => controller.fetchProducts(silent: true),
    child: _buildPageContent(context),
  );

  Widget _buildPageContent(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: "Products",
        subtitle: "Live trading offers & catalog management",
        leading: Builder(
          builder: (ctx) {
            final canPop = Navigator.of(ctx).canPop();
            if (canPop) {
              return IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                onPressed: () => Navigator.of(ctx).maybePop(),
              );
            }
            return IconButton(
              icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 24),
              onPressed: () => AppShell.openDrawer(activeKey: 'offers'),
            );
          },
        ),
        trailing: IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          onPressed: () => controller.fetchProducts(),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: () => Get.to(() => const AddProductScreen()),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.secondaryOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.add_business_rounded, size: 21),
                label: const Text('Create Offer', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: ProductFilterBar(controller: controller),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return Center(
                  child: CircularProgressIndicator(
                    color: theme.colorScheme.primary,
                  ),
                );
              }

              if (controller.products.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        IconlyLight.bag,
                        size: 48,
                        color: theme.iconTheme.color,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        controller.filters.value.activeCount > 0 || controller.filters.value.search.isNotEmpty
                            ? "No offers match these filters"
                            : "No offers available",
                        style: GoogleFonts.inter(
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                      if (controller.filters.value.activeCount > 0)
                        TextButton(
                          onPressed: () => controller.applyFilters(ProductFilters(
                            search: controller.filters.value.search,
                            sort: controller.filters.value.sort,
                          )),
                          child: const Text('Clear filters'),
                        ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: controller.fetchProducts,
                color: theme.colorScheme.primary,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                  itemCount: controller.products.length,
                  itemBuilder: (context, index) {
                    return _buildProductCard(
                      context,
                      controller.products[index],
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, ProductModel product) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final imageUrl = product.images.isNotEmpty ? product.images.first.imageUrl : null;
    final status = product.isExpired ? 'expired' : product.status;
    final clean = status.trim().toLowerCase();
    final statusColor = clean == 'available'
        ? AppTheme.successGreen
        : (clean.contains('out') || clean == 'expired' ? AppTheme.errorRed : AppTheme.secondaryOrange);
    final lineColor = isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2);
    final muted = theme.textTheme.bodySmall?.color;
    final kind = [
      if ((product.category?.name ?? '').trim().isNotEmpty) product.category!.name.trim(),
      if ((product.brand?.name ?? '').trim().isNotEmpty) product.brand!.name.trim(),
    ].join(', ');
    final quantity = num.tryParse(product.availableQuantity.replaceAll(',', ''));
    final seller = product.seller?.displayName ?? '-';

    Widget meta(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 15, color: muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  text.trim().isEmpty ? '-' : text.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 12.5, color: theme.textTheme.bodyMedium?.color),
                ),
              ),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.to(() => ProductDetailScreen(productId: product.id)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: lineColor, width: 1.2),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The offer: photo, name, category and brand, and where it stands.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      // The photo opens the offer's photos and videos full screen (zoomable).
                      onTap: imageUrl == null
                          ? null
                          : () {
                              final opened = openOfferMedia(
                                imageUrls: [for (final image in product.images) image.imageUrl],
                                videoUrls: [for (final video in product.videos) video.videoUrl],
                                title: product.title,
                              );
                              if (!opened) openImageViewer(imageUrl, title: product.title);
                            },
                      child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: imageUrl != null
                          ? AuthenticatedNetworkImage(
                              url: imageUrl,
                              height: 76,
                              width: 76,
                              fit: BoxFit.cover,
                              fallback: _imageFallback(theme),
                            )
                          : _imageFallback(theme),
                    ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                              color: theme.textTheme.bodyLarge?.color,
                            ),
                          ),
                          if (kind.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              kind,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(fontSize: 12, color: muted),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _formatStatus(status),
                              style: GoogleFonts.inter(color: statusColor, fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // The price with its unit, and what is left to sell.
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1A2235) : const Color(0xFFFFF8EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: formatInr(product.amount),
                                  style: GoogleFonts.poppins(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.accentDeepSaffron,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                                if (priceUnitLabel(product.amountUnit).isNotEmpty)
                                  TextSpan(
                                    text: '  / ${priceUnitLabel(product.amountUnit)}',
                                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: muted),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (quantity != null) ...[
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Available', style: GoogleFonts.inter(fontSize: 11, color: muted)),
                            Text(
                              '${RfqTerms.trim(quantity)} QTL',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: theme.textTheme.bodyLarge?.color,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                meta(IconlyLight.location, product.loadingLocation),
                meta(IconlyLight.profile, seller),
                const SizedBox(height: 14),
                _buildDealActionButton(product, theme),
                Obx(() {
                  final processing = controller.processingProductId.value == product.id;
                  return Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: processing ? null : () => Get.to(() => EditProductScreen(product: product)),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: processing ? null : () => _confirmDelete(product),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                            side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.6)),
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: processing
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.delete_outline_rounded, size: 18),
                          label: Text(processing ? 'Deleting...' : 'Delete'),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDealActionButton(ProductModel product, ThemeData theme) {
    final isOutOfStock =
        product.stockStatus.toLowerCase() == 'out_of_stock' ||
        product.isExpired;
    final hasInterests = product.interestCount > 0;

    // 1. Out of stock with 0 interests: Hide button completely (Clean UI)
    if (isOutOfStock && !hasInterests) {
      return const SizedBox.shrink();
    }

    void openDialog(BuildContext context) {
      showDialog(
        context: context,
        builder: (ctx) => OfferInterestsDialog(
          offerId: product.id.toString(),
          offerTitle: product.title,
          availableStock: product.availableQuantity,
          sellerOfferAmount: product.amount.toString(),
          priceUnit: product.amountUnit,
          dealExpiry: product.dealExpiryDatetime,
        ),
      );
    }

    // 2. Out of stock but has past interests: Secondary "View Deal History"
    if (isOutOfStock) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SizedBox(
          width: double.infinity,
          child: Builder(
            builder: (ctx) => OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFF58220),
                side: const BorderSide(color: Color(0xFFF58220)),
                minimumSize: const Size(0, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => openDialog(ctx),
              icon: const Icon(Icons.history, size: 18),
              label: Text(
                'View Deal History (${product.interestCount})',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 3. In stock: Full active "Manage Deal (Accept / Reject)"
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        width: double.infinity,
        child: Builder(
          builder: (ctx) => FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF58220),
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            onPressed: () => openDialog(ctx),
            icon: const Icon(Icons.handshake, size: 18, color: Colors.white),
            label: Text(
              hasInterests
                  ? 'Manage Deal (${product.interestCount})'
                  : 'Manage Deal (Accept / Reject)',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _imageFallback(ThemeData theme) {
    return Container(
      height: 76,
      width: 76,
      color: theme.colorScheme.primary.withValues(alpha: 0.08),
      child: Icon(IconlyLight.image, size: 28, color: theme.colorScheme.primary),
    );
  }

  String _formatStatus(String status) {
    final clean = status.trim().toLowerCase();
    if (clean == 'available') return 'Available';
    if (clean == 'out_of_stock' || clean == 'out of stock') return 'Out of Stock';
    if (clean == 'expired') return 'Expired';
    return clean
        .split('_')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  Future<void> _confirmDelete(ProductModel product) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
          '“${product.title}” will be permanently removed. This action cannot be undone.',
        ),
        actions: [
          FilledButton.icon(
            onPressed: () => Get.back(result: true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Delete'),
          ),
          OutlinedButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
        ],
      ),
      barrierDismissible: false,
    );

    if (confirmed == true) await controller.deleteProduct(product);
  }
}
