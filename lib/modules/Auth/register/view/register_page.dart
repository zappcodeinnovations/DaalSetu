import 'package:daalsetu/utils/mobile_number_formatter.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../comman/api_url.dart';
import '../../../../network/api_client.dart';
import '../../../../routes/app_routes.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../../utils/input_validators.dart';
import '../../widgets/auth_ui.dart';
import '../controller/register_controller.dart';

/// Create account: the website's sign-up fields and rules (POST /api/auth/register/). Fields are checked as
/// they are filled in and again on submit; the server's answers appear under their fields.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final RegisterController _controller = RegisterController();
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _submitted = false;
  String _banner = '';

  /// The server's errors per field (cleared when that field changes).
  final Map<String, String> _serverErrors = {};

  /// Keys for each form field, in top-to-bottom order, used to scroll to the first
  /// field that fails validation.
  final _firstNameKey = GlobalKey<FormFieldState<String>>();
  final _lastNameKey = GlobalKey<FormFieldState<String>>();
  final _emailKey = GlobalKey<FormFieldState<String>>();
  final _mobileKey = GlobalKey<FormFieldState<String>>();
  final _companyNameKey = GlobalKey<FormFieldState<String>>();
  final _roleKey = GlobalKey<FormFieldState<String>>();
  final _genderKey = GlobalKey<FormFieldState<String>>();
  final _branchCodeKey = GlobalKey<FormFieldState<String>>();
  final _passwordKey = GlobalKey<FormFieldState<String>>();
  final _confirmPasswordKey = GlobalKey<FormFieldState<String>>();

  List<GlobalKey<FormFieldState<String>>> get _fieldKeys => [
        _firstNameKey, _lastNameKey, _emailKey, _mobileKey, _companyNameKey,
        _roleKey, _genderKey, _branchCodeKey, _passwordKey, _confirmPasswordKey,
      ];

  Future<void> _scrollToFirstError() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    for (final key in _fieldKeys) {
      final state = key.currentState;
      if (state != null && state.hasError) {
        final ctx = key.currentContext;
        if (ctx != null) {
          await Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut, alignment: 0.2);
        }
        break;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _controller.passwordController.addListener(_refresh);
  }

  @override
  void dispose() {
    _controller.passwordController.removeListener(_refresh);
    _controller.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  List<String> get _personal => [
        _controller.firstNameController.text,
        _controller.lastNameController.text,
        _controller.emailController.text.split('@').first,
        _controller.mobileController.text,
      ];

  /// The field's own check, or what the server said about it.
  FormFieldValidator<String> _check(String name, String? Function(String value) rule) =>
      (value) => _serverErrors[name] ?? rule(value ?? '');

  void _changed(String name) {
    if (_serverErrors.remove(name) != null || _banner.isNotEmpty) {
      setState(() => _banner = '');
    }
  }

  String? _required(String value, String label) => value.trim().isEmpty ? '$label is required.' : null;

  Future<void> _openLink(String path) async {
    final uri = Uri.parse('${ApiUrls.baseUrl}$path');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      AppSnackbar.showError(message: 'Could not open the page.');
    }
  }

  Future<void> _submit() async {
    if (_controller.isLoading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _submitted = true;
      _banner = '';
    });
    final valid = _controller.formKey.currentState?.validate() ?? false;
    if (!valid || !_controller.acceptTerms) {
      _scrollToFirstError();
      return;
    }
    try {
      // register() marks itself busy before its first await: one request at a time, the button shows it.
      final registration = _controller.register();
      setState(() {});
      final message = await registration;
      if (message == null || !mounted) return;
      AppSnackbar.showSuccess(message: message);
      final mobile = _controller.mobileController.text.trim();
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (mounted) {
        Get.offAllNamed(AppRoutes.login, arguments: {'mobile': mobile, 'registered': true});
      }
    } on ApiRequestException catch (error) {
      if (!mounted) return;
      final fields = error.fieldErrors ?? const {};
      setState(() {
        for (final entry in fields.entries) {
          final key = entry.key.split('.').first;
          if (const {
            'first_name', 'last_name', 'email', 'mobile', 'company_name', 'role', 'branch_code', 'gender',
            'password', 'confirm_password', 'accept_terms',
          }.contains(key)) {
            _serverErrors[key] = entry.value;
          }
        }
        final general = fields.keys.every(_serverErrors.containsKey) && fields.isNotEmpty ? '' : error.message;
        _banner = general.isNotEmpty ? general : 'Please correct the highlighted fields.';
      });
      _controller.formKey.currentState?.validate();
      _scrollToFirstError();
    } catch (error) {
      if (mounted) setState(() => _banner = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final password = c.passwordController.text;
    return AuthScaffold(
      title: 'Create account',
      subtitle: 'Your account opens under your branch. Complete KYC after signing in to start trading.',
      onBack: () => Get.offNamed(AppRoutes.login),
      maxWidth: 560,
      child: AutofillGroup(
        child: Form(
          key: c.formKey,
          autovalidateMode: _submitted ? AutovalidateMode.always : AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_banner.isNotEmpty) AuthBanner(_banner),
              _pair(
                AuthField(
                  label: 'First name',
                  required: true,
                  controller: c.firstNameController,
                  fieldKey: _firstNameKey,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.givenName],
                  onChanged: (_) => _changed('first_name'),
                  validator: _check('first_name', (v) =>
                      _required(v, 'First name') ?? InputValidators.personName(v, label: 'First name')),
                ),
                AuthField(
                  label: 'Last name',
                  required: true,
                  controller: c.lastNameController,
                  fieldKey: _lastNameKey,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.familyName],
                  onChanged: (_) => _changed('last_name'),
                  validator: _check('last_name', (v) =>
                      _required(v, 'Last name') ?? InputValidators.personName(v, label: 'Last name')),
                ),
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Email',
                required: true,
                controller: c.emailController,
                fieldKey: _emailKey,
                keyboardType: TextInputType.emailAddress,
                maxLength: 254,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  TextInputFormatter.withFunction(
                      (oldValue, newValue) => newValue.copyWith(text: newValue.text.toLowerCase())),
                ],
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                onChanged: (_) => _changed('email'),
                validator: _check('email', (v) => InputValidators.email(v, required: true)),
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Mobile number',
                required: true,
                controller: c.mobileController,
                fieldKey: _mobileKey,
                prefixText: '+91  ',
                keyboardType: TextInputType.phone,
                // 10 digits only: an autofilled / pasted +91 or 0 is dropped, never kept.
                inputFormatters: const [MobileNumberFormatter()],
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber],
                onChanged: (_) => _changed('mobile'),
                validator: _check('mobile', (v) => mobileNumberError(v)),
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Company name',
                required: true,
                controller: c.companyNameController,
                fieldKey: _companyNameKey,
                maxLength: 200,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.organizationName],
                onChanged: (_) => _changed('company_name'),
                validator: _check('company_name', (v) =>
                    _required(v, 'Company name') ??
                    (v.trim().length < 2 ? 'Company name must be at least 2 characters.' : null)),
              ),
              const SizedBox(height: 16),
              _pair(
                _dropdown(
                  label: 'I am a',
                  required: true,
                  value: c.selectedRole,
                  hint: 'Choose your role',
                  icon: IconlyLight.profile,
                  items: RegisterController.roles,
                   validator: (v) => _serverErrors['role'] ?? (v == null ? 'Choose your role.' : null),
                   fieldKey: _roleKey,
                  onChanged: (v) => setState(() {
                    c.selectedRole = v;
                    _serverErrors.remove('role');
                  }),
                ),
                _dropdown(
                  label: 'Gender',
                  optional: true,
                  value: c.selectedGender,
                  hint: 'Prefer not to say',
                  icon: Icons.wc_outlined,
                  items: const {'male': 'Male', 'female': 'Female', 'other': 'Other'},
                   validator: (_) => _serverErrors['gender'],
                   fieldKey: _genderKey,
                  onChanged: (v) => setState(() => c.selectedGender = v),
                ),
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Branch code',
                required: true,
                controller: c.branchCodeController,
                fieldKey: _branchCodeKey,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_-]')),
                  TextInputFormatter.withFunction(
                      (oldValue, newValue) => newValue.copyWith(text: newValue.text.toUpperCase())),
                ],
                maxLength: 20,
                onChanged: (_) => _changed('branch_code'),
                validator: _check('branch_code', (v) => _required(v, 'Branch code')),
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Password',
                required: true,
                controller: c.passwordController,
                fieldKey: _passwordKey,
                maxLength: 128,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => _changed('password'),
                suffix: _toggle(_showPassword, () => setState(() => _showPassword = !_showPassword)),
                validator: _check('password', (v) => PasswordRules.error(v, _personal)),
              ),
              PasswordStrength(password: password, personal: _personal),
              const SizedBox(height: 16),
              AuthField(
                label: 'Confirm password',
                required: true,
                controller: c.confirmPasswordController,
                fieldKey: _confirmPasswordKey,
                maxLength: 128,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => _changed('confirm_password'),
                onSubmitted: (_) => _submit(),
                suffix: _toggle(
                    _showConfirmPassword, () => setState(() => _showConfirmPassword = !_showConfirmPassword)),
                validator: _check('confirm_password', (v) {
                  if (v.isEmpty) return 'Confirm your password.';
                  return v == c.passwordController.text ? null : 'Password and confirm password must match.';
                }),
              ),
              const SizedBox(height: 14),
              _terms(),
              const SizedBox(height: 18),
              AuthButton(
                label: 'Create account',
                busyLabel: 'Creating account',
                loading: c.isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Already have an account?', style: GoogleFonts.inter(fontSize: 14.5, color: AuthColors.muted)),
                  AuthLink('Sign in', onTap: () => Get.offNamed(AppRoutes.login)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _terms() {
    final error = _serverErrors['accept_terms'] ??
        (_submitted && !_controller.acceptTerms ? 'Please accept the Terms & Conditions.' : null);
    final link = GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AuthColors.action);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              key: const Key('register_accept_terms'),
              value: _controller.acceptTerms,
              onChanged: (v) => setState(() {
                _controller.acceptTerms = v ?? false;
                _serverErrors.remove('accept_terms');
              }),
              activeColor: AuthColors.action,
              side: BorderSide(color: error != null ? AuthColors.error : AuthColors.fieldLine, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text.rich(
                  TextSpan(
                    style: GoogleFonts.inter(fontSize: 14, height: 1.45, color: AuthColors.ink),
                    children: [
                      const TextSpan(text: 'I accept the '),
                      TextSpan(
                        text: 'Terms & Conditions',
                        style: link,
                        recognizer: TapGestureRecognizer()..onTap = () => _openLink('/terms-and-conditions/'),
                      ),
                      const TextSpan(text: ' and the '),
                      TextSpan(
                        text: 'Privacy Policy',
                        style: link,
                        recognizer: TapGestureRecognizer()..onTap = () => _openLink('/privacy-policy/'),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 2),
            child: Text(error, style: GoogleFonts.inter(fontSize: 13, color: AuthColors.error)),
          ),
      ],
    );
  }

  /// Two fields side by side on a wide screen, one under the other on a phone.
  Widget _pair(Widget left, Widget right) => LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 480
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: left), const SizedBox(width: 14), Expanded(child: right)],
              )
            : Column(children: [left, const SizedBox(height: 16), right]),
      );

  Widget _toggle(bool visible, VoidCallback onPressed) => IconButton(
        tooltip: visible ? 'Hide password' : 'Show password',
        onPressed: onPressed,
        icon: Icon(visible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: AuthColors.muted, size: 20),
      );

  Widget _dropdown({
    required String label,
    required String? value,
    required String hint,
    required IconData icon,
    required Map<String, String> items,
    required ValueChanged<String?> onChanged,
    FormFieldValidator<String>? validator,
    bool required = false,
    bool optional = false,
    Key? fieldKey,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthLabel(label, required: required, optional: optional),
        const SizedBox(height: 6),
         DropdownButtonFormField<String>(
           key: fieldKey,
          isExpanded: true,
          dropdownColor: AuthColors.paper,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AuthColors.muted),
          style: GoogleFonts.inter(fontSize: 15.5, color: AuthColors.ink),
          decoration: authInputDecoration(hint: hint, prefixIcon: icon),
          validator: validator,
          items: [
            for (final entry in items.entries) DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}
