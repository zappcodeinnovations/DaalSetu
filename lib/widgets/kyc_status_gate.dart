import 'dart:async';

import 'package:daalsetu/utils/background_refresh.dart';
import 'package:daalsetu/utils/kyc_lock.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/modules/kyc/model/my_kyc_model.dart';
import 'package:daalsetu/modules/kyc/view/my_kyc_view.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/services/auth_services.dart';
import 'package:daalsetu/services/my_kyc_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/services/realtime_socket.dart';

/// After login: the KYC popup (same rules as the web).
///
/// Before approval the popup (Incomplete / Pending / Rejected / Resubmission Required) shows once per app
/// session; its button opens My KYC. After that the dashboard shows a short KYC message with a button to
/// My KYC (business sections stay locked until approval). "KYC Approved" shows once, until tapped (the server
/// remembers), and offers company registration. The status is read again when the app returns to the
/// foreground and after My KYC closes. The server enforces the access rules either way.
class KycStatusGate extends StatefulWidget {
  const KycStatusGate({super.key, required this.child, this.load});

  final Widget child;

  /// Test hook; defaults to [MyKycService.fetch].
  final Future<MyKycModel> Function()? load;

  /// Popups already shown in this app run (per user and status); only the approved popup uses it.
  static final Set<String> shownThisSession = {};

  /// The KYC the dashboards' status card shows (null: approved / not loaded / not a KYC user). The message
  /// is shown inside each dashboard under its header (AccountStatusCard), not above the screen.
  static final ValueNotifier<MyKycModel?> dashboardKyc = ValueNotifier<MyKycModel?>(null);

  /// The status card's buttons: open My KYC / company registration and read the status again afterwards.
  static Future<void> Function() openKycFromCard = () async {};
  static Future<void> Function() openCompanyFromCard = () async {};

  /// Reads the account again - profile (KYC / company / branch locks) and the KYC status - so an approval
  /// shows at once: called when a notification arrives (live or by the poll) and on pull-to-refresh.
  static Future<void> Function() refreshAccount = () async {
    if (Get.isRegistered<ProfileController>()) await Get.find<ProfileController>().fetchProfile(silent: true);
  };

  /// Test hook: opens My KYC (defaults to pushing the KYC screen and waiting until it closes).
  static Future<void> Function() openKyc = () async {
    await Get.to(() => const MyKycView());
  };

  /// Test hook: opens company registration (defaults to the screen of the user's panel).
  static Future<void> Function() openCompany = openCompanyRegistration;

  /// Test hook: logs out and returns to the login screen.
  static Future<void> Function() logout = () async {
    await AuthService.logout();
    Get.offAllNamed(AppRoutes.login);
  };

  @override
  State<KycStatusGate> createState() => _KycStatusGateState();
}

class _KycStatusGateState extends State<KycStatusGate> with WidgetsBindingObserver, RouteAware {
  Timer? _poll;
  bool _foreground = true;
  int _request = 0;
  bool _checking = false;
  ModalRoute<dynamic>? _route;
  ModalRoute<dynamic>? _popupRoute;
  bool _dialogOpen = false;

  /// My KYC is open (opened from the popup): no popup on top of it.
  bool _inKyc = false;
  String? _lastStatus;

  /// The KYC shown in the dashboard message (null: approved / not loaded / not a KYC user).
  MyKycModel? _kyc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    // Decisions can arrive without a notification, even with a connected socket.
    _poll = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_foreground || _checking) return;
      if (_kyc != null || _lastStatus == null || KycLock.active) {
        BackgroundRefresh.run(_refreshAccount);
      }
    });
    KycStatusGate.openKycFromCard = _openKyc;
    KycStatusGate.openCompanyFromCard = _openCompany;
    KycStatusGate.refreshAccount = _refreshAccount;
    // A KYC / company / branch decision comes with a notification (and a dashboard event): read again.
    _live = RealtimeSocket.instance.listen(
      {RealtimeSocket.notificationCreated, RealtimeSocket.dashboardUpdated},
      _refreshAccount,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route == _route) return;
    pageRefreshRouteObserver.unsubscribe(this);
    _route = route;
    if (route != null) pageRefreshRouteObserver.subscribe(this, route);
  }

  @override
  void didPopNext() {
    // My KYC may have been opened from the drawer or a lock dialog.
    if (_dialogOpen || _inKyc || (_kyc == null && !KycLock.active)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _foreground) _refreshAccount();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    pageRefreshRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    KycStatusGate.dashboardKyc.value = null; // logout: the next user starts without the old message
    _live?.cancel();
    KycStatusGate.refreshAccount = () async {
      if (Get.isRegistered<ProfileController>()) await Get.find<ProfileController>().fetchProfile(silent: true);
    };
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _check();
  }

  Future<void> _check() async {
    // Also when My KYC was opened from the menu: coming back from the camera / file picker there must not
    // stack the popup on top of the KYC screen or its "submitted" dialog.
    if (_inKyc || MyKycView.openCount > 0 || !mounted || !_foreground) return;
    final request = ++_request;
    _checking = true;
    MyKycModel kyc;
    try {
      kyc = await (widget.load ?? () => MyKycService.fetch(silent: true))();
    } catch (_) {
      return; // offline: the server still enforces the rules
    } finally {
      if (request == _request) _checking = false;
    }
    if (!mounted || request != _request || !kyc.isSubject || MyKycView.openCount > 0) return;
    final changed = _lastStatus != null && _lastStatus != kyc.status;
    _lastStatus = kyc.status;
    _kyc = kyc.isApproved ? null : kyc;
    KycStatusGate.dashboardKyc.value = _kyc;
    if (changed && _popupRoute?.isCurrent == true) {
      _popupRoute!.navigator!.removeRoute(_popupRoute!);
      await Future<void>.value();
    }
    final popup = kyc.popup;
    if (!mounted || !_foreground || _dialogOpen || popup == null || _route?.isCurrent == false) return;
    final userId = '${kyc.registration['user_id'] ?? ''}';
    final key = '$userId|${popup.type}';
    // Each popup once per app session; "KYC Approved" until tapped (the server stops sending it).
    if (KycStatusGate.shownThisSession.contains(key)) return;
    KycStatusGate.shownThisSession.add(key);
    _dialogOpen = true;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) {
        _popupRoute = ModalRoute.of(context);
        return KycPopupDialog(popup: popup);
      },
    );
    _popupRoute = null;
    _dialogOpen = false;
    if (!mounted) return;
    if (popup.type == 'approved') {
      await MyKycService.markApprovalPopupSeen();
      if (choice == 'go' && popup.target == 'company') openCompanyRegistration();
      return;
    }
    if (choice == 'go') await _openKyc();
  }

  RealtimeListener? _live;

  Future<void> _refreshAccount() async {
    if (Get.isRegistered<ProfileController>()) {
      await Get.find<ProfileController>().fetchProfile(silent: true); // locks follow the server at once
    }
    if (mounted) await _check();
  }

  Future<void> _openKyc() async {
    _inKyc = true;
    try {
      await KycStatusGate.openKyc();
    } finally {
      _inKyc = false;
    }
    if (mounted) _refreshAccount(); // the status may have changed (submitted)
  }

  /// KYC approved but no company yet: company registration, then the profile is read again.
  Future<void> _openCompany() async {
    await KycStatusGate.openCompany();
    if (Get.isRegistered<ProfileController>()) await Get.find<ProfileController>().fetchProfile(silent: true);
  }

  // The KYC / company message is shown inside the dashboards under their header (AccountStatusCard),
  // not as a banner above every screen.
  @override
  Widget build(BuildContext context) => widget.child;
}

/// KYC approved, company not registered yet: the only section that opens is company registration.
class CompanyMessageCard extends StatelessWidget {
  const CompanyMessageCard({
    super.key,
    required this.onOpen,
    this.margin = const EdgeInsets.fromLTRB(12, 8, 12, 4),
    this.message = 'Your company registration is incomplete. Please complete it.',
    this.buttonLabel = 'Register',
  });

  final VoidCallback onOpen;
  final EdgeInsetsGeometry margin;

  /// The registration prompt, or - once the company is submitted - that it waits for approval / was rejected.
  final String message;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFFD97706);
    return Container(
      key: const Key('company-message-card'),
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.apartment_rounded, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('company-message-open'),
            style: FilledButton.styleFrom(
              backgroundColor: color,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: onOpen,
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}

/// The short KYC message on the dashboard before approval, with a button to My KYC.
class KycMessageCard extends StatelessWidget {
  const KycMessageCard({
    super.key,
    required this.kyc,
    required this.onOpen,
    this.margin = const EdgeInsets.fromLTRB(12, 8, 12, 4),
  });

  final MyKycModel kyc;
  final VoidCallback onOpen;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final remarks = kyc.adminRemarks.trim();
    final (String text, String button, Color color) = switch (kyc.status) {
      'pending' => ('Your KYC is pending. The admin is verifying your documents.', 'View KYC', const Color(0xFFD97706)),
      'rejected' => (
          'Your KYC has been rejected.${remarks.isNotEmpty ? ' Reason: $remarks' : ''}',
          'Resubmit',
          const Color(0xFFDC2626)
        ),
      'resubmission_required' => (
          'Fill in the details / documents the admin asked for and resubmit.${remarks.isNotEmpty ? ' Remarks: $remarks' : ''}',
          'Resubmit',
          const Color(0xFFD97706)
        ),
      _ => ('Your KYC is incomplete. Complete your KYC to continue.', 'Complete KYC', const Color(0xFFE65100)),
    };
    return Container(
      key: const Key('kyc-message-card'),
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      // The whole message is shown (it wraps); the button sits under it instead of squeezing it.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.badge_outlined, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13, height: 1.35),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              key: const Key('kyc-message-open'),
              style: FilledButton.styleFrom(
                backgroundColor: color,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: onOpen,
              child: Text(button, softWrap: false),
            ),
          ),
        ],
      ),
    );
  }
}

class KycPopupDialog extends StatelessWidget {
  const KycPopupDialog({super.key, required this.popup});

  final KycPopup popup;

  @override
  Widget build(BuildContext context) {
    final color = switch (popup.tone) {
      'success' => const Color(0xFF16A34A),
      'danger' => const Color(0xFFDC2626),
      'info' => const Color(0xFFD97706), // brand amber (was blue)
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
            if (popup.badge.trim().isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                child: Text(popup.badge, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
              ),
              const SizedBox(height: 12),
            ],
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
        // Two balanced buttons: Close (secondary) and the action (primary).
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('kyc-popup-close'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: color,
                  side: BorderSide(color: color),
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () => Navigator.of(context).pop('close'),
                child: const Text('Close', maxLines: 1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                key: const Key('kyc-popup-action'),
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () => Navigator.of(context).pop('go'),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(popup.button.toLowerCase().contains('register') ? 'Register' : popup.button, maxLines: 1, textAlign: TextAlign.center),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
