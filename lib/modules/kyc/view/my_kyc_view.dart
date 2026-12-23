import 'dart:io';
import 'dart:typed_data';

import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/widgets/profile_photo_cropper.dart';
import 'package:path_provider/path_provider.dart';
import 'package:daalsetu/modules/seller/company/view/seller_company_view.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/services/my_kyc_service.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/utils/tax_id_formatters.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../model/my_kyc_model.dart';
import 'kyc_document_tile.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';

/// Opens the company registration screen of the user's panel (after KYC approval).
Future<void> openCompanyRegistration() async {
  final role = (await AppPreferences.getRole() ?? '').toLowerCase();
  // Waits until the company screen closes, so callers can refresh afterwards.
  if (role == 'transporter') {
    await Get.toNamed(AppRoutes.transporterCompany);
  } else {
    await Get.to(() => const SellerCompanyView());
  }
}

Color kycStatusColor(String status) {
  switch (status) {
    case 'approved':
      return const Color(0xFF16A34A);
    case 'rejected':
      return const Color(0xFFDC2626);
    case 'resubmission_required':
      return const Color(0xFFD97706);
    case 'pending':
      return const Color(0xFF0284C7);
    default:
      return const Color(0xFF64748B);
  }
}

/// My KYC: registration details (read-only), PAN number + PAN image (mandatory), Aadhaar and GST images
/// (optional), submit; then the status, the admin's remarks and the correction / resubmission flow.
class MyKycView extends StatefulWidget {
  /// How many My KYC screens are open: the KYC popup waits while one is.
  static int openCount = 0;

  const MyKycView({super.key});

  @override
  State<MyKycView> createState() => _MyKycViewState();
}

class _MyKycViewState extends State<MyKycView> {
  final _pan = TextEditingController();

  /// Where each field is, so that Submit can scroll to the first one with an error.
  final _fieldKeys = {for (final field in ['pan_number', ...MyKycModel.documentFields]) field: GlobalKey()};
  MyKycModel? _kyc;
  int _request = 0;
  bool _loading = true;
  bool _submitting = false;
  String? _loadError;
  final Map<String, String> _picked = {};
  final Set<String> _remove = {};
  Map<String, String> _errors = {};

  /// The document slot being filled (a camera photo takes a moment to come back): shows a spinner at once.
  String? _picking;

  @override
  void initState() {
    super.initState();
    MyKycView.openCount++; // no KYC popup on top of this screen (or its dialogs)
    _load();
  }

  @override
  void dispose() {
    MyKycView.openCount--;
    _pan.dispose();
    super.dispose();
  }

  Future<void> _load({bool preserveDraft = false}) async {
    if (_submitting || (preserveDraft && _loading)) return;
    final request = ++_request;
    if (!preserveDraft) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    } else {
      _loadError = null;
    }
    try {
      final kyc = await MyKycService.fetch();
      if (!mounted || request != _request) return;
      if (_kyc?.status != kyc.status && Get.isRegistered<ProfileController>()) {
        Get.find<ProfileController>().fetchProfile(silent: true);
      }
      setState(() {
        _kyc = kyc;
        if (!preserveDraft) {
          final submitted = kyc.submission?.panNumber ?? '';
          _pan.text = submitted.isNotEmpty ? submitted : kyc.profilePanNumber;
          _picked.clear();
          _remove.clear();
          _errors = {};
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _refreshDraft() => _load(preserveDraft: true);

  Future<void> _pick(String field) async {
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheet, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheet, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Choose a PDF'),
              onTap: () => Navigator.pop(sheet, 'pdf'),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    String? path;
    setState(() => _picking = field);
    try {
      if (source == 'pdf') {
        final result = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['pdf']);
        path = result?.files.single.path;
      } else {
        final image = await ImagePicker().pickImage(
          source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
        );
        path = image?.path;
      }
    } finally {
      if (mounted) setState(() => _picking = null);
    }
    if (path == null || !mounted) return;
    final validationError = await validateKycDocumentFile(path);
    if (validationError != null) {
      if (mounted) setState(() => _errors[field] = validationError);
      _showFirstError();
      return;
    }
    setState(() {
      _picked[field] = path!;
      _remove.remove(field);
      _errors.remove(field);
    });
  }

  /// Crop the picked image (any part of it) before it is submitted.
  Future<void> _crop(String field) async {
    final path = _picked[field];
    if (path == null || path.toLowerCase().endsWith('.pdf')) return;
    final bytes = await File(path).readAsBytes();
    final Uint8List? cropped = await showDocumentCropper(bytes);
    if (cropped == null || !mounted) return;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/kyc_${field}_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await file.writeAsBytes(cropped);
    final validationError = await validateKycDocumentFile(file.path);
    if (validationError != null) {
      if (mounted) setState(() => _errors[field] = validationError);
      _showFirstError();
      return;
    }
    if (mounted) setState(() => _picked[field] = file.path);
  }

  Future<void> _submit() async {
    final kyc = _kyc;
    if (kyc == null) return;
    final errors = <String, String>{};
    final panError = MyKycModel.panError(_pan.text);
    if (panError != null) errors['pan_number'] = panError;
    for (final entry in _picked.entries) {
      final validationError = await validateKycDocumentFile(entry.value);
      if (validationError != null) errors[entry.key] = validationError;
    }
    final storedPan = kyc.submission?.document('pan_document')?.uploaded == true;
    if (!_picked.containsKey('pan_document') && !storedPan) errors['pan_document'] = 'PAN card image is required.';
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      _showFirstError();
      return;
    }
    setState(() {
      _request++; // Ignore any pre-submission response still in flight.
      _submitting = true;
      _errors = {};
    });
    try {
      await MyKycService.submit(panNumber: _pan.text, files: Map.of(_picked), remove: Set.of(_remove));
      if (!mounted) return;
      // The success dialog already says "pending": the "KYC Verification Pending" popup is not shown again
      // this session, and the Submit button stops spinning behind the dialog.
      KycStatusGate.shownThisSession.add('${_kyc?.registration['user_id'] ?? ''}|pending');
      setState(() => _submitting = false);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          key: const Key('kyc-submitted-dialog'),
          icon: const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 48),
          title: const Text('KYC submitted'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Your KYC is submitted. Please wait for Admin approval.',
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 12),
              // A status, not a button: a soft amber badge with a clock.
              DecoratedBox(
                key: Key('kyc-submitted-status'),
                decoration: BoxDecoration(
                  color: Color(0x1FD97706),
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule_rounded, size: 15, color: Color(0xFFB45309)),
                      SizedBox(width: 6),
                      Text(
                        'Verification Pending',
                        style: TextStyle(color: Color(0xFFB45309), fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('OK')),
            ),
          ],
        ),
      );
      if (mounted) await _load();
    } on ApiRequestException catch (e) {
      if (!mounted) return;
      setState(() => _errors = {...?e.fieldErrors, if ((e.fieldErrors ?? {}).isEmpty) 'non_field': e.message});
      _showFirstError();
    } catch (e) {
      if (mounted) setState(() => _errors = {'non_field': e.toString()});
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showFirstError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final entry in _fieldKeys.entries) {
        final target = entry.value.currentContext;
        if (_errors.containsKey(entry.key) && target != null) {
          Scrollable.ensureVisible(target, alignment: 0.1, duration: const Duration(milliseconds: 300));
          return;
        }
      }
    });
  }

  String _date(dynamic value, {bool time = false}) {
    final parsed = value is DateTime ? value : DateTime.tryParse('${value ?? ''}')?.toLocal();
    if (parsed == null) return '-';
    return DateFormat(time ? 'dd MMM yyyy, hh:mm a' : 'dd MMM yyyy').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return PageAutoRefresh(
      refreshOnOpen: false,
      onRefresh: _refreshDraft,
      child: Scaffold(
      appBar: HeroHeader(
        title: 'My KYC'.tr,
        subtitle: 'Verify your identity to register your company'.tr,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        trailing: IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          onPressed: _refreshDraft,
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _kyc == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_loadError ?? 'KYC could not be loaded', textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: _load, child: const Text('Retry')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(onRefresh: _refreshDraft, child: _content(context, _kyc!)),
      ),
    );
  }

  Widget _content(BuildContext context, MyKycModel kyc) {
    final theme = Theme.of(context);
    final editable = kyc.canSubmit;
    final statusColor = kycStatusColor(kyc.status);
    final registration = kyc.registration;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(
          children: [
            Expanded(child: Text('KYC Status'.tr, style: theme.textTheme.titleMedium)),
            Container(
              key: const Key('kyc-status-badge'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(kyc.statusLabel.tr, style: TextStyle(color: statusColor, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _statusNote(context, kyc),
        if (kyc.isApproved) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              key: const Key('kyc-register-company'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A)),
              onPressed: openCompanyRegistration,
              icon: const Icon(Icons.apartment_rounded),
              label: Text('Register'.tr),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (kyc.adminRemarks.isNotEmpty) _remarks(context, kyc),
        _section(context, 'A', 'Registration Details'.tr, [
          _readOnly('Full Name'.tr, '${registration['full_name'] ?? '-'}'),
          _readOnly('Email Address'.tr, '${registration['email'] ?? '-'}'),
          _readOnly('Mobile Number'.tr, '${registration['mobile'] ?? '-'}'),
          _readOnly('Registration Date'.tr, _date(registration['registration_date'])),
          _readOnly('User ID'.tr, '${registration['username'] ?? registration['mobile'] ?? '-'}'),
          Text('These details come from your registration and cannot be changed here.'.tr,
              style: TextStyle(fontSize: 12, color: theme.disabledColor)),
        ]),
        _section(context, 'B', 'Personal PAN Details'.tr, [
          SizedBox(key: _fieldKeys['pan_number']),
          TextField(
            key: const Key('kyc-pan-number'),
            controller: _pan,
            readOnly: !editable,
            canRequestFocus: editable,  // a read-only field takes no focus, cursor or Tab
            maxLength: 10,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: const [TaxIdInputFormatter.pan()],
            onChanged: (_) {
              if (_errors.containsKey('pan_number')) setState(() => _errors.remove('pan_number'));
            },
            decoration: InputDecoration(
              labelText: 'PAN Number *'.tr,
              hintText: 'ABCDE1234F',
              counterText: '',   // no 0/10 counter
              suffixIcon: !editable ? const Icon(Icons.lock_outline, size: 18) : null,
              errorText: _errors['pan_number'],
              errorMaxLines: 3,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              enabledBorder: kyc.correctionFields.contains('pan_number')
                  ? OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFF59E0B), width: 1.5),
                    )
                  : null,
            ),
          ),
        ]),
        _section(context, 'C', 'Documents'.tr, [
          for (final field in MyKycModel.documentFields) ...[
            SizedBox(key: _fieldKeys[field]),
            KycDocumentTile(
              key: Key('kyc-doc-$field'),
              label: MyKycModel.documentLabels[field]!.tr,
              required: field == 'pan_document',
              stored: kyc.submission?.document(field),
              pickedPath: _picked[field],
              flagged: kyc.correctionFields.contains(field),
              removed: _remove.contains(field),
              editable: editable,
              error: _errors[field],
              busy: _picking == field,
              onPick: () => _pick(field),
              onCrop: () => _crop(field),
              onClearPicked: () => setState(() => _picked.remove(field)),
              onToggleRemove: () => setState(() => _remove.contains(field) ? _remove.remove(field) : _remove.add(field)),
            ),
          ],
        ]),
        if (_errors['non_field'] != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(_errors['non_field']!, style: TextStyle(color: theme.colorScheme.error)),
          ),
        if (editable)
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              key: const Key('kyc-submit'),
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded),
              label: Text(kyc.status == 'incomplete' ? 'Submit KYC' : 'Resubmit KYC'),
            ),
          ),
        if (kyc.history.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('KYC History', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final entry in kyc.history)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.circle, size: 10, color: theme.colorScheme.primary),
              title: Text('${entry.actionLabel} · ${entry.toStatusLabel}'),
              subtitle: Text([
                _date(entry.createdAt, time: true),
                if (entry.actor.isNotEmpty) 'by ${entry.actor}',
                if (entry.remarks.isNotEmpty) entry.remarks,
              ].join('\n')),
            ),
        ],
      ]),
    );
  }

  Widget _statusNote(BuildContext context, MyKycModel kyc) {
    // Approved and the company is registered: nothing left to tell the user.
    if (kyc.status == 'approved' && kyc.companyRegistered) return const SizedBox.shrink();
    final (String text, Color color) = switch (kyc.status) {
      'pending' => ('Your KYC is submitted and waiting for Admin approval.', const Color(0xFF0284C7)),
      'approved' => ('Your KYC is approved. You can now register your company.', const Color(0xFF16A34A)),
      'rejected' => ('Your KYC was rejected. Correct your details and resubmit.', const Color(0xFFDC2626)),
      'resubmission_required' => ('The Admin asked for corrections. Update the marked items and resubmit.', const Color(0xFFD97706)),
      _ => (
          'Please enter your PAN number and upload your PAN card photo. Aadhaar and GST documents are optional.',
          const Color(0xFF64748B)
        ),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
      child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
    );
  }

  Widget _remarks(BuildContext context, MyKycModel kyc) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final rejected = kyc.status == 'rejected';
    final color = rejected ? const Color(0xFFDC2626) : const Color(0xFFD97706);
    final labels = kyc.correctionLabels;

    IconData iconForLabel(String label) {
      final lower = label.toLowerCase();
      if (lower.contains('pan') && lower.contains('number')) {
        return Icons.badge_outlined;
      }
      if (lower.contains('image') || lower.contains('certificate') || lower.contains('document')) {
        return Icons.description_outlined;
      }
      if (lower.contains('date') || lower.contains('dob')) {
        return Icons.calendar_today_outlined;
      }
      return Icons.error_outline_rounded;
    }

    return Container(
      key: const Key('kyc-admin-remarks'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rejected ? 'Reason provided by Admin' : "Admin's Remarks",
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
              ),
              if (!rejected || labels.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.24 : 0.14),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.warning_amber_rounded, size: 12, color: color),
                      const SizedBox(width: 4),
                      Text(
                        'Action Required',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          if (kyc.adminRemarks.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              kyc.adminRemarks,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ],
          if (labels.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: color.withValues(alpha: 0.2)),
            const SizedBox(height: 10),
            for (var i = 0; i < labels.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _remarkItem(
                      context,
                      iconForLabel(labels[i]),
                      labels[i],
                      color,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: i + 1 < labels.length
                        ? _remarkItem(
                            context,
                            iconForLabel(labels[i + 1]),
                            labels[i + 1],
                            color,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _remarkItem(BuildContext context, IconData icon, String label, Color accent) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.5),
          child: Icon(icon, size: 15, color: accent),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _section(BuildContext context, String step, String title, List<Widget> children) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: const Color(0xFFFFF3E0),
                child: Text(step, style: const TextStyle(color: Color(0xFFE65100), fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _readOnly(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: TextEditingController(text: value),
          readOnly: true,
          enableInteractiveSelection: true,
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            suffixIcon: const Icon(Icons.lock_outline_rounded, size: 16),
          ),
        ),
      );
}

const int kycDocumentMaxBytes = 2 * 1024 * 1024;

/// Validates a selected KYC document before it enters the draft or is submitted.
Future<String?> validateKycDocumentFile(String path) async {
  final lower = path.toLowerCase();
  final supported = lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.png') ||
      lower.endsWith('.pdf');
  if (!supported) return 'Only JPG, PNG or PDF files are allowed.';

  final file = File(path);
  if (!await file.exists()) return 'The selected file could not be read.';
  final bytes = await file.length();
  if (bytes > kycDocumentMaxBytes) return 'File must be 2 MB or smaller.';
  return null;
}
