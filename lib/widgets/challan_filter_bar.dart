import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../utils/app_date.dart';
import '../utils/challan_filter.dart';
import 'app_calendar_picker.dart';
import 'app_search_bar.dart';
import 'filter_pills.dart';
import 'status_filter_dropdown.dart';

/// Search, date, company and status filters above every Delivery Challans list.
class ChallanFilterBar extends StatefulWidget {
  const ChallanFilterBar({
    super.key,
    required this.value,
    required this.onChanged,
    this.companies = const [],
    this.showDateAndCompany = true,
    this.showStatus = true,
  });

  final ChallanFilter value;
  final ValueChanged<ChallanFilter> onChanged;
  final List<String> companies;

  /// False when the server cannot filter by date and company yet: they stay hidden instead of doing nothing.
  final bool showDateAndCompany;

  /// False on a screen that already shows one status only.
  final bool showStatus;

  @override
  State<ChallanFilterBar> createState() => _ChallanFilterBarState();
}

class _ChallanFilterBarState extends State<ChallanFilterBar> {
  static const _periods = ['', 'today', 'this_week', 'this_month', 'custom'];

  late final _search = TextEditingController(text: widget.value.search);
  Timer? _debounce;

  @override
  void didUpdateWidget(covariant ChallanFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The page reset the filters: the box follows.
    if (oldWidget.value.search != widget.value.search && widget.value.search != _search.text.trim()) {
      _search.text = widget.value.search;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _searchFor(String text) {
    if (widget.value.search != text.trim()) widget.onChanged(widget.value.copyWith(search: text.trim()));
  }

  Future<void> _pickPeriod(int index) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_periods[index] != 'custom') {
      widget.onChanged(widget.value.withPeriod(_periods[index]));
      return;
    }
    final range = await showAppDateRangePicker(
      context: context,
      initialStartDate: widget.value.range?.start,
      initialEndDate: widget.value.range?.end,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (range != null && mounted) widget.onChanged(widget.value.withPeriod('custom', range));
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final range = value.range;
    final status = !widget.showStatus
        ? null
        : StatusFilterDropdown(
            dropdownKey: const Key('challan-status-filter'),
            value: value.status,
            allValue: '',
            options: ChallanFilter.statuses,
            onChanged: (status) => widget.onChanged(widget.value.copyWith(status: status)),
          );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: AppSearchBar(
            controller: _search,
            hintText: "Search challans".tr,
            // Waits for a pause in typing, so one search is sent instead of one per letter.
            onChanged: (text) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 450), () => _searchFor(text));
            },
            onClear: () {
              _debounce?.cancel();
              _search.clear();
              _searchFor('');
            },
          ),
        ),
        if (widget.showDateAndCompany) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: FilterPills(
              labels: ['All'.tr, 'Today'.tr, 'This week'.tr, 'This month'.tr, 'Dates'.tr],
              selected: _periods.indexOf(value.period),
              onSelected: _pickPeriod,
            ),
          ),
          if (range != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  key: const Key('challan-date-range'),
                  label: Text('${AppDate.fromDateTime(range.start)} - ${AppDate.fromDateTime(range.end)}'),
                  onPressed: () => _pickPeriod(_periods.indexOf('custom')),
                  onDeleted: () => widget.onChanged(widget.value.withPeriod('')),
                ),
              ),
            ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: !widget.showDateAndCompany
              ? status ?? const SizedBox.shrink()
              : Row(
                  children: [
                    Expanded(
                      child: StatusFilterDropdown(
                        dropdownKey: const Key('challan-company-filter'),
                        expanded: true,
                        value: value.company,
                        allValue: '',
                        options: {
                          '': 'All companies'.tr,
                          // The picked one stays listed even if it is no longer among the names.
                          if (value.company.isNotEmpty) value.company: value.company,
                          for (final name in widget.companies) name: name,
                        },
                        onChanged: (company) => widget.onChanged(widget.value.copyWith(company: company)),
                      ),
                    ),
                    if (status != null) ...[const SizedBox(width: 8), status],
                  ],
                ),
        ),
      ],
    );
  }
}
