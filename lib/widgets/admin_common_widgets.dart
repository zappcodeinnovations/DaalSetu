import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';

class AdminSearchBar extends StatelessWidget {
  const AdminSearchBar({
    super.key,
    required this.onChanged,
    this.controller,
    this.onClear,
    this.hint = 'Search',
  });

  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final VoidCallback? onClear;
  final String hint;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    onChanged: onChanged,
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: const Icon(Icons.search_rounded),
      suffixIcon: controller != null
          ? ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller!,
              builder: (context, value, _) {
                if (value.text.isEmpty) return const SizedBox.shrink();
                return IconButton(
                  icon: const Icon(Icons.clear_rounded),
                  tooltip: 'Clear search',
                  onPressed: () {
                    controller!.clear();
                    onClear?.call();
                    onChanged('');
                  },
                );
              },
            )
          : null,
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

class AdminLoadingWidget extends StatelessWidget {
  const AdminLoadingWidget({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class AdminEmptyWidget extends StatelessWidget {
  const AdminEmptyWidget({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 68,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 14),
          Text(
            'No $title found',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

class AdminErrorWidget extends StatelessWidget {
  const AdminErrorWidget({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 62,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

Future<bool> showAdminDeleteDialog(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => _AdminDeleteDialogFrame(
        content: const Text(
          'Are you sure you want to delete this?',
          textAlign: TextAlign.center,
        ),
        onDelete: () => Navigator.pop(context, true),
        onCancel: () => Navigator.pop(context, false),
      ),
    ) ??
    false;

/// Delete that asks for the signed-in user's own account password (Branch Master, same as the web page):
/// a password field, "Forgot password?" (opens the reset screen) and the server's answer under the field.
/// [onConfirm] deletes and returns the message to show (e.g. "Incorrect account password."), or null
/// once deleted; the dialog then closes with true.
Future<bool> showAdminPasswordDeleteDialog(
  BuildContext context, {
  required Future<String?> Function(String password) onConfirm,
  String message = 'Are you sure you want to delete this?',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => AdminPasswordDeleteDialog(message: message, onConfirm: onConfirm),
    ) ??
    false;

class AdminPasswordDeleteDialog extends StatefulWidget {
  const AdminPasswordDeleteDialog({
    super.key,
    required this.onConfirm,
    this.message = 'Are you sure you want to delete this?',
  });

  final Future<String?> Function(String password) onConfirm;
  final String message;

  @override
  State<AdminPasswordDeleteDialog> createState() => _AdminPasswordDeleteDialogState();
}

class _AdminPasswordDeleteDialogState extends State<AdminPasswordDeleteDialog> {
  final _password = TextEditingController();
  final _focus = FocusNode();
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Show [error] under the field and put the cursor back in it with the text selected, ready to retype.
  void _showError(String error) {
    setState(() {
      _busy = false;
      _error = error;
    });
    _focus.requestFocus();
    _password.selection = TextSelection(baseOffset: 0, extentOffset: _password.text.length);
  }

  Future<void> _confirm() async {
    if (_busy) return;
    final password = _password.text;
    if (password.isEmpty) {
      _showError('Enter your account password to confirm.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onConfirm(password);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
      return;
    }
    _showError(error);
  }

  @override
  Widget build(BuildContext context) => _AdminDeleteDialogFrame(
    busy: _busy,
    onDelete: _confirm,
    onCancel: () => Navigator.pop(context, false),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.message, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        TextField(
          key: const Key('delete-password-field'),
          controller: _password,
          focusNode: _focus,
          obscureText: _hidden,
          autofocus: true,
          // read-only (not disabled) while deleting, so the field keeps focus for a retry
          readOnly: _busy,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _confirm(),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            labelText: 'Your account password',
            helperText: 'The password of the account you are signed in with.',
            helperMaxLines: 2,
            errorText: _error,
            errorMaxLines: 3,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            suffixIcon: IconButton(
              tooltip: _hidden ? 'Show password' : 'Hide password',
              icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _hidden = !_hidden),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            key: const Key('delete-forgot-password'),
            onPressed: _busy ? null : () => Get.toNamed(AppRoutes.forgot_password),
            child: const Text('Forgot password?'),
          ),
        ),
      ],
    ),
  );
}

/// The look of the delete dialogs: the red icon, the title and Delete first, Cancel second (the app's
/// dialog rule).
class _AdminDeleteDialogFrame extends StatelessWidget {
  const _AdminDeleteDialogFrame({
    required this.content,
    required this.onDelete,
    required this.onCancel,
    this.busy = false,
  });

  final Widget content;
  final VoidCallback onDelete;
  final VoidCallback onCancel;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return AlertDialog(
      // scrolls when the keyboard is up, in landscape or with large text
      scrollable: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      icon: Center(
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: theme.colorScheme.error.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.delete_outline_rounded,
            color: theme.colorScheme.error,
            size: 26,
          ),
        ),
      ),
      title: const Text(
        'Delete record',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        textAlign: TextAlign.center,
      ),
      content: DefaultTextStyle.merge(
        style: TextStyle(
          fontSize: 14,
          color: isDark ? const Color(0xFFCBD5E1) : Colors.black87,
        ),
        child: content,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      actions: [
        Row(
          children: [
            Expanded(
              child: FilledButton(
                key: const Key('delete-dialog-confirm'),
                onPressed: busy ? null : onDelete,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  // while deleting it stays red (not the grey disabled look) so the spinner stays visible
                  disabledBackgroundColor: theme.colorScheme.error.withValues(alpha: 0.75),
                  disabledForegroundColor: theme.colorScheme.onError,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: busy
                    ? SizedBox.square(
                        dimension: 20, // the label's height: the button does not jump
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onError,
                          semanticsLabel: 'Deleting',
                        ),
                      )
                    : const Text(
                        'Delete',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: busy ? null : onCancel,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(
                    color: isDark ? const Color(0xFF334155) : Colors.grey.shade300,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
