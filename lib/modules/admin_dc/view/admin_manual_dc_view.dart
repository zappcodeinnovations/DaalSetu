import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/app_snackbar.dart';
import '../../../widgets/hero_header.dart';
import '../../../widgets/searchable_selection_sheet.dart';
import '../controller/admin_dc_list_controller.dart';
import '../service/admin_dc_service.dart';

/// Create Delivery Challan by hand, as on the web page: Parties, Items, Transport Details and Narration.
/// "Find Accepted Bid" opens the contract flow, where everything is filled from the accepted bid.
class AdminManualChallanView extends StatefulWidget {
  const AdminManualChallanView({super.key});

  @override
  State<AdminManualChallanView> createState() => _AdminManualChallanViewState();
}

class _Option {
  const _Option(this.id, this.label);
  final int id;
  final String label;
}

class _ItemRow {
  _Option? offer;
  String unit = 'kg';
  String commissionType = '';
  final bags = TextEditingController();
  final packing = TextEditingController();
  final quantity = TextEditingController();
  final rate = TextEditingController();
  final brokerage = TextEditingController();

  double get amount =>
      (double.tryParse(quantity.text.trim()) ?? 0) * (double.tryParse(rate.text.trim()) ?? 0);

  void dispose() {
    for (final field in [bags, packing, quantity, rate, brokerage]) {
      field.dispose();
    }
  }
}

class _AdminManualChallanViewState extends State<AdminManualChallanView> {
  static const _units = {'kg': 'KG', 'qtl': 'Quintal', 'ton': 'Ton'};
  static const _commissionTypes = {'': 'None', 'per_quantity': 'Per Qty', 'percentage': 'Percentage', 'fixed': 'Fixed'};

  bool _loading = true;
  bool _saving = false;
  String _error = '';
  List<_Option> _sellers = const [];
  List<_Option> _buyers = const [];
  List<_Option> _transporters = const [];
  List<_Option> _offers = const [];

  _Option? _seller;
  _Option? _buyer;
  _Option? _transporter;
  final List<_ItemRow> _items = [_ItemRow()];
  final _truck = TextEditingController();
  final _driverName = TextEditingController();
  final _driverMobile = TextEditingController();
  final _driverLicense = TextEditingController();
  final _freight = TextEditingController();
  final _loadingCharges = TextEditingController();
  final _otherExp = TextEditingController();
  final _lessAdvance = TextEditingController();
  final _narration = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    for (final field in [
      _truck, _driverName, _driverMobile, _driverLicense, _freight, _loadingCharges, _otherExp, _lessAdvance, _narration,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final data = await AdminDCService.getManualChallanOptions();
      List<_Option> people(String key) => (data[key] as List? ?? const [])
          .whereType<Map>()
          .map((row) => _Option(int.tryParse('${row['id']}') ?? 0, '${row['name'] ?? ''}'))
          .where((option) => option.id > 0)
          .toList();
      final offers = (data['products'] as List? ?? const [])
          .whereType<Map>()
          .map((row) => _Option(
                int.tryParse('${row['id']}') ?? 0,
                '${row['title'] ?? ''} (Available: ${row['remaining_quantity'] ?? 0} ${row['quantity_unit'] ?? 'kg'})',
              ))
          .where((option) => option.id > 0)
          .toList();
      if (!mounted) return;
      setState(() {
        _sellers = people('sellers');
        _buyers = people('buyers');
        _transporters = people('transporters');
        _offers = offers;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<_Option?> _pick(String title, List<_Option> options, _Option? selected) =>
      showSearchableSelectionSheet<_Option>(
        context: context,
        title: title,
        options: options,
        labelBuilder: (option) => option.label,
        selectedValue: selected,
      );

  /// Bags x packing gives the quantity in quintals, as on the web form.
  void _fillQuantityFromBags(_ItemRow item) {
    final bags = int.tryParse(item.bags.text.trim());
    final packing = double.tryParse(item.packing.text.trim());
    if (bags != null && bags >= 0 && packing != null && packing > 0) {
      item.quantity.text = (bags * packing / 100).toStringAsFixed(3);
      item.unit = 'qtl';
    }
    setState(() {});
  }

  double get _total => _items.fold(0, (sum, item) => sum + item.amount);

  Future<void> _submit() async {
    final rows = _items.where((item) => item.offer != null).toList();
    final error = _seller == null || _buyer == null
        ? 'Seller and Buyer required.'
        : rows.isEmpty
            ? 'At least one product required.'
            : _truck.text.trim().isEmpty
                ? 'Please enter the vehicle (truck) number. A delivery challan needs a vehicle.'
                : null;
    if (error != null) {
      AppSnackbar.showError(message: error);
      return;
    }
    final payload = <String, dynamic>{
      'seller_id': _seller!.id,
      'buyer_id': _buyer!.id,
      if (_transporter != null) 'transporter_id': _transporter!.id,
      'truck_number': _truck.text.trim(),
      'driver_name': _driverName.text.trim(),
      'driver_phone': _driverMobile.text.trim(),
      'driver_license': _driverLicense.text.trim(),
      'lorry_freight_per_bag': _freight.text.trim(),
      'loading_charges': _loadingCharges.text.trim(),
      'other_exp': _otherExp.text.trim(),
      'less_advance': _lessAdvance.text.trim(),
      'remarks': _narration.text.trim(),
      'items': [
        for (final item in rows)
          {
            'product_id': item.offer!.id,
            'quantity': item.quantity.text.trim(),
            'unit': item.unit,
            'rate': item.rate.text.trim(),
            'bag_count': item.bags.text.trim(),
            'packing_weight_kg': item.packing.text.trim(),
            'commission_type': item.commissionType,
            'brokerage_rate': item.brokerage.text.trim(),
          },
      ],
    };
    setState(() => _saving = true);
    final result = await AdminDCService.createDeliveryChallan(payload);
    if (!mounted) return;
    setState(() => _saving = false);
    if (result['success'] != true) {
      AppSnackbar.showError(message: '${result['message'] ?? 'Could not create the delivery challan.'}');
      return;
    }
    if (Get.isRegistered<AdminDCListController>()) {
      Get.find<AdminDCListController>().fetchChallans(isRefresh: true);
    }
    if (Get.previousRoute == AppRoutes.adminDeliveryChallans) {
      Get.back(result: true);
    } else {
      Get.offNamed(AppRoutes.adminDeliveryChallans);
    }
    AppSnackbar.showSuccess(message: '${result['message'] ?? 'Challan saved as draft successfully.'}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Get.back(),
        ),
        title: 'Create Delivery Challan',
      ),
      bottomNavigationBar: _loading || _error.isNotEmpty ? null : _submitBar(theme, isDark),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryGold))
          : _error.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: _loadOptions, child: const Text('Try Again')),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            key: const Key('find-accepted-bid'),
                            // The contract flow takes this page's place, so saving there returns to the list.
                            onPressed: () => Get.offNamed(AppRoutes.adminCreateDC),
                            icon: const Icon(Icons.search_rounded, size: 18),
                            label: const Text('Find Accepted Bid'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.secondaryOrange,
                              side: const BorderSide(color: AppTheme.secondaryOrange),
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _section('Parties', isDark, [
                          _picker('Seller', _seller, isDark, () async {
                            final picked = await _pick('Select Seller', _sellers, _seller);
                            if (picked != null) setState(() => _seller = picked);
                          }),
                          const SizedBox(height: 12),
                          _picker('Buyer', _buyer, isDark, () async {
                            final picked = await _pick('Select Buyer', _buyers, _buyer);
                            if (picked != null) setState(() => _buyer = picked);
                          }),
                        ]),
                        const SizedBox(height: 16),
                        _section('Items', isDark, [
                          for (var index = 0; index < _items.length; index++) ...[
                            if (index > 0) Divider(height: 28, color: theme.dividerColor),
                            _itemCard(index, isDark),
                          ],
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: () => setState(() => _items.add(_ItemRow())),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add Item'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.successGreen,
                                side: const BorderSide(color: AppTheme.successGreen),
                                minimumSize: const Size(0, 44),
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 16),
                        _section('Transport Details', isDark, [
                          _picker('Transporter', _transporter, isDark, () async {
                            final picked = await _pick('Select Transporter', _transporters, _transporter);
                            if (picked != null) setState(() => _transporter = picked);
                          }, onClear: _transporter == null ? null : () => setState(() => _transporter = null)),
                          const SizedBox(height: 12),
                          _pair(_field(_truck, 'Truck No', isDark, capitalize: true),
                              _field(_driverName, 'Driver Name', isDark)),
                          const SizedBox(height: 12),
                          _pair(_field(_driverMobile, 'Driver Mobile', isDark, keyboard: TextInputType.phone, maxLength: 10),
                              _field(_driverLicense, 'Driver License', isDark, capitalize: true)),
                          const SizedBox(height: 12),
                          _pair(_field(_freight, 'Lorry Freight (per Bag) ₹', isDark, keyboard: _decimal),
                              _field(_loadingCharges, 'Loading Charges ₹', isDark, keyboard: _decimal)),
                          const SizedBox(height: 12),
                          _pair(_field(_otherExp, 'Other Expenses ₹', isDark, keyboard: _decimal),
                              _field(_lessAdvance, 'Less Advance ₹', isDark, keyboard: _decimal)),
                        ]),
                        const SizedBox(height: 16),
                        _section('Narration', isDark, [
                          _field(_narration, 'Narration', isDark, maxLines: 4),
                        ]),
                      ],
                    ),
                  ),
                ),
    );
  }

  static const _decimal = TextInputType.numberWithOptions(decimal: true);

  Widget _itemCard(int index, bool isDark) {
    final item = _items[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _picker('Offer', item.offer, isDark, () async {
                final picked = await _pick('Select Offer', _offers, item.offer);
                if (picked != null) setState(() => item.offer = picked);
              }),
            ),
            if (_items.length > 1) ...[
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: IconButton(
                  tooltip: 'Remove item',
                  icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.errorRed),
                  onPressed: () => setState(() => _items.removeAt(index).dispose()),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        _pair(
          _field(item.bags, 'Bags', isDark, keyboard: TextInputType.number, onChanged: (_) => _fillQuantityFromBags(item)),
          _field(item.packing, 'Packing (KG)', isDark, keyboard: _decimal, onChanged: (_) => _fillQuantityFromBags(item)),
        ),
        const SizedBox(height: 12),
        _pair(
          _field(item.quantity, 'Quantity', isDark, keyboard: _decimal, onChanged: (_) => setState(() {})),
          _dropdown('Unit', item.unit, _units, isDark, (value) => setState(() => item.unit = value)),
        ),
        const SizedBox(height: 12),
        _pair(
          _field(item.rate, 'Rate', isDark, keyboard: _decimal, onChanged: (_) => setState(() {})),
          _readOnly('Amount', item.amount > 0 ? item.amount.toStringAsFixed(2) : '', isDark),
        ),
        const SizedBox(height: 12),
        _pair(
          _dropdown('Comm Type', item.commissionType, _commissionTypes, isDark,
              (value) => setState(() => item.commissionType = value)),
          _field(item.brokerage, 'Brok Rate', isDark, keyboard: _decimal),
        ),
      ],
    );
  }

  Widget _submitBar(ThemeData theme, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: .6))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total', style: theme.textTheme.bodySmall),
                    Text('₹${_total.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              FilledButton(
                key: const Key('save-manual-challan'),
                onPressed: _saving ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.secondaryOrange,
                  minimumSize: const Size(150, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Save Challan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Building blocks (the contract flow's card and field look) ──────────────
  Widget _section(String title, bool isDark, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2638) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _pair(Widget left, Widget right) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Expanded(child: left), const SizedBox(width: 12), Expanded(child: right)],
      );

  Widget _label(String text, bool isDark) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFFC7CEDB) : const Color(0xFF475569),
            )),
      );

  BoxDecoration _box(bool isDark) => BoxDecoration(
        color: isDark ? const Color(0xFF161D2B) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? const Color(0xFF2C394F) : const Color(0xFFE2E8F0)),
      );

  Widget _field(
    TextEditingController controller,
    String label,
    bool isDark, {
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
    int? maxLength,
    bool capitalize = false,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, isDark),
        Container(
          decoration: _box(isDark),
          child: TextField(
            controller: controller,
            keyboardType: keyboard,
            maxLines: maxLines,
            onChanged: onChanged,
            textCapitalization: capitalize ? TextCapitalization.characters : TextCapitalization.none,
            inputFormatters: [if (maxLength != null) LengthLimitingTextInputFormatter(maxLength)],
            style: TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black87),
            decoration: const InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _readOnly(String label, String value, bool isDark) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, isDark),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: _box(isDark),
            child: Text(value.isEmpty ? ' ' : value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      );

  Widget _picker(String label, _Option? value, bool isDark, VoidCallback onTap, {VoidCallback? onClear}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, isDark),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: _box(isDark),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value?.label ?? 'Select',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: value == null ? (isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8)) : null,
                    ),
                  ),
                ),
                if (onClear != null)
                  IconButton(
                    tooltip: 'Clear',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: onClear,
                  )
                else
                  const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primaryGold),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _dropdown(String label, String value, Map<String, String> options, bool isDark, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, isDark),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: _box(isDark),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              items: [
                for (final entry in options.entries) DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (selected) {
                if (selected != null) onChanged(selected);
              },
            ),
          ),
        ),
      ],
    );
  }
}
