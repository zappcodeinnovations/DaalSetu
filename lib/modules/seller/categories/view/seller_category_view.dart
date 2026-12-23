import 'package:daalsetu/widgets/offer_media_viewer.dart';
import 'dart:io';
import 'package:daalsetu/widgets/confirm_actions.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconly/iconly.dart';
import '../controller/seller_category_controller.dart';
import '../model/seller_category_model.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/utils/close_dialog.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';

class SellerCategoryView extends StatelessWidget {
  const SellerCategoryView({super.key});

  static const Color primaryColor = Color(0xFFFFB300);

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: () => Get.find<SellerCategoryController>().fetchAllData(),
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final controller = Get.isRegistered<SellerCategoryController>()
        ? Get.find<SellerCategoryController>()
        : Get.put(SellerCategoryController());
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(leading: const AppBarLeading(), leadingWidth: AppBarLeading.widthFor(context), 
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Category Master".tr,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            child: ElevatedButton.icon(
              onPressed: () => showAddForm(context),
              icon: const Icon(Icons.add, size: 18, color: Colors.white),
              label: Text(
                "Add".tr,
                style: const TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.fetchAllData,
        color: primaryColor,
        child: Obx(() {
          if (controller.isLoading.value && controller.categoryTree.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          return Column(
            children: [
              _buildDashboard(context),
              _buildStatusTabs(context),
              _buildSearchBar(context),
              Expanded(
                child: controller.isSearching.value
                    ? _buildSearchResults(context)
                    : _buildCategoryTree(context),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context) {
    final controller = Get.find<SellerCategoryController>();
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      // The same five counts as the web Category Master.
      child: Row(
        children: [
          for (final item in [
            ("Total", controller.allCategories.length, Icons.inventory_2_outlined),
            ("Main", controller.categoryTree.length, Icons.account_tree_outlined),
            ("Approved", controller.statusCount('active'), Icons.check_circle_outline),
            ("Pending", controller.statusCount('pending'), Icons.pending_actions),
            ("Rejected", controller.statusCount('rejected'), Icons.block),
          ])
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _dashboardItem(context, item.$1.tr, item.$2.toString(), item.$3),
              ),
            ),
        ],
      ),
    );
  }

  /// All / Approved / Pending / Rejected / Available / My Categories, as the web page.
  Widget _buildStatusTabs(BuildContext context) {
    final controller = Get.find<SellerCategoryController>();
    final theme = Theme.of(context);
    final selected = controller.statusTab.value;
    final tabs = <(String, String, int?)>[
      ('all', 'All', controller.categoryTree.length),
      ('active', 'Approved', controller.statusCount('active')),
      ('pending', 'Pending', controller.statusCount('pending')),
      ('rejected', 'Rejected', controller.statusCount('rejected')),
      ('available', 'Available', null),
      ('mine', 'My Categories', null),
    ];
    return SizedBox(
      height: 48,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (final (key, label, count) in tabs)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  key: Key('seller-category-tab-$key'),
                  label: Text(count == null ? label.tr : '${label.tr} ($count)'),
                  selected: selected == key,
                  onSelected: (_) => controller.statusTab.value = key,
                  selectedColor: primaryColor.withValues(alpha: 0.18),
                  labelStyle: TextStyle(
                    color: theme.textTheme.bodyLarge?.color,
                    fontWeight: selected == key ? FontWeight.bold : FontWeight.w500,
                    fontSize: 13,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  side: BorderSide(color: selected == key ? primaryColor : Colors.grey.withValues(alpha: 0.35)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dashboardItem(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, color: primaryColor, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(title, style: theme.textTheme.bodySmall),
      ],
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final controller = Get.find<SellerCategoryController>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller.searchController,
        builder: (context, value, _) {
          return TextField(
            controller: controller.searchController,
            onChanged: controller.search,
            decoration: InputDecoration(
              hintText: "Search Categories".tr,
              prefixIcon: const Icon(IconlyLight.search),
              suffixIcon: value.text.isNotEmpty
                  ? IconButton(
                      key: const Key('clear_category_search_btn'),
                      icon: const Icon(Icons.clear, size: 20),
                      splashRadius: 20,
                      tooltip: "Clear search".tr,
                      onPressed: () {
                        controller.searchController.clear();
                        controller.search('');
                      },
                    )
                  : null,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchResults(BuildContext context) {
    final controller = Get.find<SellerCategoryController>();
    final theme = Theme.of(context);

    // The search stays inside the chosen tab.
    final results = controller.searchResults.where((result) {
      final node = controller.findNode(result.id);
      return controller.statusTab.value == 'all' || (node != null && controller.inTab(node));
    }).toList();

    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                IconlyLight.search,
                size: 64,
                color: theme.disabledColor,
              ),
              const SizedBox(height: 16),
              Text(
                "No categories found".tr,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "No categories match \"${controller.searchController.text.trim()}\"",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.disabledColor,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final category = results[index];
        // Reusing the same node structure for search results
        return _buildSearchResultNode(context, category);
      },
    );
  }

  Widget _buildSearchResultNode(
    BuildContext context,
    CategoryDetailModel category,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final controller = Get.find<SellerCategoryController>();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.grey.withValues(alpha: 0.2),
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
          ),
          child: CircleAvatar(
            backgroundColor: primaryColor.withValues(alpha: 0.1),
            child: category.imageUrl != null && category.imageUrl!.isNotEmpty
                ? TapToZoomImage(url: category.imageUrl!, child: ClipOval(
                    child: Image.network(
                      category.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(IconlyLight.category, color: primaryColor),
                    ),
                  ))
                : const Icon(IconlyLight.category, color: primaryColor),
          ),
        ),
        title: Text(
          category.displayName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            if (category.fullPath.isNotEmpty &&
                category.fullPath.toLowerCase() != category.displayName.toLowerCase())
              _categoryInfoRow(
                IconlyLight.arrow_right_2,
                category.fullPath,
                theme,
              ),
            _categoryInfoRow(
              IconlyLight.category,
              "${category.childrenCount} sub-categories",
              theme,
            ),
            _categoryInfoRow(
              categoryStatusIcon(category.status),
              "Status: ${category.status.toUpperCase()}",
              theme,
              textColor: categoryStatusColor(category.status),
            ),
          ],
        ),
        trailing: _categoryMenu(context, controller.findNode(category.id)),
        ),
      ),
    );
  }

  /// The actions the web page offers on this category: Add Sub-Category on the seller's own or an admin one
  /// (first two levels, approved); Edit, Upload Image and Delete only where the server allows them.
  Widget _categoryMenu(BuildContext context, CategoryTreeModel? node) {
    if (node == null) return const SizedBox.shrink();
    final controller = Get.find<SellerCategoryController>();
    final canAdd = node.status.toLowerCase() == 'active' &&
        node.level < 2 &&
        (node.isMine || node.ownerType.isEmpty || node.ownerType == 'admin');
    if (!canAdd && !node.canEdit) return const SizedBox.shrink();

    PopupMenuItem<String> item(String value, IconData icon, String label, {Color? color}) => PopupMenuItem(
          value: value,
          child: Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: color)),
            ],
          ),
        );

    return PopupMenuButton<String>(
      onSelected: (value) {
        switch (value) {
          case 'add':
            showAddForm(context, parentId: node.id);
            break;
          case 'edit':
            _showEditDialog(context, node.id, node.name);
            break;
          case 'image':
            controller.uploadImage(node.id);
            break;
          case 'delete':
            _showDeleteConfirm(context, node.id);
            break;
        }
      },
      itemBuilder: (context) => [
        if (canAdd) item('add', Icons.add_circle_outline, "Add Sub-Category"),
        if (node.canEdit) ...[
          item('edit', IconlyLight.edit, "Edit Category"),
          item('image', IconlyLight.image, "Upload Image"),
          item('delete', IconlyLight.delete, "Delete", color: Colors.red),
        ],
      ],
    );
  }

  Widget _buildCategoryTree(BuildContext context) {
    final controller = Get.find<SellerCategoryController>();
    if (controller.categoryTree.isEmpty) {
      final theme = Theme.of(context);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                IconlyLight.category,
                size: 64,
                color: theme.disabledColor,
              ),
              const SizedBox(height: 16),
              Text(
                "No categories available",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final tab = controller.statusTab.value;
    final shown = controller.categoryTree.where(controller.inTab).toList();
    if (shown.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              "No categories match",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );
    }

    // On "All" the web groups them: what the admin added, then the seller's own, then the rest.
    final rows = <Object>[];
    final available = shown.where((n) => !n.isMine && n.ownerType == 'admin').toList();
    final mine = shown.where((n) => n.isMine).toList();
    if (tab == 'all' && (available.isNotEmpty || mine.isNotEmpty)) {
      final other = shown.where((n) => !n.isMine && n.ownerType != 'admin').toList();
      for (final (title, nodes) in [('Available Categories', available), ('My Categories', mine), ('Other', other)]) {
        if (nodes.isNotEmpty) rows..add(title)..addAll(nodes);
      }
    } else {
      rows.addAll(shown);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        if (row is String) {
          return Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 10),
            child: Text(row, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          );
        }
        return _buildCategoryNode(context, row as CategoryTreeModel);
      },
    );
  }

  Widget _buildCategoryNode(BuildContext context, CategoryTreeModel node) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final controller = Get.find<SellerCategoryController>();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.grey.withValues(alpha: 0.2),
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          // Opens by itself when the tab's match is one of the subcategories below.
          key: Key('category-tile-${controller.statusTab.value}-${node.id}'),
          initiallyExpanded: const ['active', 'pending', 'rejected'].contains(controller.statusTab.value) &&
              node.status.toLowerCase() != controller.statusTab.value &&
              node.children.any(controller.inTab),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
            ),
            child: CircleAvatar(
              backgroundColor: primaryColor.withValues(alpha: 0.1),
              child: node.image != null && node.image!.isNotEmpty
                  ? TapToZoomImage(url: node.image!, child: ClipOval(
                      child: Image.network(
                        node.image!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              IconlyLight.category,
                              color: primaryColor,
                            ),
                      ),
                    ))
                  : const Icon(IconlyLight.category, color: primaryColor),
            ),
          ),
          title: Text(
            node.displayName,   // "Chana Dal (NAG)": the city of the seller's company registration
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 6),
              _categoryInfoRow(
                IconlyLight.category,
                "${node.childrenCount} sub-categories",
                theme,
              ),
              _categoryInfoRow(
                categoryStatusIcon(node.status),
                "Status: ${node.status.toUpperCase()}",
                theme,
                textColor: categoryStatusColor(node.status),
              ),
              if (node.status.toLowerCase() == 'rejected') ...[
                if (node.rejectionReason.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      "Reason: ${node.rejectionReason}",
                      key: Key('category-rejection-${node.id}'),
                      style: const TextStyle(color: Colors.red, fontSize: 12.5),
                    ),
                  ),
                if (node.isMine)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: Key('category-resubmit-${node.id}'),
                      onPressed: () => controller.resubmitCategory(node.id),
                      icon: const Icon(Icons.send_outlined, size: 18),
                      label: const Text("Resubmit for Approval"),
                    ),
                  ),
              ],
            ],
          ),
          childrenPadding: const EdgeInsets.only(
            left: 12,
            right: 12,
            bottom: 12,
          ),
          trailing: _categoryMenu(context, node),
          children: node.children
              .map((child) => _buildCategoryNode(context, child))
              .toList(),
        ),
      ),
      ),
    );
  }

  Widget _categoryInfoRow(
    IconData icon,
    String text,
    ThemeData theme, {
    Color? textColor,
  }) {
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
                color:
                    textColor ??
                    theme.textTheme.bodySmall?.color?.withValues(alpha: 0.8),
                fontWeight: textColor != null
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The web's Create Category form, also opened from Create Offer. [parentId] is "Add Sub-Category" on a
  /// category: the form opens with that category already chosen in "Add under", as the web page does; with
  /// [parentLabel] that choice is fixed. [approvedAtOnce]: an Admin's category is usable at once, has no
  /// company city, and an Admin does not add brands. [onSaved] runs once the server has saved it.
  Future<void> showAddForm(
    BuildContext context, {
    int? parentId,
    String? parentLabel,
    bool approvedAtOnce = false,
    Future<void> Function()? onSaved,
  }) async {
    final controller = Get.isRegistered<SellerCategoryController>()
        ? Get.find<SellerCategoryController>()
        : Get.put(SellerCategoryController());
    controller.resetAddForm();
    controller.selectedParentId.value = parentId;

    Get.dialog<void>(
      const Center(child: CircularProgressIndicator(color: primaryColor)),
      barrierDismissible: false,
      barrierColor: Colors.black38,
    );
    try {
      await Future.wait([
        controller.fetchCities(),
        if (parentLabel == null && controller.categoryTree.isEmpty)
          controller.fetchAllData(),
      ]);
    } finally {
      if (Get.isDialogOpen == true) Get.back<void>();
    }
    if (!context.mounted) return;

    _showGlossyDialog(
      context: context,
      title: parentId == null ? "Add Category" : "Add Sub-Category",
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          // As on the web: a new main category, or "Add under" an approved category / subcategory - then only
          // the subcategories below are new.
          if (parentLabel != null)
            InputDecorator(
              key: const Key('category-parent-fixed'),
              decoration: InputDecoration(
                labelText: "Add under",
                filled: true,
                fillColor: Theme.of(context).cardColor.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              child: Text(parentLabel, style: const TextStyle(fontSize: 14)),
            )
          else Obx(() {
            final options = controller.parentOptions;
            final selected = controller.selectedParentId.value;
            // Nothing to add under yet: the form is just the new main category.
            if (options.isEmpty) return const SizedBox.shrink();
            return DropdownButtonFormField<int?>(
              key: ValueKey('parent-$selected'),
              initialValue: options.any((o) => o.key == selected) ? selected : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: "Add under",
                filled: true,
                fillColor: Theme.of(context).cardColor.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text("New main category"),
                ),
                ...options.map(
                  (o) => DropdownMenuItem<int?>(
                    value: o.key,
                    child: Text(o.value,),
                  ),
                ),
              ],
              onChanged: (v) => controller.selectedParentId.value = v,
            );
          }),
          Obx(() => controller.selectedParentId.value != null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: TextField(
                    key: const Key('category-main-name'),
                    controller: controller.categoryNameController,
                    decoration: InputDecoration(
                      hintText: "Main category name, e.g. Toor Dal",
                      filled: true,
                      fillColor: Theme.of(context).cardColor.withValues(alpha: 0.5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: const Icon(IconlyLight.category),
                    ),
                  ),
                )),
          // A new main category (or one under a shared category) is for a city of the company registration.
          Obx(() => controller.needsCity(controller.selectedParentId.value) &&
                  !(approvedAtOnce && controller.cityOptions.isEmpty)
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: _cityField(context, controller),
                )
              : const SizedBox.shrink()),
          const SizedBox(height: 14),
          // Subcategories sent together with the category (e.g. Kali Toor, Fatak Toor), each with its own
          // sub-subcategories (Kali Toor > Polished, Unpolished) - the same tree as the web page.
          Obx(() => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Subcategories & Sub-Subcategories", style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  for (var i = 0; i < controller.subcategoryControllers.length; i++)
                    _subcategoryCard(context, controller, i),
                  TextButton.icon(
                    key: const Key('add-subcategory-field'),
                    onPressed: controller.addSubcategoryField,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Add Subcategory"),
                  ),
                ],
              )),
          const SizedBox(height: 14),
          InputDecorator(
            decoration: InputDecoration(
              labelText: "Status",
              filled: true,
              fillColor: Theme.of(context).cardColor.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            child: Text(
              approvedAtOnce ? "Active" : "Pending - active once the admin approves",
              style: const TextStyle(fontSize: 14),
            ),
          ),
          const SizedBox(height: 14),
          // The image is the new main category's; under an existing one it is changed from that category.
          Obx(() => controller.selectedParentId.value != null
              ? const SizedBox.shrink()
              : _imageRow(controller)),
          const SizedBox(height: 20),
          // Under an existing category its main category's brands apply: shown, as on the web, not changed here.
          Obx(() => controller.selectedParentId.value != null
              ? _inheritedBrands(controller.findNode(controller.selectedParentId.value)?.brands ?? const [])
              : Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Select Brands",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                    // Brands are added by sellers (no admin approval); the new one is ticked here.
                    if (controller.brandsList.isNotEmpty && !approvedAtOnce)
                      TextButton.icon(
                        key: const Key('category-add-brand'),
                        onPressed: () => _showCreateBrandDialog(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text("Add New Brand"),
                      ),
                  ],
                )),
          const SizedBox(height: 8),
          Obx(() {
            if (controller.selectedParentId.value != null) {
              return const SizedBox.shrink();
            }
            if (controller.isBrandsLoading.value) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (controller.brandsList.isEmpty) {
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 30),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.1)),
                ),
                child: Column(
                  children: [
                    const Icon(
                      IconlyLight.info_square,
                      color: Colors.red,
                      size: 24,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "No active brands found",
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (!approvedAtOnce) const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "A brand you create is ready to use at once; no admin approval is needed.",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        if (!approvedAtOnce) TextButton.icon(
                          key: const Key('category-create-brand'),
                          onPressed: () => _showCreateBrandDialog(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Create Brand'),
                        ),
                        TextButton.icon(
                          onPressed: controller.fetchBrands,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }

            return _brandChecklist(context, controller);
          }),
          const SizedBox(height: 14),
          _structurePreview(context, controller, fixedParent: parentLabel),
        ],
      ),
      onConfirm: () => controller.addRootCategory(onSaved: onSaved),
    );
  }

  /// "Category Structure (Preview)" of the web page: the tree as it will be saved, updated while typing.
  Widget _structurePreview(BuildContext context, SellerCategoryController controller, {String? fixedParent}) {
    return Obx(() {
      final parentId = controller.selectedParentId.value;
      final parentLabel = parentId == null
          ? null
          : fixedParent ?? controller.parentOptions.where((o) => o.key == parentId).map((o) => o.value).firstOrNull;
      final subs = controller.subcategoryControllers.toList();
      final kids = [for (final list in controller.subSubcategoryControllers) list.toList()];
      final code = controller.cityOptions
          .where((c) => '${c['city']}' == controller.selectedCity.value)
          .map((c) => '${c['code'] ?? ''}')
          .firstOrNull;
      final brands = parentId != null
          ? <String>[]
          : controller.brandsList
              .where((b) => controller.selectedBrandIds.contains(b.id))
              .map((b) => b.brandName)
              .toList();

      return ListenableBuilder(
        listenable: Listenable.merge([
          controller.categoryNameController,
          ...subs,
          for (final list in kids) ...list,
        ]),
        builder: (context, _) {
          Widget row(int depth, IconData icon, String name, String kind) => Padding(
                padding: EdgeInsets.only(left: depth * 18.0, top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 16, color: primaryColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        TextSpan(text: '  $kind', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      ])),
                    ),
                  ],
                ),
              );

          final typed = controller.categoryNameController.text.trim();
          final main = '${typed.isEmpty ? 'Main Category' : typed}'
              '${code == null || code.isEmpty ? '' : ' ($code)'}';
          // Under an existing category the new rows are its subcategories (or sub-subcategories).
          final parentDepth = parentLabel != null && parentLabel.contains(' > ') ? 1 : 0;
          return Container(
            key: const Key('category-structure-preview'),
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Category Structure (Preview)", style: TextStyle(fontWeight: FontWeight.w700)),
                row(0, Icons.folder_open_outlined, parentLabel ?? main,
                    parentLabel != null ? 'Existing' : 'Main Category'),
                for (var i = 0; i < subs.length; i++)
                  if (subs[i].text.trim().isNotEmpty) ...[
                    row(1, Icons.folder_outlined, subs[i].text.trim(),
                        parentDepth == 1 ? 'Sub-Subcategory' : 'Subcategory'),
                    if (i < kids.length)
                      for (final kid in kids[i])
                        if (kid.text.trim().isNotEmpty)
                          row(2, Icons.eco_outlined, kid.text.trim(), 'Sub-Subcategory'),
                  ],
                if (brands.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('Brands: ${brands.join(', ')}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ),
              ],
            ),
          );
        },
      );
    });
  }

  /// One subcategory box with its sub-subcategories underneath and "+ Add Sub-Subcategory".
  Widget _subcategoryCard(BuildContext context, SellerCategoryController controller, int i) {
    InputDecoration box(String hint) => InputDecoration(
          hintText: hint,
          isDense: true,
          filled: true,
          fillColor: Theme.of(context).cardColor.withValues(alpha: 0.5),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        );
    final kids = i < controller.subSubcategoryControllers.length
        ? controller.subSubcategoryControllers[i]
        : <TextEditingController>[].obs;
    return Container(
      key: Key('subcategory-card-$i'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(10, 8, 4, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: Key('subcategory-field-$i'),
                  controller: controller.subcategoryControllers[i],
                  decoration: box("Subcategory name"),
                ),
              ),
              IconButton(
                tooltip: "Remove subcategory",
                onPressed: () => controller.removeSubcategoryField(i),
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Sub-Subcategories (optional)",
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                for (var j = 0; j < kids.length; j++)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: Key('sub-subcategory-field-$i-$j'),
                            controller: kids[j],
                            decoration: box("Sub-subcategory name"),
                          ),
                        ),
                        IconButton(
                          tooltip: "Remove sub-subcategory",
                          onPressed: () => controller.removeSubSubcategoryField(i, j),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ],
                    ),
                  ),
                TextButton.icon(
                  key: Key('add-sub-subcategory-field-$i'),
                  onPressed: () => controller.addSubSubcategoryField(i),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text("Add Sub-Subcategory"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateBrandDialog(BuildContext context) {
    final controller = Get.find<SellerCategoryController>();
    controller.brandNameController.clear();
    _showGlossyDialog(
      context: context,
      title: "Create Brand",
      content: TextField(
        key: const Key('category-brand-name'),
        controller: controller.brandNameController,
        autofocus: true,
        maxLength: 120,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          hintText: "Enter Brand Name",
          filled: true,
          fillColor: Theme.of(context).cardColor.withValues(alpha: 0.5),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      onConfirm: controller.createBrand,
    );
  }

  /// The city a new category is for - from the seller's company registration. Its code is shown with the
  /// name ("Chana Dal (NAG)"), so the same name can exist for another city or another seller.
  Widget _cityField(BuildContext context, SellerCategoryController controller) {
    return Obx(() {
      final options = controller.cityOptions;
      final decoration = InputDecoration(
        labelText: "City",
        filled: true,
        fillColor: Theme.of(context).cardColor.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );
      if (options.isEmpty) {
        return const Text(
          "Your company registration has no city yet, so this category will have no city code.",
          key: Key('category-city-missing'),
          style: TextStyle(fontSize: 12, color: Colors.grey),
        );
      }
      if (options.length == 1) {
        return InputDecorator(
          key: const Key('category-city-fixed'),
          decoration: decoration,
          child: Text(controller.cityLabel(options.first), style: const TextStyle(fontSize: 14)),
        );
      }
      return DropdownButtonFormField<String>(
        key: ValueKey('category-city-${controller.selectedCity.value}'),
        initialValue: controller.selectedCity.value,
        isExpanded: true,
        decoration: decoration,
        items: options
            .map((option) => DropdownMenuItem<String>(
                  value: '${option['city']}',
                  child: Text(controller.cityLabel(option),),
                ))
            .toList(),
        onChanged: (value) => controller.selectedCity.value = value,
      );
    });
  }

  /// The web's Edit Category: name, parent (shown; it is not moved from here), mapped brands (chosen on a main
  /// category, a subcategory shows its main category's) and image.
  void _showEditDialog(BuildContext context, int id, String currentName) {
    final controller = Get.find<SellerCategoryController>();
    controller.prepareEdit(id, currentName);
    final node = controller.findNode(id);
    final parentId = node?.parentId;
    InputDecoration box(String label) => InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Theme.of(context).cardColor.withValues(alpha: 0.5),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        );
    _showGlossyDialog(
      context: context,
      title: "Edit Category",
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('category-edit-name'),
            controller: controller.categoryNameController,
            decoration: box("Category Name"),
          ),
          if (parentId != null) ...[
            const SizedBox(height: 14),
            InputDecorator(
              key: const Key('category-edit-parent'),
              decoration: box("Parent Category"),
              child: Text(
                controller.findNode(parentId)?.displayName ?? '-',
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
          if (node != null) ...[
            const SizedBox(height: 14),
            if (parentId != null)
              _inheritedBrands(node.brands)
            else ...[
              const Text("Mapped Brands", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              Obx(() => controller.isBrandsLoading.value
                  ? const Center(child: CircularProgressIndicator())
                  : controller.brandsList.isEmpty
                      ? const Text("No active brands found", style: TextStyle(color: Colors.grey))
                      : _brandChecklist(context, controller)),
            ],
          ],
          const SizedBox(height: 14),
          Obx(() => _imageRow(controller, currentUrl: node?.image)),
        ],
      ),
      onConfirm: () => controller.updateCategory(id),
    );
  }

  /// Tick boxes for the brands of a main category.
  Widget _brandChecklist(BuildContext context, SellerCategoryController controller) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 180),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListView.builder(
          shrinkWrap: true,
          primary: false,
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: controller.brandsList.length,
          itemBuilder: (context, index) {
            final brand = controller.brandsList[index];
            // Own Obx: list items are built lazily, outside the parent Obx,
            // so without it a tap never redraws the tick.
            return Obx(() => CheckboxListTile(
              title: Text(
                brand.brandName,
                style: const TextStyle(fontSize: 14),
              ),
              value: controller.selectedBrandIds.contains(brand.id),
              onChanged: (val) =>
                  controller.toggleBrandSelection(brand.id),
              controlAffinity: ListTileControlAffinity.leading,
              side: BorderSide(color: Colors.grey.shade500, width: 1.5),
              activeColor: primaryColor,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              dense: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ));
          },
        ),
      ),
    );
  }

  /// A subcategory's brands are its main category's: listed, not changed here.
  Widget _inheritedBrands(List<BrandModel> brands) {
    return Column(
      key: const Key('category-inherited-brands'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text("Brands (from the main category)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 8),
        if (brands.isEmpty)
          const Text("The main category has no brands yet.", style: TextStyle(fontSize: 13, color: Colors.grey))
        else
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [for (final brand in brands) Chip(label: Text(brand.brandName, style: const TextStyle(fontSize: 12)))],
          ),
      ],
    );
  }

  /// Category image: the picked file, else the one the category has, with the choose / change button.
  /// Read inside an Obx (it follows the picked file).
  Widget _imageRow(SellerCategoryController controller, {String? currentUrl}) {
    final path = controller.pickedImagePath.value;
    const placeholder = Icon(Icons.image_outlined, color: Colors.grey);
    final hasCurrent = currentUrl != null && currentUrl.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 52,
                height: 52,
                color: Colors.grey.withValues(alpha: 0.15),
                child: path != null
                    ? Image.file(File(path), fit: BoxFit.cover)
                    : hasCurrent
                        ? Image.network(currentUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder)
                        : placeholder,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const Key('category-image-pick'),
                  onPressed: controller.pickCategoryImage,
                  icon: const Icon(Icons.upload_outlined, size: 18),
                  label: Text(
                    path == null && !hasCurrent ? "Category Image" : "Change Image",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            if (path != null) ...[
              const SizedBox(width: 4),
              IconButton(
                tooltip: "Remove picked image",
                onPressed: () => controller.pickedImagePath.value = null,
                icon: const Icon(Icons.close, color: Colors.red),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          "Optional. JPG, PNG or WEBP, max 2MB.",
          style: TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }

  void _showGlossyDialog({
    required BuildContext context,
    required String title,
    required Widget content,
    required VoidCallback onConfirm,
  }) {
    final theme = Theme.of(context);
    Get.dialog(
      BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Dialog(
          backgroundColor: theme.cardColor.withValues(alpha: 0.95),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        splashRadius: 18,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: "Close",
                        onPressed: closeTopDialog,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: content,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: closeTopDialog,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        child: Text(
                          "CANCEL",
                          style: TextStyle(
                            color: theme.disabledColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Obx(() {
                        final saving = Get.find<SellerCategoryController>().isSaving.value;
                        return ElevatedButton(
                          onPressed: saving ? null : onConfirm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: saving
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text(
                                  "SAVE",
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirm(BuildContext context, int id) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    Get.dialog(
      Dialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFEF4444),
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Delete Category",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Are you sure you want to delete this category? This action cannot be undone.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Get.back(),
                      style: TextButton.styleFrom(
                        backgroundColor: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFF1F5F9),
                        foregroundColor:
                            isDark ? Colors.white : const Color(0xFF0F172A),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Get.back();
                        Get.find<SellerCategoryController>().deleteCategory(id);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        "Delete",
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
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

/// Icon for a category status: active ticked, inactive / rejected blocked, anything else waiting.
IconData categoryStatusIcon(String status) {
  switch (status.toLowerCase()) {
    case 'active':
      return Icons.check_circle_outline;
    case 'inactive':
    case 'rejected':
      return Icons.block;
    default:
      return Icons.pending_actions;
  }
}

Color categoryStatusColor(String status) {
  switch (status.toLowerCase()) {
    case 'active':
      return Colors.green;
    case 'inactive':
      return Colors.grey;
    case 'rejected':
      return Colors.red;
    default:
      return Colors.orange;
  }
}
