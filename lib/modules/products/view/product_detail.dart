import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/utils/media_cache.dart';
import 'package:video_player/video_player.dart';
import 'package:daalsetu/widgets/media_url.dart';
import 'package:daalsetu/widgets/offer_media_viewer.dart';
import 'package:daalsetu/modules/products/model/product_model.dart';
import 'package:daalsetu/services/product_services.dart';
import 'package:daalsetu/widgets/authenticated_network_image.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:daalsetu/modules/admin_catalog/view/offer_interests_dialog.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/modules/seller/products/view/edit_offer_view.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/utils/money_format.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class ProductDetailScreen extends StatefulWidget {
  /// A server code as words: OUT_OF_STOCK / out_of_stock -> "Out of Stock", deal_confirmed -> "Deal Confirmed".
  static String statusLabel(String value) => value
      .trim()
      .toLowerCase()
      .split('_')
      .map(
        (word) => word.isEmpty || word == 'of'
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .join(' ');

  /// Buyer screens pass this to show "Submit Offer" on the offer page (MoM 7);
  /// it opens the same Submit Offer dialog as the offers list.
  final void Function(BuildContext context)? onSubmitOffer;

  /// True when this buyer already sent an offer on it: the button then says "Resubmit", like the offer card.
  /// Read inside an Obx, so it flips as soon as the offer goes through.
  final bool Function()? isOfferSubmitted;
  final bool isResubmit;
  final ProductModel? initialProduct;

  /// The seller's own offer (opened from My Products): shows "Edit Offer", which opens the
  /// Edit Offer screen with all details and media.
  final bool canEditOffer;

  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.onSubmitOffer,
    this.isOfferSubmitted,
    this.isResubmit = false,
    this.initialProduct,
    this.canEditOffer = false,
  });
  final int productId;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<ProductModel> _product;
  String _role = '';
  final RxInt _dummyRx = 0.obs;

  bool get _canManageInterests => const {
    'seller',
    'both_sellerandbuyer',
    'admin',
    'super_admin',
    'sub_admin',
  }.contains(_role);

  @override
  void initState() {
    super.initState();
    _product = widget.initialProduct != null
        ? Future.value(widget.initialProduct!)
        : ProductService.getProductDetail(widget.productId, silent: true);
    _loadRole();
  }

  Future<void> _loadRole() async {
    final role = (await AppPreferences.getRole() ?? '').trim().toLowerCase();
    if (mounted) setState(() => _role = role);
  }

  bool _edited = false;

  Future<void> _openEditOffer() async {
    final updated = await Get.to(() => EditOfferView(productId: widget.productId));
    if (updated == true) {
      _edited = true;
      await _refresh();
    }
  }

  Widget _buildEditOfferButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: OutlinedButton.icon(
          key: const Key('product-edit-offer'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.primary,
            side: BorderSide(color: Theme.of(context).colorScheme.primary),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: _openEditOffer,
          icon: const Icon(Icons.edit_outlined),
          label: Text('Edit Offer'.tr, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
      ),
    );
  }

  /// The product last shown, so a background reload never flashes the spinner.
  ProductModel? _shown;

  Future<void> _quietRefresh() async {
    final product = await ProductService.getProductDetail(widget.productId, silent: true);
    if (!mounted) return;
    _shown = product;
    setState(() => _product = Future.value(product));
  }

  Future<void> _refresh() async {
    setState(() {
      _product = ProductService.getProductDetail(widget.productId, silent: true);
    });
    try {
      await _product;
    } catch (_) {
      // FutureBuilder displays the request error inline, including on retry.
    }
  }

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    events: const {RealtimeSocket.offerUpdated, RealtimeSocket.negotiationUpdated, RealtimeSocket.notificationCreated},
    onRefresh: _quietRefresh,
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    return Scaffold(
      appBar: HeroHeader(
        title: 'Product Details'.tr,
        subtitle: 'Commodity specifications & seller terms'.tr,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          // After an edit the list behind refreshes too.
          onPressed: () => _edited && Navigator.of(context).canPop()
              ? Navigator.of(context).pop(true)
              : goBackOrHome(context),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          tooltip: 'Refresh'.tr,
          onPressed: _refresh,
        ),
      ),
      body: FutureBuilder<ProductModel>(
        future: _product,
        builder: (context, snapshot) {
          final waiting = snapshot.connectionState != ConnectionState.done;
          if (waiting && _shown == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!waiting && (snapshot.hasError || snapshot.data == null)) {
            final error = snapshot.error;
            final unavailable = error is ApiRequestException && error.statusCode == 404;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(unavailable ? Icons.inventory_2_outlined : Icons.error_outline, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      unavailable ? 'Product unavailable'.tr : 'Could not load product'.tr,
                      style: Theme.of(context).textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      unavailable
                          ? 'This product may have been removed or is not available to your current account or panel.'.tr
                          : 'Please check your connection and try again.'.tr,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    if (unavailable && Navigator.canPop(context))
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back),
                        label: Text('Go back'.tr),
                      )
                    else
                      FilledButton.icon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh),
                        label: Text(unavailable ? 'Check again'.tr : 'Retry'.tr),
                      ),
                  ],
                ),
              ),
            );
          }
          final product = waiting ? _shown! : snapshot.data!;
          _shown = product;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                _mediaBar(product),
                const SizedBox(height: 14),
                _header(product),
                if (product.isExpired)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE8E8),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF8B4B4)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Color(0xFF9B1C1C), size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Deal has expired. You cannot show interest.".tr,
                            style: TextStyle(
                              color: Color(0xFF9B1C1C),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (widget.canEditOffer) _buildEditOfferButton(),
                if (widget.onSubmitOffer != null)
                  _buildSubmitOfferButton(product, context)
                else if (_canManageInterests)
                  _buildDealActionButton(product, context),
                _section('Offer information'.tr, [
                  _item('Title'.tr, product.title),
                  _item('Description'.tr, product.description),
                  _item('Category'.tr, product.category?.name),
                  _item('Root category'.tr, product.rootCategory?.name),
                  _item('Brand'.tr, product.brand?.name),
                  _item('Brand ID'.tr, product.brand?.uniqueId),
                  _item('Seller'.tr, product.seller?.fullName),
                  // The web has no seller login field (switched off, kept commented out).
                  // _item('Seller login', product.seller?.loginUsername),
                ]),
                _section('Pricing & inventory'.tr, [
                  _item('Rate'.tr, formatPricePerUnit(product.amount, product.amountUnit)),
                  _item(
                    'Original quantity'.tr,
                    '${product.originalQuantity} ${product.quantityUnit}',
                  ),
                  _item(
                    'Remaining quantity'.tr,
                    '${product.remainingQuantity} ${product.quantityUnit}',
                  ),
                  _item('Available quantity'.tr, product.availableQuantity),
                  _item('Quantity (Qtl)'.tr, product.quantityQtl),
                  _item('Packing weight'.tr, '${product.packingWeightKg} kg'),
                  _item('Original bags'.tr, product.originalBagCount),
                  // The web only shows the remaining quantity (what is left after sales), not remaining bags.
                  // _item('Remaining bags', product.remainingBagCount),
                  _item('Stock status'.tr, _label(product.stockStatus)),
                ]),
                _section('Loading & expiry'.tr, [
                  _item('Loading from'.tr, _date(product.loadingFrom)),
                  _item('Loading to'.tr, _date(product.loadingTo)),
                  _item('Loading location'.tr, product.loadingLocation),
                  _item('Deal expiry'.tr, _date(product.dealExpiryDatetime)),
                  _item('Expired'.tr, product.isExpired ? 'Yes'.tr : 'No'.tr),
                ]),
                _section('Status & activity'.tr, [
                  _item('Status'.tr, _label(product.status)),
                  _item('Deal status'.tr, _label(product.dealStatus)),
                  _item('Active'.tr, product.isActive ? 'Yes'.tr : 'No'.tr),
                  // How many others want an offer is not the Buyer's business.
                  if (_canManageInterests && widget.onSubmitOffer == null)
                    _item('Interest count'.tr, product.interestCount),
                  _item('Remark'.tr, product.remark),
                  _item('Created'.tr, _date(product.createdAt)),
                  _item('Updated'.tr, _date(product.updatedAt)),
                ]),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Top media bar (MoM 6): offer images and videos in one slider; a video
  /// slide opens the full-screen player (with two-finger zoom) when tapped.
  Widget _mediaBar(ProductModel product) {
    final total = product.images.length + product.videos.length;
    if (product.videos.isEmpty) return _images(product);
    return SizedBox(
      height: 240,
      child: PageView.builder(
        key: const Key('product-media-bar'),
        itemCount: total,
        itemBuilder: (context, index) {
          final Widget slide = index < product.images.length
              ? _imageSlide(product.images[index].imageUrl, gallery: [for (final i in product.images) i.imageUrl])
              : OfferVideoSlide(
                  posterUrl: product.images.isNotEmpty ? product.images.first.imageUrl : null,
                  video: product.videos[index - product.images.length],
                  onTap: () => _openVideo(product.videos[index - product.images.length]),
                );
          return Stack(
            fit: StackFit.expand,
            children: [
              slide,
              if (total > 1)
                Positioned(
                  left: 12,
                  top: 10,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        child: Text(
                          '${index + 1} / $total',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _openVideo(ProductVideo video) {
    // Full-screen player with every control and a white title / back arrow on black.
    openOfferVideoPage(video.videoUrl, title: video.title.trim().isEmpty ? 'Offer video'.tr : video.title);
  }

  Widget _images(ProductModel product) {
    if (product.images.isEmpty) {
      return Container(
        height: 220,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Icon(Icons.image_not_supported_outlined, size: 56),
      );
    }
    return SizedBox(
      height: 240,
      child: PageView.builder(
        itemCount: product.images.length,
        itemBuilder: (context, index) => _imageSlide(
          product.images[index].imageUrl,
          gallery: [for (final i in product.images) i.imageUrl],
        ),
      ),
    );
  }

  Widget _imageSlide(String imageUrl, {List<String> gallery = const []}) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // Every photo of the offer, full screen: swipe, pinch or double-tap to zoom.
                onTap: () => gallery.isEmpty
                    ? openImageViewer(imageUrl)
                    : openOfferImagePage(gallery, initialIndex: gallery.indexOf(imageUrl), title: 'Offer photos'.tr),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.35),
                      child: AuthenticatedNetworkImage(
                        url: imageUrl,
                        width: double.infinity,
                        height: 240,
                        fit: BoxFit.contain,
                        fallback: const Center(
                          child: Icon(Icons.broken_image_outlined),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          shape: BoxShape.circle,
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(
                            Icons.zoom_out_map_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
  }

  Widget _header(ProductModel product) {
    final categoryName = product.category?.name ?? '';
    final displayTitle = (categoryName.isNotEmpty &&
            product.title.endsWith(' > $categoryName'))
        ? product.title
            .substring(0, product.title.length - ' > $categoryName'.length)
            .trim()
        : product.title;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayTitle,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(categoryName.isNotEmpty ? categoryName : 'No category'.tr),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // The price and the unit it is quoted in: "₹1,200.00" over "per Quintal".
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatInr(product.amount),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (priceUnitLabel(product.amountUnit).isNotEmpty)
                  Text(
                    'per @value'.trParams({'value': priceUnitLabel(product.amountUnit)}),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Buyer's "Submit Offer" right on the seller's offer page.
  Widget _buildSubmitOfferButton(ProductModel product, BuildContext context) {
    final unavailable = product.isExpired ||
        product.stockStatus.toLowerCase() == 'out_of_stock' ||
        (double.tryParse(product.remainingQuantity) ?? 1) <= 0 ||
        !product.isActive;
    // Expired / out of stock already shows its own notice: no dead button.
    if (unavailable) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton.icon(
          key: const Key('product-submit-offer'),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () async {
            widget.onSubmitOffer!(context);
          },
          icon: const Icon(Icons.send_rounded, color: Colors.white),
          label: widget.isOfferSubmitted != null
              ? Obx(() {
                  _dummyRx.value;
                  final isSubmitted =
                      (widget.isOfferSubmitted?.call() ?? false) || widget.isResubmit;
                  return Text(
                    isSubmitted ? 'Resubmit'.tr : 'Submit Offer'.tr,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                  );
                })
              : Text(
                  widget.isResubmit ? 'Resubmit'.tr : 'Submit Offer'.tr,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
        ),
      ),
    );
  }

  Widget _buildDealActionButton(ProductModel product, BuildContext context) {
    final isOutOfStock =
        product.stockStatus.toLowerCase() == 'out_of_stock' ||
        product.isExpired;
    final hasInterests = product.interestCount > 0;

    // 1. Out of stock with 0 interests: Hide button completely (Clean UI)
    if (isOutOfStock && !hasInterests) {
      return const SizedBox.shrink();
    }

    void openDialog({bool history = false}) {
      showDialog(
        context: context,
        builder: (ctx) => OfferInterestsDialog(
          offerId: product.id.toString(),
          offerTitle: product.title,
          availableStock: product.availableQuantity,
          sellerOfferAmount: product.amount.toString(),
          priceUnit: product.amountUnit,
          dealExpiry: product.dealExpiryDatetime,
          openOnlyHistory: history,
        ),
      );
    }

    // 2. Out of stock but has past interests: Secondary "View Deal History"
    if (isOutOfStock) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
              side: BorderSide(color: Theme.of(context).colorScheme.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => openDialog(history: true),
            icon: const Icon(Icons.history),
            label: Text(
              'View Deal History (@count)'.trParams({'count': '${product.interestCount}'}),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
      );
    }

    // 3. In stock: Full active "Manage Deal (Accept / Reject)"
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: openDialog,
          icon: const Icon(Icons.handshake, color: Colors.white),
          label: Text(
            hasInterests
                ? 'Manage Deal (@count)'.trParams({'count': '${product.interestCount}'})
                : 'Manage Deal (Accept / Reject)'.tr,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? theme.cardColor : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: children
                    .map((child) => SizedBox(width: tileWidth, child: child))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _item(String name, Object? rawValue) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final value = rawValue?.toString().trim() ?? '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFFAF5F0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name.tr,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value.isEmpty ? '—' : trValue(value),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  String _label(String value) => ProductDetailScreen.statusLabel(value);

  String _date(String value) {
    if (value.trim().isEmpty || value == '-') return '—';
    final trimmed = value.trim();

    final isoMatch = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})',
    ).firstMatch(trimmed);
    if (isoMatch != null) {
      final y = int.tryParse(isoMatch.group(1)!) ?? 0;
      final m = int.tryParse(isoMatch.group(2)!) ?? 1;
      final d = int.tryParse(isoMatch.group(3)!) ?? 1;
      final h = int.tryParse(isoMatch.group(4)!) ?? 0;
      final min = int.tryParse(isoMatch.group(5)!) ?? 0;

      const months = [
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
      final monthName = (m >= 1 && m <= 12) ? months[m - 1] : '$m';
      final hour12 = h % 12 == 0 ? 12 : h % 12;
      final minuteStr = min.toString().padLeft(2, '0');
      final amPm = h >= 12 ? 'PM' : 'AM';
      return trMonths('$d $monthName $y, $hour12:$minuteStr $amPm');
    }

    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return value;
    final local = parsed.toLocal();
    return trMonths(DateFormat('d MMM yyyy, hh:mm a').format(local));
  }
}

/// A video in the offer's top media bar (MoM 6): a frame of the video as its poster, a play
/// button and the title; tap opens it. While the frame loads (or when it cannot), the offer's first
/// photo is shown instead, and a dark gradient only as the last fallback.
class OfferVideoSlide extends StatefulWidget {
  const OfferVideoSlide({super.key, required this.video, required this.onTap, this.posterUrl});

  final ProductVideo video;
  final VoidCallback onTap;
  final String? posterUrl;

  @override
  State<OfferVideoSlide> createState() => _OfferVideoSlideState();
}

class _OfferVideoSlideState extends State<OfferVideoSlide> {
  VideoPlayerController? _frame;
  bool _frameReady = false;

  bool _frameFailed = false;

  @override
  void initState() {
    super.initState();
    // The preview is the video's own opening picture (not a photo, not a black box).
    _loadFrame();
  }

  /// Opens the video muted and paused just after the start, so its first picture is the poster.
  Future<void> _loadFrame() async {
    try {
      final token = await AppPreferences.getAccessToken();
      final uri = resolveMediaUri(widget.video.videoUrl);
      final controller = await MediaCache.videoController(uri, token, options: VideoPlayerOptions(mixWithOthers: true));
      if (!mounted) {
        controller.dispose();
        return;
      }
      _frame = controller;
      await controller.initialize();
      await controller.setVolume(0);
      // Past the usual black first frames, then play a moment and pause: Android only paints the picture of a
      // video that has started playing once.
      // Play the opening moment muted, then pause on it: Android paints a video's picture only after it has
      // played, so a merely paused/seeked video shows black.
      await controller.seekTo(Duration.zero);
      await controller.play();
      final started = DateTime.now();
      while (mounted && controller.value.position < const Duration(milliseconds: 400) &&
          DateTime.now().difference(started) < const Duration(seconds: 3)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      await controller.pause();
      if (mounted) setState(() => _frameReady = true);
    } catch (_) {
      // The video cannot be opened (offline, unsupported format ...): a neutral placeholder stays.
      if (mounted) setState(() => _frameFailed = true);
    }
  }

  @override
  void dispose() {
    _frame?.dispose();
    super.dispose();
  }

  Widget _poster() {
    final frame = _frame;
    if (_frameReady && frame != null && frame.value.isInitialized) {
      return FittedBox(
        key: const Key('offer-video-poster-frame'),
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: frame.value.size.width,
          height: frame.value.size.height,
          child: VideoPlayer(frame),
        ),
      );
    }
    // While the opening picture loads: the branded placeholder with a small loader; if it cannot load, just
    // the placeholder.
    return Stack(
      fit: StackFit.expand,
      children: [
        const _PosterGradient(),
        if (!_frameFailed)
          const Align(
            alignment: Alignment(0, 0.45),
            child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Material(
          color: Colors.black,
          child: InkWell(
            key: Key('product-video-slide-${video.videoUrl.hashCode}'),
            onTap: widget.onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(child: _poster()),
                // Darken the bottom so the title stays readable on any picture.
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x22000000), Color(0x99000000)],
                      ),
                    ),
                  ),
                ),
                const Center(
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.black54,
                    child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 42),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 12,
                  child: Row(
                    children: [
                      const Icon(Icons.videocam_rounded, color: Colors.white70, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          video.title.trim().isEmpty ? 'Offer video'.tr : video.title,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text('Tap to play'.tr, style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PosterGradient extends StatelessWidget {
  const _PosterGradient();

  @override
  Widget build(BuildContext context) {
    // A branded poster (never a plain black box) when neither a photo nor a video frame is available.
    return const DecoratedBox(
      key: Key('offer-video-poster-gradient'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE65100), Color(0xFFF57C00), Color(0xFFFFA000)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Align(
        alignment: Alignment(0, -0.45),
        child: Icon(Icons.movie_outlined, color: Colors.white38, size: 54),
      ),
    );
  }
}
