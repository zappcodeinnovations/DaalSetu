import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../comman/api_url.dart';
import '../../../../network/api_client.dart';
import '../../../../utils/app_date.dart';
import '../../drivers/model/driver_model.dart';

/// Saves the driver on the server (the vehicle controller does it; a test can pass a fake).
typedef CreateDriverCall = Future<DriverModel> Function({
  required String name,
  required String phone,
  required String license,
  String? expiry,
});

/// Saves an active driver for [transporterId] (null: the signed-in transporter) as the web Create Driver
/// does, and returns it. A refused save throws [ApiRequestException] with the server's messages per field.
Future<DriverModel> createDriverOnServer({
  String? transporterId,
  required String name,
  required String phone,
  required String license,
  String? expiry,
}) async {
  final transporter = int.tryParse((transporterId ?? '').trim());
  final response = await ApiClient.post(
    endpoint: ApiUrls.drivers,
    body: {
      if (transporter != null) 'transporter_id': transporter,
      'driver_name': name,
      'phone_number': phone,
      'license_number': license,
      if (expiry != null && expiry.isNotEmpty) 'license_expiry': expiry,
      'experience': 0,
      'status': 'active',
    },
    requireAuth: true,
  );
  final created = response['data'] is Map
      ? response['data']
      : (response['driver'] is Map ? response['driver'] : response);
  return DriverModel.fromJson(Map<String, dynamic>.from(created as Map));
}

/// Create Driver without leaving Assign Driver: a small panel with the name, phone number, licence number
/// and licence expiry. Closes with the new driver (so it can be picked straight away), or null when cancelled.
Future<DriverModel?> showCreateDriverSheet(
  BuildContext context, {
  required CreateDriverCall onCreate,
}) {
  return showModalBottomSheet<DriverModel>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: CreateDriverPanel(onCreate: onCreate),
    ),
  );
}

class CreateDriverPanel extends StatefulWidget {
  const CreateDriverPanel({super.key, required this.onCreate});

  final CreateDriverCall onCreate;

  @override
  State<CreateDriverPanel> createState() => _CreateDriverPanelState();
}

class _CreateDriverPanelState extends State<CreateDriverPanel> {
  static const _accent = Color(0xFFE65100);

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _licenseCtrl = TextEditingController();
  String? _expiry; // yyyy-MM-dd
  final Map<String, String> _errors = {};
  String? _formError;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _licenseCtrl.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, {String? errorText, Widget? suffixIcon}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final border = BorderSide(color: dark ? const Color(0xFF333333) : const Color(0xFFFFE0B2));
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade600),
      errorText: errorText,
      errorMaxLines: 2,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: dark ? const Color(0xFF252525) : const Color(0xFFFFF8E1).withValues(alpha: 0.5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: border),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: border),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFFB300), width: 1.5),
      ),
    );
  }

  String _apiDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickExpiry() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final existing = DateTime.tryParse(_expiry ?? '');
    final picked = await showDatePicker(
      context: context,
      initialDate: existing != null && !existing.isBefore(today) ? existing : today,
      firstDate: today,
      lastDate: DateTime(now.year + 25),
    );
    if (picked != null && mounted) {
      setState(() {
        _expiry = _apiDate(picked);
        _errors.remove('license_expiry');
      });
    }
  }

  void _clearError(String key) {
    if (_errors.containsKey(key)) setState(() => _errors.remove(key));
  }

  /// The same checks as the web panel, field by field.
  bool _validate() {
    final errors = <String, String>{};
    final phone = _phoneCtrl.text.trim();
    if (_nameCtrl.text.trim().isEmpty) errors['driver_name'] = 'Please enter driver name.'.tr;
    if (phone.isEmpty) {
      errors['phone_number'] = 'Please enter phone number.'.tr;
    } else if (!RegExp(r'^\d{10}$').hasMatch(phone)) {
      errors['phone_number'] = 'Phone number must be 10 digits.'.tr;
    }
    if (_licenseCtrl.text.replaceAll(RegExp(r'\s+'), '').isEmpty) {
      errors['license_number'] = 'Please enter license number.'.tr;
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
      _formError = null;
    });
    return errors.isEmpty;
  }

  Future<void> _save() async {
    if (_saving || !_validate()) return;
    setState(() => _saving = true);
    try {
      final driver = await widget.onCreate(
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        license: _licenseCtrl.text.replaceAll(RegExp(r'\s+'), '').toUpperCase(),
        expiry: _expiry,
      );
      if (mounted) Navigator.pop(context, driver);
    } on ApiRequestException catch (e) {
      if (!mounted) return;
      const known = ['driver_name', 'phone_number', 'license_number', 'license_expiry'];
      final fieldErrors = <String, String>{
        for (final entry in (e.fieldErrors ?? const <String, String>{}).entries)
          if (known.contains(entry.key)) entry.key: entry.value,
      };
      setState(() {
        _saving = false;
        _errors
          ..clear()
          ..addAll(fieldErrors);
        // What is not about one field is said once, under the buttons.
        _formError = fieldErrors.isEmpty ? e.message : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _formError = 'Unable to create driver.'.tr;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Create Driver'.tr,
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: _accent),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('new-driver-name'),
            controller: _nameCtrl,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: _decoration('Driver Name *'.tr, errorText: _errors['driver_name']).copyWith(counterText: ''),
            onChanged: (_) => _clearError('driver_name'),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('new-driver-phone'),
            controller: _phoneCtrl,
            maxLength: 10,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: _decoration('Phone Number *'.tr, errorText: _errors['phone_number']).copyWith(counterText: ''),
            onChanged: (_) => _clearError('phone_number'),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('new-driver-license'),
            controller: _licenseCtrl,
            maxLength: 80,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            decoration: _decoration('License Number *'.tr, errorText: _errors['license_number']).copyWith(counterText: ''),
            onChanged: (_) => _clearError('license_number'),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 14),
          InkWell(
            key: const ValueKey('new-driver-expiry'),
            onTap: _pickExpiry,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: _decoration(
                'License Expiry Date'.tr,
                errorText: _errors['license_expiry'],
                suffixIcon: _expiry == null
                    ? const Icon(Icons.calendar_month, color: _accent)
                    : IconButton(
                        tooltip: 'Clear date'.tr,
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _expiry = null),
                      ),
              ),
              child: Text(
                AppDate.date(_expiry, empty: 'Select date'.tr),
                style: GoogleFonts.inter(fontSize: 13),
              ),
            ),
          ),
          if (_formError != null) ...[
            const SizedBox(height: 12),
            Text(_formError!, style: const TextStyle(color: Colors.red, fontSize: 13)),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('new-driver-cancel'),
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Cancel'.tr),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  key: const ValueKey('new-driver-save'),
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_saving ? 'Saving'.tr : 'Save Driver'.tr),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
