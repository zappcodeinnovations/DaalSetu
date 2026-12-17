import 'package:daalsetu/widgets/offer_media_viewer.dart';
import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/category_controller.dart';
import '../model/category_model.dart';
import '../model/category_request_model.dart';
import '../model/my_category_model.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/category_tree_picker.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/modules/seller/categories/view/seller_category_view.dart'
    show categoryStatusColor, categoryStatusIcon;

/// My Categories (buyer), one page with three tabs:
///  * New Categories - the categories not sent for approval yet, picked in the steps of the seller's Create Offer
///    (City -> Category -> Subcategory -> Product Quality); approved and waiting ones are not in the dropdowns.
///  * Approved - the approved categories, listed as the seller's Categories screen lists a seller's.
///  * Requests - the approval requests and their status.
class CategoryPageView extends StatelessWidget {
  const CategoryPageView({super.key});

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: () => Get.find<CategoryController>().fetchCategories(),
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final theme = Theme.of(context);
    final CategoryController controller = Get.put(CategoryController());

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: HeroHeader(
          leading: AppBarLeading(
            child: Navigator.canPop(context)
                ? IconButton(
                    icon: const Icon(
                      IconlyLight.arrow_left_2,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () => Get.back(),
                  )
                : null,
          ),
          title: "My Categories".tr,
          // Only on New Categories, and only when there is a category left to ask for.
          trailing: Builder(
            builder: (tabContext) {
              final tabs = DefaultTabController.of(tabContext);
              return AnimatedBuilder(
                animation: tabs,
                builder: (_, __) => Obx(
                  () =>
                      tabs.index != 0 ||
                          controller.requestableCategories.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          key: const Key('category_send_for_approval'),
                          tooltip: "Send for Approval",
                          icon: const Icon(
                            IconlyLight.send,
                            color: Colors.white,
                            size: 21,
                          ),
                          onPressed: controller.sendSelectedForApproval,
                        ),
                ),
              );
            },
          ),
          bottom: TabBar(
            onTap: (_) => controller.fetchCategories(),
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withValues(alpha: 0.75),
            labelPadding: const EdgeInsets.symmetric(horizontal: 6),
            labelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13.5,
            ),
            tabs: [
              Tab(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text("New Categories".tr, softWrap: false),
                ),
              ),
              Tab(text: "Approved".tr),
              Obx(() {
                final count = controller.recentRequests
                    .where((r) => r.status.toLowerCase() != 'approved')
                    .length;
                return Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Shrinks on a narrow phone or with large text rather than overflowing.
                      Flexible(
                        child: Text("Requests".tr, softWrap: false, overflow: TextOverflow.fade),
                      ),
                      if (count > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            "$count",
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        // Send for Approval: only on New Categories, and only when a category is left to request.
        bottomNavigationBar: Builder(
          builder: (tabContext) {
            final tabs = DefaultTabController.of(tabContext);
            return AnimatedBuilder(
              animation: tabs,
              builder: (_, __) => Obx(() {
                if (tabs.index != 0 ||
                    controller.requestableCategories.isEmpty) {
                  return const SizedBox.shrink();
                }
                return SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        key: const Key('send-approval-button'),
                        onPressed: controller.sendSelectedForApproval,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(
                          IconlyLight.send,
                          color: Colors.white,
                          size: 20,
                        ),
                        label: Text(
                          controller.selectedRequestIds.isEmpty
                              ? "SEND FOR APPROVAL".tr
                              : "${'SEND FOR APPROVAL'.tr} (${controller.selectedRequestIds.length})",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
        body: TabBarView(
          children: [
            Obx(
              () => controller.hasMyCategories.value
                  ? _buildNewCategoriesTab(context, controller)
                  : _buildRequestableTab(context, controller),
            ),
            Obx(
              () => controller.hasMyCategories.value
                  ? _buildApprovedTab(context, controller)
                  : _buildCategoriesTab(context, controller),
            ),
            _buildRecentRequestsTab(context, controller),
          ],
        ),
      ),
    );
  }

  /// New Categories: the dropdowns hold only the categories not asked for yet.
  Widget _buildNewCategoriesTab(BuildContext context, CategoryController controller) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      color: theme.colorScheme.primary,
      backgroundColor: theme.cardColor,
      onRefresh: () => Get.find<CategoryController>().fetchCategories(),
      child: Obx(() {
        if (controller.isLoading.value && controller.requestTree.isEmpty) {
          return Center(child: CircularProgressIndicator(color: theme.colorScheme.primary));
        }
        if (controller.requestableCategories.isEmpty) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
            children: [
              Column(
                key: const Key('no-new-categories'),
                children: [
                  Icon(Icons.check_circle_outline, size: 64, color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  Text(
                    "No New Categories",
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (tabContext) => OutlinedButton(
                      onPressed: () => DefaultTabController.of(tabContext).animateTo(1),
                      child: const Text("View Approved Categories"),
                    ),
                  ),
                ],
              ),
            ],
          );
        }
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Container(
              key: const Key('send-for-approval-section'),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.cardColor.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: theme.dividerColor.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 18,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE65100),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Send Categories for Approval".tr,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  CategoryTreePicker(
                    key: const Key('buyer-category-tree'),
                    groups: controller.requestTree.toList(),
                    selected: controller.selectedRequestIds.toSet(),
                    // A category above a new one is there to reach it; it cannot be picked itself.
                    disabled: {...controller.approvedIds, ...controller.pendingIds, ...controller.assignedIds},
                    onChanged: controller.setRequested,
                    emptyText: 'No new categories.',
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  /// Older server: the categories the buyer can still ask for, with a tick box each.
  Widget _buildRequestableTab(BuildContext context, CategoryController controller) {
    final theme = Theme.of(context);
    if (controller.isLoading.value && controller.allCategories.isEmpty) {
      return Center(child: CircularProgressIndicator(color: theme.colorScheme.primary));
    }
    final requestable = controller.requestableCategories;
    return RefreshIndicator(
      color: theme.colorScheme.primary,
      backgroundColor: theme.cardColor,
      onRefresh: () => Get.find<CategoryController>().fetchCategories(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        children: [
          if (requestable.isNotEmpty)
            _buildRequestableSection(context, controller, requestable)
          else
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Center(
                child: Text(
                  "No New Categories",
                  key: const Key('no-new-categories'),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Older server: the buyer's categories as cards (with the search box).
  Widget _buildCategoriesTab(
    BuildContext context,
    CategoryController controller,
  ) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: _buildSearchBar(context, controller),
        ),
        Expanded(
          child: Obx(() {
            if (controller.isLoading.value &&
                controller.allCategories.isEmpty) {
              return Center(
                child: CircularProgressIndicator(
                  color: theme.colorScheme.primary,
                ),
              );
            }
            if (controller.categories.isEmpty) {
              return _buildEmptyState(context, controller);
            }
            return RefreshIndicator(
              color: theme.colorScheme.primary,
              backgroundColor: theme.cardColor,
              onRefresh: () => Get.find<CategoryController>().fetchCategories(),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                itemCount: controller.categories.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, i) => _buildCategoryCard(context, controller, controller.categories[i]),
              ),
            );
          }),
        ),
      ],
    );
  }

  static const Color _accent = Color(0xFFFFB300); // the seller's Categories screen

  /// Approved: the approved categories as the seller's Categories screen lists a seller's - the search box and the
  /// category tree. Read-only.
  Widget _buildApprovedTab(BuildContext context, CategoryController controller) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: _buildSearchBar(context, controller),
        ),
        Expanded(
          child: RefreshIndicator(
            color: theme.colorScheme.primary,
            backgroundColor: theme.cardColor,
            onRefresh: () => Get.find<CategoryController>().fetchCategories(),
            child: Obx(() {
              if (controller.isLoading.value && controller.approvedCategories.isEmpty) {
                return Center(child: CircularProgressIndicator(color: theme.colorScheme.primary));
              }
              final roots = controller.approvedTree;
              final searching = controller.searchQuery.value.trim().isNotEmpty;
              if (roots.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
                  children: [
                    Column(
                      key: const Key('no-approved-categories'),
                      children: [
                        Icon(IconlyLight.category, size: 64, color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                        const SizedBox(height: 16),
                        Text(
                          searching ? "No Matching Categories" : "No Approved Categories Yet",
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        if (searching) ...[
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: () => controller.searchCategories(''),
                            child: const Text("Clear Search"),
                          ),
                        ],
                      ],
                    ),
                  ],
                );
              }
              final expand = searching || controller.approvedCategories.length <= 30;
              return ListView(
                key: const Key('approved-categories-list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [for (final node in roots) _buildApprovedNode(context, node, 0, expand)],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildApprovedNode(BuildContext context, MyCategoryNode node, int depth, bool expand) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final row = node.row;
    final kind = depth == 0 ? 'Main Category'.tr : (depth == 1 ? 'Subcategory'.tr : 'Product Quality'.tr);
    final kids = node.children.length;
    final avatar = Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _accent.withValues(alpha: 0.3)),
      ),
      child: CircleAvatar(
        backgroundColor: _accent.withValues(alpha: 0.1),
        child: row.image.isNotEmpty
            ? TapToZoomImage(
                url: row.image,
                title: row.title,
                child: ClipOval(
                child: Image.network(
                  row.image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(IconlyLight.category, color: _accent),
                ),
              ))
            : const Icon(IconlyLight.category, color: _accent),
      ),
    );
    final title = Text(row.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16));
    final subtitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        _infoRow(
          IconlyLight.category,
          kids > 0 ? '$kind · $kids sub-categor${kids == 1 ? 'y' : 'ies'}' : kind,
          theme,
        ),
        if (row.ownerType == 'seller' && row.city.isNotEmpty)
          _infoRow(IconlyLight.location, 'City: ${row.city}', theme)
        else if (depth == 0)
          _infoRow(IconlyLight.shield_done, 'Default category', theme),
        if (row.isApproved)
          _infoRow(
            categoryStatusIcon(row.status),
            '${'Status:'.tr} ${'APPROVED'.tr}',
            theme,
            textColor: categoryStatusColor(row.status),
          ),
      ],
    );
    final Widget tile = kids == 0
        ? ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: avatar,
            title: title,
            subtitle: subtitle,
          )
        : ExpansionTile(
            key: PageStorageKey('approved-category-tile-${row.id}'),
            initiallyExpanded: expand,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: avatar,
            title: title,
            subtitle: subtitle,
            childrenPadding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
            children: [for (final child in node.children) _buildApprovedNode(context, child, depth + 1, expand)],
          );
    return Container(
      key: Key('approved-category-${row.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2),
        ),
        boxShadow: isDark
            ? []
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: Theme(data: theme.copyWith(dividerColor: Colors.transparent), child: tile),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, ThemeData theme, {Color? textColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: textColor ?? theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: textColor ?? theme.textTheme.bodySmall?.color?.withValues(alpha: 0.8),
                fontWeight: textColor != null ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Categories the buyer can still request, listed right on the page with a tick box each.
  Widget _buildRequestableSection(
    BuildContext context,
    CategoryController controller,
    List<CategoryModel> requestable,
  ) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.35),
        ),
      ),
      // A Material under the tick boxes so their ink shows above the card's background colour.
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text(
                "Available Categories - tick and send for approval",
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            for (final cat in requestable)
              CheckboxListTile(
                value: controller.selectedRequestIds.contains(cat.id),
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: theme.colorScheme.primary,
                title: Text(
                  cat.categoryName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: controller.selectedRequestIds.contains(cat.id)
                        ? FontWeight.bold
                        : FontWeight.w500,
                  ),
                ),
                onChanged: (selected) =>
                    controller.toggleRequest(cat.id, selected == true),
              ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  /// ===============================
  /// MODERN SEARCH BAR
  /// ===============================
  Widget _buildSearchBar(BuildContext context, CategoryController controller) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        style: theme.textTheme.bodyMedium,
        onChanged: controller.searchCategories,
        decoration: InputDecoration(
          hintText: "Search categories".tr,
          hintStyle: theme.textTheme.bodySmall,
          prefixIcon: Icon(IconlyLight.search, color: theme.iconTheme.color),
          suffixIcon: Obx(() {
            if (controller.searchQuery.value.isEmpty) {
              return const SizedBox.shrink();
            }
            return IconButton(
              icon: const Icon(Icons.clear, size: 18),
              onPressed: () {
                controller.searchCategories('');
              },
            );
          }),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 16,
          ),
        ),
      ),
    );
  }

  /// ===============================
  /// MODERN CATEGORY CARD
  /// ===============================
  Widget _buildCategoryCard(
    BuildContext context,
    CategoryController controller,
    CategoryModel category,
  ) {
    final theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: Material(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(22),
        elevation: 3,
        shadowColor: Colors.black12,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            controller.fetchCategoryBrands(category.id);
          },
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                /// ICON BOX
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary.withValues(alpha: 0.8),
                        theme.colorScheme.primary,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.grid_view_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),

                const SizedBox(width: 18),

                /// TEXT SECTION
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              category.categoryName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (category.status != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    (category.status?.toLowerCase() ==
                                                'approved'
                                            ? Colors.green
                                            : Colors.orange)
                                        .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                category.status!,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      category.status?.toLowerCase() ==
                                          'approved'
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (category.requestedAt ?? category.createdAt) != null
                            ? "Requested on ${_formatDateTime((category.requestedAt ?? category.createdAt)!)}"
                            : (category.status?.toLowerCase() == 'pending'
                                  ? "Waiting for approval"
                                  : (category.status?.toLowerCase() == 'request'
                                        ? "Click to request approval"
                                        : "Approved Category")),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// ===============================
  /// RECENT REQUESTS TAB (APPROVAL REQUESTS)
  /// ===============================
  Widget _buildRecentRequestsTab(
    BuildContext context,
    CategoryController controller,
  ) {
    final theme = Theme.of(context);

    return Obx(() {
      final requests = controller.recentRequests
          .where((r) => r.status.toLowerCase() != 'approved')
          .toList();

      if (controller.isLoading.value && requests.isEmpty) {
        return Center(
          child: CircularProgressIndicator(color: theme.colorScheme.primary),
        );
      }

      if (requests.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                IconlyLight.time_circle,
                size: 70,
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 16),
              Text(
                "No Recent Requests".tr,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Your category approval requests will appear here".tr,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        );
      }

      return RefreshIndicator(
        color: theme.colorScheme.primary,
        backgroundColor: theme.cardColor,
        onRefresh: () => Get.find<CategoryController>().fetchCategories(),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          itemCount: requests.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            final req = requests[index];
            return _buildRequestCard(context, req);
          },
        ),
      );
    });
  }

  Widget _buildRequestCard(BuildContext context, CategoryRequestModel req) {
    final theme = Theme.of(context);
    final status = req.status.toLowerCase();
    final isApproved = status == 'approved';
    final isPending = status == 'pending';
    final statusColor = isApproved
        ? Colors.green
        : (isPending ? Colors.orange : Colors.red);

    // The category name is the card's title, so a newly sent category is recognisable at a glance.
    final title = req.categoryNames.isNotEmpty
        ? req.categoryNames.join(', ')
        : ((req.requestNote ?? '').trim().isNotEmpty
              ? req.requestNote!.trim()
              : "Category Request");

    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(20),
      elevation: 2,
      shadowColor: Colors.black12,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isApproved
                        ? Icons.check_circle_outline_rounded
                        : (isPending
                              ? IconlyLight.time_circle
                              : Icons.cancel_outlined),
                    color: statusColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (req.requestedAt != null)
                        Row(
                          children: [
                            Icon(
                              IconlyLight.calendar,
                              size: 13,
                              color: theme.textTheme.bodySmall?.color
                                  ?.withValues(alpha: 0.7),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatDateTime(req.requestedAt!),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.textTheme.bodySmall?.color
                                    ?.withValues(alpha: 0.75),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    req.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            if (req.reviewedAt != null ||
                (req.requestNote != null && req.requestNote!.isNotEmpty)) ...[
              const SizedBox(height: 10),
              Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.4)),
              const SizedBox(height: 8),
              if (req.reviewedAt != null)
                Text(
                  "Reviewed on: ${_formatDateTime(req.reviewedAt!)}${req.reviewerName != null ? ' by ${req.reviewerName}' : ''}",
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.65),
                  ),
                ),
              if (req.adminComment != null &&
                  req.adminComment!.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    "Admin note: ${req.adminComment}",
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// ===============================
  /// EMPTY STATE
  /// ===============================
  Widget _buildEmptyState(BuildContext context, CategoryController controller) {
    final theme = Theme.of(context);
    final isSearching = controller.searchQuery.value.isNotEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            IconlyLight.category,
            size: 70,
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            isSearching ? "No Matching Categories" : "No Categories Found",
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isSearching
                ? "No categories match '${controller.searchQuery.value}'"
                : "Pull down to refresh",
            style: theme.textTheme.bodySmall,
          ),
          if (isSearching) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => controller.searchCategories(''),
              child: const Text("Clear Search"),
            ),
          ],
        ],
      ),
    );
  }

  /// ===============================
  /// DATE & TIME FORMAT
  /// ===============================
  String _formatDateTime(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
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
    final month = months[local.month - 1];
    final year = local.year.toString();

    final hour = local.hour > 12
        ? local.hour - 12
        : (local.hour == 0 ? 12 : local.hour);
    final minute = local.minute.toString().padLeft(2, '0');
    final amPm = local.hour >= 12 ? "PM" : "AM";
    final hourFormatted = hour.toString().padLeft(2, '0');

    return "$day $month $year, $hourFormatted:$minute $amPm";
  }
}
