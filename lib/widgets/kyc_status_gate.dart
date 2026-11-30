import 'package:daalsetu/modules/kyc/model/my_kyc_model.dart';
import 'package:daalsetu/modules/kyc/view/my_kyc_view.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/services/auth_services.dart';
import 'package:daalsetu/services/my_kyc_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// After login: the KYC popup (same rules as the web).
///
/// Until the KYC is approved the dashboard is covered by the KYC popup (Incomplete / Pending / Rejected /
/// Resubmission Required), which cannot be dismissed: its button opens My KYC (or Logout), and it comes back
/// when the user returns from My KYC, so the dashboard works only after approval. "KYC Approved" shows once,
/// until tapped (the server remembers), and offers company registration. The status is read again when the
/// app returns to the foreground. The server enforces the access rules either way.
class KycStatusGate extends StatefulWidget {
  const KycStatusGate({super.key, required this.child, this.load});

  final Widget child;

  /// Test hook; defaults to [MyKycService.fetch].
  final Future<MyKycModel> Function()? load;

  /// Popups already shown in this app run (per user and status); only the approved popup uses it.
  static final Set<String> shownThisSession = {};

  /// Test hook: opens My KYC (defaults to pushing the KYC screen and waiting until it closes).
  static Future<void> Function() openKyc = () async {
    await Get.to(() => const MyKycView());
  };

  /// Test hook: logs out and returns to the login screen.
  static Future<void> Function() logout = () async {
    await AuthService.logout();
    Get.offAllNamed(AppRoutes.login);
  };

  @override
  State<KycStatusGate> createState() => _KycStatusGateState();
}

class _KycStatusGateState extends State<KycStatusGate> with WidgetsBindingObserver {
  bool _dialogOpen = false;

  /// My KYC is open (opened from the popup): no popup on top of it.
  bool _inKyc = false;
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
    if (_dialogOpen || _inKyc || !mounted) return;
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
    final blocking = popup.type != 'approved';
    final userId = '${kyc.registration['user_id'] ?? ''}';
    final key = '$userId|${popup.type}';
    if (!blocking && KycStatusGate.shownThisSession.contains(key)) return;
    KycStatusGate.shownThisSession.add(key);
    _dialogOpen = true;
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: !blocking,
      builder: (_) => PopScope(canPop: !blocking, child: KycPopupDialog(popup: popup, blocking: blocking)),
    );
    _dialogOpen = false;
    if (!mounted) return;
    if (choice == 'logout') {
      await KycStatusGate.logout();
      return;
    }
    if (!blocking) {
      await MyKycService.markApprovalPopupSeen();
      if (choice == 'go' && popup.target == 'company') openCompanyRegistration();
      return;
    }
    // Blocking: open My KYC, then check again (the popup returns until the KYC is approved).
    _inKyc = true;
    try {
      await KycStatusGate.openKyc();
    } finally {
      _inKyc = false;
    }
    if (mounted) _check();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class KycPopupDialog extends StatelessWidget {
  const KycPopupDialog({super.key, required this.popup, this.blocking = false});

  final KycPopup popup;

  /// Before approval: no Close, only the KYC button (and Logout).
  final bool blocking;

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
          onPressed: () => Navigator.of(context).pop('go'),
          child: Text(popup.button),
        ),
        if (blocking)
          TextButton(
            key: const Key('kyc-popup-logout'),
            onPressed: () => Navigator.of(context).pop('logout'),
            child: const Text('Logout'),
          )
        else
          TextButton(onPressed: () => Navigator.of(context).pop('close'), child: const Text('Close')),
      ],
    );
  }
}
