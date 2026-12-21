import 'package:daalsetu/l10n/server_text.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Filters on a user's own companies (Registered Company for buyers / sellers, My Companies for transporters):
/// a search over name, GST, PAN and city, then All / Approved / Pending / Rejected with their counts.
class CompanyFilterBar extends StatefulWidget {
  const CompanyFilterBar({super.key, required this.search, required this.filter, required this.count});

  final RxString search;
  final RxString filter; // 'all', 'approved', 'pending' or 'rejected'
  final int Function(String filter) count;

  static const List<String> filters = ['all', 'approved', 'pending', 'rejected'];
  static const Map<String, String> labels = {
    'all': 'All',
    'approved': 'Approved',
    'pending': 'Pending',
    'rejected': 'Rejected',
  };

  /// Every word typed has to be in one of [fields].
  static bool matches(String search, Iterable<String?> fields) {
    final words = search.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return true;
    final text = fields.whereType<String>().join(' ').toLowerCase();
    return words.every(text.contains);
  }

  @override
  State<CompanyFilterBar> createState() => _CompanyFilterBarState();
}

class _CompanyFilterBarState extends State<CompanyFilterBar> {
  late final TextEditingController _text = TextEditingController(text: widget.search.value);
  late final Worker _cleared;

  static const Color _solid = Color(0xFFD14700); // white text keeps 4.5:1 on it

  @override
  void initState() {
    super.initState();
    // "Clear filters" empties the field too.
    _cleared = ever<String>(widget.search, (value) {
      if (value != _text.text) setState(() => _text.text = value);
    });
  }

  @override
  void dispose() {
    _cleared.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('company-search'),
          controller: _text,
          textInputAction: TextInputAction.search,
          onChanged: (value) {
            widget.search.value = value;
            setState(() {});
          },
          decoration: InputDecoration(
            hintText: 'Search name, GST or city'.tr,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _text.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search'.tr,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => widget.search.value = '',
                  ),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(999)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: Color(0xFFE5C77D)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: AppTheme.secondaryOrange, width: 1.6),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // One segmented control: four equal parts, each with its count over its name; the chosen one is filled.
        Obx(() {
          final dark = Theme.of(context).brightness == Brightness.dark;
          final muted = dark ? AppTheme.textSecondary : AppTheme.textMutedLight;
          final ink = dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
          return Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dark ? AppTheme.borderColor : const Color(0xFFE5C77D)),
            ),
            child: Row(
              children: [
                for (final filter in CompanyFilterBar.filters)
                  Expanded(
                    child: Semantics(
                      selected: widget.filter.value == filter,
                      button: true,
                      label: '${CompanyFilterBar.labels[filter]!.tr} (${widget.count(filter)})',
                      excludeSemantics: true,
                      child: Material(
                        key: Key('company-filter-$filter'),
                        color: widget.filter.value == filter ? _solid : Colors.transparent,
                        borderRadius: BorderRadius.circular(11),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(11),
                          onTap: () => widget.filter.value = filter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${widget.count(filter)}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 15,
                                        height: 1.2,
                                        fontWeight: FontWeight.w700,
                                        color: widget.filter.value == filter ? Colors.white : ink,
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                    Text(
                                      CompanyFilterBar.labels[filter]!.tr,
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: widget.filter.value == filter ? Colors.white : muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

/// Nothing matches the filters: say so and offer to clear them.
class CompanyFiltersEmpty extends StatelessWidget {
  const CompanyFiltersEmpty({super.key, required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        children: [
          Text(
            'No company matches these filters'.tr,
            key: const Key('companies-filtered-empty'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('company-filters-clear'),
            onPressed: onClear,
            style: TextButton.styleFrom(
              foregroundColor: theme.brightness == Brightness.dark ? AppTheme.primaryGold : const Color(0xFFB34700),
            ),
            child: Text('Clear filters'.tr),
          ),
        ],
      ),
    );
  }
}

/// The user's primary company.
class CompanyPrimaryPill extends StatelessWidget {
  const CompanyPrimaryPill({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? AppTheme.primaryGold : const Color(0xFF7A4100);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.primaryGold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 14, color: ink),
          const SizedBox(width: 4),
          Text('Primary'.tr, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: ink)),
        ],
      ),
    );
  }
}

/// Pending (amber) / Approved (green) / Rejected (red).
class ApprovalStatusChip extends StatelessWidget {
  const ApprovalStatusChip({super.key, required this.status, required this.label});

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'pending' => const Color(0xFFB45309),
      'rejected' => const Color(0xFFB42318),
      _ => const Color(0xFF1D6B34),
    };
    return Container(
      key: Key('approval-status-$status'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        trServer(label.isEmpty ? status : label),
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Verified / Unverified, shown beside the approval status as on the web.
class CompanyVerifiedPill extends StatelessWidget {
  const CompanyVerifiedPill({super.key, required this.verified});

  final bool verified;

  @override
  Widget build(BuildContext context) {
    final color = verified ? const Color(0xFF1D6B34) : const Color(0xFFB45309);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        verified ? 'Verified'.tr : 'Unverified'.tr,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}
