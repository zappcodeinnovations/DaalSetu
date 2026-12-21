import 'package:daalsetu/l10n/server_text.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

/// The app's date range choice: Start date and End date, each picked on its own calendar.
Future<DateTimeRange?> showAppDateRangePicker({
  required BuildContext context,
  DateTime? initialStartDate,
  DateTime? initialEndDate,
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  return showDialog<DateTimeRange>(
    context: context,
    builder: (_) => _DateRangeDialog(
      initialStartDate: initialStartDate,
      initialEndDate: initialEndDate,
      firstDate: DateUtils.dateOnly(firstDate ?? DateTime(2000)),
      lastDate: DateUtils.dateOnly(lastDate ?? DateTime(2050)),
    ),
  );
}

class _DateRangeDialog extends StatefulWidget {
  const _DateRangeDialog({
    this.initialStartDate,
    this.initialEndDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_DateRangeDialog> createState() => _DateRangeDialogState();
}

class _DateRangeDialogState extends State<_DateRangeDialog> {
  late DateTime? _start = widget.initialStartDate == null ? null : DateUtils.dateOnly(widget.initialStartDate!);
  late DateTime? _end = widget.initialEndDate == null ? null : DateUtils.dateOnly(widget.initialEndDate!);

  /// One calendar for one date, opened on [value] (or today) kept inside [first] and [last].
  Future<DateTime?> _calendar(String title, DateTime? value, DateTime first, DateTime last) {
    var shown = value ?? DateUtils.dateOnly(DateTime.now());
    if (shown.isBefore(first)) shown = first;
    if (shown.isAfter(last)) shown = last;
    return showDatePicker(
      context: context,
      helpText: title,
      initialDate: shown,
      firstDate: first,
      lastDate: last,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
  }

  Future<void> _pickStart() async {
    final day = await _calendar('Start date'.tr, _start, widget.firstDate, widget.lastDate);
    if (day == null || !mounted) return;
    setState(() {
      _start = day;
      if (_end != null && _end!.isBefore(day)) _end = null;
    });
  }

  Future<void> _pickEnd() async {
    final day = await _calendar('End date'.tr, _end, _start ?? widget.firstDate, widget.lastDate);
    if (day != null && mounted) setState(() => _end = day);
  }

  Widget _field(Key key, String label, DateTime? value, VoidCallback onTap) => InkWell(
        key: key,
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(value == null ? 'Select date'.tr : trMonths(DateFormat('dd MMM yyyy').format(value))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ready = _start != null && _end != null;
    return AlertDialog(
      title: Text('Date range'.tr),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field(const Key('range-start'), 'Start date'.tr, _start, _pickStart),
            const SizedBox(height: 14),
            _field(const Key('range-end'), 'End date'.tr, _end, _pickEnd),
          ],
        ),
      ),
      actions: [
        DialogActionPair(
          cancel: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text('Cancel'.tr)),
          primary: FilledButton(
            onPressed: ready
                ? () => Navigator.pop(
                      context,
                      DateTimeRange(start: _start!, end: DateTime(_end!.year, _end!.month, _end!.day, 23, 59, 59)),
                    )
                : null,
            child: Text('Done'.tr),
          ),
        ),
      ],
    );
  }
}
