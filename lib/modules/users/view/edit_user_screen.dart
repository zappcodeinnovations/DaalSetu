import 'package:daalsetu/l10n/server_text.dart';
import 'dart:io';

import 'package:daalsetu/utils/email_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../network/api_client.dart';
import '../../../utils/app_snackbar.dart';
import '../../../widgets/hero_header.dart';
import '../controller/add_user_controller.dart';
import '../controller/user_controller.dart';
import 'add_user_screen.dart' show UserDocumentPicker;
import 'user_form_parts.dart';

/// Admin / Super Admin: edit a user (User Management) with the fields of the web panel's Edit User form,
/// through the same server update (`/api/users/<id>/update/`, multipart so the documents can be replaced).
class EditUserScreen extends StatefulWidget {
  const EditUserScreen({super.key, required this.userId});

  final int userId;

  /// Opens the screen; true when the user was saved.
  static Future<bool> open(int userId) async {
    final saved = await Get.to<bool>(() => EditUserScreen(userId: userId));
    return saved == true;
  }

  @override
  State<EditUserScreen> createState() => _EditUserScreenState();
}

class _EditUserScreenState extends State<EditUserScreen> {
  final _form = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _branch = TextEditingController();
  final _pan = TextEditingController();
  final _gst = TextEditingController();
  final _company = TextEditingController();
  final _brand = TextEditingController();
  final _password = TextEditingController();

  final _tagIds = <int>{}.obs;
  final _accessRoleIds = <int>{}.obs;
  final _categoryIds = <int>{}.obs;
  final _profileImage = Rx<File?>(null);
  final _panImage = Rx<File?>(null);
  final _gstImage = Rx<File?>(null);
  final _shopActImage = Rx<File?>(null);
  final _aadhaarImage = Rx<File?>(null);

  Map<String, dynamic> _user = const {};
  UserFormOptions _options = const UserFormOptions();
  String _role = '';
  String _gender = '';
  String _dob = '';
  bool _loading = true;
  bool _saving = false;
  bool _showPassword = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in [_firstName, _lastName, _email, _mobile, _branch, _pan, _gst, _company, _brand, _password]) {
      controller.dispose();
    }
    super.dispose();
  }

  String _text(String key) {
    final value = _user[key];
    return value == null || '$value' == 'null' ? '' : '$value';
  }

  List<int> _ids(dynamic list) => [
        for (final item in (list is List ? list : const []))
          if (item is Map && int.tryParse('${item['id']}') != null)
            int.parse('${item['id']}')
          else if (int.tryParse('$item') != null)
            int.parse('$item'),
      ];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.get(endpoint: '/api/users/${widget.userId}/', requireAuth: true),
        UserFormOptions.load().catchError((_) => const UserFormOptions()),
      ]);
      final raw = results[0];
      if (raw is! Map) throw Exception('User not found.');
      _user = Map<String, dynamic>.from(raw);
      _options = results[1] as UserFormOptions;
      _firstName.text = _text('first_name');
      _lastName.text = _text('last_name');
      _email.text = _text('email');
      _mobile.text = _text('mobile');
      final branchCodes = _user['branch_codes'] is List ? (_user['branch_codes'] as List).join(',') : '';
      _branch.text = branchCodes.isNotEmpty ? branchCodes : _text('branch_code');
      _pan.text = _text('pan_number');
      _gst.text = _text('gst_number');
      _company.text = _text('company_name');
      _brand.text = _text('brand');
      _password.text = _text('char_password');
      _role = _text('role');
      _gender = _text('gender').toLowerCase();
      _dob = _text('dob');
      _tagIds
        ..clear()
        ..addAll(_ids(_user['tags']));
      _accessRoleIds
        ..clear()
        ..addAll(_ids(_user['access_roles']));
      _categoryIds
        ..clear()
        ..addAll(_ids(_user['assigned_category_ids']));
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _isBuyerRole => _role == 'buyer' || _role == 'both_sellerandbuyer';

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_role == 'sub_admin' && _accessRoleIds.isEmpty) {
      AppSnackbar.showError(message: 'Select at least one custom role for Sub Admin.');
      return;
    }
    setState(() => _saving = true);
    final fields = <String, String>{
      'first_name': _firstName.text.trim(),
      'last_name': _lastName.text.trim(),
      'email': _email.text.trim(),
      'mobile': _mobile.text.trim(),
      'role': _role,
      'branch_code': _branch.text.trim().toUpperCase(),
      'pan_number': _pan.text.trim().toUpperCase(),
      'gst_number': _gst.text.trim().toUpperCase(),
      'company_name': _company.text.trim(),
      'brand': _brand.text.trim(),
      'gender': _gender,
      'dob': _dob,
      'char_password': _password.text.trim(),
      'tag_ids': commaIds(_tagIds),
      'access_role_ids': _role == 'sub_admin' ? commaIds(_accessRoleIds) : '',
      'assigned_category_ids': jsonIds(_isBuyerRole ? _categoryIds : const <int>[]),
    };
    final files = <String, String>{
      if (_profileImage.value != null) 'profile_image': _profileImage.value!.path,
      if (_panImage.value != null) 'pan_image': _panImage.value!.path,
      if (_gstImage.value != null) 'gst_image': _gstImage.value!.path,
      if (_shopActImage.value != null) 'shopact_image': _shopActImage.value!.path,
      if (_aadhaarImage.value != null) 'adharcard_image': _aadhaarImage.value!.path,
    };
    try {
      final response = await ApiClient.postMultipart(
        endpoint: '/api/users/${widget.userId}/update/',
        fields: fields,
        files: files,
        method: 'PATCH',
        requireAuth: true,
      );
      if (response['success'] == false) {
        throw Exception('${response['message'] ?? 'Could not save the user.'}');
      }
      if (Get.isRegistered<UserController>()) Get.find<UserController>().fetchUsers();
      if (!mounted) return;
      AppSnackbar.showSuccess(message: '${response['message'] ?? 'User updated successfully.'}'); // l10n-ignore: server text; fallback is a key
      Navigator.of(context).pop(true);
    } catch (e) {
      AppSnackbar.showError(message: e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final current = DateTime.tryParse(_dob);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 25),
      firstDate: DateTime(1940),
      lastDate: now.subtract(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _dob =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
    }
  }

  Widget _field(TextEditingController controller, String label,
      {TextInputType? keyboard,
      String? Function(String?)? validator,
      Widget? suffix,
      bool obscure = false,
      bool readOnly = false,
      List<TextInputFormatter>? formatters}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: formatters ?? (keyboard == TextInputType.emailAddress ? [lowerCaseEmailFormatter] : null),
        obscureText: obscure,
        readOnly: readOnly,
        validator: validator,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), suffixIcon: suffix),
      ),
    );
  }

  String _kycLabel(String status) => {
        'incomplete': 'Incomplete'.tr,
        'pending': 'Pending'.tr,
        'approved': 'Approved'.tr,
        'rejected': 'Rejected'.tr,
        'resubmission_required': 'Resubmission Required'.tr,
      }[status] ??
      (status.isEmpty ? '-' : status);

  @override
  Widget build(BuildContext context) {
    final roles = [
      ..._options.roles,
      // A role this admin cannot give (e.g. Super Admin) still shows as it is.
      if (_role.isNotEmpty && !_options.roles.any((role) => role.value == _role))
        UserFormOption(_role, UserController.roleLabel(_role)),
    ];
    return Scaffold(
      appBar: HeroHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: 'Edit User'.tr,
        subtitle: _loading ? 'Loading'.tr : _text('full_name').isNotEmpty ? _text('full_name') : _text('username'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
              : Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      UserFormSection('Account'.tr),
                      ReadOnlyUserField(label: 'Username'.tr, value: _text('username')),
                      _field(_email, 'Email'.tr, keyboard: TextInputType.emailAddress),
                      _field(_mobile, 'Mobile number *'.tr,
                          keyboard: TextInputType.phone,
                          formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                          validator: (v) => RegExp(r'^\d{10}$').hasMatch((v ?? '').trim())
                              ? null
                              : 'Enter a valid 10-digit mobile number'.tr),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DropdownButtonFormField<String>(
                          initialValue: roles.any((role) => role.value == _role) ? _role : null,
                          decoration: InputDecoration(labelText: 'Role'.tr, border: OutlineInputBorder()),
                          items: [for (final role in roles) DropdownMenuItem(value: role.value, child: Text(trServer(role.label)))],
                          onChanged: (value) => setState(() => _role = value ?? _role),
                        ),
                      ),
                      _field(_branch, 'Branch Code(s)'.tr,
                          readOnly: _options.activeBranchCode.isNotEmpty, formatters: [UpperCaseTextFormatter()]),
                      if (_role == 'sub_admin')
                        UserChoiceChips(
                          title: 'Custom Roles *'.tr,
                          options: _options.accessRoles,
                          selected: _accessRoleIds,
                          emptyText: 'Create roles from Settings > Roles first.'.tr,
                          keyPrefix: 'edit-user-access-role',
                        ),

                      UserFormSection('Personal Information'.tr),
                      _field(_firstName, 'First name *'.tr,
                          validator: (v) => (v ?? '').trim().isEmpty ? 'Enter the first name'.tr : null),
                      _field(_lastName, 'Last name'.tr),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DropdownButtonFormField<String>(
                          initialValue: const {'male', 'female', 'other'}.contains(_gender) ? _gender : null,
                          decoration: InputDecoration(labelText: 'Gender'.tr, border: OutlineInputBorder()),
                          items: [
                            DropdownMenuItem(value: 'male', child: Text('Male'.tr)),
                            DropdownMenuItem(value: 'female', child: Text('Female'.tr)),
                            DropdownMenuItem(value: 'other', child: Text('Other'.tr)),
                          ],
                          onChanged: (value) => setState(() => _gender = value ?? ''),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: _pickDob,
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Date of birth'.tr,
                              border: OutlineInputBorder(),
                              suffixIcon: Icon(Icons.calendar_month_outlined),
                            ),
                            child: Text(_dob.isEmpty ? '-' : _dob),
                          ),
                        ),
                      ),
                      _field(
                        _password,
                        'Password'.tr,
                        obscure: !_showPassword,
                        suffix: IconButton(
                          icon: Icon(_showPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                        ),
                      ),

                      UserFormSection('Business Information'.tr),
                      _field(_pan, 'PAN number'.tr, formatters: [UpperCaseTextFormatter()]),
                      _field(_gst, 'GST number'.tr, formatters: [UpperCaseTextFormatter()]),
                      _field(_company, 'Company name'.tr),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Autocomplete<String>(
                          initialValue: TextEditingValue(text: _brand.text),
                          optionsBuilder: (value) {
                            final query = value.text.trim().toLowerCase();
                            return _options.brands.where((brand) => brand.toLowerCase().contains(query));
                          },
                          onSelected: (brand) => _brand.text = brand,
                          fieldViewBuilder: (context, controller, focusNode, onSubmit) => TextFormField(
                            controller: controller,
                            focusNode: focusNode,
                            onChanged: (value) => _brand.text = value,
                            decoration: InputDecoration(labelText: 'Brand'.tr, border: OutlineInputBorder()),
                          ),
                        ),
                      ),
                      ReadOnlyUserField(label: 'KYC Status'.tr, value: _kycLabel(_text('kyc_status'))),
                      if (_text('kyc_rejection_reason').isNotEmpty)
                        ReadOnlyUserField(label: 'KYC Remarks'.tr, value: _text('kyc_rejection_reason')),
                      if (_isBuyerRole)
                        UserChoiceChips(
                          title: 'Assigned Categories (Buyer)'.tr,
                          options: _options.categories,
                          selected: _categoryIds,
                          emptyText: 'No categories yet.'.tr,
                          keyPrefix: 'edit-user-category',
                        ),
                      UserChoiceChips(
                        title: 'Tags (Optional, max @count)'.trParams({'count': '${_options.maxTags}'}),
                        options: _options.tags,
                        selected: _tagIds,
                        max: _options.maxTags,
                        emptyText: 'No User Tags yet. Create them under User Tags.'.tr,
                        keyPrefix: 'edit-user-tag',
                      ),

                      UserFormSection('Documents'.tr),
                      UserDocumentPicker(label: 'Profile Image'.tr, image: _profileImage, currentUrl: _text('profile_image')),
                      UserDocumentPicker(label: 'PAN Image'.tr, image: _panImage, currentUrl: _text('pan_image')),
                      UserDocumentPicker(label: 'GST Image'.tr, image: _gstImage, currentUrl: _text('gst_image')),
                      UserDocumentPicker(label: 'Shop Act Image'.tr, image: _shopActImage, currentUrl: _text('shopact_image')),
                      UserDocumentPicker(
                          label: 'Aadhaar Card Image'.tr, image: _aadhaarImage, currentUrl: _text('adharcard_image')),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          key: const Key('edit-user-save'),
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.save_outlined),
                          label: Text('Save Changes'.tr),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
