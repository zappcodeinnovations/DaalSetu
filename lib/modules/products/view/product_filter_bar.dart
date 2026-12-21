import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/app_calendar_picker.dart';
import '../../../widgets/searchable_selection_sheet.dart';
import '../controller/product_controller.dart';
import '../model/product_filters.dart';

/// Search, sort and the Filters button of the Products page (the web Offers page's filters).
class ProductFilterBar extends StatefulWidget {
  const ProductFilterBar({super.key, required this.controller});

  final ProductController controller;

  @override
  State<ProductFilterBar> createState() => _ProductFilterBarState();
}

class _ProductFilterBarState extends State<ProductFilterBar> {
  late final TextEditingController _search =
      TextEditingController(text: widget.controller.filters.value.search);
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      final c = widget.controller;
      if (c.filters.value.search != text.trim()) c.applyFilters(c.filters.value.copyWith(search: text.trim()));
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.controller;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: AppTheme.primaryGold.withValues(alpha: 0.55)),
    );
    return Obx(() {
      final f = c.filters.value;
      final sorts = c.filterOptions.value.sorts;
      final active = f.activeCount;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: TextField(
                    key: const Key('product-search'),
                    controller: _search,
                    onChanged: _onSearch,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search offer, category, seller'.tr,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search'.tr,
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _search.clear();
                                _onSearch('');
                                setState(() {});
                              },
                            ),
                      contentPadding: EdgeInsets.zero,
                      filled: true,
                      fillColor: theme.cardColor,
                      border: border,
                      enabledBorder: border,
                      focusedBorder: border.copyWith(
                        borderSide: const BorderSide(color: AppTheme.secondaryOrange, width: 1.5),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: active > 0,
                label: Text('$active'),
                backgroundColor: AppTheme.secondaryOrange,
                child: OutlinedButton.icon(
                  key: const Key('product-filters'),
                  onPressed: () => showProductFilterSheet(context, c),
                  icon: const Icon(Icons.tune_rounded, size: 19),
                  label: Text('Filters'.tr),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    foregroundColor: theme.textTheme.bodyLarge?.color,
                    side: BorderSide(color: AppTheme.primaryGold.withValues(alpha: 0.8)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  (active == 0 ? '@count offers' : '@count offers, @active filters on').trParams({'count': '${c.products.length}', 'active': '$active'}),
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (active > 0)
                TextButton(
                  onPressed: () => c.applyFilters(ProductFilters(search: f.search, sort: f.sort)),
                  style: TextButton.styleFrom(minimumSize: const Size(44, 36)),
                  child: Text('Clear filters'.tr),
                ),
              PopupMenuButton<String>(
                tooltip: 'Sort offers'.tr,
                initialValue: f.sort,
                onSelected: (value) => c.applyFilters(f.copyWith(sort: value)),
                itemBuilder: (_) => [
                  for (final option in sorts.isEmpty ? _defaultSorts : sorts)
                    PopupMenuItem(value: option.value, child: Text(option.label.tr)),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.swap_vert_rounded, size: 18, color: AppTheme.secondaryOrange),
                      const SizedBox(width: 4),
                      Text(
                        _label(sorts.isEmpty ? _defaultSorts : sorts, f.sort, 'Newest first'.tr),
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.secondaryOrange),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}

const _defaultSorts = [
  FilterChoice('newest', 'Newest first'),
  FilterChoice('oldest', 'Oldest first'),
  FilterChoice('price_low', 'Price: low to high'),
  FilterChoice('price_high', 'Price: high to low'),
  FilterChoice('qty_high', 'Most quantity'),
  FilterChoice('expiry_soon', 'Expiring soonest'),
];

const _defaultStatuses = [
  FilterChoice('all', 'All Status'),
  FilterChoice('active', 'Active'),
  FilterChoice('inactive', 'Inactive'),
  FilterChoice('deal_expired', 'Deal Expired'),
  FilterChoice('partially_sold', 'Partially Sold'),
  FilterChoice('seller_confirmed', 'Seller Confirmed'),
  FilterChoice('deal_confirmed', 'Deal Confirmed'),
  FilterChoice('out_of_stock', 'Out of Stock'),
  FilterChoice('sold', 'Sold'),
];

String _label(List<FilterChoice> options, String value, String fallback) =>
    options.firstWhere((o) => o.value == value, orElse: () => FilterChoice(value, fallback)).label.tr;

/// Every filter of the Offers page in one sheet: Apply loads the list with them.
Future<void> showProductFilterSheet(BuildContext context, ProductController controller) {
  if (controller.filterOptions.value.sorts.isEmpty) controller.loadFilterOptions();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).cardColor,
    builder: (_) => _ProductFilterSheet(controller: controller),
  );
}

class _ProductFilterSheet extends StatefulWidget {
  const _ProductFilterSheet({required this.controller});

  final ProductController controller;

  @override
  State<_ProductFilterSheet> createState() => _ProductFilterSheetState();
}

class _ProductFilterSheetState extends State<_ProductFilterSheet> {
  late ProductFilters _f = widget.controller.filters.value;
  late final _location = TextEditingController(text: _f.location);
  late final _priceMin = TextEditingController(text: _f.priceMin);
  late final _priceMax = TextEditingController(text: _f.priceMax);
  late final _qtyMin = TextEditingController(text: _f.qtyMin);
  late final _qtyMax = TextEditingController(text: _f.qtyMax);

  @override
  void dispose() {
    for (final field in [_location, _priceMin, _priceMax, _qtyMin, _qtyMax]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(String title, List<FilterChoice> options, int? current, void Function(int?) onPicked) async {
    const any = FilterChoice('', 'All');
    final picked = await showSearchableSelectionSheet<FilterChoice>(
      context: context,
      title: title,
      options: [any, ...options],
      labelBuilder: (o) => o.label.tr,
      selectedValue: current == null ? any : options.firstWhereOrNull((o) => o.id == current),
    );
    if (picked != null) setState(() => onPicked(picked.id));
  }

  Future<void> _pickDates() async {
    final range = await showAppDateRangePicker(
      context: context,
      initialStartDate: _f.dateFrom,
      initialEndDate: _f.dateTo,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (range != null) setState(() => _f = _f.copyWith(dateFrom: () => range.start, dateTo: () => range.end));
  }

  void _apply() {
    widget.controller.applyFilters(_f.copyWith(
      location: _location.text,
      priceMin: _priceMin.text,
      priceMax: _priceMax.text,
      qtyMin: _qtyMin.text,
      qtyMax: _qtyMax.text,
    ));
    Navigator.of(context).pop();
  }

  void _reset() {
    widget.controller.applyFilters(ProductFilters(search: _f.search, sort: _f.sort));
    Navigator.of(context).pop();
  }

  static String _date(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final options = widget.controller.filterOptions.value;
      final statuses = options.statuses.isEmpty ? _defaultStatuses : options.statuses;
      String nameOf(List<FilterChoice> list, int? id) =>
          id == null ? 'All'.tr : (list.firstWhereOrNull((o) => o.id == id)?.label ?? 'Selected'.tr);
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.88),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Filter offers'.tr, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                    Text('@value on'.trParams({'value': '${_f.copyWith(
                      location: _location.text,
                      priceMin: _priceMin.text,
                      priceMax: _priceMax.text,
                      qtyMin: _qtyMin.text,
                      qtyMax: _qtyMax.text,
                    ).activeCount}'}), style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  children: [
                    _heading('Status'.tr),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in statuses)
                          ChoiceChip(
                            label: Text(s.label.tr),
                            selected: _f.status == s.value,
                            selectedColor: AppTheme.secondaryOrange.withValues(alpha: 0.16),
                            onSelected: (_) => setState(() => _f = _f.copyWith(status: s.value)),
                          ),
                      ],
                    ),
                    _heading('Category'.tr),
                    _pickerTile(nameOf(options.categories, _f.categoryId), () => _pick(
                        'Category'.tr, options.categories, _f.categoryId,
                        (id) => _f = _f.copyWith(categoryId: () => id))),
                    if (options.sellers.isNotEmpty) ...[
                      _heading('Seller'.tr),
                      _pickerTile(nameOf(options.sellers, _f.sellerId), () => _pick(
                          'Seller'.tr, options.sellers, _f.sellerId, (id) => _f = _f.copyWith(sellerId: () => id))),
                    ],
                    _heading('Brand'.tr),
                    _pickerTile(nameOf(options.brands, _f.brandId), () => _pick(
                        'Brand'.tr, options.brands, _f.brandId, (id) => _f = _f.copyWith(brandId: () => id))),
                    _heading('Loading location'.tr),
                    _textField(_location, 'City'.tr, TextInputType.text),
                    _heading('Price (Rs per Quintal)'.tr),
                    _range(_priceMin, _priceMax),
                    _heading('Available quantity (Quintal)'.tr),
                    _range(_qtyMin, _qtyMax),
                    _heading('Created between'.tr),
                    _pickerTile(
                      _f.dateFrom == null ? 'Any date'.tr : '@from to @to'.trParams({'from': _date(_f.dateFrom!), 'to': _date(_f.dateTo ?? _f.dateFrom!)}),
                      _pickDates,
                      onClear: _f.dateFrom == null
                          ? null
                          : () => setState(() => _f = _f.copyWith(dateFrom: () => null, dateTo: () => null)),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          key: const Key('apply-product-filters'),
                          onPressed: _apply,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.secondaryOrange,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('Apply filters'.tr),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        onPressed: _reset,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(110, 48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text('Reset'.tr),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  Widget _pickerTile(String value, VoidCallback onTap, {VoidCallback? onClear}) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.only(left: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.primaryGold.withValues(alpha: 0.55)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(value,)),
            if (onClear != null)
              IconButton(tooltip: 'Clear'.tr, icon: const Icon(Icons.close_rounded, size: 18), onPressed: onClear)
            else
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Icon(Icons.keyboard_arrow_down_rounded, color: theme.colorScheme.primary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _textField(TextEditingController controller, String hint, TextInputType keyboard) => TextField(
        controller: controller,
        keyboardType: keyboard,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

  Widget _range(TextEditingController min, TextEditingController max) {
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return Row(
      children: [
        Expanded(child: _textField(min, 'Min'.tr, decimal)),
        const SizedBox(width: 12),
        Expanded(child: _textField(max, 'Max'.tr, decimal)),
      ],
    );
  }
}
