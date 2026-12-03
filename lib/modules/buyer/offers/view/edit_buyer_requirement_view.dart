import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../services/buyer_services.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../../widgets/app_shell.dart';
import '../../../../widgets/hero_header.dart';
import '../../../category/view/category_page.dart';
import '../../../seller/products/view/offer_form_style.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'requirement_form_parts.dart';

/// Edit Requirement, same fields as Post Requirement (and the web): description, the approved categories with
/// their brands, quantity, target price, the delivery period and a new validity. No bags, packing or remark.
/// Sections as on Post Requirement / Create Offer.
class EditBuyerRequirementView extends StatefulWidget {
  const EditBuyerRequirementView({super.key, required this.requirement});
  final Map<String, dynamic> requirement;

  @override
  State<EditBuyerRequirementView> createState() =>
      _EditBuyerRequirementViewState();
}

class _EditBuyerRequirementViewState extends State<EditBuyerRequirementView>
    with OfferFormStyle<EditBuyerRequirementView> {
  final _form = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{};
  bool _saving = false;
  int _validity = 7;
  static const _labels = {
    'description': 'Description',
    'required_quantity': 'Quantity',
    'target_price': 'Target price',
  };
  Map<String, dynamic>? _options;
  int _optionsVersion = 0;
  late RequirementSelection _selection;
  DateTime? _deliveryFrom;
  DateTime? _deliveryTo;

  static List<int> _ids(Object? raw) =>
      raw is List ? [for (final value in raw) if (int.tryParse('$value') != null) int.parse('$value')] : const [];

  @override
  void initState() {
    super.initState();
    for (final key in _labels.keys) {
      _controllers[key] = TextEditingController(
        text: widget.requirement[key]?.toString() ?? '',
      );
    }
    var categories = _ids(widget.requirement['category_ids']);
    if (categories.isEmpty && int.tryParse('${widget.requirement['category'] ?? ''}') != null) {
      categories = [int.parse('${widget.requirement['category']}')];
    }
    _selection = RequirementSelection(
      categoryIds: categories,
      brandIds: _ids(widget.requirement['brand_ids']),
      brandsReady: true,
    );
    _deliveryFrom = DateTime.tryParse('${widget.requirement['delivery_from'] ?? ''}');
    _deliveryTo = DateTime.tryParse('${widget.requirement['delivery_to'] ?? ''}');
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    Map<String, dynamic> loaded = {};
    try {
      loaded = await BuyerServices.getRequirementFormOptions();
    } catch (error) {
      debugPrint('Requirement form options error: $error');
    }
    if (mounted) {
      setState(() {
        _options = loaded;
        _optionsVersion++;
      });
    }
  }

  Future<void> _openCategoryApproval() async {
    await Get.to(() => const CategoryPageView());
    if (mounted) await _loadOptions();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    String? problem;
    if (_selection.categoryIds.isEmpty) {
      problem = 'Select at least one approved category.';
    } else if (!_selection.brandsReady) {
      problem = 'The brands of the selected categories are still loading.';
    } else if (_deliveryFrom == null || _deliveryTo == null) {
      problem = 'Select the delivery period (from and to dates).';
    } else if (_deliveryTo!.isBefore(_deliveryFrom!)) {
      problem = 'Delivery To cannot be earlier than Delivery From.';
    }
    if (problem != null) {
      AppSnackbar.showWarning(title: 'Required Fields Missing', message: problem);
      return;
    }
    setState(() => _saving = true);
    try {
      await BuyerServices.updateBuyerRequirement(widget.requirement['id'], {
        for (final entry in _controllers.entries)
          entry.key: entry.value.text.trim(),
        'category_ids': _selection.categoryIds,
        'brand_ids': _selection.brandIds,
        'delivery_from': DeliveryPeriodPicker.apiDate(_deliveryFrom!),
        'delivery_to': DeliveryPeriodPicker.apiDate(_deliveryTo!),
        'expiry_days': _validity,
      });
      if (!mounted) return;
      Get.back(result: true);
      AppSnackbar.showSuccess(message: 'Requirement updated successfully');
    } catch (error) {
      if (mounted) AppSnackbar.showError(message: error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const HeroHeader(
        leading: AppBarLeading(),
        title: 'Edit Requirement',
        subtitle: 'Update requirement specifications & validity',
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E293B).withValues(alpha: 0.5)
                    : const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFFFE0B2),
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: isDark ? const Color(0xFFFDBA74) : const Color(0xFFEA580C),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Quantity unit: ${widget.requirement['quantity_unit'] ?? 'qtl'} • Price per ${widget.requirement['price_unit'] ?? 'qtl'}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            sectionTitle('Requirement Details'),
            const SizedBox(height: 16),
            for (final entry in _labels.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  alignment: Alignment.topCenter,
                  child: TextFormField(
                    controller: _controllers[entry.key],
                    minLines: 1,
                    maxLines: entry.key == 'description' ? 5 : 1,
                    decoration: InputDecoration(
                      labelText: entry.value,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      filled: true,
                      fillColor: theme.cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          entry.key == 'description' ? 16 : 50,
                        ),
                        borderSide: BorderSide(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          entry.key == 'description' ? 16 : 50,
                        ),
                        borderSide: BorderSide(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          entry.key == 'description' ? 16 : 50,
                        ),
                        borderSide: const BorderSide(
                          color: Color(0xFFEA580C),
                          width: 1.5,
                        ),
                      ),
                    ),
                  enabled: !_saving,
                  keyboardType: const [
                    'required_quantity',
                    'target_price',
                  ].contains(entry.key)
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : TextInputType.text,
                  validator: (value) {
                    if (const [
                      'required_quantity',
                      'target_price',
                    ].contains(entry.key)) {
                      final number = num.tryParse(value ?? '');
                      if (number == null || !number.isFinite || number <= 0) {
                        return 'Enter a value greater than zero';
                      }
                    }
                    return null;
                  },
                  ),
                ),
              ),
            const SizedBox(height: 14),
            sectionTitle('Category & Brand'),
            const SizedBox(height: 16),
            if (_options == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              RequirementCategorySection(
                key: ValueKey('edit-requirement-categories-$_optionsVersion'),
                options: _options!,
                initialCategoryIds: _selection.categoryIds,
                initialBrandIds: _selection.brandIds,
                onChanged: (value) => setState(() => _selection = value),
                onRequestApproval: _openCategoryApproval,
              ),
            const SizedBox(height: 24),
            sectionTitle('Delivery & Validity'),
            const SizedBox(height: 16),
            DeliveryPeriodPicker(
              key: const Key('requirement-delivery-period'),
              from: _deliveryFrom,
              to: _deliveryTo,
              onChanged: (from, to) => setState(() {
                _deliveryFrom = from;
                _deliveryTo = to;
              }),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _validity,
              decoration: InputDecoration(
                labelText: 'Renew validity from today',
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                filled: true,
                fillColor: theme.cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(50),
                  borderSide: BorderSide(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(50),
                  borderSide: BorderSide(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(50),
                  borderSide: const BorderSide(
                    color: Color(0xFFEA580C),
                    width: 1.5,
                  ),
                ),
              ),
              items: [1, 3, 7, 14, 30]
                  .map(
                    (days) =>
                        DropdownMenuItem(value: days, child: Text('$days days')),
                  )
                  .toList(),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _validity = value ?? 7),
            ),
            const SizedBox(height: 24),
            Container(
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xFFEA580C), Color(0xFFF59E0B)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEA580C).withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _saving ? 'Saving...' : 'Save Changes',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
