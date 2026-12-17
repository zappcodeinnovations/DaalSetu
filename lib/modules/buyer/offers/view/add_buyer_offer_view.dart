import 'package:daalsetu/utils/price_unit_rules.dart';
import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconly/iconly.dart';
import '../../../../services/buyer_services.dart';
import '../../../../services/category_services.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../category/view/category_page.dart';
import '../../../seller/products/view/offer_form_style.dart';
import '../controller/buyer_offers_controller.dart';
import '../../dashboard/controller/buyer_dashboard_controller.dart';
import '../../../../services/realtime_notification_service.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/unit_equivalent_chips.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'requirement_form_parts.dart';

/// Post Requirement, laid out like the seller's Create Offer (same section titles, fields, date tiles and button)
/// and with the same fields as the web form: the buyer's approved categories as City -> Category -> Subcategory
/// steps (the mapped brands come with them), target price, quantity, the delivery period (from - to), validity
/// and target branches. No bags, packing or remark. A buyer without an approved category gets no form: the page
/// says so first, with a button to the category page.
class AddBuyerOfferScreen extends StatefulWidget {
  const AddBuyerOfferScreen({super.key, this.initialCategoryIds = const []});

  /// Categories chosen before opening (e.g. on the category page).
  final List<int> initialCategoryIds;

  @override
  State<AddBuyerOfferScreen> createState() => _AddBuyerOfferScreenState();
}

class _AddBuyerOfferScreenState extends State<AddBuyerOfferScreen> with OfferFormStyle<AddBuyerOfferScreen> {
  final descriptionController = TextEditingController();
  final quantityController = TextEditingController();
  final amountController = TextEditingController();

  String selectedUnit = "qtl";
  String selectedAmountUnit = "qtl";
  int selectedValidityDays = 7;
  DateTime? deliveryFrom;
  DateTime? deliveryTo;

  Map<String, dynamic>? options;
  RequirementSelection selection = const RequirementSelection(categoryIds: [], brandIds: [], brandsReady: true);
  int optionsVersion = 0;
  List<Map<String, dynamic>> availableBranches = [];
  final Set<int> selectedBranchIds = {};
  bool isLoading = true;
  bool isPosting = false;

  /// Set when the form data could not be read (not the same as having no category).
  String? loadError;

  /// No approved category, but some are waiting for approval.
  bool awaitingApproval = false;

  static const _units = {'kg': 'Kg', 'qtl': 'Quintal', 'ton': 'Ton'};

  @override
  void initState() {
    super.initState();
    selection = RequirementSelection(categoryIds: widget.initialCategoryIds, brandIds: const [], brandsReady: true);
    _loadSupportData();
  }

  @override
  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> _loadSupportData() async {
    setState(() {
      isLoading = true;
      loadError = null;
    });
    Map<String, dynamic> loaded;
    var waiting = false;
    try {
      // The buyer's approved categories, their tree and the buyer's own branches (the same form options as the web).
      loaded = await BuyerServices.getRequirementFormOptions();
      if (approvedRequirementCategoryIds(loaded).isEmpty) {
        waiting = (await CategoryService.fetchBuyerCategoryData()).pendingIds.isNotEmpty;
      }
    } catch (e) {
      debugPrint("Requirement form options error: $e");
      if (!mounted) return;
      setState(() {
        isLoading = false;
        loadError = e.toString().replaceFirst('Exception: ', '');
      });
      // A form already on screen stays; its choices are not thrown away.
      if (options != null) AppSnackbar.showError(title: "Notice", message: loadError!);
      return;
    }
    if (!mounted) return;
    final branches = [
      for (final b in (loaded['branches'] is List ? loaded['branches'] as List : const []).whereType<Map>())
        {'id': b['id'], 'location_name': '${b['location_name'] ?? b['name'] ?? ''}'},
    ];
    setState(() {
      options = loaded;
      optionsVersion++;
      awaitingApproval = waiting;
      availableBranches = branches;
      selectedBranchIds
        ..clear()
        ..addAll([for (final b in branches) if (int.tryParse('${b['id']}') != null) int.parse('${b['id']}')]);
      isLoading = false;
    });
  }

  void _resetForm() {
    descriptionController.clear();
    quantityController.clear();
    amountController.clear();
    setState(() {
      selectedUnit = "qtl";
      selectedAmountUnit = "qtl";
      selectedValidityDays = 7;
      deliveryFrom = null;
      deliveryTo = null;
      selection = const RequirementSelection(categoryIds: [], brandIds: [], brandsReady: true);
    });
  }

  /// "Send Category for Approval": the category page; the approved categories are read again on return.
  Future<void> _openCategoryApproval() async {
    await Get.to(() => const CategoryPageView());
    if (mounted) await _loadSupportData();
  }

  Future<void> _submit() async {
    String? problem;
    final qtyNum = SellerProductController.parseDecimalInput(quantityController.text) ?? 0;
    final amountNum = SellerProductController.parseDecimalInput(amountController.text) ?? 0;
    if (selection.categoryIds.isEmpty) {
      problem = "Select at least one approved category.";
    } else if (!selection.brandsReady) {
      problem = "The brands of the selected categories are still loading.";
    } else if (amountNum <= 0) {
      problem = "Enter the target price.";
    } else if (qtyNum <= 0) {
      problem = "Enter the quantity.";
    } else if (deliveryFrom == null || deliveryTo == null) {
      problem = "Select the delivery period (from and to dates).";
    } else if (deliveryTo!.isBefore(deliveryFrom!)) {
      problem = "Delivery To cannot be earlier than Delivery From.";
    } else if (availableBranches.isNotEmpty && selectedBranchIds.isEmpty) {
      problem = "Select at least one target branch.";
    }
    if (problem != null) {
      AppSnackbar.showWarning(title: "Required Fields Missing", message: problem);
      return;
    }

    try {
      setState(() => isPosting = true);
      final body = <String, dynamic>{
        "description": descriptionController.text.trim(),
        "category_ids": selection.categoryIds,
        "brand_ids": selection.brandIds,
        "required_quantity": qtyNum.toString(),
        "quantity_unit": selectedUnit,
        "target_price": amountNum.toString(),
        "price_unit": selectedAmountUnit,
        "amount_unit": selectedAmountUnit,
        "delivery_from": DeliveryPeriodPicker.apiDate(deliveryFrom!),
        "delivery_to": DeliveryPeriodPicker.apiDate(deliveryTo!),
        "expiry_days": selectedValidityDays.toString(),
        "target_branches": selectedBranchIds.toList(),
      };

      await BuyerServices.createOffer(body);

      // Refresh offers controllers and dashboard
      try {
        if (Get.isRegistered<BuyerOffersController>(tag: 'requirements')) {
          Get.find<BuyerOffersController>(tag: 'requirements').fetchOffers();
        }
        if (Get.isRegistered<BuyerOffersController>(tag: 'all')) {
          Get.find<BuyerOffersController>(tag: 'all').fetchOffers();
        }
        if (Get.isRegistered<BuyerDashboardController>()) {
          Get.find<BuyerDashboardController>().fetchDashboardData();
        }
        if (Get.isRegistered<RealtimeNotificationService>()) {
          RealtimeNotificationService.to.refreshNow();
        }
      } catch (_) {}

      Get.back(result: true);
      AppSnackbar.showSuccess(
        title: "Success",
        message: "Requirement posted successfully",
      );
    } catch (e) {
      AppSnackbar.showError(
        title: "Notice",
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => isPosting = false);
    }
  }

  /// MoM point 7: changing a unit converts the number (Rs 4,000 / QTL -> Rs 40,000 / TON; 10 TON -> 100 QTL).
  void _setPriceUnit(String? unit) {
    // The price unit can never be bigger than the quantity unit.
    if (unit == null || !PriceUnitRules.isAllowed(unit, selectedUnit)) return;
    setState(() {
      final price = SellerProductController.parseDecimalInput(amountController.text);
      if (price != null && price > 0 && unit != selectedAmountUnit) {
        amountController.text = _trimNumber(
            price * SellerProductController.unitKg[unit]! / SellerProductController.unitKg[selectedAmountUnit]!, 2);
      }
      selectedAmountUnit = unit;
    });
  }

  void _setQuantityUnit(String? unit) {
    if (unit == null) return;
    setState(() {
      final qty = SellerProductController.parseDecimalInput(quantityController.text);
      if (qty != null && qty > 0 && unit != selectedUnit) {
        quantityController.text =
            _trimNumber(qty * SellerProductController.unitKg[selectedUnit]! / SellerProductController.unitKg[unit]!, 3);
      }
      selectedUnit = unit;
      if (!PriceUnitRules.isAllowed(selectedAmountUnit, selectedUnit)) {
        // The price unit is no longer allowed: reset it to the quantity unit and convert the price.
        final fallback = PriceUnitRules.fallback(selectedUnit);
        final converted = PriceUnitRules.convertedText(amountController.text, selectedAmountUnit, fallback);
        if (converted == null) {
          amountController.clear();
        } else {
          amountController.text = converted;
        }
        selectedAmountUnit = fallback;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const primaryColor = AppTheme.secondaryOrange;
    final hasApproved = options != null && approvedRequirementCategoryIds(options!).isNotEmpty;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: "Post Requirement".tr,
        subtitle: "Quantity, price & delivery".tr,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        trailing: IconButton(
          key: const Key('requirement-reset'),
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          tooltip: "Reset Form",
          onPressed: () {
            _resetForm();
            _loadSupportData();
          },
        ),
      ),
      body: options == null
          ? (isLoading
              ? const Center(child: CircularProgressIndicator(color: primaryColor))
              : _message(
                  key: const Key('requirement-load-error'),
                  icon: Icons.cloud_off_rounded,
                  title: "Could not load the form",
                  text: loadError ?? '',
                  buttonKey: const Key('requirement-retry'),
                  buttonIcon: Icons.refresh_rounded,
                  buttonLabel: "Try Again",
                  onPressed: _loadSupportData,
                ))
          : !hasApproved
          ? _message(
              key: const Key('no-approved-categories'),
              icon: awaitingApproval ? Icons.hourglass_top_rounded : Icons.category_outlined,
              title: awaitingApproval ? "Your categories are waiting for approval" : "You don't have any category",
              text: awaitingApproval
                  ? "You can post a requirement once a category is approved."
                  : "Select a category first and send it for approval.",
              buttonKey: const Key('send-category-for-approval'),
              buttonIcon: awaitingApproval ? Icons.category_outlined : Icons.arrow_forward_rounded,
              buttonLabel: awaitingApproval ? "View Categories" : "Select Category",
              onPressed: _openCategoryApproval,
            )
          : RefreshIndicator(
              color: primaryColor,
              onRefresh: _loadSupportData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionTitle("Category & Brand".tr),
                    const SizedBox(height: 16),
                    RequirementCategorySection(
                      key: ValueKey('requirement-categories-$optionsVersion'),
                      options: options ?? const {},
                      initialCategoryIds: selection.categoryIds,
                      onChanged: (value) => setState(() => selection = value),
                      onRequestApproval: _openCategoryApproval,
                    ),

                    const SizedBox(height: 24),
                    sectionTitle("Quantity & Price".tr),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: KeyedSubtree(
                            key: const Key('requirement-quantity-field'),
                            child: buildTextField(
                              quantityController,
                              "Quantity *",
                              Icons.inventory_2_outlined,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: buildDropdown<String>(
                              hint: "Quantity Unit",
                              value: selectedUnit,
                              items: [
                                for (final unit in _units.entries)
                                  DropdownMenuItem(value: unit.key, child: Text(unit.value)),
                              ],
                              onChanged: _setQuantityUnit,
                              icon: Icons.scale_outlined,
                            ),
                          ),
                        ),
                      ],
                    ),
                    UnitEquivalentChips(
                      text: quantityController,
                      unit: () => selectedUnit,
                      rate: false,
                      onUnit: _setQuantityUnit,
                      allow: (value) => _fits(value, 3),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: KeyedSubtree(
                            key: const Key('requirement-price-field'),
                            child: buildTextField(
                              amountController,
                              "Target Price *",
                              Icons.currency_rupee,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: buildDropdown<String>(
                              hint: "Per",
                              value: selectedAmountUnit,
                              items: [
                                for (final unit in _units.entries)
                                  if (PriceUnitRules.isAllowed(unit.key, selectedUnit))
                                    DropdownMenuItem(value: unit.key, child: Text('per ${unit.value}')),
                              ],
                              onChanged: _setPriceUnit,
                              icon: Icons.scale_outlined,
                            ),
                          ),
                        ),
                      ],
                    ),
                    // The total, then the price in the other units, right under the price (as on Create Offer).
                    AnimatedBuilder(
                      animation: Listenable.merge([amountController, quantityController]),
                      builder: (context, _) {
                        final summary = SellerProductController.priceSummary(
                          rateText: amountController.text,
                          rateUnit: selectedAmountUnit,
                          quantityText: quantityController.text,
                          quantityUnit: selectedUnit,
                        );
                        if (summary.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              summary,
                              key: const Key('requirement-price-summary'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFE65100),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    UnitEquivalentChips(
                      text: amountController,
                      unit: () => selectedAmountUnit,
                      rate: true,
                      units: PriceUnitRules.allowed(selectedUnit),
                      onUnit: _setPriceUnit,
                      allow: (value) => _fits(value, 2),
                    ),
                    const SizedBox(height: 16),
                    sectionTitle("Delivery & Validity".tr),
                    const SizedBox(height: 16),
                    DeliveryPeriodPicker(
                      key: const Key('requirement-delivery-period'),
                      from: deliveryFrom,
                      to: deliveryTo,
                      onChanged: (from, to) => setState(() {
                        deliveryFrom = from;
                        deliveryTo = to;
                      }),
                    ),
                    const SizedBox(height: 16),
                    KeyedSubtree(
                      key: const Key('requirement-validity'),
                      child: buildDropdown<int>(
                        hint: "Validity",
                        value: selectedValidityDays,
                        items: [
                          for (final days in const [1, 3, 7, 14, 30])
                            DropdownMenuItem(value: days, child: Text('${'Valid for'.tr} $days ${'days'.tr}')),
                        ],
                        onChanged: (value) => setState(() => selectedValidityDays = value ?? 7),
                        icon: Icons.schedule,
                      ),
                    ),

                    const SizedBox(height: 24),
                    sectionTitle("Target Branches".tr),
                    const SizedBox(height: 12),
                    if (availableBranches.isEmpty)
                      Text(
                        "Your branches decide which sellers see this requirement.",
                        style: TextStyle(fontSize: 13, color: theme.disabledColor),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: availableBranches.map((b) {
                          final id = int.tryParse(b['id'].toString()) ?? 0;
                          final selected = selectedBranchIds.contains(id);
                          // Same chips as Create Offer's "Visible in Branches".
                          final isDarkTheme = theme.brightness == Brightness.dark;
                          final selectedText = isDarkTheme ? Colors.white : const Color(0xFF172033);
                          return FilterChip(
                            key: Key('requirement-branch-$id'),
                            label: Text('${b['location_name'] ?? 'Branch $id'}'),
                            selected: selected,
                            selectedColor:
                                isDarkTheme ? const Color(0xFFE65100) : offerFormPrimary.withValues(alpha: 0.35),
                            checkmarkColor: selectedText,
                            labelStyle: TextStyle(
                              color: selected ? selectedText : theme.colorScheme.onSurface,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                            side: BorderSide(color: selected ? offerFormPrimary : theme.colorScheme.outlineVariant),
                            onSelected: (on) => setState(() => on ? selectedBranchIds.add(id) : selectedBranchIds.remove(id)),
                          );
                        }).toList(),
                      ),

                    const SizedBox(height: 24),
                    sectionTitle("Requirement Details".tr),
                    const SizedBox(height: 16),
                    buildTextField(
                      descriptionController,
                      "Detailed Description (optional)".tr,
                      IconlyLight.document,
                      minLines: 3,
                      maxLines: 3,
                      keyboardType: TextInputType.multiline,
                    ),
                    const SizedBox(height: 32),
                    _postButton(enabled: !isPosting),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }

  /// A page-filling message with its one action.
  Widget _message({
    required Key key,
    required IconData icon,
    required String title,
    required String text,
    required Key buttonKey,
    required IconData buttonIcon,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    final theme = Theme.of(context);
    const color = Color(0xFFE65100);
    return Center(
      key: key,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: color),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (text.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: buttonKey,
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: onPressed,
                icon: Icon(buttonIcon),
                label: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The orange gradient button of Create Offer.
  Widget _postButton({required bool enabled}) {
    return Opacity(
      opacity: enabled || isPosting ? 1 : 0.5,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFE65100), Color(0xFFF57C00), Color(0xFFFFA000)],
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
          key: const Key('post-requirement-button'),
          onPressed: enabled ? _submit : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0,
          ),
          child: isPosting
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "POST REQUIREMENT".tr,
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.5),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                  ],
                ),
        ),
      ),
    );
  }

  /// The number can be written with this many decimals without becoming a different one.
  static bool _fits(double value, int places) =>
      (double.parse(value.toStringAsFixed(places)) - value).abs() < 1e-9;

  static String _trimNumber(double value, int places) {
    var text = value.toStringAsFixed(places);
    if (text.contains('.')) text = text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    return text;
  }
}
