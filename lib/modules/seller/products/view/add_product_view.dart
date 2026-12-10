import 'package:daalsetu/utils/price_unit_rules.dart';
import 'package:flutter/material.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../routes/app_routes.dart';
import 'package:iconly/iconly.dart';
import '../../common/seller_ui.dart';
import '../controller/seller_product_controller.dart';
import '../../categories/view/seller_category_view.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:daalsetu/widgets/offer_image_picker.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'dart:io';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'offer_form_style.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/utils/app_snackbar.dart';
import 'package:daalsetu/widgets/unit_equivalent_chips.dart';

class AddProductView extends StatefulWidget {
  const AddProductView({super.key});

  static const Color primaryColor = Color(0xFFFFB300);

  @override
  State<AddProductView> createState() => _AddProductViewState();
}

class _AddProductViewState extends State<AddProductView> with OfferFormStyle {
  static const Color primaryColor = AddProductView.primaryColor;
  late final SellerProductController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<SellerProductController>();
    controller.clearForm();
    controller.fetchSupportData();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: "Create Offer",
        subtitle: "Commodity pricing, stock quantity & terms",
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        trailing: IconButton(
          key: const Key('refresh_button'),
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          tooltip: "Reset Form",
          onPressed: () {
            controller.clearForm();
            controller.fetchSupportData();
          },
        ),
      ),
      body: Obx(() {
        if (controller.isSupportDataLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: primaryColor),
          );
        }
        return RefreshIndicator(
          color: primaryColor,
          onRefresh: () async {
            controller.clearForm();
            await controller.fetchSupportData();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              sectionTitle("Category & Brand"),
              const SizedBox(height: 16),
              // No approved category yet: an offer needs one, so say so and lead to Categories.
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: controller.categoriesLoaded.value && controller.categories.isEmpty
                    ? _noCategoryCard(context, controller)
                    : const SizedBox.shrink(),
              ),
              _categoryCascade(context, controller),
              buildDropdown<int>(
                hint: controller.selectedCategoryId.value == null
                    ? "Select category first"
                    : controller.isBrandsLoading.value
                    ? "Loading brands"
                    : controller.brands.isEmpty
                    ? (controller.canCreateBrand.value ? "No brand yet - create one" : "No brand for this category")
                    : "Select Brand (optional)",
                label: 'Brand',
                value: controller.selectedBrandId.value,
                items: [
                  if (controller.selectedBrandId.value != null) _clearChoice(),
                  ...controller.brands.map(
                    (brand) => DropdownMenuItem(
                      value: brand.id,
                      child: Text(brand.brandName),
                    ),
                  ),
                  if (controller.selectedCategoryId.value != null && !controller.isBrandsLoading.value && controller.canCreateBrand.value)
                    DropdownMenuItem(value: -1, child: _createNewLabel('Brand')),
                ],
                onChanged:
                    controller.selectedCategoryId.value == null ||
                        controller.isBrandsLoading.value
                    ? null
                    : (id) {
                        if (id == -1) {
                          _quickCreate(
                            title: 'Create New Brand',
                            label: 'Brand name',
                            note: 'Your brand is ready to use at once; no admin approval is needed.',
                            save: (name) async {
                              await controller.createBrandFromForm(name);
                              return 'Brand "${name.trim()}" is ready and selected for this offer.';
                            },
                          );
                        } else {
                          controller.selectBrand(id == _clearValue ? null : id);
                        }
                      },
                icon: IconlyLight.info_square,
              ),
              helperLine('Brands mapped to the selected category.'),
              // Product tags: a picked brand ticks its own; the seller can change them.
              Obx(() {
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Product Tags', style: theme.textTheme.labelLarge),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final entry in controller.productTags.entries)
                            FilterChip(
                              key: Key('offer-tag-${entry.key}'),
                              label: Text(entry.value),
                              selected: controller.selectedTagIds.contains(entry.key),
                              onSelected: (_) => controller.toggleTag(entry.key),
                            ),
                          ActionChip(
                            key: const Key('offer-add-tag'),
                            avatar: const Icon(Icons.add, size: 18),
                            label: const Text('Add Tag'),
                            onPressed: () => _quickCreate(
                              title: 'Add Product Tag',
                              label: 'Tag name',
                              note: 'New tags are available immediately without admin approval.',
                              save: (name) async {
                                await controller.createTagFromForm(name);
                                return 'Tag "${name.trim()}" is added to this offer.';
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(IconlyLight.user_1, color: primaryColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Seller: ${controller.sellerName.value}",
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),

               const SizedBox(height: 16),
               if (controller.companiesLoaded.value && controller.companies.isEmpty) ...[
                 const SizedBox(height: 8),
                 sectionTitle("Company"),
                 const SizedBox(height: 12),
                 Container(
                   key: const Key('no-company-notice'),
                   width: double.infinity,
                   padding: const EdgeInsets.all(14),
                   decoration: BoxDecoration(
                     color: const Color(0xFFFFF7ED),
                     borderRadius: BorderRadius.circular(12),
                     border: Border.all(color: const Color(0xFFFFB74D)),
                   ),
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     children: [
                       const Text(
                         "You have not registered a company yet. An offer can be published only with a registered company and approved KYC.",
                         style: TextStyle(color: Color(0xFF7C2D12), fontWeight: FontWeight.w600),
                       ),
                       const SizedBox(height: 10),
                       SizedBox(
                         height: 42,
                         child: OutlinedButton.icon(
                           onPressed: () => Get.toNamed(AppRoutes.sellerCompany),
                           icon: const Icon(Icons.business_outlined, size: 18),
                           label: const Text("Register company"),
                         ),
                       ),
                     ],
                   ),
                 ),
                 const SizedBox(height: 16),
               ],
               if (controller.companies.isNotEmpty) ...[
                 const SizedBox(height: 8),
                 sectionTitle("Company"),
                 const SizedBox(height: 16),
                 buildDropdown<int>(
                   hint: "Select Company",
                   label: "Company Name",
                   value: controller.selectedCompanyId.value,
                   items: controller.companies
                       .map(
                         (c) => DropdownMenuItem(
                           value: c.id,
                           child: Text(
                             c.isPrimary
                                 ? "${c.legalName} (Primary)"
                                 : c.legalName,
                           ),
                         ),
                       )
                       .toList(),
                   onChanged: (val) => controller.selectedCompanyId.value = val,
                   icon: IconlyLight.work,
                 ),
                 helperLine('Choose the company name that should appear on this offer.'),
               ],

              // The branch choice is always on the form: a seller sees the branches they belong to, or - when
              // they are in none - why the offer cannot be published and where to join one.
              if (controller.branches.isEmpty) ...[
                const SizedBox(height: 24),
                sectionTitle("Visible in Branches"),
                const SizedBox(height: 12),
                Container(
                  key: const Key('no-branch-notice'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFB74D)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "You are not in any branch yet. An offer is shown to buyers through your branches, so join a branch first.",
                        style: TextStyle(color: Color(0xFF7C2D12), fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 42,
                        child: OutlinedButton.icon(
                          onPressed: () => Get.toNamed(AppRoutes.sellerBranches),
                          icon: const Icon(Icons.account_tree_outlined, size: 18),
                          label: const Text("Join a branch"),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (controller.branches.isNotEmpty) ...[
                const SizedBox(height: 24),
                sectionTitle("Visible in Branches"),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: controller.branches.map((b) {
                    final selected = controller.selectedBranchIds.contains(b.id);
                    final isDarkTheme = theme.brightness == Brightness.dark;
                    final selectedText = isDarkTheme ? Colors.white : const Color(0xFF172033);
                    return FilterChip(
                      label: Text(b.locationName ?? b.branchCode ?? 'Branch'),
                      selected: selected,
                      selectedColor: isDarkTheme
                          ? const Color(0xFFE65100)
                          : primaryColor.withValues(alpha: 0.35),
                      checkmarkColor: selectedText,
                      labelStyle: TextStyle(
                        color: selected ? selectedText : theme.colorScheme.onSurface,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                      side: BorderSide(
                        color: selected ? primaryColor : theme.colorScheme.outlineVariant,
                      ),
                      onSelected: (on) => on
                          ? controller.selectedBranchIds.add(b.id!)
                          : controller.selectedBranchIds.remove(b.id),
                    );
                  }).toList(),
                ),
                helperLine('Choose one or more branches where this offer should appear.'),
              ],

               const SizedBox(height: 24),
               sectionTitle("Pricing & Packaging"),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: buildTextField(
                      controller.quantityController,
                      "Quantity *",
                      Icons.inventory_2_outlined,
                      labelled: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: buildDropdown<String>(
                        hint: "Quantity Unit",
                        label: "Quantity Unit",
                        value: controller.quantityUnit.value,
                        items: const [
                          DropdownMenuItem(value: 'kg', child: Text('Kg')),
                          DropdownMenuItem(value: 'qtl', child: Text('Quintal')),
                          DropdownMenuItem(value: 'ton', child: Text('Ton')),
                        ],
                        onChanged: controller.setQuantityUnit,
                        icon: Icons.scale_outlined,
                      ),
                    ),
                  ),
                ],
              ),
              _unitChips(controller, rate: false),
              Row(
                children: [
                  Expanded(
                    child: KeyedSubtree(
                     key: const Key('offer-price-field'),
                     child: buildTextField(
                      controller.amountController,
                      "Price *",
                      Icons.currency_rupee,
                      labelled: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: buildDropdown<String>(
                        hint: "Per",
                        label: "Rate Unit",
                        value: controller.amountUnit.value,
                        // The price unit can never be bigger than the quantity unit.
                        items: [
                          for (final unit in PriceUnitRules.allowed(controller.quantityUnit.value))
                            DropdownMenuItem(
                              value: unit,
                              child: Text(unit == 'kg' ? 'per Kg' : unit == 'qtl' ? 'per Quintal' : 'per Ton'),
                            ),
                        ],
                        onChanged: controller.setRateUnit,
                        icon: Icons.scale_outlined,
                      ),
                    ),
                  ),
                ],
              ),
              _unitChips(controller, rate: true),
              Obx(() => controller.wholeNumberHint.value.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFFB45309)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                controller.wholeNumberHint.value,
                                key: const Key('offer-whole-number-hint'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF92400E),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: buildTextField(
                      controller.packingWeightController,
                      "Package Weight *",
                      null, // no icon: on a phone it left no room for the whole name
                      labelled: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: buildDropdown<String>(
                      hint: "Package Unit",
                      label: "Package Unit",
                      value: controller.packingUnit.value,
                      items: const [
                        DropdownMenuItem(value: 'kg', child: Text('Kg')),
                        DropdownMenuItem(value: 'qtl', child: Text('Quintal')),
                        DropdownMenuItem(value: 'ton', child: Text('Ton')),
                      ],
                      onChanged: controller.setPackingUnit,
                      icon: Icons.scale_outlined,
                    ),
                  ),
                ],
              ),
              // Total Bags: calculated (quantity / package weight), never typed. On its own line, so that on a
              // phone no name in the row above is cut.
              Obx(() {
                final bags = controller.totalBags.value;
                return Container(
                  key: const Key('offer-total-bags'),
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // The calculated bag count is shown under the name; before it is known only the name shows.
                      if (bags.isNotEmpty) ...[
                        Text('Total Bags', style: TextStyle(fontSize: 11, color: theme.disabledColor)),
                        Text(bags, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      ] else
                        Text('Total Bags', style: TextStyle(fontSize: 14, color: theme.hintColor)),
                    ],
                  ),
                );
              }),
              Obx(() => controller.bagsError.value.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 6),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.error.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          controller.bagsError.value,
                          key: const Key('offer-bags-error'),
                          style: TextStyle(fontSize: 12.5, color: theme.colorScheme.error, fontWeight: FontWeight.w600),
                        ),
                      ),
                    )),
              // Rate per quantity unit and the total (MoM point 7: units are independent).
              AnimatedBuilder(
                animation: Listenable.merge([controller.amountController, controller.quantityController]),
                builder: (context, _) {
                  final summary = SellerProductController.priceSummary(
                    rateText: controller.amountController.text,
                    rateUnit: controller.amountUnit.value,
                    quantityText: controller.quantityController.text,
                    quantityUnit: controller.quantityUnit.value,
                  );
                   if (summary.isEmpty) return const SizedBox.shrink();
                   return Container(
                     margin: const EdgeInsets.only(bottom: 8),
                     padding: const EdgeInsets.all(12),
                     decoration: BoxDecoration(
                       color: const Color(0xFFFFF7ED),
                       borderRadius: BorderRadius.circular(12),
                       border: Border.all(color: const Color(0xFFFFB74D)),
                     ),
                     child: Text(
                       summary,
                       key: const Key('offer-price-summary'),
                       style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black),
                     ),
                   );
                },
              ),

              const SizedBox(height: 24),
              sectionTitle("Loading & Validity"),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _dateField(
                      context,
                      "Loading From *",
                      controller.loadingFrom.value,
                      (d) => controller.setLoadingFrom(d),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _dateField(
                      context,
                      "Loading To *",
                      controller.loadingTo.value,
                      (d) => controller.setLoadingTo(d),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DeliveryPeriodPicker(
                from: controller.deliveryFrom.value,
                to: controller.deliveryTo.value,
                onChanged: (from, to) => controller.setDeliveryPeriod(from, to),
                hint: 'Buyers will see this delivery time, and they can discuss changes with you.',
              ),
              const SizedBox(height: 8),
              _expiryField(context, controller),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller.locationController,
                builder: (context, value, _) {
                  return buildTextField(
                    controller.locationController,
                    "Loading Location",
                    IconlyLight.location,
                    labelled: true,
                    minLines: 1,
                    maxLines: 2,
                    hintMaxLines: 2,
                    suffixIcon: value.text.isNotEmpty
                        ? IconButton(
                            key: const Key('clear_location_btn'),
                            icon: const Icon(Icons.clear, size: 18),
                            splashRadius: 18,
                            tooltip: "Clear location",
                            onPressed: () =>
                                controller.locationController.clear(),
                          )
                        : null,
                  );
                },
              ),
              buildTextField(
                controller.remarkController,
                "Remark",
                IconlyLight.edit,
                labelled: true,
                maxLines: 2,
              ),

              const SizedBox(height: 8),
              sectionTitle("Offer Media (Optional)"),
              const SizedBox(height: 16),
              _offerImagesPicker(),
              mediaPicker(
                label: "Offer Video",
                fileName: controller.fileName(
                  controller.selectedVideoPath.value,
                ),
                icon: IconlyLight.video,
                onPick: controller.pickOfferVideo,
                onClear: () => controller.selectedVideoPath.value = null,
              ),

              const SizedBox(height: 24),
              sectionTitle("Offer Details"),
              const SizedBox(height: 16),
              buildTextField(
                controller.descController,
                "Detailed Description",
                IconlyLight.document,
                labelled: true,
                minLines: 3,
                maxLines: 3,
                keyboardType: TextInputType.multiline,
              ),
              const SizedBox(height: 32),
              Container(
                width: double.infinity,
                height: 54,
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
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE65100).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: controller.isSaving.value
                      ? null
                      : controller.createProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: controller.isSaving.value
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "CREATE OFFER",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                letterSpacing: 0.5,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      );
    }),
    );
  }

  /// Offer images: multi-select from the gallery, up to 10, each removable.
  Widget _offerImagesPicker() {
    final paths = controller.selectedImagePaths;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 10),
        decoration: BoxDecoration(
          color: Get.theme.cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(IconlyLight.image, color: primaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    paths.isEmpty
                        ? "Offer Images (up to $maxOfferImages)"
                        : "${paths.length} of $maxOfferImages images selected",
                  ),
                ),
                TextButton(
                  onPressed: paths.length >= maxOfferImages ? null : controller.pickOfferImage,
                  child: Text(paths.isEmpty ? "Choose" : "Add more"),
                ),
              ],
            ),
            if (paths.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final path in paths)
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            File(path),
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 64,
                              height: 64,
                              color: Get.isDarkMode ? const Color(0xFF1E293B) : Colors.black12,
                              child: const Icon(Icons.image_outlined),
                            ),
                          ),
                        ),
                        Positioned(
                          top: -8,
                          right: -8,
                          child: IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: "Remove",
                            onPressed: () => controller.removeOfferImage(path),
                            icon: const CircleAvatar(
                              radius: 10,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.close, size: 12, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _dateField(
    BuildContext context,
    String label,
    DateTime? value,
    ValueChanged<DateTime> onPicked,
  ) {
    return pickerBox(
      label,
      value == null
          ? ''
          : SellerUi.date(value.toIso8601String().substring(0, 10)),
      () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? now,
          firstDate: DateTime(now.year, now.month, now.day),
          lastDate: now.add(const Duration(days: 365)),
        );
        if (picked != null) onPicked(picked);
      },
    );
  }

  Widget _expiryField(
    BuildContext context,
    SellerProductController controller,
  ) {
    return expiryPicker(
      context: context,
      value: controller.dealExpiry.value,
      defaultDay: DateTime.now().add(const Duration(days: 3)),
      helper: 'Auto-filled from your loading details. You can edit this anytime.',
      onChanged: controller.setDealExpiry,
    );
  }


  Widget _unitChips(SellerProductController controller, {required bool rate}) {
    UnitEquivalentChips chips(List<String> units) => UnitEquivalentChips(
          text: rate ? controller.amountController : controller.quantityController,
          unit: () => rate ? controller.amountUnit.value : controller.quantityUnit.value,
          rate: rate,
          units: units,
          onUnit: (unit) => rate ? controller.setRateUnit(unit) : controller.setQuantityUnit(unit),
          // Offer numbers are whole numbers.
          allow: SellerProductController.isWholeNumber,
        );
    // Quantity chips read no observable, so they are not wrapped in Obx (GetX refuses an Obx without one).
    if (!rate) return chips(const ['qtl', 'ton', 'kg']);
    // A price can only be shown in the units the quantity unit allows; rebuilt when either unit changes.
    return Obx(() {
      controller.amountUnit.value;
      return chips(PriceUnitRules.allowed(controller.quantityUnit.value));
    });
  }

  static const int _clearValue = -2;

  /// First row of a dropdown that has a choice: takes the choice back.
  DropdownMenuItem<int> _clearChoice() => const DropdownMenuItem(
        value: _clearValue,
        child: Text('Clear selection', style: TextStyle(color: Colors.grey)),
      );

  Widget _createNewLabel(String what) => Text(
        '+ Create New $what',
        style: const TextStyle(color: primaryColor, fontWeight: FontWeight.w700),
      );

  /// Category -> Subcategory -> Product Quality, one step at a time. A category without children skips the
  /// next step (a new one can still be added, except a Product Quality); a changed step clears the ones under it.
  Widget _categoryCascade(BuildContext context, SellerProductController controller) {
    final steps = <Widget>[];
    int? parentId;
    for (var level = 0;; level++) {
      final options = controller.childrenFor(parentId);
      final label = SellerProductController.stepLabel(level);
      final canCreate = level != 2; // no new Product Quality from this form
      if (level > 0 && options.isEmpty) {
        if (canCreate) {
          steps.add(Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: Key('offer-create-step-$level'),
              // All three steps chosen: nothing deeper, so this makes a new product category (top level).
              onPressed: () => _createCategoryStep(context, controller, level >= 3 ? 0 : level),
              icon: const Icon(Icons.add, size: 18),
              label: Text(level >= 3 ? 'Create New Product Category' : 'Create New $label'),
            ),
          ));
        }
        break;
      }
      final selected = level < controller.categoryPath.length ? controller.categoryPath[level] : null;
      steps.add(KeyedSubtree(
        key: Key('offer-category-step-$level'),
        child: buildDropdown<int>(
          hint: level == 0 ? 'Select $label *' : 'Select $label',
          label: level == 0 ? '$label *' : label,
          value: options.any((node) => node.id == selected) ? selected : null,
          items: [
            if (options.any((node) => node.id == selected)) _clearChoice(),
            ...options.map((node) => DropdownMenuItem(value: node.id, child: Text(node.displayName))),
            if (canCreate) DropdownMenuItem(value: -1, child: _createNewLabel(label)),
          ],
          onChanged: (id) {
            if (id == -1) {
              _createCategoryStep(context, controller, level);
            } else {
              // Clearing a step also clears the ones under it, and the brand.
              controller.pickCategoryStep(level, id == _clearValue ? null : id);
            }
          },
          icon: IconlyLight.category,
        ),
      ));
      steps.add(const SizedBox(height: 16));
      if (selected == null || !options.any((node) => node.id == selected)) break;
      parentId = selected;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: steps);
  }

  /// "+ Create New ...": the Category Master's full Add Category form, under the category chosen above.
  void _createCategoryStep(BuildContext context, SellerProductController controller, int level) {
    final parentId = controller.stepParent(level);
    final before = controller.childrenFor(parentId).map((node) => node.id).toSet();
    const SellerCategoryView().showAddForm(
      context,
      parentId: parentId,
      parentLabel: parentId == null
          ? null
          : controller.categoryLabel(
              controller.childrenFor(controller.stepParent(level - 1)).firstWhere((node) => node.id == parentId)),
      approvedAtOnce: controller.approvesCategoriesAtOnce.value,
      onSaved: () => controller.pickNewCategory(level, before),
    );
  }

  /// A small "create new ..." popup: one name field; the error stays in the popup until it works. [save] gives
  /// the message shown once the popup has closed.
  void _quickCreate({
    required String title,
    required String label,
    required String note,
    required Future<String?> Function(String name) save,
  }) {
    final name = TextEditingController();
    var busy = false;
    String? error;
    Get.dialog(
      StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          key: const Key('offer-quick-create'),
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('offer-quick-name'),
                controller: name,
                autofocus: true,
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: label,
                  counterText: '',
                  border: const OutlineInputBorder(),
                  errorText: error,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                note,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(dialogContext).textTheme.bodySmall?.color,
                ),
              ),
            ],
          ),
          actions: [
            DialogActionPair(
              cancel: OutlinedButton(
                onPressed: busy ? null : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              primary: FilledButton(
              key: const Key('offer-quick-save'),
              onPressed: busy
                  ? null
                  : () async {
                      if (name.text.trim().isEmpty) {
                        setState(() => error = 'Please enter a name.');
                        return;
                      }
                      setState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        final message = await save(name.text.trim());
                        // Close this popup itself: Get.back() would only close a message that is on screen
                        // (GetX closes an open snackbar first), and the popup kept spinning after the save.
                        if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                        if (message != null && message.isNotEmpty) {
                          AppSnackbar.snackbar('Saved', message, snackPosition: SnackPosition.BOTTOM);
                        }
                      } catch (e) {
                        setState(() {
                          busy = false;
                          error = ApiClient.userFriendlyErrorMessage(e.toString().replaceFirst('Exception: ', ''));
                        });
                      }
                    },
                child: busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Create'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The seller has no approved category: an offer cannot be made yet.
  Widget _noCategoryCard(BuildContext context, SellerProductController controller) {
    const color = Color(0xFFE65100);
    return Container(
      key: const Key('no-category-card'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.category_outlined, color: color),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "You don't have a category yet",
                  style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Every offer needs a category. Create one first; it can carry offers once the admin approves it.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('no-category-create'),
              style: FilledButton.styleFrom(backgroundColor: color),
              onPressed: () async {
                await Get.toNamed(AppRoutes.sellerCategory);
                await controller.fetchSupportData(); // back with a category? it shows in the list
              },
              icon: const Icon(Icons.add),
              label: const Text('Create Category'),
            ),
          ),
        ],
      ),
    );
  }
}
