import 'package:daalsetu/widgets/offer_media_viewer.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/widgets/authenticated_network_image.dart';
import '../controller/admin_category_master_controller.dart';
import 'package:image_picker/image_picker.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

class AdminCategoryMasterScreen extends StatefulWidget {
  const AdminCategoryMasterScreen({super.key});

  @override
  State<AdminCategoryMasterScreen> createState() => _AdminCategoryMasterScreenState();
}

class _AdminCategoryMasterScreenState extends State<AdminCategoryMasterScreen> {
  final AdminCategoryMasterController controller = Get.put(AdminCategoryMasterController());
  
  Color get colorBg => Theme.of(context).scaffoldBackgroundColor;
  Color get colorSurface => Theme.of(context).cardColor;
  Color get colorPrimary => Theme.of(context).colorScheme.primary;
  Color get colorTextDark => Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;
  Color get colorTextLight => Theme.of(context).textTheme.bodyMedium?.color ?? AppTheme.textMuted;
  Color get colorBorder => AppTheme.borderColor;

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: () => Get.find<AdminCategoryMasterController>().fetchData(),
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    return Scaffold(
      backgroundColor: colorBg,
      appBar: HeroHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        title: 'Category Master'.tr,
        subtitle: 'Manage agricultural commodity categories & hierarchy'.tr,
        trailing: IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          tooltip: 'Refresh'.tr,
          onPressed: () => controller.fetchData(),
        ),
      ),
      body: Column(
        children: [
          _buildSearchAndFilter(),
          _buildSummaryCards(),
          _buildStatusTabs(),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              final list = controller.filteredTree;
              if (list.isEmpty && !controller.hasLoaded.value) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Could not load the categories.'.tr),
                      const SizedBox(height: 12),
                      OutlinedButton(onPressed: controller.fetchData, child: Text('Retry'.tr)),
                    ],
                  ),
                );
              }
              if (list.isEmpty) {
                return Center(child: Text("No categories found.".tr));
              }
              return ListView.builder(
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 80, top: 8),
                itemCount: list.length,
                itemBuilder: (context, index) {
                  return _buildCategoryCard(list[index], 0);
                },
              );
            }),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFE65100),
              Color(0xFFF57C00),
              Color(0xFFFFA000),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE65100).withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: () => _showFormSheet(context),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Add Category'.tr,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: colorSurface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: isDark ? colorBg : const Color(0xFFFBFBFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? colorBorder : const Color(0xFFFFE0B2),
                  width: 1.0,
                ),
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  TextField(
                    onChanged: (v) => controller.searchQuery.value = v,
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search, color: colorTextLight, size: 20),
                      filled: false,
                      isDense: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  Obx(() {
                    if (controller.searchQuery.value.isNotEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Positioned.fill(
                      left: 44,
                      right: 12,
                      child: IgnorePointer(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _MarqueeHintText(
                            text: 'Search categories or brands...'.tr,
                            style: TextStyle(color: colorTextLight, fontSize: 13.5),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: () => _showFilterSheet(context),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                color: isDark ? colorBg : const Color(0xFFFBFBFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? colorBorder : const Color(0xFFFFE0B2),
                  width: 1.0,
                ),
              ),
              child: Icon(Icons.tune, color: colorTextDark, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Container(
      height: 98,
      color: colorSurface,
      padding: const EdgeInsets.only(bottom: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          Obx(() => _summaryCard('Total'.tr, controller.countText(controller.totalCount.value), Icons.category, AppTheme.primaryGold)),
          Obx(() => _summaryCard('Root'.tr, controller.countText(controller.rootCount.value), Icons.account_tree, AppTheme.secondaryOrange)),
          Obx(() => _summaryCard('Sub'.tr, controller.countText(controller.subCount.value), Icons.subdirectory_arrow_right, AppTheme.primaryGold)),
          Obx(() => _summaryCard('Active'.tr, controller.countText(controller.activeCount.value), Icons.check_circle, AppTheme.successGreen)),
          Obx(() => _summaryCard('Inactive'.tr, controller.countText(controller.inactiveCount.value), Icons.cancel, AppTheme.errorRed)),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon, Color color) {
    return Container(
      width: 110,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.2),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Text(title, style: TextStyle(color: colorTextDark, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  /// One row of tabs, as the web Category Master: All / Approved / Pending / Rejected (and Inactive),
  /// each with its count. Pending is where the seller's requests wait for the admin.
  Widget _buildStatusTabs() {
    return Container(
      color: colorSurface,
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        height: 40,
        child: Obx(() {
          final selected = controller.filterStatus.value;
          Widget tab(String label, int count, String? key) {
            final isSelected = selected == key;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: ValueKey('category-tab-${key ?? 'all'}'),
                label: Text('$label (${controller.countText(count)})'),
                selected: isSelected,
                onSelected: (_) => controller.filterStatus.value = key,
                selectedColor: colorPrimary.withValues(alpha: 0.12),
                labelStyle: TextStyle(
                  color: isSelected ? colorPrimary : colorTextDark,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 13,
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                side: BorderSide(color: isSelected ? colorPrimary : colorBorder),
              ),
            );
          }

          return ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              tab('All'.tr, controller.totalCount.value, null),
              tab('Approved'.tr, controller.activeCount.value, 'active'),
              tab('Pending'.tr, controller.pendingCount.value, 'pending'),
              tab('Rejected'.tr, controller.rejectedCount.value, 'rejected'),
              tab('Inactive'.tr, controller.inactiveCount.value, 'inactive'),
            ],
          );
        }),
      ),
    );
  }

  /// Whether a pending category sits anywhere under [node]: its list opens so Approve / Reject can be seen.
  bool _hasPendingBelow(CategoryTreeModel node) =>
      node.children.any((child) => child.status.toLowerCase() == 'pending' || _hasPendingBelow(child));

  Widget _buildCategoryCard(CategoryTreeModel node, int depth, {bool parentPending = false}) {
    bool hasChildren = node.children.isNotEmpty;
    final nodeStatus = node.status.toLowerCase();
    final statusColor = nodeStatus == 'active'
        ? AppTheme.successGreen
        : nodeStatus == 'rejected'
            ? AppTheme.errorRed
            : AppTheme.secondaryOrange;
    // A request is decided on its topmost pending category - a new main category, or a subcategory sent under
    // an approved one. What was sent below it follows that decision.
    final awaitsDecision = nodeStatus == 'pending' && !parentPending;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget cardContent = Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colorSurface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: isDark ? colorBorder : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: ListTile(
              contentPadding: const EdgeInsets.only(left: 12, right: 4, top: 4, bottom: 4),
            leading: node.image != null
                ? TapToZoomImage(
                    url: node.image!,
                    title: node.name,
                    child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: AuthenticatedNetworkImage(
                      url: node.image!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      fallback: Icon(Icons.image, color: colorTextLight),
                    ),
                  ))
                : Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colorBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.image_outlined, color: colorTextLight),
                  ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    node.displayName,   // "Chana Dal (NAG)" - same-named seller categories stay apart
                    style: TextStyle(color: colorTextDark, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  _badge('L${node.level}', AppTheme.textMuted), // l10n-ignore: level code
                  _badge(node.statusLabel, statusColor),
                  if (node.brands.isNotEmpty)
                    GestureDetector(
                      onTap: () => _showCategoryBrandsSheet(context, node),
                      child: _badge('@count Brands'.trParams({'count': '${node.brands.length}'}), AppTheme.primaryGold),
                    ),
                  if (hasChildren) _badge('@count Sub'.trParams({'count': '${node.children.length}'}), colorPrimary),
                ],
              ),
            ),
            trailing: PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: colorTextLight),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onSelected: (value) {
                if (value == 'edit') {
                  _showFormSheet(context, category: node);
                } else if (value == 'delete') {
                  _showDeleteDialog(context, node);
                } else if (value == 'add_child') {
                  _showFormSheet(context, defaultParentId: node.id);
                } else if (value == 'view_brands') {
                  _showCategoryBrandsSheet(context, node);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'view_brands', child: Row(children: [Icon(Icons.branding_watermark_outlined, size: 20), SizedBox(width: 12), Text('View Brands'.tr)])),
                if (node.canEdit)
                  PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 20), SizedBox(width: 12), Text('Edit'.tr)])),
                PopupMenuItem(value: 'add_child', child: Row(children: [Icon(Icons.add, size: 20), SizedBox(width: 12), Text('Add Sub Category'.tr)])),
                if (node.canEdit)
                  PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 20, color: AppTheme.errorRed), SizedBox(width: 12), Text('Delete'.tr, style: TextStyle(color: AppTheme.errorRed))])),
              ],
            ),
          ),
          ),
          if (node.seller.isNotEmpty || node.submittedAt.isNotEmpty || (nodeStatus == 'rejected' && node.rejectionReason.isNotEmpty) || awaitsDecision)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (node.seller.isNotEmpty)
                    Text('Sent by @name'.trParams({'name': node.seller}), style: TextStyle(color: colorTextDark, fontSize: 13, fontWeight: FontWeight.w600)),
                  if (node.seller.isNotEmpty && node.city.isNotEmpty)
                    Text('City: @city'.trParams({'city': '${node.city}${node.cityCode.isNotEmpty ? ' (${node.cityCode})' : ''}'}),
                        key: ValueKey('category-city-${node.id}'),
                        style: TextStyle(color: colorTextLight, fontSize: 12)),
                  if (node.submittedAt.isNotEmpty && (node.seller.isNotEmpty || nodeStatus == 'pending'))
                    Text('Submitted @date'.trParams({'date': node.submittedAt}), style: TextStyle(color: colorTextLight, fontSize: 12)),
                  if (nodeStatus == 'rejected' && node.rejectionReason.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Rejected: @reason'.trParams({'reason': node.rejectionReason}), style: TextStyle(color: AppTheme.errorRed, fontSize: 13)),
                    ),
                  if (awaitsDecision)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Obx(() {
                        final busy = controller.decidingId.value == node.id;
                        return Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                key: ValueKey('category-approve-${node.id}'),
                                onPressed: busy ? null : () => _confirmApprove(node),
                                icon: const Icon(Icons.check_circle_outline, size: 18),
                                label: Text('Approve'.tr),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.successGreen,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                key: ValueKey('category-reject-${node.id}'),
                                onPressed: busy ? null : () => _showRejectDialog(node),
                                icon: const Icon(Icons.cancel_outlined, size: 18),
                                label: Text('Reject'.tr),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.errorRed,
                                  side: BorderSide(color: AppTheme.errorRed.withValues(alpha: 0.6)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                ],
              ),
            ),
          if (hasChildren)
            Material(
              color: Colors.transparent,
              child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: _hasPendingBelow(node),
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                title: Text('View @count Sub Categories'.trParams({'count': '${node.children.length}'}), style: TextStyle(color: colorPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                iconColor: colorPrimary,
                collapsedIconColor: colorPrimary,
                childrenPadding: const EdgeInsets.only(left: 24, right: 8, bottom: 8),
                children: node.children
                    .map((c) => _buildCategoryCard(c, depth + 1, parentPending: nodeStatus == 'pending'))
                    .toList(),
              ),
            ),
            ),
        ],
      ),
    );

    return cardContent;
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  void _showCategoryBrandsSheet(BuildContext context, CategoryTreeModel node) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.branding_watermark_outlined, size: 20, color: AppTheme.primaryGold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '@name — Brands (@count)'.trParams({'name': node.displayName, 'count': '${node.brands.length}'}),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(height: 8),
            const SizedBox(height: 6),
            if (node.brands.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(
                  child: Text(
                    'No brands mapped to this category yet.'.tr,
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: node.brands.map((b) {
                  final brandName = (b['brand_name'] ?? b['name'] ?? '').toString();
                  return Chip(
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: AppTheme.primaryGold.withValues(alpha: 0.12),
                    side: BorderSide(color: AppTheme.primaryGold.withValues(alpha: 0.3)),
                    label: Text(
                      brandName,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(ctx).textTheme.bodyLarge?.color,
                      ),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showFormSheet(context, category: node);
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text('Edit / Map Brands'.tr),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  void _confirmApprove(CategoryTreeModel node) {
    final withSubs = node.children.isNotEmpty;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Approve Category?'.tr),
        // A seller's category stays private to that seller once approved; only a shared one reaches every seller.
        content: Text(node.seller.isNotEmpty
            ? (withSubs
                ? 'Approving "@displayName" will also approve its subcategories so @seller can start creating offers.'.trParams({'displayName': node.displayName, 'seller': node.seller})
                : 'Approving "@displayName" will let @seller start creating offers.'.trParams({'displayName': node.displayName, 'seller': node.seller}))
            : (withSubs
                ? 'Approving "@displayName" will also approve its subcategories for all sellers.'.trParams({'displayName': node.displayName})
                : 'Approving "@displayName" will make it available to all sellers.'.trParams({'displayName': node.displayName}))),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Navigator.pop(dialogContext), child: Text('Cancel'.tr)),
            primary: FilledButton(
            key: const ValueKey('category-approve-confirm'),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.successGreen),
            onPressed: () {
              Navigator.pop(dialogContext);
              controller.decideCategory(node, approve: true);
            },
              child: Text('Approve'.tr),
            ),
          ),
        ],
      ),
    );
  }

  /// Rejecting needs a reason: the seller reads it and corrects the category (the same rule as the web).
  Future<void> _showRejectDialog(CategoryTreeModel node) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectReasonDialog(name: node.displayName, decoration: _inputDecoration('Reason for rejecting'.tr)),
    );
    if (reason != null) {
      controller.decideCategory(node, approve: false, reason: reason);
    }
  }

  void _showDeleteDialog(BuildContext context, CategoryTreeModel node) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Category?'.tr),
        content: Text('Are you sure you want to delete "@name"?\nDeleting this category may affect child categories.'.trParams({'name': node.displayName})),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('Cancel'.tr)),
            primary: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            onPressed: () {
              Navigator.pop(context);
              controller.deleteCategory(node.id);
            },
              child: Text('Delete'.tr),
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colorSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Filter Categories'.tr, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colorTextDark)),
            const SizedBox(height: 24),
            
            Text('Level'.tr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colorTextDark)),
            const SizedBox(height: 8),
            Obx(() => Wrap(
              spacing: 8,
              children: [
                _filterChip('All'.tr, controller.filterLevel.value == null, () => controller.filterLevel.value = null),
                _filterChip('L0 (Root)'.tr, controller.filterLevel.value == 0, () => controller.filterLevel.value = 0),
                _filterChip('L1'.tr, controller.filterLevel.value == 1, () => controller.filterLevel.value = 1),
                _filterChip('L2'.tr, controller.filterLevel.value == 2, () => controller.filterLevel.value = 2),
              ],
            )),
            
            const SizedBox(height: 20),
            Text('Image'.tr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colorTextDark)),
            const SizedBox(height: 8),
            Obx(() => Wrap(
              spacing: 8,
              children: [
                _filterChip('All'.tr, controller.filterHasImage.value == null, () => controller.filterHasImage.value = null),
                _filterChip('Has Image'.tr, controller.filterHasImage.value == true, () => controller.filterHasImage.value = true),
                _filterChip('No Image'.tr, controller.filterHasImage.value == false, () => controller.filterHasImage.value = false),
              ],
            )),
            
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      controller.clearFilters();
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Clear All'.tr),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: colorPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Apply'.tr),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool isSelected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onTap(),
      selectedColor: colorPrimary.withValues(alpha: 0.1),
      labelStyle: TextStyle(color: isSelected ? colorPrimary : colorTextDark, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(color: isSelected ? colorPrimary : colorBorder),
    );
  }

  void _showFormSheet(BuildContext context, {CategoryTreeModel? category, int? defaultParentId}) {
    controller.openForm(category: category, defaultParentId: defaultParentId);
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(
            color: colorSurface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: AppTheme.borderColor, borderRadius: BorderRadius.circular(2)),
            ),
            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(category != null ? 'Update Category'.tr : 'Add Category'.tr, 
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: colorTextDark)),
                  IconButton(
                    icon: Icon(Icons.close, color: colorTextLight),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
            ),
            const Divider(height: 1),
            // Form Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFormLabel('Category Name'.tr),
                    TextField(
                      controller: controller.nameCtrl,
                      decoration: _inputDecoration('Enter category name'.tr),
                    ),
                    const SizedBox(height: 20),
                    
                    _buildFormLabel('Parent Category'.tr),
                    Obx(() => Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: colorBorder),
                        borderRadius: BorderRadius.circular(12),
                        color: colorBg,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int?>(
                          isExpanded: true,
                          value: controller.selectedParentId.value,
                          hint: Text('None (Root Category)'.tr),
                          items: [
                            DropdownMenuItem(value: null, child: Text('None (Root Category)'.tr)),
                            ...controller.rootCategories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.displayName))),
                          ],
                          onChanged: (v) => controller.selectedParentId.value = v,
                        ),
                      ),
                    )),
                    
                    const SizedBox(height: 20),
                    _buildFormLabel('Status'.tr),
                    Obx(() => Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: colorBorder),
                        borderRadius: BorderRadius.circular(12),
                        color: colorBg,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: controller.selectedStatus.value,
                          items: [
                            DropdownMenuItem(value: 'active', child: Text('Active'.tr)),
                            DropdownMenuItem(value: 'pending', child: Text('Pending'.tr)),
                            DropdownMenuItem(value: 'inactive', child: Text('Inactive'.tr)),
                            DropdownMenuItem(value: 'rejected', child: Text('Rejected'.tr)),
                          ],
                          onChanged: (v) => controller.selectedStatus.value = v!,
                        ),
                      ),
                    )),
                    Obx(() => controller.selectedStatus.value.toLowerCase() == 'rejected'
                        ? Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFormLabel('Reason for Rejection'.tr),
                                TextField(
                                  key: const ValueKey('category-form-reason'),
                                  controller: controller.rejectionReasonCtrl,
                                  maxLines: 3,
                                  maxLength: 300,
                                  textCapitalization: TextCapitalization.sentences,
                                  decoration: _inputDecoration('Why is it rejected?'.tr),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink()),

                    const SizedBox(height: 24),
                    Obx(() {
                      // Brands are mapped on the main category only; a subcategory shows them read-only.
                      if (controller.selectedParentId.value != null) {
                        final inherited = controller.brandsOfMainCategory(controller.selectedParentId.value);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildFormLabel('Brands (from the main category)'.tr),
                            if (inherited.isEmpty)
                              Text('The main category has no brands yet.'.tr, style: TextStyle(color: colorTextLight, fontSize: 13))
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: inherited.map((b) => Chip(
                                  label: Text((b['brand_name'] ?? '').toString(), style: TextStyle(fontSize: 12, color: colorTextDark)),
                                  backgroundColor: colorBg,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: colorBorder)),
                                )).toList(),
                              ),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFormLabel('Mapped Brands'.tr),
                          _mappedBrandsEditor(context),
                        ],
                      );
                    }),

                    const SizedBox(height: 24),
                    _buildFormLabel('Category Image'.tr),
                    InkWell(
                      onTap: () async {
                        final picker = ImagePicker();
                        final picked = await picker.pickImage(source: ImageSource.gallery);
                        if (picked != null) {
                          controller.selectedImagePath.value = picked.path;
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: colorBorder, style: BorderStyle.solid),
                          borderRadius: BorderRadius.circular(12),
                          color: colorBg,
                        ),
                        child: Row(
                          children: [
                            Obx(() {
                              if (controller.selectedImagePath.value != null) {
                                return Container(
                                  width: 56, height: 56,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    image: DecorationImage(
                                      image: AssetImage(controller.selectedImagePath.value!), // For web this might be different, but assuming mobile path
                                      fit: BoxFit.cover,
                                    )
                                  ),
                                );
                              }
                              if (category != null && category.image != null) {
                                return TapToZoomImage(
                                  url: category.image!,
                                  child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: AuthenticatedNetworkImage(
                                    url: category.image!,
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                    fallback: Icon(Icons.image_outlined, color: colorTextLight),
                                  ),
                                ));
                              }
                              return Container(
                                width: 56, height: 56,
                                decoration: BoxDecoration(color: colorSurface, borderRadius: BorderRadius.circular(8), border: Border.all(color: colorBorder)),
                                child: Icon(Icons.add_photo_alternate, color: colorTextLight),
                              );
                            }),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Upload Image'.tr, style: TextStyle(fontWeight: FontWeight.bold, color: colorTextDark)),
                                  const SizedBox(height: 4),
                                  Text('JPG, PNG or WEBP, max 2MB.'.tr, style: TextStyle(color: colorTextLight, fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
            // Bottom Buttons
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colorSurface,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -4))],
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Obx(() => FilledButton(
                      onPressed: controller.isSubmitting.value ? null : () => controller.submitCategory(),
                      style: FilledButton.styleFrom(
                        backgroundColor: colorPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: controller.isSubmitting.value 
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(category != null ? 'Update Category'.tr : 'Save Category'.tr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    )),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(color: colorBorder),
                      ),
                      child: Text('Cancel'.tr, style: TextStyle(color: colorTextDark)),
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

  Widget _mappedBrandsEditor(BuildContext context) {
    return Obx(() {
                      final loading = !controller.brandsChecked.value && controller.allBrands.isEmpty;
                      final selectedBrands = controller.allBrands.where((b) => controller.selectedBrandIds.contains(b['id'])).toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (selectedBrands.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: selectedBrands.map((b) => InputChip(
                                label: Text(b['brand_name'] ?? '', style: TextStyle(fontSize: 12, color: colorPrimary)),
                                backgroundColor: colorPrimary.withValues(alpha: 0.1),
                                deleteIconColor: colorPrimary,
                                onDeleted: () => controller.toggleBrandSelection(b['id']),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: colorPrimary.withValues(alpha: 0.3))),
                              )).toList(),
                            )
                          else
                            Text(loading ? 'Loading brands…'.tr : 'No brands selected.'.tr, style: TextStyle(color: colorTextLight, fontSize: 13)),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _showBrandPicker(context),
                            icon: const Icon(Icons.add_circle_outline, size: 18),
                            label: Text('Add Brands'.tr),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colorTextDark,
                              side: BorderSide(color: colorBorder),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          )
                        ],
                      );
                    });
  }

  void _showBrandPicker(BuildContext context) {
    controller.brandSearchQuery.value = ''; // Reset search on open
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            // Top Drag Handle Bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colorTextLight.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Brands'.tr,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorTextDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Obx(() => Text(
                          "@count of @total selected".trParams({'count': '${controller.selectedBrandIds.length}', 'total': '${controller.allBrands.length}'}),
                          style: TextStyle(
                            fontSize: 12,
                            color: colorTextLight,
                            fontWeight: FontWeight.w500,
                          ),
                        )),
                      ],
                    ),
                  ),
                  // Styled "All" Pill Action Button
                  InkWell(
                    onTap: () => controller.selectAllBrands(),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: colorPrimary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: colorPrimary.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.select_all_rounded, size: 14, color: colorPrimary),
                          const SizedBox(width: 4),
                          Text(
                            'All'.tr,
                            style: TextStyle(
                              color: colorPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Styled "None" Pill Action Button
                  InkWell(
                    onTap: () => controller.deselectAllBrands(),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: colorTextLight.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: colorBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.deselect_rounded, size: 14, color: colorTextLight),
                          const SizedBox(width: 4),
                          Text(
                            'None'.tr,
                            style: TextStyle(
                              color: colorTextDark,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Header Close Button
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 20, color: colorTextLight),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                onChanged: (val) => controller.brandSearchQuery.value = val,
                decoration: _inputDecoration('Search brands'.tr).copyWith(
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Obx(() {
                final brands = controller.filteredBrands;
                if (!controller.brandsChecked.value && controller.allBrands.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (brands.isEmpty) {
                  return Center(child: Text("No brands found.".tr));
                }
                return ListView.builder(
                  controller: scrollController,
                  itemCount: brands.length,
                  itemBuilder: (context, index) {
                    final brand = brands[index];
                    return Obx(() {
                      final isSelected = controller.selectedBrandIds.contains(brand['id']);
                      return CheckboxListTile(
                        title: Text(brand['brand_name'] ?? ''),
                        value: isSelected,
                        activeColor: colorPrimary,
                        onChanged: (_) => controller.toggleBrandSelection(brand['id']),
                      );
                    });
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: TextStyle(color: colorTextDark, fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colorTextLight.withValues(alpha: 0.5)),
      filled: true,
      fillColor: colorBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: colorBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: colorPrimary, width: 2)),
    );
  }
}

/// Asks why a category is rejected; closes with the reason (never empty) or null when cancelled.
class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog({required this.name, required this.decoration});

  final String name;
  final InputDecoration decoration;

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final TextEditingController _reasonCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Please give a reason for rejecting the category.'.tr);
      return;
    }
    Navigator.pop(context, reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Reject "@name"?'.trParams({'name': widget.name})),
      content: TextField(
        key: const ValueKey('category-reject-reason'),
        controller: _reasonCtrl,
        autofocus: true,
        maxLines: 3,
        maxLength: 300,
        textCapitalization: TextCapitalization.sentences,
        decoration: widget.decoration.copyWith(errorText: _error),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
      ),
      actions: [
        DialogActionPair(
          cancel: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('Cancel'.tr)),
          primary: FilledButton(
          key: const ValueKey('category-reject-confirm'),
          style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
          onPressed: _submit,
            child: Text('Reject'.tr),
          ),
        ),
      ],
    );
  }
}

class _MarqueeHintText extends StatefulWidget {
  const _MarqueeHintText({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_MarqueeHintText> createState() => _MarqueeHintTextState();
}

class _MarqueeHintTextState extends State<_MarqueeHintText> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loop());
  }

  Future<void> _loop() async {
    while (mounted) {
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted || !_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      if (max > 0) {
        await _scroll.animateTo(
          max,
          duration: Duration(milliseconds: (max * 28).round().clamp(1200, 4000)),
          curve: Curves.linear,
        );
        if (!mounted) return;
        await Future<void>.delayed(const Duration(seconds: 2));
        if (!mounted || !_scroll.hasClients) return;
        await _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      child: Text(widget.text, style: widget.style, maxLines: 1, softWrap: false),
    );
  }
}
