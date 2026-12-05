import 'package:daalsetu/utils/email_input.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../network/api_client.dart';
import '../../../services/tag_services.dart';
import '../../../services/users_services.dart';
import '../../../utils/app_snackbar.dart';
import '../../../widgets/hero_header.dart';
import '../controller/user_controller.dart';
import '../model/tag_model.dart';

/// Admin / Super Admin: edit a user (User Management). Same server update as the web panel's Edit User
/// (`/api/users/<id>/update/`). The server replaces what it is sent, so everything this screen does not show
/// (role, branches, company, brand, a buyer's categories, a sub admin's roles) is sent back unchanged.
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
  final _pan = TextEditingController();
  final _gst = TextEditingController();
  final _password = TextEditingController();

  Map<String, dynamic> _user = const {};
  List<Tag> _userTags = const [];
  final Set<int> _tagIds = {};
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
    for (final controller in [_firstName, _lastName, _email, _mobile, _pan, _gst, _password]) {
      controller.dispose();
    }
    super.dispose();
  }

  String _text(String key) {
    final value = _user[key];
    return value == null || '$value' == 'null' ? '' : '$value';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.get(endpoint: '/api/users/${widget.userId}/', requireAuth: true),
        TagService.fetchTags().catchError((_) => <Tag>[]),
      ]);
      final raw = results[0];
      if (raw is! Map) throw Exception('User not found.');
      _user = Map<String, dynamic>.from(raw);
      _userTags = results[1] as List<Tag>;
      _firstName.text = _text('first_name');
      _lastName.text = _text('last_name');
      _email.text = _text('email');
      _mobile.text = _text('mobile');
      _pan.text = _text('pan_number');
      _gst.text = _text('gst_number');
      _password.text = _text('char_password');
      _gender = _text('gender').toLowerCase();
      _dob = _text('dob');
      _tagIds
        ..clear()
        ..addAll([
          for (final tag in (_user['tags'] is List ? _user['tags'] as List : const []))
            if (tag is Map && int.tryParse('${tag['id']}') != null) int.parse('${tag['id']}'),
        ]);
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<int> _ids(dynamic list) => [
        for (final item in (list is List ? list : const []))
          if (item is Map && int.tryParse('${item['id']}') != null)
            int.parse('${item['id']}')
          else if (int.tryParse('$item') != null)
            int.parse('$item'),
      ];

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final branchCodes = (_user['branch_codes'] is List) ? (_user['branch_codes'] as List).join(',') : '';
    final payload = <String, dynamic>{
      // Shown on this screen.
      'first_name': _firstName.text.trim(),
      'last_name': _lastName.text.trim(),
      'email': _email.text.trim(),
      'mobile': _mobile.text.trim(),
      'pan_number': _pan.text.trim().toUpperCase(),
      'gst_number': _gst.text.trim().toUpperCase(),
      'gender': _gender,
      'dob': _dob,
      'char_password': _password.text.trim(),
      'tag_ids': _tagIds.toList(),
      // Not shown here: sent back as they are, so the save does not clear them.
      'role': _text('role'),
      'branch_code': branchCodes.isNotEmpty ? branchCodes : _text('branch_code'),
      'company_name': _text('company_name'),
      'brand': _text('brand'),
      'assigned_category_ids': _ids(_user['assigned_category_ids']),
      'access_role_ids': _ids(_user['access_roles']),
    };
    try {
      final response = await UserService.updateUser(widget.userId, payload);
      if (response['success'] == false) {
        throw Exception('${response['message'] ?? 'Could not save the user.'}');
      }
      if (Get.isRegistered<UserController>()) Get.find<UserController>().fetchUsers();
      if (!mounted) return;
      AppSnackbar.showSnackBar(
        context,
        SnackBar(content: Text('${response['message'] ?? 'User updated successfully.'}')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.showSnackBar(
        context,
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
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
      {TextInputType? keyboard, String? Function(String?)? validator, Widget? suffix, bool obscure = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: keyboard == TextInputType.emailAddress ? [lowerCaseEmailFormatter] : null,
        obscureText: obscure,
        validator: validator,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), suffixIcon: suffix),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBuyerOrSeller = const {'buyer', 'seller', 'both_sellerandbuyer'}.contains(_text('role'));
    return Scaffold(
      appBar: HeroHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: 'Edit User',
        subtitle: _loading ? 'Loading...' : _text('full_name').isNotEmpty ? _text('full_name') : _text('username'),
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
                      _field(_firstName, 'First name *',
                          validator: (v) => (v ?? '').trim().isEmpty ? 'Enter the first name' : null),
                      _field(_lastName, 'Last name'),
                      _field(_email, 'Email', keyboard: TextInputType.emailAddress),
                      _field(_mobile, 'Mobile number *', keyboard: TextInputType.phone,
                          validator: (v) => RegExp(r'^\d{10}$').hasMatch((v ?? '').trim())
                              ? null
                              : 'Enter a valid 10-digit mobile number'),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DropdownButtonFormField<String>(
                          initialValue: const {'male', 'female', 'other'}.contains(_gender) ? _gender : null,
                          decoration: const InputDecoration(labelText: 'Gender', border: OutlineInputBorder()),
                          items: const [
                            DropdownMenuItem(value: 'male', child: Text('Male')),
                            DropdownMenuItem(value: 'female', child: Text('Female')),
                            DropdownMenuItem(value: 'other', child: Text('Other')),
                          ],
                          onChanged: (value) => setState(() => _gender = value ?? ''),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: _pickDob,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Date of birth',
                              border: OutlineInputBorder(),
                              suffixIcon: Icon(Icons.calendar_month_outlined),
                            ),
                            child: Text(_dob.isEmpty ? '-' : _dob),
                          ),
                        ),
                      ),
                      _field(_pan, 'PAN number'),
                      _field(_gst, 'GST number'),
                      _field(
                        _password,
                        'Password',
                        obscure: !_showPassword,
                        suffix: IconButton(
                          icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                      if (isBuyerOrSeller) ...[
                        const SizedBox(height: 4),
                        Text('User Tags', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(
                          'Buyers and sellers with the same tag see each other\'s offers.',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        if (_userTags.isEmpty)
                          const Text('No User Tags yet. Create them under User Tags.')
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final tag in _userTags)
                                FilterChip(
                                  key: Key('edit-user-tag-${tag.id}'),
                                  label: Text(tag.tagName),
                                  selected: _tagIds.contains(tag.id),
                                  onSelected: (on) => setState(() => on ? _tagIds.add(tag.id) : _tagIds.remove(tag.id)),
                                ),
                            ],
                          ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          key: const Key('edit-user-save'),
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.save_outlined),
                          label: const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
