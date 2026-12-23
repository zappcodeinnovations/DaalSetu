import 'package:daalsetu/l10n/server_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/app_snackbar.dart';
import '../../../widgets/hero_header.dart';
import '../../../widgets/searchable_selection_sheet.dart';
import '../../admin_guide/admin_task_guide.dart';
import '../controller/admin_dc_list_controller.dart';
import '../service/admin_dc_service.dart';

/// Create Delivery Challan, as on the web page: Parties, Items, Transport Details and Narration, typed in by hand
/// or filled from an accepted transport bid ("Find Accepted Bid"); either way the same form saves the challan.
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
  late final Future<void> _loaded;
  bool _saving = false;
  bool _bidsLoading = false;

  /// The contract this challan is for, when it was filled from an accepted bid (sent as interest_id).
  int? _interestId;
  String _linkedContract = '';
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
    _loaded = _loadOptions();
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
                '@title (Available: @quantity @unit)'.trParams({'title': '${row['title'] ?? ''}', 'quantity': '${row['remaining_quantity'] ?? 0}', 'unit': trUnits('${row['quantity_unit'] ?? 'kg'}')}),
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
      if (_interestId != null) 'interest_id': _interestId,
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
      AppSnackbar.showError(message: (result['message'] ?? 'Could not create the delivery challan.').toString());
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
    AppSnackbar.showSuccess(message: (result['message'] ?? 'Challan saved as draft successfully.').toString());
  }

  static String _unitFor(dynamic raw) {
    final unit = '${raw ?? ''}'.trim().toLowerCase();
    if (const ['qtl', 'qtl.', 'quintal', 'quintals'].contains(unit)) return 'qtl';
    if (const ['ton', 'tons', 'tonne', 'tonnes'].contains(unit)) return 'ton';
    return 'kg';
  }

  /// The option with this id, added to the list first when the form's options do not have it (as on the web).
  _Option? _ensure(List<_Option> options, dynamic rawId, String label, void Function(List<_Option>) store) {
    final id = int.tryParse('${rawId ?? ''}') ?? 0;
    if (id <= 0) return null;
    for (final option in options) {
      if (option.id == id) return option;
    }
    final added = _Option(id, label);
    store([...options, added]);
    return added;
  }

  static String _text(dynamic value) {
    final text = '${value ?? ''}'.trim();
    return text == 'null' ? '' : text;
  }

  Future<void> _findAcceptedBid() async {
    setState(() => _bidsLoading = true);
    List<Map<String, dynamic>> bids;
    try {
      bids = await AdminDCService.getAcceptedBids();
    } catch (error) {
      if (mounted) {
        setState(() => _bidsLoading = false);
        AppSnackbar.showError(message: error.toString().replaceFirst('Exception: ', ''));
      }
      return;
    }
    if (!mounted) return;
    setState(() => _bidsLoading = false);
    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).cardColor,
      builder: (context) => _AcceptedBidsSheet(bids: bids),
    );
    if (picked != null && mounted) _applyBid(picked);
  }

  /// Fills the form from an accepted bid, as the web form does: parties, the contract's item, the transporter's
  /// vehicle and driver, and the contract's details added to the narration.
  void _applyBid(Map<String, dynamic> bid) {
    String name(String full, String user) => _text(bid[full]).isNotEmpty ? _text(bid[full]) : _text(bid[user]);
    final sellerLabel = name('seller_full_name', 'seller_name');
    final buyerLabel = name('buyer_full_name', 'buyer_name');
    final transporterLabel = name('transporter_full_name', 'transporter_name');
    setState(() {
      _seller = _ensure(_sellers, bid['seller_id'], sellerLabel, (list) => _sellers = list) ?? _seller;
      _buyer = _ensure(_buyers, bid['buyer_id'], buyerLabel, (list) => _buyers = list) ?? _buyer;
      _transporter =
          _ensure(_transporters, bid['transporter_id'], transporterLabel, (list) => _transporters = list) ?? _transporter;
      _interestId = int.tryParse(_text(bid['interest_id']));
      _linkedContract = _text(bid['contract_id']);

      for (final extra in _items.skip(1)) {
        extra.dispose();
      }
      _items.removeRange(1, _items.length);
      final item = _items.first;
      item.offer = _ensure(_offers, bid['product_id'], _text(bid['product_title']), (list) => _offers = list);
      item.quantity.text = _text(bid['deal_quantity']);
      item.bags.text = _text(bid['bag_count']);
      item.packing.text = _text(bid['packing_weight_kg']);
      item.unit = _unitFor(bid['quantity_unit']);
      final rate = double.tryParse(_text(bid['deal_amount'])) ?? 0;
      item.rate.text = rate > 0 ? rate.toStringAsFixed(2) : '';

      _truck.text = _text(bid['truck_number']);
      _driverName.text = _text(bid['driver_name']);
      _driverMobile.text = _text(bid['driver_mobile']);
      _driverLicense.text = _text(bid['driver_license']);

      final contract = _linkedContract;
      if (contract.isNotEmpty && !_narration.text.contains('Contract: $contract')) {
        String or(String value) => value.isEmpty ? '-' : value;
        final details = 'Selected Contract Details:\n'
            'Contract: $contract\n'
            'Seller: ${or(sellerLabel)}\n'
            'Buyer: ${or(buyerLabel)}\n'
            'Product: ${or(_text(bid['product_title']))}\n'
            'Quantity: ${or(_text(bid['deal_quantity']))} ${_text(bid['quantity_unit'])}\n'
            'Deal Amount: Rs. ${or(_text(bid['deal_amount']))}\n'
            'Transporter: ${or(transporterLabel)}\n'
            'Accepted Bid Amount: Rs. ${or(_text(bid['bid_amount']))}\n'
            'Route: ${or(_text(bid['loading_from']))} to ${or(_text(bid['loading_to']))}';
        _narration.text = '${_narration.text}\n\n$details'.trim();
      }
    });
    AppSnackbar.showSuccess(message: 'Filled from accepted bid @id.', params: {'id': _linkedContract});
  }

  Widget _linkedBanner(bool isDark) => Container(
        key: const Key('linked-contract'),
        padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
        decoration: BoxDecoration(
          color: AppTheme.primaryGold.withValues(alpha: isDark ? 0.15 : 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.primaryGold.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            const Icon(Icons.link_rounded, size: 18, color: AppTheme.secondaryOrange),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'From accepted bid, contract @id'.trParams({'id': _linkedContract.isEmpty ? '-' : _linkedContract}),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              tooltip: 'Remove the link to this contract'.tr,
              icon: const Icon(Icons.link_off_rounded),
              onPressed: () => setState(() {
                _interestId = null;
                _linkedContract = '';
              }),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => AdminTaskTourHost(
        task: AdminTask.createChallan,
        whenReady: () => _loaded,
        builder: _buildPage,
      );

  Widget _buildPage(BuildContext context, AdminTaskTour tour) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Get.back(),
        ),
        title: 'Create Delivery Challan'.tr,
        trailing: tour.helpButton(color: Colors.white),
      ),
      bottomNavigationBar: _loading || _error.isNotEmpty ? null : KeyedSubtree(key: tour.key('submit'), child: _submitBar(theme, isDark)),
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
                        FilledButton(onPressed: _loadOptions, child: Text('Try Again'.tr)),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: ListView(
                      // The list builds only what is near the screen; the tour needs every part of the form.
                      cacheExtent: tour.running ? 5000 : null,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: KeyedSubtree(key: tour.key('bid'), child: OutlinedButton.icon(
                            key: const Key('find-accepted-bid'),
                            onPressed: _bidsLoading ? null : _findAcceptedBid,
                            icon: _bidsLoading
                                ? const SizedBox(
                                    width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.search_rounded, size: 18),
                            label: Text('Find Accepted Bid'.tr),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.secondaryOrange,
                              side: const BorderSide(color: AppTheme.secondaryOrange),
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          )),
                        ),
                        const SizedBox(height: 12),
                        if (_interestId != null) ...[
                          _linkedBanner(isDark),
                          const SizedBox(height: 12),
                        ],
                        _section('Parties'.tr, isDark, key: tour.key('parties'), [
                          _picker('Seller'.tr, _seller, isDark, () async {
                            final picked = await _pick('Select Seller'.tr, _sellers, _seller);
                            if (picked != null) setState(() => _seller = picked);
                          }),
                          const SizedBox(height: 12),
                          _picker('Buyer'.tr, _buyer, isDark, () async {
                            final picked = await _pick('Select Buyer'.tr, _buyers, _buyer);
                            if (picked != null) setState(() => _buyer = picked);
                          }),
                        ]),
                        const SizedBox(height: 16),
                        _section('Items'.tr, isDark, key: tour.key('goods'), [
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
                              label: Text('Add Item'.tr),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.successGreen,
                                side: const BorderSide(color: AppTheme.successGreen),
                                minimumSize: const Size(0, 44),
                              ),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 16),
                        _section('Transport Details'.tr, isDark, key: tour.key('transport'), [
                          _picker('Transporter'.tr, _transporter, isDark, () async {
                            final picked = await _pick('Select Transporter'.tr, _transporters, _transporter);
                            if (picked != null) setState(() => _transporter = picked);
                          }, onClear: _transporter == null ? null : () => setState(() => _transporter = null)),
                          const SizedBox(height: 12),
                          _pair(_field(_truck, 'Truck No'.tr, isDark, capitalize: true),
                              _field(_driverName, 'Driver Name'.tr, isDark)),
                          const SizedBox(height: 12),
                          _pair(_field(_driverMobile, 'Driver Mobile'.tr, isDark, keyboard: TextInputType.phone, maxLength: 10),
                              _field(_driverLicense, 'Driver License'.tr, isDark, capitalize: true)),
                          const SizedBox(height: 12),
                          _pair(_field(_freight, 'Lorry Freight (per Bag) ₹'.tr, isDark, keyboard: _decimal),
                              _field(_loadingCharges, 'Loading Charges ₹'.tr, isDark, keyboard: _decimal)),
                          const SizedBox(height: 12),
                          _pair(_field(_otherExp, 'Other Expenses ₹'.tr, isDark, keyboard: _decimal),
                              _field(_lessAdvance, 'Less Advance ₹'.tr, isDark, keyboard: _decimal)),
                        ]),
                        const SizedBox(height: 16),
                        _section('Narration'.tr, isDark, [
                          _field(_narration, 'Narration'.tr, isDark, maxLines: 4),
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
              child: _picker('Offer'.tr, item.offer, isDark, () async {
                final picked = await _pick('Select Offer'.tr, _offers, item.offer);
                if (picked != null) setState(() => item.offer = picked);
              }),
            ),
            if (_items.length > 1) ...[
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: IconButton(
                  tooltip: 'Remove item'.tr,
                  icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.errorRed),
                  onPressed: () => setState(() => _items.removeAt(index).dispose()),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        _pair(
          _field(item.bags, 'Bags'.tr, isDark, keyboard: TextInputType.number, onChanged: (_) => _fillQuantityFromBags(item)),
          _field(item.packing, 'Packing (KG)'.tr, isDark, keyboard: _decimal, onChanged: (_) => _fillQuantityFromBags(item)),
        ),
        const SizedBox(height: 12),
        _pair(
          _field(item.quantity, 'Quantity'.tr, isDark, keyboard: _decimal, onChanged: (_) => setState(() {})),
          _dropdown('Unit'.tr, item.unit, _units, isDark, (value) => setState(() => item.unit = value)),
        ),
        const SizedBox(height: 12),
        _pair(
          _field(item.rate, 'Rate'.tr, isDark, keyboard: _decimal, onChanged: (_) => setState(() {})),
          _readOnly('Amount'.tr, item.amount > 0 ? item.amount.toStringAsFixed(2) : '', isDark),
        ),
        const SizedBox(height: 12),
        _pair(
          _dropdown('Comm Type'.tr, item.commissionType, _commissionTypes, isDark,
              (value) => setState(() => item.commissionType = value)),
          _field(item.brokerage, 'Brok Rate'.tr, isDark, keyboard: _decimal),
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
                    Text('Total'.tr, style: theme.textTheme.bodySmall),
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
                    : Text('Save Challan'.tr),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Building blocks (the contract flow's card and field look) ──────────────
  Widget _section(String title, bool isDark, List<Widget> children, {Key? key}) {
    return Container(
      key: key,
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
                    value?.label ?? 'Select'.tr,
                    style: TextStyle(
                      fontSize: 14,
                      color: value == null ? (isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8)) : null,
                    ),
                  ),
                ),
                if (onClear != null)
                  IconButton(
                    tooltip: 'Clear'.tr,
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
                for (final entry in options.entries) DropdownMenuItem(value: entry.key, child: Text(entry.value.tr)),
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

/// The accepted transport bids (the web form's "Accepted Transport Bids" dialog). A bid whose transporter has not
/// assigned a vehicle yet cannot make a challan: it says whom to contact instead.
class _AcceptedBidsSheet extends StatelessWidget {
  const _AcceptedBidsSheet({required this.bids});

  final List<Map<String, dynamic>> bids;

  static String _t(dynamic value) {
    final text = '${value ?? ''}'.trim();
    return text.isEmpty || text == 'null' ? '-' : text;
  }

  static String _name(Map<String, dynamic> bid, String role) {
    final full = '${bid['${role}_full_name'] ?? ''}'.trim();
    return full.isNotEmpty ? full : _t(bid['${role}_name']);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.color;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Accepted Transport Bids'.tr, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            if (bids.isEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_shipping_outlined, size: 40, color: AppTheme.secondaryOrange),
                      SizedBox(height: 10),
                      Text('No accepted transport bids found.'.tr),
                    ],
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: bids.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final bid = bids[index];
                    final vehicleMissing = bid['vehicle_assigned'] == false;
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.primaryGold.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(_t(bid['contract_id']),
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                              ),
                              Text('₹${_t(bid['bid_amount'])}', // l10n-ignore: amount
                                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.secondaryOrange)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(_t(bid['product_title']), style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text('Seller: @name'.trParams({'name': _name(bid, 'seller')}), style: TextStyle(color: muted)),
                          Text('Buyer: @name'.trParams({'name': _name(bid, 'buyer')}), style: TextStyle(color: muted)),
                          Text('Transporter: @name (@mobile)'.trParams({'name': _name(bid, 'transporter'), 'mobile': _t(bid['transporter_mobile'])}),
                              style: TextStyle(color: muted)),
                          Text(
                            vehicleMissing
                                ? 'Truck: not assigned'.tr
                                : 'Truck: @truck, driver @driver (@mobile)'.trParams({'truck': _t(bid['truck_number']), 'driver': _t(bid['driver_name']), 'mobile': _t(bid['driver_mobile'])}),
                            style: TextStyle(color: vehicleMissing ? AppTheme.errorRed : muted),
                          ),
                          Text('Route: @from to @to'.trParams({'from': _t(bid['loading_from']), 'to': _t(bid['loading_to'])}),
                              style: TextStyle(color: muted)),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: vehicleMissing
                                ? OutlinedButton.icon(
                                    onPressed: () => showDialog<void>(
                                      context: context,
                                      builder: (dialogContext) => AlertDialog(
                                        title: Text('Vehicle not assigned yet'.tr),
                                        content: Text(_t(bid['vehicle_missing_message']) == '-'
                                            ? 'The transporter has not assigned a vehicle yet.'.tr
                                            : _t(bid['vehicle_missing_message'])),
                                        actions: [
                                          FilledButton(
                                            onPressed: () => Navigator.of(dialogContext).pop(),
                                            child: Text('OK'.tr),
                                          ),
                                        ],
                                      ),
                                    ),
                                    icon: const Icon(Icons.phone_outlined, size: 18),
                                    label: Text('Contact Transporter'.tr),
                                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                                  )
                                : FilledButton.icon(
                                    key: Key('select-bid-$index'),
                                    onPressed: () => Navigator.of(context).pop(bid),
                                    icon: const Icon(Icons.check_rounded, size: 18),
                                    label: Text('Select'.tr),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.secondaryOrange,
                                      minimumSize: const Size(0, 44),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
