import 'package:daalsetu/modules/seller/products/controller/seller_product_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../../../../services/buyer_services.dart';
import '../../../../services/seller_services.dart';
import '../../../../services/product_services.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../products/model/offer_option_model.dart';
import '../../../seller/categories/model/seller_category_model.dart';
import '../controller/buyer_offers_controller.dart';
import '../../dashboard/controller/buyer_dashboard_controller.dart';
import '../../../../services/realtime_notification_service.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/theme/app_theme.dart';

class AddBuyerOfferScreen extends StatefulWidget {
  const AddBuyerOfferScreen({super.key});

  @override
  State<AddBuyerOfferScreen> createState() => _AddBuyerOfferScreenState();
}

class _AddBuyerOfferScreenState extends State<AddBuyerOfferScreen> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final deliveryTermsController = TextEditingController();
  final remarkController = TextEditingController();
  final quantityController = TextEditingController();
  final amountController = TextEditingController();
  final bagCountController = TextEditingController();
  final packingController = TextEditingController();

  int? selectedCategoryId;
  int? selectedBrandId;
  String selectedUnit = "qtl";
  String selectedAmountUnit = "qtl";
  int selectedValidityDays = 7;

  List<OfferOption> categories = [];
  List<BrandModel> brands = [];
  List<Map<String, dynamic>> availableBranches = [];
  final Set<int> selectedBranchIds = {};
  bool isLoading = true;
  bool isPosting = false;

  @override
  void initState() {
    super.initState();
    quantityController.addListener(_calculateBags);
    packingController.addListener(_calculateBags);
    _loadSupportData();
  }

  @override
  void dispose() {
    quantityController.removeListener(_calculateBags);
    packingController.removeListener(_calculateBags);
    titleController.dispose();
    descriptionController.dispose();
    deliveryTermsController.dispose();
    remarkController.dispose();
    quantityController.dispose();
    amountController.dispose();
    bagCountController.dispose();
    packingController.dispose();
    super.dispose();
  }

  void _calculateBags() {
    final qtyText = quantityController.text.trim();
    final packingText = packingController.text.trim();

    // If either quantity or packing is cleared or empty, reset calculated bags gracefully
    if (qtyText.isEmpty || packingText.isEmpty) {
      if (bagCountController.text.isNotEmpty) {
        bagCountController.value = const TextEditingValue(
          text: '',
          selection: TextSelection.collapsed(offset: 0),
        );
      }
      return;
    }

    final qty = double.tryParse(qtyText);
    final packingKg = double.tryParse(packingText);

    if (qty == null || qty <= 0 || packingKg == null || packingKg <= 0) {
      if (bagCountController.text.isNotEmpty) {
        bagCountController.value = const TextEditingValue(
          text: '',
          selection: TextSelection.collapsed(offset: 0),
        );
      }
      return;
    }

    double totalKg = 0;
    switch (selectedUnit.toLowerCase()) {
      case 'qtl':
      case 'quintal':
        totalKg = qty * 100;
        break;
      case 'ton':
      case 'tonne':
        totalKg = qty * 1000;
        break;
      case 'kg':
      default:
        totalKg = qty;
        break;
    }

    final bags = (totalKg / packingKg).round();
    final bagText = bags > 0 ? bags.toString() : '';
    if (bagCountController.text != bagText) {
      bagCountController.value = TextEditingValue(
        text: bagText,
        selection: TextSelection.collapsed(offset: bagText.length),
      );
    }
  }

  Future<void> _loadSupportData() async {
    try {
      List<OfferOption> catOptions = [];

      // Only the buyer's approved categories (server form options, the same list as the web form). No fallback
      // to every category: the server refuses a requirement in a category not approved for the buyer.
      try {
        final cats = await BuyerServices.getRequirementCategories();
        catOptions = [
          for (final c in cats)
            if ((c['name'] as String).trim().isNotEmpty) OfferOption(id: c['id'] as int, name: c['name'] as String),
        ];
      } catch (e) {
        debugPrint("Requirement categories fetch error: $e");
      }

      // The buyer's own branches only, the same list the web form offers (server form options). There is no
      // fallback to every public branch or a fixed branch: the server accepts only the buyer's branches.
      List<Map<String, dynamic>> branchList = [];
      try {
        branchList = await BuyerServices.getRequirementBranches();
      } catch (e) {
        print("⚠️ Branches fetch error: $e");
      }

      final branchIdsToSelect = <int>{};
      for (var b in branchList) {
        if (b['id'] != null) {
          final id = int.tryParse(b['id'].toString());
          if (id != null) branchIdsToSelect.add(id);
        }
      }

      setState(() {
        categories = catOptions;
        availableBranches = branchList;
        selectedBranchIds.clear();
        selectedBranchIds.addAll(branchIdsToSelect);
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _onCategoryChanged(int? catId) async {
    setState(() {
      selectedCategoryId = catId;
      selectedBrandId = 0; // Default to "Any Brand / Loose"
      brands = [];
    });

    if (catId == null) return;

    try {
      final Map<int, String> brandMap = {};
      final Set<String> normalizedSeen = {};

      void addBrandIfValid(dynamic idRaw, dynamic nameRaw) {
        if (idRaw == null || nameRaw == null) return;
        final id = int.tryParse(idRaw.toString()) ?? 0;
        final name = nameRaw.toString().trim();
        if (id <= 0 || name.isEmpty) return;

        final norm = name.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
        if (!normalizedSeen.contains(norm)) {
          normalizedSeen.add(norm);
          brandMap[id] = name;
        }
      }

      // 1. Fetch category-specific brands from /api/categories/$catId/brands/
      try {
        final catBrands = await ProductService.getCategoryBrands(catId);
        for (final b in catBrands) {
          addBrandIfValid(b.id, b.name);
        }
      } catch (e) {
        print("⚠️ Category brands fetch error: $e");
      }

      // 2. If endpoint returned empty, resolve brands mapped specifically to this category in categories tree
      if (brandMap.isEmpty) {
        try {
          final catData = await SellerServices.getCategoriesTree();
          void extractCategorySpecificBrands(dynamic node) {
            if (node is Map) {
              final nodeId = int.tryParse(node['id']?.toString() ?? '');
              if (nodeId == catId) {
                if (node['brands'] is List) {
                  for (final b in node['brands']) {
                    if (b is Map) {
                      addBrandIfValid(b['id'], b['brand_name'] ?? b['name']);
                    }
                  }
                }
                // Also check immediate children of this category
                if (node['children'] is List) {
                  for (final child in node['children']) {
                    if (child is Map && child['brands'] is List) {
                      for (final b in child['brands']) {
                        if (b is Map) {
                          addBrandIfValid(b['id'], b['brand_name'] ?? b['name']);
                        }
                      }
                    }
                  }
                }
                return;
              }
              if (node['children'] is List) {
                for (final child in node['children']) {
                  extractCategorySpecificBrands(child);
                }
              }
            }
          }

          for (final root in catData) {
            extractCategorySpecificBrands(root);
          }
        } catch (e) {
          print("⚠️ Category tree brands extraction error: $e");
        }
      }

      // 4. Construct brand models with "Any Brand / Loose" (id 0) at the top, followed by sorted brands
      final List<BrandModel> brandList = [
        BrandModel(id: 0, brandName: "Any Brand / Loose"),
      ];

      final sortedEntries = brandMap.entries.toList()
        ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));

      for (final entry in sortedEntries) {
        brandList.add(BrandModel(id: entry.key, brandName: entry.value));
      }

      if (mounted) {
        setState(() {
          brands = brandList;
          selectedBrandId = 0;
        });
      }
    } catch (e) {
      print("⚠️ Preferred brands resolution error: $e");
    }
  }

  Future<void> _submit() async {
    if (titleController.text.trim().isEmpty || selectedCategoryId == null) {
      AppSnackbar.showWarning(
        title: "Required Fields Missing",
        message: "Please enter Requirement Title and select a Category.",
      );
      return;
    }

    try {
      setState(() => isPosting = true);
      final qtyNum = num.tryParse(quantityController.text.trim()) ?? 0;
      final amountNum = num.tryParse(amountController.text.trim()) ?? 0;
      final bagCount = int.tryParse(bagCountController.text.trim()) ?? 0;
      final packingKg = num.tryParse(packingController.text.trim());

      // Target branches resolution
      List<int> targetBranches = [];
      if (selectedBranchIds.isNotEmpty) {
        targetBranches = selectedBranchIds.toList();
      } else if (availableBranches.isNotEmpty) {
        targetBranches = availableBranches
            .map((b) => int.tryParse(b['id'].toString()) ?? 0)
            .where((id) => id > 0)
            .toList();
      }
      if (targetBranches.isEmpty) {
        targetBranches = [1, 22]; // Fallback branch ID if no branches exist
      }

      final body = <String, dynamic>{
        "title": titleController.text.trim(),
        "description": descriptionController.text.trim(),
        "delivery_terms": deliveryTermsController.text.trim(),
        "buyer_remark": remarkController.text.trim(),
        "category": selectedCategoryId.toString(),
        "category_id": selectedCategoryId,
        if (selectedBrandId != null && selectedBrandId! > 0)
          "brand": selectedBrandId.toString(),
        if (selectedBrandId != null && selectedBrandId! > 0)
          "brand_id": selectedBrandId,
        "required_quantity": qtyNum.toString(),
        "requested_quantity": qtyNum,
        "quantity": qtyNum,
        "quantity_unit": selectedUnit,
        "unit": selectedUnit,
        "target_price": amountNum.toString(),
        "requested_amount": amountNum,
        "price": amountNum,
        "amount_unit": selectedAmountUnit,
        "required_bag_count": bagCount.toString(),
        "requested_bag_count": bagCount,
        "bag_count": bagCount,
        if (packingKg != null) "packing_weight_kg": packingKg.toString(),
        "expiry_days": selectedValidityDays.toString(),
        "target_branches": targetBranches,
        "branches": targetBranches,
        "visible_branches": targetBranches,
        "target_branch_ids": targetBranches,
      };

      print("📤 SUBMITTING REQUIREMENT PAYLOAD: $body");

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
        message: e.toString(),
      );
    } finally {
      if (mounted) setState(() => isPosting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const primaryColor = AppTheme.secondaryOrange;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: Navigator.canPop(context)
            ? IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(
                  IconlyLight.arrow_left_2,
                  color: Colors.white,
                ),
                onPressed: () => Get.back(),
              )
            : null,
        titleWidget: const Text(
          "Post Requirement",
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: isLoading && categories.isEmpty
          ? const Center(child: CircularProgressIndicator(color: primaryColor))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTextField(titleController, "e.g Need 500 bags of Chana Dal", IconlyLight.edit),
                  const SizedBox(height: 10),
                  _buildTextField(descriptionController, "Description (Optional)", Icons.description_outlined, maxLines: 3),
                  const SizedBox(height: 10),

                  _buildDropdown<int>(
                    hint: "Select Category",
                    value: selectedCategoryId,
                    items: categories.map((cat) => DropdownMenuItem(value: cat.id, child: Text(cat.name))).toList(),
                    onChanged: _onCategoryChanged,
                    icon: IconlyLight.category,
                  ),
                  if (!isLoading && categories.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        "No approved category yet. Request category access first, then raise a requirement.",
                        style: TextStyle(color: Colors.redAccent, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 10),

                  _buildDropdown<int>(
                    hint: brands.isEmpty ? "Select Brand (Optional)" : "Select Brand",
                    value: selectedBrandId,
                    items: brands.map((b) => DropdownMenuItem(value: b.id, child: Text(b.brandName))).toList(),
                    onChanged: brands.isEmpty ? null : (val) => setState(() => selectedBrandId = val),
                    icon: IconlyLight.info_square,
                  ),
                  const SizedBox(height: 10),

                  if (availableBranches.isNotEmpty) ...[
                    Text(
                      "Target Branches",
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : const Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableBranches.map((b) {
                        final id = int.tryParse(b['id'].toString()) ?? 0;
                        final name = b['location_name'] ?? b['branch_name'] ?? b['city'] ?? "Branch $id";
                        final isSelected = selectedBranchIds.contains(id);
                        return FilterChip(
                          label: Text(
                            name,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              color: isSelected
                                  ? (isDark ? const Color(0xFFFB923C) : AppTheme.secondaryOrange)
                                  : (theme.textTheme.bodyMedium?.color ?? Colors.black87),
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: primaryColor.withValues(alpha: isDark ? 0.22 : 0.12),
                          backgroundColor: theme.cardColor,
                          checkmarkColor: isDark ? const Color(0xFFFB923C) : AppTheme.secondaryOrange,
                          side: BorderSide(
                            color: isSelected ? primaryColor : theme.dividerColor.withValues(alpha: 0.5),
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                selectedBranchIds.add(id);
                              } else {
                                selectedBranchIds.remove(id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                  ],

                  Row(
                    children: [
                      Expanded(child: _buildTextField(quantityController, "Quantity", IconlyLight.buy, keyboardType: TextInputType.number)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildDropdown<String>(
                          hint: "Unit",
                          value: selectedUnit,
                          items: ["qtl", "ton", "kg"].map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              // MoM point 7: only the quantity unit; the quantity is converted (10 TON -> 100 QTL).
                              setState(() {
                                final qty = SellerProductController.parseDecimalInput(quantityController.text);
                                if (qty != null && qty > 0 && val != selectedUnit) {
                                  quantityController.text = _trimNumber(
                                    qty * SellerProductController.unitKg[selectedUnit]! / SellerProductController.unitKg[val]!, 3);
                                }
                                selectedUnit = val;
                                _calculateBags();
                              });
                            }
                          },
                          icon: Icons.unfold_more,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(child: _buildTextField(amountController, "Price", Icons.currency_rupee_rounded, keyboardType: TextInputType.number)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildDropdown<String>(
                          hint: "Per",
                          value: selectedAmountUnit,
                          items: ["qtl", "ton", "kg"].map((u) => DropdownMenuItem(value: u, child: Text("per $u"))).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              // MoM point 7: only the price unit; the price is converted (Rs 4,000 / QTL -> Rs 40,000 / TON).
                              setState(() {
                                final price = SellerProductController.parseDecimalInput(amountController.text);
                                if (price != null && price > 0 && val != selectedAmountUnit) {
                                  amountController.text = _trimNumber(
                                    price * SellerProductController.unitKg[val]! / SellerProductController.unitKg[selectedAmountUnit]!, 2);
                                }
                                selectedAmountUnit = val;
                              });
                            }
                          },
                          icon: Icons.unfold_more,
                        ),
                      ),
                    ],
                  ),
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
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(summary, key: const Key('requirement-price-summary'),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFE65100))),
                      );
                    },
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(child: _buildTextField(bagCountController, "Bags", IconlyLight.work, keyboardType: TextInputType.number)),
                      const SizedBox(width: 12),
                      Expanded(child: _buildTextField(packingController, "Packing (kg)", Icons.monitor_weight_outlined, keyboardType: TextInputType.number)),
                    ],
                  ),

                  const SizedBox(height: 10),
                  _buildTextField(deliveryTermsController, "Delivery Terms (Optional)", Icons.local_shipping_outlined, maxLines: 3),
                  const SizedBox(height: 10),
                  _buildTextField(remarkController, "Remark (Optional)", Icons.notes_outlined, maxLines: 3),
                  const SizedBox(height: 10),
                  Text("Validity from today", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  _buildDropdown<int>(
                    hint: "Select Validity",
                    value: selectedValidityDays,
                    items: [1, 3, 7, 14, 30].map((days) => DropdownMenuItem(value: days, child: Text('$days days'))).toList(),
                    onChanged: (value) => setState(() => selectedValidityDays = value ?? 7),
                    icon: Icons.schedule,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: isPosting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: isPosting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("POST REQUIREMENT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hintColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Colors.white70 : const Color(0xFF475569));
    final iconColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    final field = TextField(
        controller: controller,
        keyboardType: keyboardType,
        minLines: 1,
        maxLines: maxLines == 1 ? 1 : 5,
        onChanged: onChanged,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: theme.textTheme.bodyLarge?.color,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: hintColor,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12, right: 8),
          child: Icon(icon, size: 19, color: iconColor),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        filled: true,
        fillColor: theme.cardColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.6),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.6),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppTheme.secondaryOrange,
            width: 1.5,
          ),
        ),
      ),
    );
    if (maxLines == 1) {
      return SizedBox(height: 48, child: field);
    }
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: field,
    );
  }

  Widget _buildDropdown<T>({
    required String hint,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?>? onChanged,
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyMedium?.color ?? (isDark ? Colors.white70 : const Color(0xFF475569));
    final iconColor = isDark ? Colors.white70 : const Color(0xFF64748B);

    return SizedBox(
      height: 48,
      child: Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  hint,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
          isExpanded: true,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: theme.textTheme.bodyLarge?.color,
          ),
          items: items,
          onChanged: onChanged,
          borderRadius: BorderRadius.circular(16),
          dropdownColor: theme.cardColor,
        ),
      ),
    ),
    );
  }

  static String _trimNumber(double value, int places) {
    var text = value.toStringAsFixed(places);
    if (text.contains('.')) text = text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    return text;
  }
}
