import 'package:daalsetu/widgets/app_search_bar.dart';
import 'package:daalsetu/widgets/offer_media_viewer.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/refreshable_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../../../../theme/glass_widgets.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../../widgets/authenticated_network_image.dart';
import '../../../../widgets/delivery_period_picker.dart';
import '../../../products/view/product_detail.dart';
import '../controller/buyer_offers_controller.dart';
import '../model/buyer_offer_model.dart';
import 'add_buyer_offer_view.dart';
import '../../../category/model/category_model.dart';
import '../../../category/view/category_page.dart';
import 'buyer_offer_details_view.dart';
import 'buyer_negotiation_view.dart';
import 'buyer_my_interests_view.dart';
import 'buyer_request_management_view.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/lazy_indexed_stack.dart';

/// Opens the buyer's Submit Offer dialog for a seller offer. Used by the offer
/// detail page (MoM 7) from every buyer screen that opens it.
void showBuyerSubmitOfferDialog(BuildContext context, BuyerOfferModel offer, {String tag = 'all'}) {
  final pId = offer.productId ?? offer.id;
  if (pId == null) return;
  final controller = Get.isRegistered<BuyerOffersController>(tag: tag)
      ? Get.find<BuyerOffersController>(tag: tag)
      : Get.put(BuyerOffersController(offerType: tag), tag: tag);
  _OfferList(offerType: tag)._showInterestDialog(context, controller, pId, offer);
}

/// The detail-page callback, or null when this offer cannot take a new offer.
void Function(BuildContext)? buyerSubmitOfferCallback(BuyerOfferModel offer, {String tag = 'all'}) {
  if (!offer.canSubmitOffer || offer.isExpired || offer.isOutOfStock || !offer.isActive) return null;
  return (context) => showBuyerSubmitOfferDialog(context, offer, tag: tag);
}

/// Whether the buyer already sent an offer on this one - the same answer the offer card uses for "Resubmit".
bool Function() buyerOfferSubmittedCheck(BuyerOfferModel offer, {String tag = 'all'}) {
  return () {
    if (offer.hasSubmittedOffer) return true;
    final controller = Get.isRegistered<BuyerOffersController>(tag: tag)
        ? Get.find<BuyerOffersController>(tag: tag)
        : null;
    return controller?.isOfferSubmitted(offer.productId ?? offer.id, offer: offer) ?? false;
  };
}

class BuyerOffersView extends StatefulWidget {
  final int initialIndex;
  const BuyerOffersView({super.key, this.initialIndex = 0});

  @override
  State<BuyerOffersView> createState() => _BuyerOffersViewState();
}

class _BuyerOffersViewState extends State<BuyerOffersView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    final idx = (widget.initialIndex >= 0 && widget.initialIndex < 3)
        ? widget.initialIndex
        : 0;
    _tabController = TabController(length: 3, vsync: this, initialIndex: idx);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final isKeyboardOpen = mediaQuery.viewInsets.bottom > 0;
    final fabBottom = isKeyboardOpen ? 0.0 : mediaQuery.padding.bottom;

    // Show Post Requirement FAB when on the "My Requirements" tab (index 2)
    final showFab = _tabController.index == 2;

    final tabBar = TabBar(
      controller: _tabController,
      isScrollable: false,
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      indicatorColor: Colors.white,
      indicatorWeight: 2.5,
      dividerColor: Colors.transparent,
      dividerHeight: 0,
      labelColor: Colors.white,
      unselectedLabelColor: Colors.white.withValues(alpha: 0.75),
      labelStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      unselectedLabelStyle: GoogleFonts.poppins(
        fontWeight: FontWeight.w500,
        fontSize: 11.5,
      ),
      tabs: [
        const Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Text("Offers"))),
        Tab(
          child: Row(
            children: [
              Container(width: 1, height: 16, color: Colors.white.withValues(alpha: 0.3)),
              const Expanded(
                child: Center(
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text("My Interests")),
                ),
              ),
              Container(width: 1, height: 16, color: Colors.white.withValues(alpha: 0.3)),
            ],
          ),
        ),
        const Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Text("My Requirements"))),
      ],
    );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: AppBarLeading(
          child: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(
                    IconlyLight.arrow_left_2,
                    color: Colors.white,
                  ),
                  onPressed: () => Get.back(),
                )
              : null,
        ),
        title: "Offers & Requests",
        bottom: PreferredSize(
          // The tab bar plus the box's 1 px border. HeroHeader already allows for the 8 px margin; a fixed
          // 50 was half a pixel short of the 2.5 px indicator.
          preferredSize: Size.fromHeight(tabBar.preferredSize.height + 2),
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: tabBar,
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: showFab
          ? Padding(
              padding: EdgeInsets.only(bottom: fabBottom),
              child: FloatingActionButton.extended(
                key: const Key('buyer_activity_post_requirement_fab'),
                heroTag: 'buyer_activity_post_requirement_fab',
                onPressed: () async {
                  final created = await Get.to(() => const AddBuyerOfferScreen());
                  if (created == true && mounted) {
                    Get.find<BuyerOffersController>().fetchOffers();
                  }
                },
                icon: const Icon(IconlyLight.plus, color: Colors.white),
                label: Text(
                  "Add Requirement",
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                backgroundColor: theme.colorScheme.primary,
                elevation: 4,
              ),
            )
          : null,
      body: TabBarView(
        controller: _tabController,
        children: const [
          _OffersSubTabsView(),
          BuyerMyInterestsView(showAppBar: false),
          BuyerRequestManagementView(
            mode: BuyerRequestMode.requirements,
            wrapInScaffold: false,
          ),
        ],
      ),
    );
  }
}

/// "Shop by Category": the live offers of the tapped category. None: post a requirement in it (already chosen
/// on the form, and changeable there).
class BuyerCategoryOffersView extends StatefulWidget {
  const BuyerCategoryOffersView({super.key, required this.category});

  final CategoryModel category;

  @override
  State<BuyerCategoryOffersView> createState() => _BuyerCategoryOffersViewState();
}

class _BuyerCategoryOffersViewState extends State<BuyerCategoryOffersView> {
  late final String _tag = BuyerCategoryOffersController.tagFor(widget.category.id);
  late final BuyerCategoryOffersController _offers;

  @override
  void initState() {
    super.initState();
    Get.delete<BuyerOffersController>(tag: _tag, force: true);
    _offers = BuyerCategoryOffersController(widget.category);
    Get.put<BuyerOffersController>(_offers, tag: _tag);
  }

  @override
  void dispose() {
    if (Get.isRegistered<BuyerOffersController>(tag: _tag) &&
        identical(Get.find<BuyerOffersController>(tag: _tag), _offers)) {
      Get.delete<BuyerOffersController>(tag: _tag);
    }
    super.dispose();
  }

  Future<void> _open(Widget Function() page) async {
    await Get.to(page);
    if (mounted) await _offers.fetchOffers();
  }

  Widget _empty(BuildContext context) {
    final theme = Theme.of(context);
    final name = widget.category.categoryName;
    final ids = _offers.scope.value?.requirementIds ?? const <int>[];
    final approved = ids.isNotEmpty;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              approved ? Icons.local_offer_outlined : Icons.hourglass_top_rounded,
              size: 60,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              approved ? 'No active offers' : 'Waiting for approval',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              approved
                  ? 'There is no active offer in $name right now.'
                  : '$name is not approved for you yet.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14, color: theme.textTheme.bodyMedium?.color),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: Key(approved ? 'category-post-requirement' : 'category-view-categories'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE65100),
                foregroundColor: Colors.white,
                minimumSize: const Size(220, 48),
              ),
              onPressed: () => approved
                  ? _open(() => AddBuyerOfferScreen(initialCategoryIds: ids))
                  : _open(() => const CategoryPageView()),
              icon: Icon(approved ? IconlyLight.plus : Icons.category_outlined),
              label: Text(approved ? 'Post Requirement' : 'View Categories'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: const AppBarLeading(),
        title: widget.category.categoryName,
      ),
      body: _OfferList(offerType: _tag, emptyBuilder: _empty),
    );
  }
}

class _OffersSubTabsView extends StatefulWidget {
  const _OffersSubTabsView();

  @override
  State<_OffersSubTabsView> createState() => _OffersSubTabsViewState();
}

class _OffersSubTabsViewState extends State<_OffersSubTabsView> {
  int _selectedSubTab = 0; // 0: All, 1: Today, 2: Pending, 3: Previous
  final _searchController = TextEditingController();
  String _status = 'all';

  final List<String> _subTabTypes = const ['all', 'today', 'pending', 'previous'];
  final List<String> _subTabLabels = const ['All', 'Today', 'Pending', 'Previous'];

  @override
  void initState() {
    super.initState();
    // A list that outlived an earlier visit starts with the filter shown here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyStatus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyStatus() {
    for (final tag in _subTabTypes) {
      if (Get.isRegistered<BuyerOffersController>(tag: tag)) {
        Get.find<BuyerOffersController>(tag: tag).filterByStatus(_status);
      }
    }
  }

  void _onSearchChanged(String query) {
    for (final tag in _subTabTypes) {
      if (Get.isRegistered<BuyerOffersController>(tag: tag)) {
        Get.find<BuyerOffersController>(tag: tag).searchOffers(query);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;

    return Column(
      children: [
        // Clean Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: AppSearchBar(
            controller: _searchController,
            onChanged: _onSearchChanged,
            hintText: "Search offers (name, price, qty)...",
            onClear: () {
              _searchController.clear();
              _onSearchChanged('');
            },
          ),
        ),

        // Sub-tabs under search bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: List.generate(_subTabLabels.length, (index) {
              final isSelected = _selectedSubTab == index;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: index == 0 ? 0 : 4,
                    right: index == _subTabLabels.length - 1 ? 0 : 4,
                  ),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedSubTab = index;
                      });
                      // A list opened for the first time gets what is already typed and picked.
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        _onSearchChanged(_searchController.text);
                        _applyStatus();
                      });
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? primaryColor
                            : (isDark
                                ? const Color(0xFF1E293B)
                                : const Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? primaryColor
                              : (isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE2E8F0)),
                          width: 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _subTabLabels[index],
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : (isDark
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFF475569)),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),

        // Status filter (as on the web list)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _status == 'all'
                      ? (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
                      : primaryColor,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  key: const Key('offer-status-filter'),
                  value: _status,
                  isDense: true,
                  borderRadius: BorderRadius.circular(14),
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                  items: [
                    for (final option in BuyerOffersController.statusOptions.entries)
                      DropdownMenuItem(value: option.key, child: Text(option.value)),
                  ],
                  onChanged: (value) {
                    setState(() => _status = value ?? 'all');
                    _applyStatus();
                  },
                ),
              ),
            ),
          ),
        ),

        // Offers list matching the selected sub-tab
        Expanded(
          child: LazyIndexedStack(
            index: _selectedSubTab,
            builders: [
              for (final type in _subTabTypes) () => _OfferList(offerType: type, showSearchBar: false),
            ],
          ),
        ),
      ],
    );
  }
}

class _OfferList extends StatelessWidget {
  final String offerType;
  final bool showSearchBar;

  const _OfferList({
    required this.offerType,
    this.showSearchBar = true,
    this.emptyBuilder,
  });

  /// What an empty list (not a search without matches) shows instead of "No Offers Found".
  final WidgetBuilder? emptyBuilder;

  BuyerOffersController _controller() => Get.isRegistered<BuyerOffersController>(tag: offerType)
      ? Get.find<BuyerOffersController>(tag: offerType)
      : Get.put(BuyerOffersController(offerType: offerType), tag: offerType);

  /// Thumbnail tap: show the offer's photo / video right away (both: split screen).
  /// Requirements and offers without media still open the details page.
  Future<void> _openMediaThenDetails(BuyerOfferModel offer, String type) async {
    final productId = offer.productId;
    final isRequirement = type == 'requirements' || offer.isRfq;
    if (!isRequirement && productId != null && productId > 0) {
      final opened = await openOfferMediaForProduct(productId, title: offer.displayTitle ?? 'Offer');
      if (opened) return;
    }
    _openDetails(offer, type);
  }

  void _openDetails(BuyerOfferModel offer, String type) {
    if ((type == 'requirements' || offer.isRfq) && offer.id != null) {
      Get.to(() => BuyerOfferDetailsView(offerId: offer.id!));
    } else {
      final pId = offer.productId ?? offer.id;
      if (pId != null) {
        final controller = Get.isRegistered<BuyerOffersController>(tag: offerType)
            ? Get.find<BuyerOffersController>(tag: offerType)
            : null;
        final isSubmitted =
            controller?.isOfferSubmitted(pId, offer: offer) ??
            offer.hasSubmittedOffer;
        Get.to(() => ProductDetailScreen(
              productId: pId,
              onSubmitOffer: buyerSubmitOfferCallback(offer, tag: offerType),
              isOfferSubmitted: buyerOfferSubmittedCheck(offer, tag: offerType),
              isResubmit: isSubmitted,
            ));
      } else if (offer.id != null) {
        Get.to(() => BuyerOfferDetailsView(offerId: offer.id!));
      }
    }
  }

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: () => Get.find<BuyerOffersController>(tag: offerType).fetchOffers(silent: true),
    child: _buildPageContent(context),
  );

  Widget _buildPageContent(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final controller = _controller();

    return Column(
      children: [
        if (showSearchBar)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: isDark ? theme.cardColor : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark ? const Color(0xFF2C394F) : const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: TextField(
                onChanged: controller.searchOffers,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  hintText: offerType == 'requirements'
                      ? "Search requirements..."
                      : "Search offers (name, price, qty)...",
                  hintStyle: GoogleFonts.inter(
                    fontSize: 13,
                    color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
                  ),
                  prefixIcon: const Icon(
                    IconlyLight.search,
                    size: 20,
                    color: Color(0xFFF57C00),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 14,
                  ),
                ),
              ),
            ),
          ),
        // Category filter: one chip per category the loaded offers have (it grows and shrinks with them).
        if (offerType != 'requirements')
          Obx(() {
            final categories = controller.categoryOptions;
            if (categories.length < 2) return const SizedBox.shrink();
            final selected = controller.selectedCategory.value;
            return SizedBox(
              height: 44,
              child: ListView(
                key: Key('offer-category-filter-$offerType'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                children: [
                  for (final name in ['', ...categories])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: Key('offer-category-chip-${name.isEmpty ? 'all' : name}'),
                        label: Text(name.isEmpty ? 'All Categories' : name),
                        selected: selected == name,
                        onSelected: (_) => controller.filterByCategory(name),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                ],
              ),
            );
          }),
        Expanded(
          child: Obx(() {
            if (controller.isLoading.value &&
                controller.allOffersList.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (controller.isError.value && controller.allOffersList.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 60,
                        color: theme.colorScheme.primary.withValues(alpha: 0.7),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "Unable to Load Offers",
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        controller.errorMessage.value.isNotEmpty
                            ? controller.errorMessage.value
                            : "Something went wrong while loading offers.",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: () => controller.fetchOffers(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text("Retry"),
                      ),
                    ],
                  ),
                ),
              );
            }

            final offers = controller.offersList;

            if (offers.isEmpty) {
              final isSearching = controller.searchQuery.value.isNotEmpty;
              final status = controller.selectedStatus.value;
              final isFiltered = isSearching || status != 'all';
              if (!isFiltered && emptyBuilder != null) return emptyBuilder!(context);
              return RefreshableEmptyState(
                onRefresh: () => controller.fetchOffers(),
                child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.local_offer_outlined,
                        size: 60,
                        color: theme.colorScheme.primary.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isFiltered ? "No Matching Offers" : "No Offers Found",
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.bodyLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isSearching
                            ? "No offers match '${controller.searchQuery.value}'"
                            : status != 'all'
                            ? "No ${BuyerOffersController.statusOptions[status]} offers."
                            : (offerType == 'requirements'
                                  ? "You haven't posted any requirements yet."
                                  : (offerType == 'all'
                                      ? "No offers are available at the moment."
                                      : "No $offerType offers are available at the moment.")),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                      if (offerType == 'requirements' && !isFiltered) ...[
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () =>
                              Get.to(() => const AddBuyerOfferScreen()),
                          icon: const Icon(IconlyLight.plus),
                          label: const Text("Post New Requirement"),
                        ),
                      ],
                    ],
                  ),
                ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () => controller.fetchOffers(),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 200),
                itemCount: offers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final theme = Theme.of(context);
                  final isDark = theme.brightness == Brightness.dark;
                  final offer = offers[index];
                  final isReq = offerType == 'requirements' || offer.isRfq;
                  final isInterestsTab = offerType == 'interests';
                  final priceLabel = isInterestsTab
                      ? "Offered Amount"
                      : (isReq ? "Target Price" : "Offer Price");

                  final num? availNum = num.tryParse(
                    (offer.availableQuantity ?? '').replaceAll(RegExp(r'[^\d.]'), ''),
                  );
                  final num? bagsNum = num.tryParse(
                    (offer.bagCount ?? '').replaceAll(RegExp(r'[^\d.]'), ''),
                  );
                  final num? packingNum = num.tryParse(
                    (offer.packingWeight ?? '').replaceAll(RegExp(r'[^\d.]'), ''),
                  );

                  String displayQtyStr;
                  if (availNum != null && availNum > 0) {
                    displayQtyStr = "${availNum.toStringAsFixed(3)} ${offer.quantityUnit ?? 'QTL'}";
                  } else if (bagsNum != null && bagsNum > 0 && packingNum != null && packingNum > 0) {
                    final calcQtl = (bagsNum * packingNum) / 100.0;
                    displayQtyStr = "${calcQtl.toStringAsFixed(3)} QTL";
                  } else if (offer.displayQuantity != null &&
                      offer.displayQuantity!.isNotEmpty &&
                      offer.displayQuantity != 'N/A' &&
                      !offer.displayQuantity!.startsWith('0.000') &&
                      !offer.displayQuantity!.startsWith('0 QTL')) {
                    displayQtyStr = offer.displayQuantity!;
                  } else if (offer.requestedQuantity?.isNotEmpty == true &&
                      (num.tryParse(offer.requestedQuantity!.replaceAll(RegExp(r'[^\d.]'), '')) ?? 0) > 0) {
                    displayQtyStr = "${offer.requestedQuantity} ${offer.quantityUnit ?? 'QTL'}";
                  } else if (bagsNum != null && bagsNum > 0) {
                    displayQtyStr = "$bagsNum Bags";
                  } else {
                    displayQtyStr = offer.displayQuantity ?? "0.000 QTL";
                  }

                  final displayPriceStr = isInterestsTab
                      ? (offer.requestedAmount?.isNotEmpty == true
                            ? "₹${offer.requestedAmount}"
                            : (offer.displayPrice?.isNotEmpty == true
                                  ? offer.displayPrice!
                                  : 'Open'))
                      : (offer.displayPrice?.isNotEmpty == true
                            ? offer.displayPrice!
                            : (offer.requestedAmount?.isNotEmpty == true
                                  ? "₹${offer.requestedAmount}/${(offer.amountUnit ?? offer.quantityUnit ?? 'QTL').toUpperCase()}"
                                  : 'Open'));

                  final displayBagsStr = offer.bagCount != null && offer.bagCount!.isNotEmpty
                      ? "${offer.bagCount} Bags"
                      : null;
                  final displayPackingStr = offer.packingWeight != null && offer.packingWeight!.isNotEmpty
                      ? "${offer.packingWeight} KG"
                      : null;

                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _openDetails(offer, offerType),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? theme.cardColor : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                          width: 1.3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Top Header: Thumbnail + Title & Status / Brand
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                key: Key('buyer_offer_media_${offer.id}'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _openMediaThenDetails(offer, offerType),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: (offer.imageUrl != null &&
                                            offer.imageUrl!.isNotEmpty)
                                        ? AuthenticatedNetworkImage(
                                            url: offer.imageUrl!,
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                            fallback:
                                                _buildNoMediaPlaceholder(theme),
                                          )
                                        : _buildNoMediaPlaceholder(theme),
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
                                            offer.displayTitle ?? 'Offer',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16,
                                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        _buildStatusBadge(
                                          offer.displayStatus ?? 'ACTIVE',
                                          theme,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      (offer.brand != null && offer.brand!.isNotEmpty && offer.brand != offer.displayTitle)
                                          ? offer.brand!
                                          : (offer.sellerName ?? 'DaalSetu Verified'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                      ),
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
                                        "$priceLabel:",
                                        style: GoogleFonts.inter(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        displayPriceStr,
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: isDark ? Colors.white : const Color(0xFF0F172A),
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
                                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                                ),
                                const SizedBox(width: 14),
                                // Right: Available / Required Quantity & Sub-info
                                Expanded(
                                  flex: 6,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isInterestsTab ? "Required:" : "Available:",
                                        style: GoogleFonts.inter(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        displayQtyStr,
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (displayBagsStr != null || displayPackingStr != null) ...[
                                        const SizedBox(height: 1),
                                        Text(
                                          [
                                            if (displayBagsStr != null) displayBagsStr,
                                            if (displayPackingStr != null) displayPackingStr,
                                          ].join(" × "),
                                          style: GoogleFonts.inter(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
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

                          // 3. Clean Key-Value Details Rows (Location, Offer Expires, Pickup Window)
                          if (offer.location != null && offer.location!.isNotEmpty) ...[
                            _buildInfoLine(
                              isDark: isDark,
                              icon: IconlyLight.location,
                              label: "Location: ",
                              value: offer.location!,
                            ),
                            const SizedBox(height: 6),
                          ],
                          if (offer.createdAt != null && offer.createdAt!.isNotEmpty) ...[
                            _buildInfoLine(
                              isDark: isDark,
                              icon: IconlyLight.time_circle,
                              label: isInterestsTab ? "Interest Date: " : "Posted On: ",
                              value: offer.createdAt!,
                            ),
                            const SizedBox(height: 6),
                          ],
                          if (offer.pickupFrom != null && offer.pickupFrom!.isNotEmpty) ...[
                            _buildInfoLine(
                              isDark: isDark,
                              icon: IconlyLight.calendar,
                              label: "Pickup Window: ",
                              value: "${offer.pickupFrom}${(offer.pickupTo != null && offer.pickupTo!.isNotEmpty) ? ' – ${offer.pickupTo}' : ''}",
                            ),
                            const SizedBox(height: 6),
                          ],
                          if (offer.code != null && offer.code!.isNotEmpty) ...[
                            _buildCodeChip(isDark, offer.code!),
                            const SizedBox(height: 8),
                          ],

                          const SizedBox(height: 6),

                          // 4. Action Buttons (View Details & Submit Offer)
                          _buildActionButtons(
                            context,
                            controller,
                            offer,
                            offerType,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildInfoLine({
    required bool isDark,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 15,
          color: const Color(0xFFC2410C),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: GoogleFonts.inter(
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
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCodeChip(bool isDark, String code) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "ID: ",
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          Text(
            code,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoMediaPlaceholder(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF2C394F), Color(0xFF202B3D)]
              : const [Color(0xFFFFF7ED), Color(0xFFFFEDD5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.grain_rounded,
              size: 24,
              color: Color(0xFFEA580C),
            ),
            const SizedBox(height: 2),
            Text(
              "DAAL",
              style: GoogleFonts.inter(
                fontSize: 8,
                fontWeight: FontWeight.w800,
                color: isDark ? const Color(0xFFFB923C) : const Color(0xFFC2410C),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    final sUpper = status.toUpperCase().replaceAll('_', ' ');
    final isOutOfStock = sUpper.contains('OUT OF STOCK') || sUpper.contains('SOLD OUT');
    final isGood = !isOutOfStock &&
        (sUpper.contains('ACTIVE') ||
            sUpper.contains('AVAILABLE') ||
            sUpper.contains('OPEN') ||
            sUpper.contains('CONFIRM') ||
            sUpper.contains('DEAL CONFIRMED'));
    final isBad = isOutOfStock ||
        sUpper.contains('EXPIRED') ||
        sUpper.contains('REJECT') ||
        sUpper.contains('CANCEL') ||
        sUpper.contains('CLOSED') ||
        sUpper.contains('INACTIVE') ||
        sUpper.contains('DISABLED') ||
        (sUpper.contains('SOLD') && !sUpper.contains('PARTIAL'));
    final isWarning = !isOutOfStock &&
        (sUpper.contains('PARTIAL') ||
            sUpper.contains('PARTIALLY SOLD') ||
            sUpper.contains('NEGOTIAT') ||
            sUpper.contains('PENDING') ||
            sUpper.contains('INTEREST'));

    final Color bgColor = isGood
        ? (isDark ? const Color(0xFF059669).withValues(alpha: 0.2) : const Color(0xFFDCFCE7))
        : (isBad
            ? (isDark ? const Color(0xFFDC2626).withValues(alpha: 0.2) : const Color(0xFFFEE2E2))
            : (isWarning
                ? (isDark ? const Color(0xFFD97706).withValues(alpha: 0.2) : const Color(0xFFFEF3C7))
                : (isDark ? const Color(0xFFEA580C).withValues(alpha: 0.2) : const Color(0xFFFFEDD5))));

    final Color textColor = isGood
        ? (isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D))
        : (isBad
            ? (isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626))
            : (isWarning
                ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309))
                : (isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C))));

    final Color borderColor = isGood
        ? (isDark ? const Color(0xFF059669).withValues(alpha: 0.4) : const Color(0xFF86EFAC))
        : (isBad
            ? (isDark ? const Color(0xFFDC2626).withValues(alpha: 0.4) : const Color(0xFFFCA5A5))
            : (isWarning
                ? (isDark ? const Color(0xFFD97706).withValues(alpha: 0.4) : const Color(0xFFFCD34D))
                : (isDark ? const Color(0xFFEA580C).withValues(alpha: 0.4) : const Color(0xFFFDBA74))));

    String displayStatus = status;
    if (sUpper.contains('EXPIRED')) {
      displayStatus = 'Deal Expired';
    } else if (isOutOfStock) {
      displayStatus = 'OUT OF STOCK';
    } else if (status.trim().toUpperCase() == 'AVAILABLE') {
      displayStatus = 'ACTIVE';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isGood) ...[
            Icon(Icons.check_circle_rounded, size: 11, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            displayStatus,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  /// The card's buttons, two to a line. [_ActionBtn] fills its share of a Row, so it
  /// must never sit in a Wrap (the APK then paints a grey box over the card).
  Widget _actionRows(List<Widget> buttons) {
    return Column(
      children: [
        for (var i = 0; i < buttons.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              buttons[i],
              if (i + 1 < buttons.length) ...[
                const SizedBox(width: 10),
                buttons[i + 1],
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    BuyerOffersController controller,
    BuyerOfferModel offer,
    String type,
  ) {
    if (type == 'interests') {
      final productId = offer.productId ?? offer.id ?? 0;
      final isConfirmed = offer.isConfirmed;
      final isRejected = offer.isRejected;
      final isActionable = !isConfirmed && !isRejected;

      return _actionRows(
        [
          _ActionBtn(
            label: "View",
            color: Colors.blue,
            icon: IconlyLight.show,
            onTap: () => _openDetails(offer, type),
          ),
          if (isActionable)
            _ActionBtn(
              label: "Edit",
              color: Theme.of(context).colorScheme.primary,
              icon: IconlyLight.edit,
              onTap: () =>
                  _showInterestDialog(context, controller, productId, offer),
            ),
          if (offer.canOpenNegotiation && !isConfirmed)
            _ActionBtn(
              label: "Negotiation",
              color: const Color(0xFFE65100),
              icon: Icons.chat_outlined,
              onTap: () => Get.to(() => BuyerNegotiationView(offer: offer)),
            ),
        ],
      );
    }

    if (type == 'requirements' || offer.isRfq) {
      return Row(
        children: [
          _ActionBtn(
            label: "View Details",
            color: Colors.blue,
            icon: IconlyLight.show,
            onTap: () => _openDetails(offer, type),
          ),
        ],
      );
    }

    final productId = offer.productId ?? offer.id;
    if (productId == null) {
      return Row(
        children: [
          _ActionBtn(
            label: "View Details",
            color: Colors.blue,
            icon: IconlyLight.show,
            onTap: () => _openDetails(offer, type),
          ),
        ],
      );
    }

    // For active/today/all offers without interest:
    if (type == 'today' || type == 'all' || type.startsWith(BuyerCategoryOffersController.tagPrefix)) {
      return Obx(() {
        // Read the live values first: an Obx that reads none throws.
        final isSubmitted = controller.isOfferSubmitted(productId, offer: offer);
        final negotiation = controller.negotiationByProduct[productId];
        final open = !offer.isExpired && !offer.isOutOfStock;
        return _actionRows([
          _ActionBtn(
            label: "View Details",
            color: Colors.blue,
            icon: IconlyLight.show,
            onTap: () => _openDetails(offer, type),
          ),
          if (open && !offer.isActive)
            _ActionBtn(
              label: "Unavailable",
              color: Colors.grey,
              icon: Icons.block,
              onTap: () {
                AppSnackbar.showWarning(
                  title: "Unavailable",
                  message: "This offer is no longer active.",
                );
              },
            )
          else if (open && offer.canSubmitOffer)
            _ActionBtn(
              label: isSubmitted ? "Resubmit" : "Submit Offer",
              color: Theme.of(context).colorScheme.primary,
              icon: IconlyLight.send,
              onTap: () => _showInterestDialog(context, controller, productId, offer),
            ),
          // Straight into the running negotiation, without going through My Interests.
          if (open && negotiation != null)
            _ActionBtn(
              label: "Negotiation",
              color: const Color(0xFFE65100),
              icon: Icons.chat_outlined,
              onTap: () => Get.to(() => BuyerNegotiationView(offer: negotiation)),
            ),
        ]);
      });
    }

    // For pending / interests tabs:
    final resolvedInterestId =
        offer.interestId ??
        (offer.id != null && offer.id != productId ? offer.id : null);

    if (offer.isConfirmed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.withValues(alpha: 0.25)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline, size: 14, color: Colors.green),
                SizedBox(width: 6),
                Text(
                  "Deal Confirmed",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _actionRows([
            _ActionBtn(
              label: "View",
              color: Colors.blue,
              icon: IconlyLight.show,
              onTap: () => _openDetails(offer, type),
            ),
          ]),
        ],
      );
    }

    if (offer.isRejected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cancel_outlined, size: 14, color: Colors.red),
                SizedBox(width: 6),
                Text(
                  "Closed / Rejected",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _actionRows([
            _ActionBtn(
              label: "View",
              color: Colors.blue,
              icon: IconlyLight.show,
              onTap: () => _openDetails(offer, type),
            ),
          ]),
        ],
      );
    }

    if (resolvedInterestId == null) {
      return _actionRows(
        [
          _ActionBtn(
            label: "View",
            color: Colors.blue,
            icon: IconlyLight.show,
            onTap: () => _openDetails(offer, type),
          ),
          // Expired / out of stock is already shown in the status badge; no second copy here.
          if (offer.isExpired || offer.isOutOfStock)
            ...const <Widget>[]
          else if (!offer.isActive)
            _ActionBtn(
              label: "Unavailable",
              color: Colors.grey,
              icon: Icons.block,
              onTap: () {
                AppSnackbar.showWarning(
                  title: "Unavailable",
                  message: "This offer is no longer active.",
                );
              },
            )
          else if (offer.canSubmitOffer)
            _ActionBtn(
              label: "Show Interest",
              color: Theme.of(context).colorScheme.primary,
              icon: IconlyLight.star,
              onTap: () =>
                  _showInterestDialog(context, controller, productId, offer),
            ),
        ],
      );
    }

    final int effectiveInterestId = resolvedInterestId;

    return _actionRows(
      [
        _ActionBtn(
          label: "View",
          color: Colors.blue,
          icon: IconlyLight.show,
          onTap: () => _openDetails(offer, type),
        ),
        _ActionBtn(
          label: "Negotiate",
          color: const Color(0xFFE65100),
          icon: IconlyLight.chat,
          onTap: () => Get.to(() => BuyerNegotiationView(offer: offer)),
        ),
        _ActionBtn(
          label: "Confirm Deal",
          color: Colors.green,
          icon: IconlyLight.tick_square,
          onTap: () => _showRemarkDialog(
            context,
            controller,
            "confirm",
            productId,
            effectiveInterestId,
          ),
        ),
        _ActionBtn(
          label: "Reject Interest",
          color: Colors.red,
          icon: IconlyLight.close_square,
          onTap: () => _showRemarkDialog(
            context,
            controller,
            "reject_interest",
            productId,
            effectiveInterestId,
          ),
        ),
      ],
    );
  }

  void _showInterestDialog(
    BuildContext context,
    BuyerOffersController controller,
    int productId,
    BuyerOfferModel offer,
  ) {
    if (!offer.canSubmitOffer ||
        offer.isOutOfStock ||
        !offer.isActive ||
        offer.isExpired) {
      AppSnackbar.showWarning(
        title: "Notice",
        message: offer.isOutOfStock
            ? "This item is currently out of stock."
            : (offer.isExpired
                ? "This deal has expired."
                : "This offer is no longer active."),
      );
      return;
    }

    // 1. Prefill quantity from available quantity, requested quantity, or display quantity
    String resolveInitialQty() {
      final rawAvail = (offer.availableQuantity ?? '')
          .replaceAll(RegExp(r'[^\d.]'), '')
          .trim();
      final rawReq = (offer.requestedQuantity ?? '')
          .replaceAll(RegExp(r'[^\d.]'), '')
          .trim();
      final rawDisp = (offer.displayQuantity ?? '')
          .replaceAll(RegExp(r'[^\d.]'), '')
          .trim();
      final numAvail = num.tryParse(rawAvail);
      if (numAvail != null && numAvail > 0) return rawAvail;
      final numReq = num.tryParse(rawReq);
      if (numReq != null && numReq > 0) return rawReq;
      final numDisp = num.tryParse(rawDisp);
      if (numDisp != null && numDisp > 0) return rawDisp;
      return rawAvail.isNotEmpty ? rawAvail : '';
    }

    final qtyCtrl = TextEditingController(text: resolveInitialQty());

    // 2. Prefill target price from offer price or display price
    final rawPriceCandidate = (offer.requestedAmount?.isNotEmpty == true)
        ? offer.requestedAmount!
        : (offer.displayPrice ?? '');
    final initialPrice = rawPriceCandidate
        .replaceAll('₹', '')
        .replaceAll(RegExp(r'[^\d.]'), '')
        .trim();
    final priceCtrl = TextEditingController(text: initialPrice);

    // 3. Prefill delivery destination matching web portal
    // The buyer enters their own delivery destination: never the seller's loading location.
    final locationCtrl = TextEditingController(text: buyerDeliveryLocationDefault(offer));
    final remarkCtrl = TextEditingController();

    // Delivery Period: starts as the buyer's current one, else the seller's offered one.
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
        elevation: 0,
        child: StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final theme = Theme.of(dialogContext);
            final isSubmitted =
                controller.isOfferSubmitted(productId, offer: offer);
            return GlassCard(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Title
                    Text(
                      isSubmitted ? "Resubmit Offer" : "Submit Offer",
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Submit your target quantity, price, and delivery details for this offer.",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Top Summary Card matching website modal
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.08,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.2,
                          ),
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
                                  "Offer: ${offer.displayTitle}",
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Available: ${offer.displayQuantity}",
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Pickup From: ${offer.pickupFrom?.isNotEmpty == true ? offer.pickupFrom! : 'N/A'}",
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                "Pickup To: ${offer.pickupTo?.isNotEmpty == true ? offer.pickupTo! : 'N/A'}",
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      "Offer Price *",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GlassTextField(
                      controller: priceCtrl,
                      hintText: "Enter price per unit",
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      "Required Quantity *",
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
                    // Any quantity can be asked for; the seller decides how much to agree on (no 2x limit any more).
                    const SizedBox(height: 4),
                    Text(
                      "You can ask for any quantity; the seller decides how much to agree on.",
                      style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      "Packing",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: theme.cardColor.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        "Bags are calculated automatically for bag-tracked seller stock.",
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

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
                    const SizedBox(height: 12),

                    Text(
                      "Loading To (Delivery Location) *",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GlassTextField(
                      controller: locationCtrl,
                      hintText:
                          "Enter delivery destination (e.g. City / Warehouse)",
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),

                    Text(
                      "Condition (Remark)",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GlassTextField(
                      controller: remarkCtrl,
                      hintText: "Add remarks or quality expectations...",
                      maxLines: 2,
                    ),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF7A00),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 2,
                          ),
                          onPressed: () async {
                            if (qtyCtrl.text.trim().isEmpty ||
                                priceCtrl.text.trim().isEmpty) {
                              AppSnackbar.showWarning(
                                title: "Required Fields",
                                message: "Please enter both quantity and price",
                              );
                              return;
                            }
                            if (deliveryFrom == null || deliveryTo == null) {
                              AppSnackbar.showWarning(
                                title: "Required Field",
                                message: "Please select the delivery period",
                              );
                              return;
                            }
                            if (locationCtrl.text.trim().isEmpty) {
                              AppSnackbar.showWarning(
                                title: "Required Field",
                                message: "Please enter your delivery location",
                              );
                              return;
                            }
                            Get.back();
                            await controller.submitInterest(
                              productId,
                              priceCtrl.text.trim(),
                              qtyCtrl.text.trim(),
                              remarkCtrl.text.trim(),
                              deliveryDate: DeliveryPeriodPicker.apiDate(deliveryFrom!),
                              deliveryDateTo: DeliveryPeriodPicker.apiDate(deliveryTo!),
                              loadingTo: locationCtrl.text.trim().isNotEmpty
                                  ? locationCtrl.text.trim()
                                  : null,
                              condition: remarkCtrl.text.trim().isNotEmpty
                                  ? remarkCtrl.text.trim()
                                  : null,
                              interestId: offer.interestId,
                            );
                          },
                          child: Text(
                            isSubmitted ? "Resubmit" : "Submit Offer",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.brightness == Brightness.dark
                                ? const Color(0xFFCBD5E1)
                                : const Color(0xFFE65100),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            side: BorderSide(
                              color: theme.brightness == Brightness.dark
                                  ? const Color(0xFF475569)
                                  : const Color(0xFFFFB74D),
                              width: 1.2,
                            ),
                          ),
                          onPressed: () => Get.back(),
                          child: Text(
                            "Cancel",
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: theme.brightness == Brightness.dark
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFFE65100),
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
      ),
    );
  }

  void _showRemarkDialog(
    BuildContext context,
    BuyerOffersController controller,
    String action,
    int productId,
    int interestId,
  ) {
    final remarkCtrl = TextEditingController();
    final isConfirm = action == 'confirm';

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isConfirm ? "Confirm Deal" : "Reject Interest",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isConfirm
                    ? "Are you sure you want to finalize this deal?"
                    : "Are you sure you want to reject this offer interest?",
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              GlassTextField(
                controller: remarkCtrl,
                hintText: "Enter remark...",
                maxLines: 2,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isConfirm ? Colors.green : Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      final remark = remarkCtrl.text.trim();
                      Get.back();
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        controller.performAction(
                          action,
                          productId,
                          interestId,
                          remark,
                        );
                      });
                    },
                    child: Text(isConfirm ? "Confirm" : "Reject"),
                  ),
                  OutlinedButton(
                    onPressed: () => Get.back(),
                    child: const Text("Cancel"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.label,
    required this.color,
    this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bool isPrimary = label.contains("Submit") || label.contains("Post") || label.contains("Resubmit");

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: isPrimary
                ? const Color(0xFFE65100)
                : (isDark ? const Color(0xFF1E293B) : Colors.white),
            border: Border.all(
              color: isPrimary
                  ? const Color(0xFFE65100)
                  : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
              width: 1.2,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: isPrimary
                ? [
                    BoxShadow(
                      color: const Color(0xFFE65100).withValues(alpha: 0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: isPrimary ? Colors.white : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isPrimary ? Colors.white : (isDark ? Colors.white : const Color(0xFF0F172A)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
