import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

/// The rounded status dropdown above a list (buyer Offers and Delivery Challans).
class StatusFilterDropdown extends StatelessWidget {
  const StatusFilterDropdown({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.allValue = 'all',
    this.dropdownKey,
    this.expanded = false,
  });

  final String value;

  /// Value to label, in the order shown.
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  /// The value that means no filter; any other one gets a highlighted border.
  final String allValue;
  final Key? dropdownKey;

  /// Fills the width it is given and cuts a long label, instead of sizing to the longest one.
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: value == allValue
                ? (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
                : theme.colorScheme.primary,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            key: dropdownKey,
            value: value,
            isDense: true,
            isExpanded: expanded,
            borderRadius: BorderRadius.circular(14),
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
            items: [
              for (final option in options.entries)
                DropdownMenuItem(
                  value: option.key,
                  child: Text(option.value.tr, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (next) => onChanged(next ?? allValue),
          ),
        ),
      ),
    );
  }
}
