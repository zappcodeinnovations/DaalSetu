import 'package:daalsetu/modules/admin_catalog/controller/drawer_controller.dart' as admin;
import 'package:daalsetu/utils/app_snackbar.dart';
import 'package:daalsetu/utils/kyc_lock.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_preferences.dart';

class BottomNavController extends GetxController {
  var selectedIndex = 0.obs;
  var userRole = ''.obs;
  var isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    _loadRole();
  }

  Future<void> _loadRole() async {
    try {
      isLoading.value = true;
      final role = await AppPreferences.getRole();
      if (role != null && role.isNotEmpty) {
        userRole.value = role;
      } else {
        // If role is missing or unauthenticated, redirect to login
        final loggedIn = await AppPreferences.isLoggedIn();
        if (!loggedIn) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Get.offAllNamed(AppRoutes.login);
          });
        }
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// The drawer menu key of a bottom tab (the same permission decides both).
  static String? _tabKey(String role, int index) {
    const tabs = {
      'seller': ['dashboard', 'products', 'contracts'],
      'both_sellerandbuyer': ['dashboard', 'products', 'contracts'],
      'transporter': ['dashboard', 'shipment_offers', 'drivers', 'vehicles'],
      'buyer': ['dashboard', 'offers', 'delivery_challans', 'branches'],
    };
    final keys = tabs[role];
    return keys != null && index < keys.length ? keys[index] : null;
  }

  void changeIndex(int index) {
    debugPrint("Changing to index: $index");
    // KYC pending: a dashboard button / KPI card cannot switch to a locked tab either.
    if (KycLock.tabLocked(userRole.value, index)) {
      final context = Get.context;
      if (context != null) KycLock.explain(context);
      return;
    }
    // A seller / buyer / transporter's Sub Admin: a tab its roles do not allow stays closed.
    final key = _tabKey(userRole.value, index);
    if (key != null && Get.isRegistered<admin.DrawerController>() && !Get.find<admin.DrawerController>().canSeeKey(key)) {
      AppSnackbar.showWarning(message: 'Your role does not allow this. Ask your account owner for the permission.');
      return;
    }
    if (selectedIndex.value == index) {
      selectedIndex.refresh();
    } else {
      selectedIndex.value = index;
    }
  }
}
