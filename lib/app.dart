import 'package:daalsetu/utils/kyc_lock.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'l10n/app_translations.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'services/realtime_notification_service.dart';
import 'theme/app_theme.dart';
import 'widgets/realtime_notification_banner_overlay.dart';
import 'widgets/page_auto_refresh.dart';
import 'widgets/keyboard_dismiss_layer.dart';

class AgroBrokerApp extends StatelessWidget {
  const AgroBrokerApp({super.key, this.initialLocale});

  final Locale? initialLocale;

  @override
  Widget build(BuildContext context) {
    Get.put(RealtimeNotificationService(), permanent: true);

    return GetMaterialApp(
        title: 'Daal Setu',
        debugShowCheckedModeBanner: false,
        translations: AppTranslations(),
        locale: initialLocale ?? AppTranslations.fallbackLocale,
        fallbackLocale: AppTranslations.fallbackLocale,

        // Light theme only: the phone's dark setting does not change the app.
        theme: AppTheme.lightTheme,
        themeMode: ThemeMode.light,

        initialRoute: AppRoutes.splash,
        getPages: AppPages.routes,
        navigatorObservers: [pageRefreshRouteObserver, KeyboardRouteObserver(), KycRouteGuard()],
      builder: (context, child) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return Material(
          color: theme.scaffoldBackgroundColor,
          // Tap outside a field closes the keyboard; iPhone gets Previous / Next / Done above it.
          child: KeyboardDismissLayer(child: Stack(
            children: [
              // The one place the system navigation bar is kept clear of every screen, dialog and sheet
              // (gesture bar or three buttons): the app ends above it. The status bar is handled by the
              // headers themselves. Nothing inside needs its own bottom padding for it.
              if (child != null) SafeArea(top: false, left: false, right: false, child: child),
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Opacity(
                      opacity: isDark ? 0.03 : 0.025,
                      child: Image.asset(
                        'assets/images/thumb_logo.png',
                        width: 300,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              const RealtimeNotificationBannerOverlay(),
            ],
          )),
        );
      },
    );
  }
}
