import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/subcategory_controller.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';

class SubCategoryScreen extends StatelessWidget {
  SubCategoryScreen({super.key});

  final SubCategoryController controller = Get.put(SubCategoryController());

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: controller.fetchSubCategories,
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      /// 🔹 APP BAR
      appBar: HeroHeader(
        title: controller.categoryName.value.isNotEmpty
            ? controller.categoryName.value
            : "Sub Categories",
        subtitle: "Browse commodities & varieties",
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          tooltip: 'Refresh',
          onPressed: controller.fetchSubCategories,
        ),
      ),

      /// 🔹 BODY
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: CircularProgressIndicator(color: theme.colorScheme.primary),
          );
        }

        if (controller.subcategories.isEmpty) {
          return _emptyState(context);
        }

        return RefreshIndicator(
          onRefresh: controller.fetchSubCategories,
          color: theme.colorScheme.primary,
          child: ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: controller.subcategories.length,
            itemBuilder: (context, index) {
              final item = controller.subcategories[index];

              return _buildCard(context, item);
            },
          ),
        );
      }),
    );
  }

  /// 🔹 PREMIUM CARD
  Widget _buildCard(BuildContext context, dynamic item) {
    final theme = Theme.of(context);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        debugPrint("Clicked SubCategory ID: ${item.id}");
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: theme.brightness == Brightness.dark
                  ? Colors.black.withValues(alpha: 0.4)
                  : Colors.grey.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            /// 🔹 ICON WITH GRADIENT
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.secondary,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                IconlyLight.category,
                color: Colors.white,
                size: 26,
              ),
            ),

            const SizedBox(width: 16),

            /// 🔹 TEXT SECTION
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// Subcategory Name
                  Text(
                    item.subcategoryName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  /// Category
                  Row(
                    children: [
                      Icon(
                        IconlyLight.folder,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.category?.categoryName ?? "Unknown",
                          style: theme.textTheme.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  /// Created Date
                  Row(
                    children: [
                      Icon(
                        IconlyLight.calendar,
                        size: 12,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.createdAt != null
                            ? item.createdAt.toLocal().toString().split(' ')[0]
                            : "N/A",
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            /// 🔹 ARROW
            Icon(
              IconlyLight.arrow_right_2,
              size: 16,
              color: theme.iconTheme.color?.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }

  /// 🔹 EMPTY STATE
  Widget _emptyState(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            IconlyLight.category,
            size: 80,
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            "No Sub Categories Found",
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text("Pull down to refresh", style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
