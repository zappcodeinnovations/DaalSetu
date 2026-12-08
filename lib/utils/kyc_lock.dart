import 'package:daalsetu/modules/kyc/view/my_kyc_view.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Same rules as the web sidebar (server `kyc_locked` / `lock_reason`):
///   KYC not approved            -> only Dashboard, My KYC and Settings stay open;
///   KYC approved, no company yet -> Company registration opens too; Branches, Masters, Offers, Deals ...
///                                  stay locked until the company is registered.
/// A locked item shows a lock and explains why (with a button to My KYC or to company registration).
class KycLock {
  KycLock._();

  static const String message =
      'This section unlocks after your KYC is approved. Complete or check your KYC on the My KYC page.';
  static const String companyMessage =
      'Your KYC is approved. Register your company to unlock this section.';

  /// Menu keys that stay open while KYC is pending.
  static const Set<String> openKeys = {
    'dashboard',
    'my_kyc',
    'settings',
    'downloads',
    'switch_panel',
    'logout',
  };

  /// Company menu keys, open once the KYC is approved.
  static const Set<String> companyKeys = {'company', 'registered_company'};

  static bool get active {
    if (!Get.isRegistered<ProfileController>()) return false;
    final profile = Get.find<ProfileController>().profile.value;
    return (profile?.kycLocked ?? false) || profile?.lockReason == 'company';
  }

  /// The company stage's status: 'pending' (submitted, waiting for Admin / Super Admin approval), 'rejected'
  /// or 'none' (nothing registered yet).
  static String get companyStatus {
    if (!Get.isRegistered<ProfileController>()) return 'none';
    return Get.find<ProfileController>().profile.value?.companyStatus ?? 'none';
  }

  /// What the company lock says (the server's text: register, pending approval or rejected with the reason).
  static String get companyLockText {
    if (!Get.isRegistered<ProfileController>()) return companyMessage;
    final text = Get.find<ProfileController>().profile.value?.companyLockMessage.trim() ?? '';
    return text.isEmpty ? companyMessage : text;
  }

  static String get companyLockTitle => switch (companyStatus) {
        'pending' => 'Company approval pending',
        'rejected' => 'Company rejected',
        _ => 'Register your company',
      };

  /// KYC approved but no company yet.
  static bool get companyStage {
    if (!Get.isRegistered<ProfileController>()) return false;
    final profile = Get.find<ProfileController>().profile.value;
    return profile != null && !profile.kycLocked && profile.lockReason == 'company';
  }

  static bool locks(String key) =>
      active && !openKeys.contains(key) && !(companyStage && companyKeys.contains(key));

  /// Bottom tabs: only Dashboard stays open. The buyer's Branch tab is locked too - branches come after
  /// the KYC approval and the company registration (KYC -> company -> branch).
  static bool tabLocked(String role, int index) {
    if (!active) return false;
    if (role == 'seller' || role == 'both_sellerandbuyer') return index == 1 || index == 2;
    if (role == 'transporter') return index >= 1 && index <= 3;
    if (role == 'buyer' || role == 'buyer_seller' || role == 'both') return index >= 1 && index <= 3;
    return false;
  }

  /// For a button or tile that opens a locked section: explains the lock and returns true (do not open).
  static bool guard(BuildContext context, String key) {
    if (!locks(key)) return false;
    explain(context);
    return true;
  }

  /// Business screens, by route / screen name (named routes and `Get.to(() => SomeView())`, whose route is
  /// "/SomeView"). Company, Branch, Profile, KYC, Settings and Notifications never match.
  static const List<String> _lockedWords = [
    'product', 'offer', 'contract', 'deal', 'consignment', 'challan', 'rfq', 'requirement', 'interest',
    'bid', 'driver', 'vehicle', 'categor', 'brand', 'master', 'analytic', 'logistic', 'media', 'shipment',
    'transport', 'order', 'negotiation', 'tag', 'quotation', 'salesman', 'stock', '/admin/',
    // Company registration and branches open after KYC approval too.
    'company', 'branch',
  ];

  static const List<String> _openWords = [
    'dashboard', 'kyc', 'profile', 'setting', 'notification', 'support', 'about',
    'document', 'download', 'login', 'register', 'password', 'otp', 'splash', 'onboarding', 'legal',
    'policy', 'terms', 'privacy', 'choose-panel', 'main-nav', 'home',
  ];

  static bool screenLocked(String? routeName) {
    if (!active || routeName == null) return false;
    final name = routeName.toLowerCase();
    // Always open (the role dashboards, KYC ... even when the name has "transport" etc.).
    if (_openWords.any(name.contains)) return false;
    if (companyStage && name.contains('company')) return false; // company registration opens after approval
    return _lockedWords.any(name.contains);
  }

  static Future<void> explain(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('kyc-lock-dialog'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.lock_outline_rounded, color: Color(0xFFE65100)),
        title: Text(companyStage ? companyLockTitle : 'KYC approval pending'),
        content: Text(companyStage ? companyLockText : message),
        actions: [
          SizedBox(
            width: double.infinity,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Close')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    key: const Key('kyc-lock-go-to-kyc'),
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      if (companyStage) {
                        openCompanyRegistration();
                      } else {
                        Get.to(() => const MyKycView());
                      }
                    },
                    child: Text(companyStage
                        ? (companyStatus == 'pending' || companyStatus == 'rejected' ? 'View Company' : 'Register Company')
                        : 'Do KYC'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Closes a business screen opened while KYC is pending (a dashboard KPI card, a quick button, a
/// notification ...) and explains why: one guard for every way into those screens.
class KycRouteGuard extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (route is! PageRoute || !KycLock.screenLocked(route.settings.name)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = route.navigator;
      if (navigator == null || !route.isActive) return;
      navigator.removeRoute(route);
      final context = navigator.context;
      if (context.mounted) KycLock.explain(context);
    });
  }
}
