import 'package:daalsetu/modules/seller/products/offer_date_defaults.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_actions.dart';
import 'package:daalsetu/modules/products/controller/product_controller.dart';
import 'package:daalsetu/modules/products/model/offer_option_model.dart';
import 'package:daalsetu/modules/products/model/product_model.dart';
import 'package:daalsetu/services/product_services.dart';
import 'package:daalsetu/services/seller_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconly/iconly.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/app_date.dart';
import 'package:daalsetu/utils/price_unit_rules.dart';

/// Admin "Edit Offer": same fields as the web edit form (category, brand, price unit,
/// loading dates, deal expiry, remark, active). Stock is changed from "Update Stock".
class EditProductScreen extends StatefulWidget {
  const EditProductScreen({super.key, required this.product});

  final ProductModel product;

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  static const _units = {'qtl': 'Quintal', 'kg': 'KG', 'ton': 'Ton'};

  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _amount = TextEditingController();
  final _location = TextEditingController();
  final _remark = TextEditingController();
  final _categoriesFuture = loadCategoryOptions();

  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  String? _categoryId;
  String? _brandId;
  String _amountUnit = 'qtl';
  // The price unit can never be bigger than the offer's stock unit (sent by the server).
  List<String> _allowedUnits = const ['ton', 'qtl', 'kg'];
  bool _isActive = true;
  DateTime? _loadingFrom;
  DateTime? _loadingTo;
  DateTime? _deliveryFrom;
  DateTime? _deliveryTo;
  DateTime? _dealExpiry;
  Future<List<OfferOption>>? _brandsFuture;

  @override
  void initState() {
    super.initState();
    _amount.addListener(() { if (mounted) setState(() {}); });   // keeps the price preview current
    _load();
  }

  @override
  void dispose() {
    for (final c in [_description, _amount, _location, _remark]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final offer = await SellerServices.getOfferDetail(widget.product.id);
      _description.text = (offer['description'] ?? '').toString();
      _amount.text = (offer['amount'] ?? '').toString();
      _location.text = (offer['loading_location'] ?? '').toString();
      _remark.text = (offer['remark'] ?? '').toString();
      final unit = (offer['amount_unit'] ?? 'qtl').toString().toLowerCase();
      _amountUnit = _units.containsKey(unit) ? unit : 'qtl';
      final allowed = (offer['allowed_price_units'] is List)
          ? (offer['allowed_price_units'] as List).map((e) => e.toString()).toList()
          : <String>[];
      if (allowed.isNotEmpty) {
        _allowedUnits = allowed;
        if (!allowed.contains(_amountUnit)) {
          // An older offer whose price unit is bigger than its stock unit: reset to the largest allowed one.
          final converted = PriceUnitRules.convertedText(_amount.text, _amountUnit, allowed.first);
          if (converted == null || converted.contains('.')) {
            _amount.clear();
          } else {
            _amount.text = converted;
          }
          _amountUnit = allowed.first;
        }
      }
      _categoryId = _idOf(offer['category_id'] ?? offer['category']);
      _brandId = _idOf(offer['brand_id'] ?? offer['brand']);
      _isActive = offer['is_active'] != false;
      _loadingFrom = DateTime.tryParse((offer['loading_from'] ?? '').toString());
      _loadingTo = DateTime.tryParse((offer['loading_to'] ?? '').toString());
      _deliveryFrom = DeliveryPeriodPicker.parseUpcoming(offer['delivery_from']?.toString());
      _deliveryTo = DeliveryPeriodPicker.parseUpcoming(offer['delivery_to']?.toString()) ?? _deliveryFrom;
      _dealExpiry = DateTime.tryParse((offer['deal_expiry_datetime'] ?? '').toString())?.toLocal();
      if (_categoryId != null) _brandsFuture = ProductService.getCategoryBrands(int.parse(_categoryId!));
    } catch (e) {
      _loadError = e.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _loading = false);
  }

  String? _idOf(Object? value) {
    if (value is Map) value = value['id'];
    final text = (value ?? '').toString();
    return text.isEmpty || text == 'null' ? null : text;
  }

  String _ymd(DateTime d) => "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String _show(DateTime? d, {bool time = false}) {
    if (d == null) return '';
    return time ? AppDate.dateTime(d.toIso8601String()) : AppDate.fromDateTime(d);
  }

  Future<DateTime?> _pickDate(DateTime? current) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dealExpiry != null && _dealExpiry!.isAfter(now)
          ? _dealExpiry!
          : now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: OfferDateDefaults.expiryStart(_dealExpiry, date),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );
    if (time == null) return;
    final selectedExpiry = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!selectedExpiry.isAfter(DateTime.now())) {
      _error('Deal expiry time must be in the future.'.tr);
      return;
    }
    setState(() => _dealExpiry = selectedExpiry);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_loadingFrom == null) {
      _error('Loading from date is required.'.tr);
      return;
    }
    if (_loadingTo != null && _loadingTo!.isBefore(_loadingFrom!)) {
      _error('Loading to cannot be before loading from.'.tr);
      return;
    }
    if (_dealExpiry == null || !_dealExpiry!.isAfter(DateTime.now())) {
      _error('Deal expiry time must be in the future.'.tr);
      return;
    }
    setState(() => _saving = true);
    final body = <String, dynamic>{
      'description': _description.text.trim(),
      'category_id': int.tryParse(_categoryId ?? ''),
      'brand_id': int.tryParse(_brandId ?? ''),
      'amount': _amount.text.trim(),
      'amount_unit': _amountUnit,
      'loading_from': _ymd(_loadingFrom!),
      'loading_to': _ymd(_loadingTo ?? _loadingFrom!),
      if (_deliveryFrom != null) 'delivery_from': _ymd(_deliveryFrom!),
      if (_deliveryFrom != null) 'delivery_to': _ymd(_deliveryTo ?? _deliveryFrom!),
      'loading_location': _location.text.trim(),
      'remark': _remark.text.trim(),
      'is_active': _isActive,
      if (_dealExpiry != null)
        'deal_expiry_datetime':
            "${_ymd(_dealExpiry!)}T${_dealExpiry!.hour.toString().padLeft(2, '0')}:${_dealExpiry!.minute.toString().padLeft(2, '0')}",
    };
    try {
      final result = await SellerServices.updateOffer(widget.product.id, body);
      if (Get.isRegistered<ProductController>()) await Get.find<ProductController>().fetchProducts();
      AppSnackbar.snackbar('Offer updated', (result['message'] ?? 'The offer was updated.').toString(),
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.green.shade700, colorText: Colors.white);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      _error(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _error(String message) => AppSnackbar.snackbar('Update failed', message,
      snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red.shade700, colorText: Colors.white);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(leading: const AppBarLeading(), leadingWidth: AppBarLeading.widthFor(context), title: Text('Edit Offer'.tr)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_loadError!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _loading = true;
                            _loadError = null;
                          });
                          _load();
                        },
                        child: Text('Retry'.tr),
                      ),
                    ]),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: Column(
                          children: [
                            _field(_description, 'Description'.tr, IconlyLight.document, maxLines: 3),
                            _categoryDropdown(),
                            _brandDropdown(),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 7,
                                  child: _field(
                                    _amount,
                                    'Price *'.tr,
                                    IconlyLight.wallet,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                                    validator: (value) {
                                      final amount = double.tryParse(value?.trim() ?? '');
                                      return amount == null || amount <= 0 ? 'Enter a valid price'.tr : null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 5,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: DropdownButtonFormField<String>(
                                      key: ValueKey('per-${_allowedUnits.join()}-$_amountUnit'),
                                      initialValue: _amountUnit,
                                      isExpanded: true,
                                      decoration: InputDecoration(
                                        labelText: 'Per'.tr,
                                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                                      ),
                                      items: _units.entries
                                          .where((e) => _allowedUnits.contains(e.key))
                                          .map((e) => DropdownMenuItem(
                                                value: e.key,
                                                child: Text(e.value.tr,),
                                              ))
                                          .toList(),
                                      onChanged: (value) => setState(() {
                                        final next = value ?? _amountUnit;
                                        final converted = PriceUnitRules.convertedText(_amount.text, _amountUnit, next);
                                        if (converted != null) _amount.text = converted;
                                        _amountUnit = next;
                                      }),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (PriceUnitRules.preview(_amount.text, _amountUnit, _allowedUnits.first).isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    PriceUnitRules.preview(_amount.text, _amountUnit, _allowedUnits.first),
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                            _dateTile('Loading from *'.tr, _show(_loadingFrom), () async {
                              final picked = await _pickDate(_loadingFrom);
                              if (picked != null) setState(() => _loadingFrom = picked);
                            }),
                            _dateTile('Loading to'.tr, _show(_loadingTo), () async {
                              final picked = await _pickDate(_loadingTo ?? _loadingFrom);
                              if (picked != null) setState(() => _loadingTo = picked);
                            }),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: DeliveryPeriodPicker(
                                label: 'Delivery Period'.tr,
                                from: _deliveryFrom,
                                to: _deliveryTo,
                                onChanged: (from, to) => setState(() {
                                  _deliveryFrom = from;
                                  _deliveryTo = to;
                                }),
                              ),
                            ),
                            _field(_location, 'Enter Loading Location'.tr, IconlyLight.location),
                            _dateTile('Deal expiry'.tr, _show(_dealExpiry, time: true), _pickExpiry),
                            _field(_remark, 'Add Remark'.tr, IconlyLight.paper, maxLines: 2),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text('Offer active'.tr),
                              subtitle: Text('Buyers can see active offers'.tr),
                              value: _isActive,
                              onChanged: (value) => setState(() => _isActive = value),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.save_outlined),
                          label: Text(_saving ? 'Saving changes'.tr : 'Save changes'.tr),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _categoryDropdown() => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: FutureBuilder<List<AdminOption>>(
          future: _categoriesFuture,
          builder: (context, snapshot) {
            final options = snapshot.data ?? const <AdminOption>[];
            return DropdownButtonFormField<String>(
              initialValue: options.any((o) => o.value == _categoryId) ? _categoryId : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Category *'.tr,
                prefixIcon: const Icon(IconlyLight.category),
                helperText: snapshot.connectionState == ConnectionState.done ? null : 'Loading categories'.tr,
              ),
              items: options
                  .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label,)))
                  .toList(),
              onChanged: (value) => setState(() {
                _categoryId = value;
                _brandId = null;
                _brandsFuture = value == null ? null : ProductService.getCategoryBrands(int.parse(value));
              }),
              validator: (value) => value == null ? 'Category is required'.tr : null,
            );
          },
        ),
      );

  Widget _brandDropdown() => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: FutureBuilder<List<OfferOption>>(
          // Keyed by category so the brand list reloads when the category changes.
          key: ValueKey(_categoryId),
          future: _brandsFuture,
          builder: (context, snapshot) {
            final brands = snapshot.data ?? const <OfferOption>[];
            return DropdownButtonFormField<String>(
              initialValue: brands.any((b) => '${b.id}' == _brandId) ? _brandId : '',
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Brand'.tr,
                prefixIcon: const Icon(Icons.sell_outlined),
                helperText: _categoryId != null && snapshot.connectionState != ConnectionState.done ? 'Loading brands'.tr : null,
              ),
              items: [
                DropdownMenuItem(value: '', child: Text('No brand'.tr)),
                ...brands.map((b) => DropdownMenuItem(value: '${b.id}', child: Text(b.name,))),
              ],
              onChanged: (value) => _brandId = (value ?? '').isEmpty ? null : value,
            );
          },
        ),
      );

  Widget _dateTile(String label, String value, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: const Icon(IconlyLight.calendar),
              suffixIcon: const Icon(Icons.edit_calendar_outlined),
            ),
            child: Text(value.isEmpty ? 'Select'.tr : value),
          ),
        ),
      );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLength: keyboardType == null ? null : 10,
        buildCounter:
            (_, {required currentLength, required isFocused, maxLength}) =>
                null,
        validator: validator,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          counterText: "",
          prefixIcon: Icon(icon),
          alignLabelWithHint: maxLines > 1,
        ),
      ),
    );
  }

}
