import 'dart:async';
import 'dart:io';

import 'package:daalsetu/comman/api_url.dart';
import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'background_refresh.dart';

class GlobalErrorHandler {
  static bool _isShowingDialog = false;

  /// Network errors are expected while the screen is off and for a moment after
  /// unlocking (Android cuts background network), so no popup in those windows.
  static bool get _appCanShowNetworkError {
    // A reload nobody asked for fails quietly; the page keeps its last data.
    if (BackgroundRefresh.active) return false;
    AppForeground.ensureTracking();
    return AppForeground.isActive && AppForeground.secondsSinceResume >= 5;
  }

  /// SERVER ERROR
  static void showServerError() {
    if (_isShowingDialog || !_appCanShowNetworkError) return;
    _isShowingDialog = true;
    Get.dialog(
      _buildErrorDialog(
        icon: IconlyLight.danger,
        iconColor: Colors.red,
        title: "Server Not Responding".tr,
        message:
            "We sincerely apologize from the Daal Setu team.\n\nOur server is currently not responding. Please try again in a few moments.".tr,
      ),
      barrierDismissible: true,
    ).then((_) {
      _isShowingDialog = false;
    });
  }

  static bool _checkingConnection = false;

  /// True only when the server's address cannot be looked up: a single request that failed on a good
  /// connection (a network switch, a dropped socket right after login) is not "no internet".
  static Future<bool> _reallyOffline() async {
    try {
      final host = Uri.parse(ApiUrls.baseUrl).host;
      final found = await InternetAddress.lookup(host).timeout(const Duration(seconds: 4));
      return found.isEmpty;
    } on TimeoutException {
      return true;
    } on SocketException {
      return true;
    } catch (_) {
      return false;
    }
  }

  /// NO INTERNET
  static void showNoInternet() {
    if (_isShowingDialog || _checkingConnection || !_appCanShowNetworkError) return;
    _checkingConnection = true;
    _reallyOffline().then((offline) {
      _checkingConnection = false;
      if (offline) _showNoInternetDialog();
    });
  }

  static void _showNoInternetDialog() {
    if (_isShowingDialog || !_appCanShowNetworkError) return;
    _isShowingDialog = true;
    Get.dialog(
      _buildErrorDialog(
        icon: IconlyLight.danger,
        iconColor: Colors.orange,
        title: "No Internet Connection".tr,
        message:
            "Please check your internet connection and try again.\n\nIf the problem continues, try reconnecting to your network.".tr,
      ),
      barrierDismissible: true,
    ).then((_) {
      _isShowingDialog = false;
    });
  }

  /// COMMON MODERN DIALOG UI
  static Widget _buildErrorDialog({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
  }) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            /// ICON
            Container(
              height: 70,
              width: 70,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: .1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 36,
                color: iconColor,
              ),
            ),

            const SizedBox(height: 18),

            /// TITLE
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            /// MESSAGE
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                color: Colors.grey.shade700,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 22),

            /// BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Get.back();
                },
                child: Text(
                  "OK".tr,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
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

/// Whether the app is on screen, and how long since it came back from background.
class AppForeground with WidgetsBindingObserver {
  AppForeground._();

  static final AppForeground _instance = AppForeground._();
  static bool _tracking = false;
  static DateTime? _resumedAt;

  /// Call once at startup; also called lazily by the helpers below.
  static void ensureTracking() {
    if (_tracking) return;
    _tracking = true;
    WidgetsBinding.instance.addObserver(_instance);
  }

  /// True while the app is visible and in the foreground (screen on, not minimised).
  static bool get isActive {
    ensureTracking();
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  static int get secondsSinceResume =>
      _resumedAt == null ? 1 << 30 : DateTime.now().difference(_resumedAt!).inSeconds;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _resumedAt = DateTime.now();
  }
}
