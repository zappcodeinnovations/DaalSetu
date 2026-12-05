import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controller/add_user_controller.dart';

/// Section heading of the Add / Edit User forms.
class UserFormSection extends StatelessWidget {
  const UserFormSection(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(color: const Color(0xFFF57C00), borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFFE65100)),
          ),
        ],
      ),
    );
  }
}

/// A value the admin sees but does not edit (Username, KYC status, KYC remarks).
class ReadOnlyUserField extends StatelessWidget {
  const ReadOnlyUserField({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          enabled: false,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(value.isEmpty ? '-' : value),
      ),
    );
  }
}

/// Several choices as chips (user tags, custom roles, buyer categories), with an optional limit.
class UserChoiceChips extends StatelessWidget {
  const UserChoiceChips({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.emptyText,
    required this.keyPrefix,
    this.max,
  });

  final String title;
  final List<UserFormOption> options;
  final RxSet<int> selected;
  final String emptyText;
  final String keyPrefix;
  final int? max;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (options.isEmpty)
            Text(emptyText, style: theme.textTheme.bodySmall)
          else
            Obx(() {
              final full = max != null && selected.length >= max!;
              return Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final option in options)
                    if (option.id != null)
                      FilterChip(
                        key: Key('$keyPrefix-${option.id}'),
                        label: Text(option.label),
                        selected: selected.contains(option.id),
                        onSelected: (on) {
                          if (on && full) return;
                          on ? selected.add(option.id!) : selected.remove(option.id);
                        },
                      ),
                ],
              );
            }),
        ],
      ),
    );
  }
}

/// PAN, GST and branch codes are upper case.
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
