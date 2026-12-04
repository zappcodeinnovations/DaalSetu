import 'package:daalsetu/modules/kyc/model/my_kyc_model.dart';
import 'package:daalsetu/modules/kyc/view/kyc_document_tile.dart';
import 'package:daalsetu/modules/kyc/view/my_kyc_view.dart' show kycStatusColor;
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/services/my_kyc_service.dart';
import 'package:daalsetu/utils/app_snackbar.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:daalsetu/utils/background_refresh.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';

/// Admin KYC details: personal information, PAN and documents (preview / open), submission information,
/// verification history, previous submissions and the Approve / Reject / Request Resubmission actions.
class KycReviewScreen extends StatefulWidget {
  const KycReviewScreen({super.key, required this.userId, this.canReview = true});

  final int userId;
  final bool canReview;

  @override
  State<KycReviewScreen> createState() => _KycReviewScreenState();
}

class _KycReviewScreenState extends State<KycReviewScreen> {
  Map<String, dynamic>? _row;
  MyKycModel? _kyc;
  bool _loading = true;
  bool _acting = false;
  bool _changed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!BackgroundRefresh.active) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await MyKycService.adminDetails(widget.userId);
      final kyc = data['kyc'];
      if (!mounted) return;
      setState(() {
        _row = data;
        _kyc = MyKycModel.fromJson(kyc is Map ? Map<String, dynamic>.from(kyc) : const {});
        _loading = false;
      });
    } catch (e) {
      if (!mounted || BackgroundRefresh.active) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _date(dynamic value, {bool time = true}) {
    final parsed = value is DateTime ? value : DateTime.tryParse('${value ?? ''}')?.toLocal();
    if (parsed == null) return '-';
    return DateFormat(time ? 'dd MMM yyyy, hh:mm a' : 'dd MMM yyyy').format(parsed);
  }

  Future<void> _act(Future<Map<String, dynamic>> Function() call) async {
    setState(() => _acting = true);
    try {
      final result = await call();
      _changed = true;
      AppSnackbar.showSuccess(message: '${result['message'] ?? 'Saved.'}');
      await _load();
    } on ApiRequestException catch (e) {
      AppSnackbar.showError(message: e.message);
    } catch (e) {
      AppSnackbar.showError(message: e.toString());
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _approve() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Approve KYC?'),
        content: const Text('The user can then register their company.'),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Approve')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        ],
      ),
    );
    if (ok == true) await _act(() => MyKycService.approve(widget.userId));
  }

  Future<void> _reject() async {
    final remarks = await _askRemarks(
      title: 'Reject KYC',
      label: 'Rejection reason',
      hint: 'e.g. PAN card image is unclear. Please upload a clear and readable PAN card image.',
      action: 'Reject KYC',
    );
    if (remarks != null) await _act(() => MyKycService.reject(widget.userId, remarks));
  }

  Future<void> _requestResubmission() async {
    final choices = _kyc?.correctionChoices ?? const {};
    final selected = <String>{};
    final controller = TextEditingController();
    String? error;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          key: const Key('kyc-resubmission-dialog'),
          title: const Text('Request Resubmission'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('What needs correction?', style: TextStyle(fontWeight: FontWeight.w600)),
                for (final entry in choices.entries)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: selected.contains(entry.key),
                    title: Text(entry.value),
                    onChanged: (on) => setDialogState(() => on == true ? selected.add(entry.key) : selected.remove(entry.key)),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Remarks for the user *',
                    hintText: 'e.g. The uploaded PAN document is not readable. Please upload a clearer image.',
                    errorText: error,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () {
                if (selected.isEmpty) {
                  setDialogState(() => error = 'Choose what needs correction.');
                } else if (controller.text.trim().isEmpty) {
                  setDialogState(() => error = 'Enter the remarks for the user.');
                } else {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Request Resubmission'),
            ),
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ],
        ),
      ),
    );
    final remarks = controller.text.trim();
    controller.dispose();
    if (result == true) {
      await _act(() => MyKycService.requestResubmission(widget.userId, remarks, selected.toList()));
    }
  }

  Future<String?> _askRemarks({
    required String title,
    required String label,
    required String hint,
    required String action,
  }) async {
    final controller = TextEditingController();
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: '$label *',
              hintText: hint,
              errorText: error,
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                if (controller.text.trim().isEmpty) {
                  setDialogState(() => error = 'Enter the reason; the user sees it.');
                } else {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: Text(action),
            ),
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ],
        ),
      ),
    );
    final text = controller.text.trim();
    controller.dispose();
    return ok == true ? text : null;
  }

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: _load,
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(true);
      },
      child: Scaffold(
        appBar: HeroHeader(
          title: 'KYC Details',
          subtitle: 'Verify documents and decide',
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
            onPressed: () => _changed ? Navigator.of(context).pop(true) : goBackOrHome(context),
          ),
          trailing: IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _load,
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _kyc == null
                ? Center(child: Text(_error ?? 'KYC could not be loaded'))
                : _content(context, _kyc!),
        bottomNavigationBar: _kyc != null && _kyc!.isPending && widget.canReview
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          key: const Key('kyc-approve'),
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A)),
                          onPressed: _acting ? null : _approve,
                          child: const FittedBox(child: Text('Approve')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          key: const Key('kyc-reject'),
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
                          onPressed: _acting ? null : _reject,
                          child: const FittedBox(child: Text('Reject')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          key: const Key('kyc-request-resubmission'),
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD97706)),
                          onPressed: _acting ? null : _requestResubmission,
                          child: const FittedBox(child: Text('Resubmission')),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _content(BuildContext context, MyKycModel kyc) {
    final theme = Theme.of(context);
    final registration = kyc.registration;
    final submission = kyc.submission;
    final color = kycStatusColor(kyc.status);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${registration['full_name'] ?? _row?['name'] ?? ''}',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                child: Text(kyc.statusLabel, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _card(context, 'Personal Information', [
            _row2('Full Name', '${registration['full_name'] ?? '-'}'),
            _row2('Email', '${registration['email'] ?? '-'}'),
            _row2('Mobile Number', '${registration['mobile'] ?? '-'}'),
            _row2('Registration Date', _date(registration['registration_date'], time: false)),
            _row2('User ID', '${registration['username'] ?? '-'}'),
          ]),
          if (submission == null)
            _card(context, 'KYC', [Text('This user has not submitted KYC yet (${kyc.statusLabel}).')])
          else ...[
            _card(context, 'PAN Details', [
              _row2('PAN Number', submission.panNumber.isNotEmpty ? submission.panNumber : submission.panNumberMasked),
              _row2('Submission', 'v${submission.version}'),
            ]),
            _card(context, 'Documents', [
              for (final field in MyKycModel.documentFields)
                KycDocumentTile(
                  label: MyKycModel.documentLabels[field]!,
                  required: field == 'pan_document',
                  stored: submission.document(field),
                ),
              Text('Tap a document to preview it.', style: TextStyle(fontSize: 12, color: theme.disabledColor)),
            ]),
            _card(context, 'Submission Information', [
              _row2('KYC Submission Date', _date(submission.submittedAt)),
              _row2('Current KYC Status', kyc.statusLabel),
              if (submission.reviewedAt != null)
                _row2('Reviewed', '${_date(submission.reviewedAt)}${submission.reviewedBy.isNotEmpty ? ' by ${submission.reviewedBy}' : ''}'),
              if (submission.adminRemarks.isNotEmpty) _row2('Admin Remarks', submission.adminRemarks),
              if (submission.correctionLabels.isNotEmpty) _row2('To Correct', submission.correctionLabels.join(', ')),
            ]),
          ],
          if (kyc.history.isNotEmpty)
            _card(context, 'Verification History', [
              for (final entry in kyc.history)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${entry.actionLabel}${entry.version != null ? ' · v${entry.version}' : ''} → ${entry.toStatusLabel}',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${_date(entry.createdAt)}${entry.actor.isNotEmpty ? ' · ${entry.actor}' : ''}',
                          style: TextStyle(fontSize: 12, color: theme.disabledColor)),
                      if (entry.remarks.isNotEmpty) Text(entry.remarks),
                      if (entry.correctionLabels.isNotEmpty)
                        Text('Correct: ${entry.correctionLabels.join(', ')}', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
            ]),
          if (kyc.previousSubmissions.isNotEmpty)
            _card(context, 'Previous Submissions', [
              for (final item in kyc.previousSubmissions)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('v${item.version} · ${item.statusLabel}'),
                  subtitle: Text('PAN ${item.panNumber.isNotEmpty ? item.panNumber : item.panNumberMasked}'
                      '${item.adminRemarks.isNotEmpty ? '\n${item.adminRemarks}' : ''}'),
                  children: [
                    for (final doc in item.documents)
                      if (doc.uploaded) KycDocumentTile(label: doc.label, required: doc.required, stored: doc),
                  ],
                ),
            ]),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, String title, List<Widget> children) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _row2(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 130, child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey))),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
          ],
        ),
      );
}
