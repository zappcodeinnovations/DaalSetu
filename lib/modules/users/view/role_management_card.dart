import 'package:daalsetu/l10n/server_text.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

import '../../../network/api_client.dart';
import '../../../utils/app_date.dart';
import '../../../utils/app_snackbar.dart';

/// Role Management (Admin / Super Admin): current role, one-time conversion of a Buyer or a Seller to
/// Buyer & Seller, and the conversion history. The server checks every rule; this card only shows them.
class RoleManagementCard extends StatefulWidget {
  const RoleManagementCard({super.key, required this.userId, this.onConverted});

  final int userId;
  final VoidCallback? onConverted;

  @override
  State<RoleManagementCard> createState() => _RoleManagementCardState();
}

class _RoleManagementCardState extends State<RoleManagementCard> {
  Map<String, dynamic>? _info;
  List<Map<String, dynamic>> _history = const [];
  bool _loading = true;
  bool _converting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.userId == 0) return;
    setState(() => _loading = true);
    try {
      final response = await ApiClient.get(
        endpoint: '/api/users/${widget.userId}/role-conversions/',
        requireAuth: true,
        suppressErrorDialog: true,
      );
      if (!mounted) return;
      if (response is Map) {
        setState(() {
          _info = Map<String, dynamic>.from(response['role_management'] as Map? ?? const {});
          _history = [
            for (final row in (response['history'] as List? ?? const []))
              if (row is Map) Map<String, dynamic>.from(row),
          ];
        });
      }
    } catch (_) {
      // Not an admin, or the user is outside this admin's branch: the card stays hidden.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _convert() async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Convert to Buyer & Seller'.tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              // Server text first (shown as sent); the app's own fallback is translated.
              '${_info?['confirm_message'] ?? 'Are you sure you want to convert this account into Seller + Buyer (Both)? This action can only be performed once and cannot be reversed.'.tr}', // l10n-ignore: server text
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: 'Reason (optional)'.tr,
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text('Cancel'.tr)),
            primary: FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text('Convert'.tr)),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true) return;

    setState(() => _converting = true);
    try {
      final response = await ApiClient.post(
        endpoint: '/api/users/${widget.userId}/convert-role/',
        body: {'reason': reason},
        requireAuth: true,
        suppressErrorDialog: true,
      );
      AppSnackbar.showSuccess(message: '${response['message'] ?? 'Account converted to Buyer & Seller.'}'); // l10n-ignore: server text; fallback is a key
      await _load();
      widget.onConverted?.call();
    } catch (error) {
      AppSnackbar.showError(message: error.toString());
    } finally {
      if (mounted) setState(() => _converting = false);
    }
  }

  void _showHistory() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Conversion History'.tr, style: Theme.of(sheetContext).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (_history.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('No role conversion yet.'.tr),
                )
              else
                for (final row in _history)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.swap_horiz_rounded),
                    title: Text('${trServer('${row['previous_role_label']}')} → ${trServer('${row['new_role_label']}')}'),
                    subtitle: Text([
                      'By @name'.trParams({'name': '${row['converted_by'] ?? '-'}'}),
                      AppDate.dateTime(row['converted_at']?.toString()),
                      if ('${row['reason'] ?? ''}'.isNotEmpty) 'Reason: @reason'.trParams({'reason': '${row['reason']}'}),
                      'Status: @status'.trParams({'status': '${row['status'] == 'successful' ? 'Successful'.tr : row['status']}'}),
                    ].join('\n')),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    if (_loading && info == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(minHeight: 2),
      );
    }
    if (info == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final status = '${info['conversion_status'] ?? ''}';
    final statusColor = status == 'eligible'
        ? const Color(0xFF2E7D32)
        : (status == 'already_converted' ? const Color(0xFF1565C0) : Colors.grey);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.manage_accounts_outlined, size: 18),
              const SizedBox(width: 8),
              Text('Role Management'.tr, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          _row('Current Role'.tr, trServer('${info['current_role_label'] ?? '-'}')),
          _row('Conversion Status'.tr, trServer('${info['conversion_status_label'] ?? '-'}'), color: statusColor),
          if (info['converted_at'] != null) _row('Converted On'.tr, AppDate.dateTime(info['converted_at'].toString())),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (info['can_convert'] == true)
                FilledButton.icon(
                  onPressed: _converting ? null : _convert,
                  icon: _converting
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: Text('Convert to Buyer & Seller'.tr),
                ),
              OutlinedButton.icon(
                onPressed: _showHistory,
                icon: const Icon(Icons.history_rounded, size: 18),
                label: Text('View History'.tr),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(color: Colors.grey))),
            Text(value, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      );
}
