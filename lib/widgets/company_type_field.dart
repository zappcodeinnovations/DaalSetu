import 'package:get/get.dart';
import 'package:flutter/material.dart';

import 'searchable_selection_sheet.dart';

/// The common company types (the same list as the web Registered Company page).
const List<String> kCompanyTypePresets = [
  'Proprietorship',
  'Partnership Firm',
  'LLP',
  'Private Limited',
  'Public Limited',
  'One Person Company',
  'HUF',
  'Cooperative Society',
  'Trust / Society',
];

/// The entry that lets the person type a company type that is not in the list.
const String kCompanyTypeOther = 'Other';

const int kCompanyTypeMaxLength = 100;

/// Company Type: pick a common type from a searchable list, or choose Other and type it.
///
/// What is saved stays in [controller] (a preset, or what was typed under Other), so the form submits it
/// exactly as before. A saved value that is not a preset opens as Other with the text filled in, and a
/// blank value shows nothing chosen - the same as the web page.
///
/// The form supplies how the two inputs look ([selectionBuilder] for the picker, [otherFieldBuilder] for
/// the text box), so the field matches the rest of that form.
class CompanyTypeField extends StatefulWidget {
  const CompanyTypeField({
    super.key,
    required this.controller,
    required this.selectionBuilder,
    required this.otherFieldBuilder,
  });

  final TextEditingController controller;

  /// The picker box: show [value] (null = nothing chosen) and call [onTap] to open the list.
  final Widget Function(String? value, VoidCallback onTap) selectionBuilder;

  /// The "Type the company type" box, bound to the given controller.
  final Widget Function(TextEditingController otherController) otherFieldBuilder;

  @override
  State<CompanyTypeField> createState() => _CompanyTypeFieldState();
}

class _CompanyTypeFieldState extends State<CompanyTypeField> {
  final TextEditingController _otherCtrl = TextEditingController();
  bool _isOther = false;
  // What this widget last put into the controller, so its own writes are not mistaken for outside changes.
  String _lastWritten = '';

  @override
  void initState() {
    super.initState();
    _syncFromSaved(widget.controller.text, rebuild: false);
    widget.controller.addListener(_onSavedValueChanged);
    _otherCtrl.addListener(_onOtherTyped);
  }

  @override
  void didUpdateWidget(covariant CompanyTypeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onSavedValueChanged);
      widget.controller.addListener(_onSavedValueChanged);
      _syncFromSaved(widget.controller.text);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSavedValueChanged);
    _otherCtrl.removeListener(_onOtherTyped);
    _otherCtrl.dispose();
    super.dispose();
  }

  void _write(String value) {
    _lastWritten = value;
    widget.controller.text = value;
  }

  /// The saved value changed from outside (a company opened for editing, or the form cleared).
  void _onSavedValueChanged() {
    final saved = widget.controller.text.trim();
    if (saved == _lastWritten) return;
    _syncFromSaved(saved);
  }

  void _syncFromSaved(String saved, {bool rebuild = true}) {
    final value = saved.trim();
    _lastWritten = value;
    void apply() {
      _isOther = value.isNotEmpty && !kCompanyTypePresets.contains(value);
      if (_isOther) {
        _otherCtrl.text = value;
      } else {
        _otherCtrl.clear();
      }
    }

    if (rebuild && mounted) {
      setState(apply);
    } else {
      apply();
    }
  }

  void _onOtherTyped() {
    if (!_isOther) return;
    var typed = _otherCtrl.text;
    if (typed.length > kCompanyTypeMaxLength) {
      typed = typed.substring(0, kCompanyTypeMaxLength);
      _otherCtrl.value = TextEditingValue(
        text: typed,
        selection: TextSelection.collapsed(offset: typed.length),
      );
      return; // the change this makes comes back here with the short text
    }
    _write(typed.trim());
  }

  String? get _shownValue {
    if (_isOther) return kCompanyTypeOther;
    final saved = widget.controller.text.trim();
    return kCompanyTypePresets.contains(saved) ? saved : null;
  }

  Future<void> _openPicker() async {
    final picked = await showSearchableSelectionSheet<String>(
      context: context,
      title: 'Select Company Type'.tr,
      searchHint: 'Search company type'.tr,
      options: const [...kCompanyTypePresets, kCompanyTypeOther],
      selectedValue: _shownValue,
      labelBuilder: (value) => value,
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (picked == kCompanyTypeOther) {
        _isOther = true;
        _write(_otherCtrl.text.trim());
      } else {
        _isOther = false;
        _otherCtrl.clear();
        _write(picked);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.selectionBuilder(_shownValue, _openPicker),
        if (_isOther) widget.otherFieldBuilder(_otherCtrl),
      ],
    );
  }
}
