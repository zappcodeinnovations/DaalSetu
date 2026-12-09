import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconly/iconly.dart';

import '../../../../utils/app_snackbar.dart';

const Color offerFormPrimary = Color(0xFFFFB300);

/// Shared look of the Create Offer and Edit Offer forms: section titles, text fields, date boxes,
/// dropdowns and media rows.
mixin OfferFormStyle<W extends StatefulWidget> on State<W> {
  Widget sectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: const Color(0xFFE65100),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget buildTextField(
    TextEditingController controller,
    String hint,
    IconData? icon, {
    int maxLines = 1,
    int? minLines,
    int? hintMaxLines,
    TextInputType keyboardType = TextInputType.text,
    Widget? suffixIcon,
    List<TextInputFormatter>? inputFormatters,
    /// The name stays above the field once something is typed (as the web form's labels do).
    bool labelled = false,
  }) {
    final bool isMultiLine = maxLines > 1 || (minLines != null && minLines > 1);
    final effectiveKeyboardType =
        isMultiLine && keyboardType == TextInputType.text
        ? TextInputType.multiline
        : keyboardType;
    final iconColor =
        Get.theme.iconTheme.color?.withValues(alpha: 0.6) ?? Colors.grey;
    final field = TextField(
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      textInputAction: isMultiLine
          ? TextInputAction.newline
          : TextInputAction.next,
      textAlignVertical: isMultiLine
          ? TextAlignVertical.top
          : TextAlignVertical.center,
      keyboardType: effectiveKeyboardType,
      inputFormatters: inputFormatters,
      maxLength:
          keyboardType == TextInputType.number ||
              keyboardType ==
                  const TextInputType.numberWithOptions(decimal: true)
          ? 10
          : null,
      buildCounter:
          (_, {required currentLength, required isFocused, maxLength}) => null,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        constraints: isMultiLine
            ? const BoxConstraints(minHeight: 96)
            : const BoxConstraints(minHeight: 48),
        hintText: labelled ? null : hint,
        labelText: labelled ? hint : null,
        alignLabelWithHint: labelled && isMultiLine,
        hintMaxLines: labelled ? null : hintMaxLines ?? maxLines,
        hintStyle: TextStyle(
          fontSize: 14,
          color: Get.theme.hintColor.withValues(alpha: 0.8),
        ),
        suffixIcon: suffixIcon,
        prefixIcon: icon != null && !isMultiLine
            ? SizedBox(
                width: 46,
                child: Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 14, right: 8),
                    child: Icon(icon, size: 20, color: iconColor),
                  ),
                ),
              )
            : null,
        prefixIconConstraints: icon != null && !isMultiLine
            ? const BoxConstraints(
                minWidth: 46,
                maxWidth: 46,
                minHeight: 48,
                maxHeight: 48,
              )
            : null,
        filled: true,
        fillColor: Get.theme.colorScheme.surface,
        contentPadding: EdgeInsets.only(
          left: isMultiLine && icon != null ? 46 : (icon != null ? 0 : 16),
          right: 16,
          top: isMultiLine ? 16 : 14,
          bottom: isMultiLine ? 16 : 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          // A floated label sits on the border, so a labelled field shows one.
          borderSide: labelled ? BorderSide(color: Get.theme.dividerColor) : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: offerFormPrimary, width: 1.5),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: isMultiLine && icon != null
          ? Stack(
              children: [
                field,
                Positioned(
                  left: 14,
                  top: 14,
                  child: IgnorePointer(
                    child: Icon(icon, size: 20, color: iconColor),
                  ),
                ),
              ],
            )
          : field,
    );
  }

  /// The short line under a field that says what it is for.
  Widget helperLine(String text) => Padding(
        padding: const EdgeInsets.only(top: 6, left: 4),
        child: Text(text, style: TextStyle(fontSize: 12, color: Get.theme.disabledColor)),
      );

  Widget pickerBox(String label, String value, VoidCallback onTap, {String? helper}) {
    final box = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: Get.theme.cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(
                IconlyLight.calendar,
                size: 20,
                color: offerFormPrimary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: value.isEmpty
                    ? Text(
                        label,
                        style: TextStyle(color: Get.theme.disabledColor),
                      )
                    // A picked date keeps its label above it, so each date is clear.
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 11,
                              color: Get.theme.disabledColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(value),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: helper == null
          ? box
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [box, helperLine(helper)],
            ),
    );
  }

  /// Deal Expiry: the date and the time are two boxes, each opens its own picker.
  /// With no date yet, the time box starts with the date picker.
  Widget expiryPicker({
    required BuildContext context,
    required DateTime? value,
    required ValueChanged<DateTime> onChanged,
    DateTime? defaultDay,
    String? helper,
  }) {
    String two(int n) => n.toString().padLeft(2, '0');
    String dateText(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';
    String timeText(DateTime d) =>
        '${two(d.hour % 12 == 0 ? 12 : d.hour % 12)}:${two(d.minute)} ${d.hour >= 12 ? 'PM' : 'AM'}';

    void commit(DateTime day, TimeOfDay time) {
      final picked = DateTime(day.year, day.month, day.day, time.hour, time.minute);
      if (!picked.isAfter(DateTime.now())) {
        AppSnackbar.showError(message: 'Deal expiry time must be in the future.');
        return;
      }
      onChanged(picked);
    }

    Future<DateTime?> askDate() {
      final now = DateTime.now();
      return showDatePicker(
        context: context,
        initialDate: value ?? defaultDay ?? now,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: now.add(const Duration(days: 365)),
      );
    }

    Future<TimeOfDay?> askTime(TimeOfDay start) => showTimePicker(
          context: context,
          initialTime: start,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
            child: child!,
          ),
        );

    Future<void> pickDate() async {
      final day = await askDate();
      if (day == null || !context.mounted) return;
      // Only the day changes: the time already chosen stays; a first pick starts at the end of the day.
      if (value != null) {
        commit(day, TimeOfDay.fromDateTime(value));
        return;
      }
      final time = await askTime(const TimeOfDay(hour: 23, minute: 59));
      if (time != null) commit(day, time);
    }

    Future<void> pickTime() async {
      var day = value;
      if (day == null) {
        day = await askDate();
        if (day == null || !context.mounted) return;
      }
      final time = await askTime(
        value != null ? TimeOfDay.fromDateTime(value) : const TimeOfDay(hour: 23, minute: 59),
      );
      if (time != null) commit(day, time);
    }

    Widget part(String label, String text, IconData icon, VoidCallback onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              color: Get.theme.cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(icon, size: 20, color: offerFormPrimary),
                const SizedBox(width: 10),
                Expanded(
                  child: text.isEmpty
                      ? Text(label, style: TextStyle(color: Get.theme.disabledColor))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label, style: TextStyle(fontSize: 11, color: Get.theme.disabledColor)),
                            const SizedBox(height: 2),
                            Text(text),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );

    final boxes = Row(
      children: [
        Expanded(
          flex: 11,
          child: part('Deal Expiry Date *', value == null ? '' : dateText(value), IconlyLight.calendar, pickDate),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 9,
          child: part('Expiry Time *', value == null ? '' : timeText(value), IconlyLight.time_circle, pickTime),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: helper == null
          ? boxes
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [boxes, helperLine(helper)]),
    );
  }

  Widget mediaPicker({
    required String label,
    required String fileName,
    required IconData icon,
    required VoidCallback onPick,
    required VoidCallback onClear,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Get.theme.cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: offerFormPrimary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                fileName.isEmpty ? label : fileName,
              ),
            ),
            if (fileName.isNotEmpty)
              IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded),
              ),
            TextButton(
              onPressed: onPick,
              child: Text(fileName.isEmpty ? "Choose" : "Change"),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildDropdown<T>({
    required String hint,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?>? onChanged,
    required IconData icon,
    /// The name kept above the chosen value (as the web form's labels do).
    String? label,
  }) {
    final named = label != null && value != null;
    final dropdown = DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isDense: named,
          value: value,
          hint: Row(
            children: [
              Icon(icon, size: 20, color: Get.theme.disabledColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  hint,
                  style: TextStyle(color: Get.theme.disabledColor),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          isExpanded: true,
          items: items,
          onChanged: onChanged,
          borderRadius: BorderRadius.circular(16),
          dropdownColor: Get.theme.cardColor,
        ),
      );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Get.theme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: named
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: TextStyle(fontSize: 11, color: Get.theme.disabledColor)),
                  dropdown,
                ],
              ),
            )
          : dropdown,
    );
  }
}
