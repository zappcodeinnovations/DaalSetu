import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../utils/dashboard_filter.dart';
import 'package:daalsetu/widgets/app_calendar_picker.dart';

/// The date filter bar at the top of every dashboard (admin, seller, buyer, transporter): the active period,
/// a "Change" button (quick ranges, a month, or a custom range) and a clear (x). [onChanged] reloads the dashboard.
class DashboardPeriodBar extends StatelessWidget {
  const DashboardPeriodBar({
    super.key,
    required this.onChanged,
    this.margin,
  });

  final VoidCallback onChanged;
  final EdgeInsetsGeometry? margin;

  Future<void> _open(BuildContext context) async {
    final picked = await showPeriodSheet(context, DashboardFilter.current.value);
    if (picked == null) return;
    DashboardFilter.set(picked);
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<DashboardFilterValue>(
      valueListenable: DashboardFilter.current,
      builder: (context, value, _) {
        final color = theme.colorScheme.primary;
        final isDark = theme.brightness == Brightness.dark;
        return Container(
          margin: margin ?? const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: value.isActive
                  ? color.withValues(alpha: 0.6)
                  : (isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0)),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_month_outlined, size: 20, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOut,
                  alignment: Alignment.centerLeft,
                  child: value.displayLabel.length > 14
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Period:'.tr,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 11.5,
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                value.displayLabel,
                                maxLines: 1,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            Text(
                              '${'Period:'.tr} ',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 13,
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                              ),
                            ),
                            Expanded(
                              child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
                                value.displayLabel,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                ),
                              )),
                            ),
                          ],
                        ),
                ),
              ),
              if (value.isActive)
                IconButton(
                  tooltip: 'Clear the filter'.tr,
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () {
                    DashboardFilter.clear();
                    onChanged();
                  },
                ),
              TextButton(
                onPressed: () => _open(context),
                style: TextButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                child: Text('Change'.tr),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Opens the period sheet; returns the chosen value, or null when it was dismissed.
Future<DashboardFilterValue?> showPeriodSheet(BuildContext context, DashboardFilterValue current) {
  return showModalBottomSheet<DashboardFilterValue>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PeriodSheet(current: current),
  );
}

/// A list screen's own date bar (admin lists): the period, Change and clear. Does not touch the dashboards' filter.
class ListDateFilterBar extends StatelessWidget {
  const ListDateFilterBar({super.key, required this.value, required this.onChanged});

  final DashboardFilterValue value;
  final ValueChanged<DashboardFilterValue> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 2, 2, 2),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: value.isActive ? color.withValues(alpha: 0.6) : theme.dividerColor.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_month_outlined, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
                value.isActive ? 'Date: @date'.trParams({'date': value.displayLabel}) : 'Date: all dates'.tr,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              )),
            ),
            if (value.isActive)
              IconButton(
                tooltip: 'Clear the date filter'.tr,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => onChanged(DashboardFilterValue.none),
              ),
            TextButton(
              onPressed: () async {
                final picked = await showPeriodSheet(context, value);
                if (picked != null) onChanged(picked);
              },
              child: Text('Change'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodSheet extends StatelessWidget {
  const _PeriodSheet({required this.current});

  final DashboardFilterValue current;

  Future<void> _pickRange(BuildContext context) async {
    final now = DateTime.now();
    final range = await showAppDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialStartDate: current.from ?? now.subtract(const Duration(days: 7)),
      initialEndDate: current.to ?? now,
    );
    if (range != null && context.mounted) {
      Navigator.pop(context, DashboardFilterValue(from: range.start, to: range.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Equal-width options in even rows of three, with the same gaps on every side.
    Widget chip(String label, DashboardFilterValue value, {bool selected = false}) => SizedBox(
          width: (MediaQuery.sizeOf(context).width - 40 - 16) / 3,
          child: ChoiceChip(
            label: SizedBox(width: double.infinity, child: Text(label, textAlign: TextAlign.center, maxLines: 1)),
            selected: selected,
            showCheckmark: false,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => Navigator.pop(context, value),
          ),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Dashboard period'.tr, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                chip('All time'.tr, DashboardFilterValue.none, selected: !current.isActive),
                for (final entry in DashboardFilterValue.quickRanges.entries)
                  chip(entry.value.tr, DashboardFilterValue(period: entry.key), selected: current.period == entry.key),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _pickRange(context),
                icon: const Icon(Icons.date_range_outlined),
                label: Text('Custom date range'.tr),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
