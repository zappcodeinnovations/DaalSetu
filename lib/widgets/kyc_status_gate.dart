import 'package:daalsetu/modules/kyc/model/my_kyc_model.dart';
import 'package:daalsetu/modules/kyc/view/my_kyc_view.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/services/my_kyc_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// After login: the KYC popup (same rules as the web).
///
/// KYC Incomplete / Pending / Rejected / Resubmission Required show once per app session; "KYC Approved"
/// shows until the user taps it (the server remembers). The button opens My KYC, or the company
/// registration after approval. The status is read again when the app returns to the foreground, so an
/// approval made meanwhile shows its popup. The server enforces the access rules either way.
class KycStatusGate extends StatefulWidget {
  const KycStatusGate({super.key, required this.child, this.load});

  final Widget child;

  /// Test hook; defaults to [MyKycService.fetch].
  final Future<MyKycModel> Function()? load;

  /// Popups already shown in this app run (per user and status).
  static final Set<String> shownThisSession = {};

  @override
  State<KycStatusGate> createState() => _KycStatusGateState();
}

class _KycStatusGateState extends State<KycStatusGate> with WidgetsBindingObserver {
  bool _dialogOpen = false;
  String? _lastStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    if (_dialogOpen || !mounted) return;
    MyKycModel kyc;
    try {
      kyc = await (widget.load ?? () => MyKycService.fetch(silent: true))();
    } catch (_) {
      return; // offline: the server still enforces the rules
    }
    if (!mounted || !kyc.isSubject) return;
    if (_lastStatus != null && _lastStatus != kyc.status && Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().fetchProfile(silent: true); // the KYC lock follows the new status
    }
    _lastStatus = kyc.status;
    final popup = kyc.popup;
    if (popup == null) return;
    final userId = '${kyc.registration['user_id'] ?? ''}';
    final key = '$userId|${popup.type}';
    if (popup.type != 'approved' && KycStatusGate.shownThisSession.contains(key)) return;
    KycStatusGate.shownThisSession.add(key);
    _dialogOpen = true;
    final go = await showDialog<bool>(
      context: context,
      barrierDismissible: popup.type == 'pending',
      builder: (_) => KycPopupDialog(popup: popup),
    );
    _dialogOpen = false;
    if (popup.type == 'approved') await MyKycService.markApprovalPopupSeen();
    if (go != true || !mounted) return;
    switch (popup.target) {
      case 'kyc':
        Get.to(() => const MyKycView());
        break;
      case 'company':
        openCompanyRegistration();
        break;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class KycPopupDialog extends StatelessWidget {
  const KycPopupDialog({super.key, required this.popup});

  final KycPopup popup;

  @override
  Widget build(BuildContext context) {
    final color = switch (popup.tone) {
      'success' => const Color(0xFF16A34A),
      'danger' => const Color(0xFFDC2626),
      'info' => const Color(0xFF0284C7),
      _ => const Color(0xFFD97706),
    };
    final icon = switch (popup.type) {
      'approved' => Icons.verified_rounded,
      'pending' => Icons.hourglass_top_rounded,
      'rejected' => Icons.cancel_rounded,
      _ => Icons.assignment_late_rounded,
    };
    return AlertDialog(
      key: Key('kyc-popup-${popup.type}'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      icon: Icon(icon, color: color, size: 44),
      title: Text(popup.title, textAlign: TextAlign.center),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(popup.badge, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
            ),
            const SizedBox(height: 12),
            Text(popup.message, textAlign: TextAlign.center),
            if (popup.remarks.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border(left: BorderSide(color: color, width: 4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(popup.type == 'rejected' ? 'Reason provided by Admin' : "Admin's Remarks",
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(popup.remarks),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          key: const Key('kyc-popup-action'),
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(popup.button),
        ),
        if (popup.type == 'pending' || popup.type == 'approved')
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Close')),
      ],
    );
  }
}
