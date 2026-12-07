import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Sign in / sign up look, the same as the website's pages: wheat page, the full logo on a plain cream band,
/// deep orange for the action, gold accents.
class AuthColors {
  AuthColors._();

  static const page = Color(0xFFFBF4E6);
  static const paper = Color(0xFFFFFDF8);
  static const ink = Color(0xFF2E2110);
  static const muted = Color(0xFF7A6746);
  static const line = Color(0xFFE8DCC4);
  static const field = Color(0xFFFFFAF1);
  static const fieldLine = Color(0xFFE5C77D);
  static const action = Color(0xFFD14700);
  static const actionDark = Color(0xFFB33C00);
  static const gold = Color(0xFFF5B400);
  static const roast = Color(0xFF3B2A12);
  static const error = Color(0xFFB42318);
  static const errorBg = Color(0xFFFFF1EF);
  static const ok = Color(0xFF1F6B2A);
  static const okBg = Color(0xFFEFFAF1);
  static const info = Color(0xFF7A5410);
  static const infoBg = Color(0xFFFFF6E3);
}

/// The page frame: the logo and title on top, the form below on the wheat page.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.onBack,
    this.maxWidth = 460,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final VoidCallback? onBack;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AuthColors.page,
        resizeToAvoidBottomInset: true,
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _BrandBand(title: title, subtitle: subtitle, onBack: onBack)),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
                    child: SafeArea(top: false, child: child),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandBand extends StatelessWidget {
  const _BrandBand({required this.title, required this.subtitle, this.onBack});

  final String title;
  final String subtitle;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    // The full DaalSetu logo on a plain cream band, like the website's brand side.
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFF8EA),
        border: Border(bottom: BorderSide(color: AuthColors.line)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  height: 44,
                  child: onBack == null
                      ? null
                      : IconButton(
                          tooltip: 'Back',
                          onPressed: onBack,
                          icon: const Icon(Icons.arrow_back_rounded, color: AuthColors.ink),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Image.asset('assets/images/thumb_logo.png', height: 132, fit: BoxFit.contain),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 26, height: 1.2, fontWeight: FontWeight.w700, color: AuthColors.ink),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 14.5, height: 1.5, color: AuthColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled field: label above, the input, and its error below (from the check or from the server).
class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.controller,
    this.fieldKey,
    this.required = false,
    this.optional = false,
    this.hint,
    this.prefixIcon,
    this.prefixText,
    this.suffix,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.readOnly = false,
    this.valid = false,
    this.maxLength,
  });

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final bool required;
  final bool optional;
  final String? hint;
  final IconData? prefixIcon;
  final String? prefixText;
  final Widget? suffix;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool readOnly;

  /// Shows the green tick once the value passes.
  final bool valid;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthLabel(label, required: required, optional: optional),
        const SizedBox(height: 6),
        TextFormField(
          key: fieldKey,
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          inputFormatters: [
            ...?inputFormatters,
            if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          ],
          textCapitalization: textCapitalization,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          readOnly: readOnly,
          style: GoogleFonts.inter(fontSize: 15.5, color: AuthColors.ink),
          cursorColor: AuthColors.action,
          decoration: authInputDecoration(
            hint: hint,
            prefixIcon: prefixIcon,
            prefixText: prefixText,
            suffix: suffix ?? (valid ? const Icon(Icons.check_rounded, color: AuthColors.ok, size: 20) : null),
          ),
        ),
      ],
    );
  }
}

InputDecoration authInputDecoration({String? hint, IconData? prefixIcon, String? prefixText, Widget? suffix}) {
  OutlineInputBorder border(Color color, [double width = 1.5]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(fontSize: 15, color: const Color(0xFFA8946F)),
    filled: true,
    fillColor: AuthColors.field,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20, color: const Color(0xFFA27731)),
    prefixText: prefixText,
    prefixStyle: GoogleFonts.inter(fontSize: 15.5, fontWeight: FontWeight.w600, color: AuthColors.muted),
    suffixIcon: suffix,
    errorMaxLines: 3,
    errorStyle: GoogleFonts.inter(fontSize: 13, height: 1.35, color: AuthColors.error),
    border: border(AuthColors.fieldLine),
    enabledBorder: border(AuthColors.fieldLine),
    focusedBorder: border(AuthColors.action, 2),
    errorBorder: border(AuthColors.error),
    focusedErrorBorder: border(AuthColors.error, 2),
  );
}

class AuthLabel extends StatelessWidget {
  const AuthLabel(this.text, {super.key, this.required = false, this.optional = false});

  final String text;
  final bool required;
  final bool optional;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(
          text: text,
          children: [
            if (required) const TextSpan(text: ' *', style: TextStyle(color: AuthColors.error)),
            if (optional)
              const TextSpan(
                text: '  (optional)',
                style: TextStyle(color: AuthColors.muted, fontWeight: FontWeight.w500),
              ),
          ],
        ),
        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AuthColors.ink),
      );
}

/// The main action: deep orange, 50 px, a spinner while it works, disabled while busy.
class AuthButton extends StatelessWidget {
  const AuthButton({super.key, required this.label, required this.onPressed, this.loading = false, this.busyLabel});

  final String label;
  final String? busyLabel;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AuthColors.action,
          disabledBackgroundColor: AuthColors.action.withValues(alpha: .55),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading) ...[
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
              ),
              const SizedBox(width: 12),
            ],
            Text(loading ? (busyLabel ?? label) : label),
          ],
        ),
      ),
    );
  }
}

enum AuthBannerKind { error, success, info }

/// A message above the form (sign-in failed, account created, no connection).
class AuthBanner extends StatelessWidget {
  const AuthBanner(this.message, {super.key, this.kind = AuthBannerKind.error});

  final String message;
  final AuthBannerKind kind;

  @override
  Widget build(BuildContext context) {
    final (fg, bg, icon) = switch (kind) {
      AuthBannerKind.error => (AuthColors.error, AuthColors.errorBg, Icons.error_outline_rounded),
      AuthBannerKind.success => (AuthColors.ok, AuthColors.okBg, Icons.check_circle_outline_rounded),
      AuthBannerKind.info => (AuthColors.info, AuthColors.infoBg, Icons.info_outline_rounded),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: fg.withValues(alpha: .35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: fg, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: GoogleFonts.inter(fontSize: 14, height: 1.4, color: fg))),
          ],
        ),
      ),
    );
  }
}

/// The server's password rules (Django AUTH_PASSWORD_VALIDATORS), checked as you type. The server checks
/// them again, together with the list of common passwords.
class PasswordRules {
  PasswordRules._();

  static List<String> _personal(List<String> parts) =>
      parts.map((p) => p.trim().toLowerCase()).where((p) => p.length >= 3).toList();

  static bool longEnough(String v) => v.length >= 8;
  static bool notOnlyNumbers(String v) => v.isNotEmpty && !RegExp(r'^\d+$').hasMatch(v);
  static bool notPersonal(String v, List<String> parts) {
    final lower = v.toLowerCase();
    return v.isNotEmpty &&
        !_personal(parts).any((p) => lower == p || (lower.contains(p) && p.length / lower.length >= .7));
  }

  static String? error(String v, List<String> parts) {
    if (v.isEmpty) return 'Password is required.';
    if (!longEnough(v)) return 'Password must be at least 8 characters long.';
    if (!notOnlyNumbers(v)) return 'This password is entirely numeric.';
    if (!notPersonal(v, parts)) return 'The password is too similar to your name, email or mobile.';
    return null;
  }

  /// 0 (empty) to 4 (strong).
  static int score(String v, List<String> parts) {
    if (v.isEmpty) return 0;
    var s = 0;
    if (v.length >= 8) s++;
    if (v.length >= 12) s++;
    if (RegExp(r'[a-z]').hasMatch(v) && RegExp(r'[A-Z]').hasMatch(v)) s++;
    if (RegExp(r'\d').hasMatch(v) && RegExp(r'[^A-Za-z0-9]').hasMatch(v)) s++;
    if (error(v, parts) != null) s = s.clamp(0, 1);
    return s.clamp(1, 4);
  }
}

/// Strength bars and the rules with ticks under the password field.
class PasswordStrength extends StatelessWidget {
  const PasswordStrength({super.key, required this.password, required this.personal});

  final String password;
  final List<String> personal;

  @override
  Widget build(BuildContext context) {
    final score = PasswordRules.score(password, personal);
    const colors = [AuthColors.line, Color(0xFFC2410C), Color(0xFFD97706), Color(0xFF65A30D), AuthColors.ok];
    const labels = ['', 'Weak', 'Fair', 'Good', 'Strong'];
    Widget rule(String text, bool met) => Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Row(
            children: [
              Icon(met ? Icons.check_rounded : Icons.circle_outlined, size: met ? 15 : 8,
                  color: met ? AuthColors.ok : AuthColors.muted),
              SizedBox(width: met ? 6 : 9),
              Text(text, style: GoogleFonts.inter(fontSize: 13, color: met ? AuthColors.ok : AuthColors.muted)),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 1; i <= 4; i++) ...[
                if (i > 1) const SizedBox(width: 4),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 4,
                    decoration: BoxDecoration(
                      color: score >= i ? colors[score] : AuthColors.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (password.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Strength: ${labels[score]}',
                  style: GoogleFonts.inter(fontSize: 13, color: AuthColors.muted)),
            ),
          const SizedBox(height: 4),
          rule('At least 8 characters', PasswordRules.longEnough(password)),
          rule('Not only numbers', PasswordRules.notOnlyNumbers(password)),
          rule('Not your name, email or mobile', PasswordRules.notPersonal(password, personal)),
        ],
      ),
    );
  }
}

/// A plain text link (Forgot password?, Create an account).
class AuthLink extends StatelessWidget {
  const AuthLink(this.text, {super.key, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: AuthColors.action,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          textStyle: GoogleFonts.inter(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
        child: Text(text),
      );
}
