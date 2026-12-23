import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:daalsetu/utils/kyc_lock.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import 'package:daalsetu/widgets/branch_join_gate.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconly/iconly.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/lazy_indexed_stack.dart';
import '../../seller/dashboard/view/seller_dashboard_view.dart';
import '../../seller/products/view/seller_product_view.dart';
import '../../seller/contracts/view/seller_contracts_view.dart';
import '../../contracts/view/contract_view.dart';
import '../../dashboard/view/dashboard_page.dart';
import '../../kyc_users/view/kyc_user_view.dart';
import '../controller/nav_controller.dart';
import '../../products/view/product_view.dart';
import '../../transporter/dashboard/view/transporter_dashboard_view.dart';
import '../../transporter/drivers/view/transporter_drivers_view.dart';
import '../../transporter/vehicles/view/transporter_vehicles_view.dart';
import '../../transporter/bidding/view/transporter_bidding_view.dart';
import '../../buyer/dashboard/view/buyer_dashboard_view.dart';
import '../../buyer/offers/view/buyer_offers_view.dart';
import '../../buyer/delivery_challan/view/buyer_delivery_challan_view.dart';
import '../../buyer/branch/view/buyer_branch_view.dart';
import '../../../routes/app_routes.dart';

class MainNavigationScreen extends StatelessWidget {
  MainNavigationScreen({super.key});

  final BottomNavController navController = Get.put(BottomNavController());

  List<Widget Function()> _getPages(String role) {
    // "both_sellerandbuyer" users get the seller app instead of falling through to admin tabs.
    if (role == 'seller' || role == 'both_sellerandbuyer') {
      return [
        () => SellerDashboardView(),
        () => const SellerProductView(),
        () => const SellerContractsView(),
      ];
    }
    if (role == 'transporter') {
      return [
        () => TransporterDashboardView(),
        () => const TransporterBiddingView(),
        () => TransporterDriversView(),
        () => const TransporterVehiclesView(),
      ];
    }
    if (role == 'buyer' ||
        role == 'both_sellerandbuyer' ||
        role == 'buyer_seller' ||
        role == 'both') {
      return [
        () => BuyerDashboardView(),
        () => const BuyerOffersView(),
        () => const BuyerDeliveryChallanView(),
        () => const BuyerBranchView(),
      ];
    }
    if (role == 'admin' || role == 'super_admin' || role == 'sub_admin') {
      return [
        () => AdminDashboardScreen(),
        () => ContractsScreen(),
        // The same KYC screen as the side menu's KYC item and the KYC notifications.
        () => KycUsersScreen(),
        () => ProductScreen(),
      ];
    }
    // If role is uninitialized or invalid, redirect to login rather than falling into admin
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.offAllNamed(AppRoutes.login);
    });
    return [
      () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      () => const SizedBox.shrink(),
      () => const SizedBox.shrink(),
      () => const SizedBox.shrink(),
      () => const SizedBox.shrink(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (navController.isLoading.value) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }

      // Subscribe to the profile on the first build, before the branch gate mounts.
      if (_tradingRoles.contains(navController.userRole.value) && !Get.isRegistered<ProfileController>()) {
        Get.put(ProfileController());
      }
      return PopScope(
        canPop: navController.selectedIndex.value == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && navController.selectedIndex.value != 0) {
            navController.changeIndex(0);
          }
        },
        child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        // Let pages extend behind the floating GlassNavBar so the frosted glass effect is visible.
        extendBody: true,
        resizeToAvoidBottomInset: false,
        body: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: _withBranchGate(
            navController.userRole.value,
            LazyIndexedStack(
              index: navController.selectedIndex.value,
              builders: _getPages(navController.userRole.value),
            ),
          ),
        ),
        // Keyed on the KYC lock so the bar redraws its lock icons once the profile has loaded.
        bottomNavigationBar: GlassNavBar(
          key: ValueKey('nav-kyc-${KycLock.active}'),
          currentIndex: navController.selectedIndex.value,
          role: navController.userRole.value,
          onTap: _onTap,
        ),
      ),
      );
    });
  }

  /// Buyers, sellers and transporters join a branch after KYC approval (Branch Code popup + status).
  static const _tradingRoles = {'seller', 'buyer', 'both_sellerandbuyer', 'buyer_seller', 'both', 'transporter'};

  Widget _withBranchGate(String role, Widget pages) =>
      _tradingRoles.contains(role) ? BranchJoinGate(child: KycStatusGate(child: pages)) : pages;

  /// KYC pending: business tabs are locked (Dashboard and the buyer's Branch tab stay open).
  static bool tabLocked(String role, int index) => KycLock.tabLocked(role, index);

  void _onTap(int index) {
    final role = navController.userRole.value;
    if (tabLocked(role, index)) {
      final context = Get.context;
      if (context != null) KycLock.explain(context);
      return;
    }
    navController.changeIndex(index);
  }
}

/// ─── FLOATING GLASS BOTTOM NAV BAR ────────────────────────────────────────
class GlassNavBar extends StatelessWidget {
  static final List<GlobalKey> buyerTabKeys = List.generate(4, (_) => GlobalKey());

  final int currentIndex;
  final String role;
  final ValueChanged<int> onTap;

  const GlassNavBar({
    super.key,
    required this.currentIndex,
    required this.role,
    required this.onTap,
  });

  List<_NavItem> get _items {
    if (role == 'seller' || role == 'both_sellerandbuyer') {
      return const [
        _NavItem(
          icon: IconlyLight.category,
          activeIcon: IconlyBold.category,
          label: 'Dashboard',
        ),
        _NavItem(
          icon: IconlyLight.bag,
          activeIcon: IconlyBold.bag,
          label: 'Products',
        ),
        _NavItem(
          icon: IconlyLight.paper,
          activeIcon: IconlyBold.paper,
          label: 'Deals',
        ),
      ];
    }
    if (role == 'transporter') {
      return const [
        _NavItem(
          icon: IconlyLight.category,
          activeIcon: IconlyBold.category,
          label: 'Dashboard',
        ),
        _NavItem(
          icon: IconlyLight.ticket_star,
          activeIcon: IconlyBold.ticket_star,
          label: 'Shipments',
        ),
        _NavItem(
          icon: IconlyLight.user_1,
          activeIcon: IconlyBold.user_3,
          label: 'Drivers',
        ),
        _NavItem(
          icon: IconlyLight.discovery,
          activeIcon: IconlyBold.discovery,
          label: 'Vehicles',
        ),
      ];
    }
    if (role == 'buyer' ||
        role == 'both_sellerandbuyer' ||
        role == 'buyer_seller' ||
        role == 'both') {
      return const [
        _NavItem(
          icon: IconlyLight.category,
          activeIcon: IconlyBold.category,
          label: 'Dashboard',
        ),
        _NavItem(
          icon: IconlyLight.ticket_star,
          activeIcon: IconlyBold.ticket_star,
          label: 'Products',
        ),
        _NavItem(
          icon: IconlyLight.document,
          activeIcon: IconlyBold.document,
          label: 'Challan',
        ),
        _NavItem(
          icon: IconlyLight.location,
          activeIcon: IconlyBold.location,
          label: 'Branch',
        ),
      ];
    }
    return const [
      _NavItem(
        icon: IconlyLight.category,
        activeIcon: IconlyBold.category,
        label: 'Dashboard',
      ),
      _NavItem(
        icon: IconlyLight.document,
        activeIcon: IconlyBold.document,
        label: 'Contracts',
      ),
      _NavItem(
        icon: IconlyLight.user_1,
        activeIcon: IconlyBold.user_3,
        label: 'KYC',
      ),
      _NavItem(
        icon: IconlyLight.bag,
        activeIcon: IconlyBold.bag,
        label: 'Products',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final mediaQuery = MediaQuery.of(context);
    final isKeyboardOpen = mediaQuery.viewInsets.bottom > 0;
    final systemBottom = isKeyboardOpen ? 0.0 : mediaQuery.padding.bottom;
    final bottomMargin = systemBottom > 0 ? 16.0 + systemBottom : 16.0;

    return Container(
      key: const Key('floating_glass_nav_bar_container'),
      margin: EdgeInsets.fromLTRB(16, 0, 16, bottomMargin),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        const Color(0xFF1E293B).withValues(alpha: 0.45),
                        const Color(0xFF0F172A).withValues(alpha: 0.55),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.35),
                        const Color(0xFFFFFDF9).withValues(alpha: 0.45),
                      ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.white.withValues(alpha: 0.75),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.35)
                      : Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: List.generate(
                _items.length,
                (index) => Expanded(
                  child: _buildNavItem(context, index, _items),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, int index, List<_NavItem> items) {
    final theme = Theme.of(context);
    final isSelected = currentIndex == index;
    final item = items[index];

    final isBuyer = role == 'buyer' ||
        role == 'both_sellerandbuyer' ||
        role == 'buyer_seller' ||
        role == 'both';

    return GestureDetector(
      key: isBuyer && index < buyerTabKeys.length ? buyerTabKeys[index] : null,
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: EdgeInsets.symmetric(
            horizontal: isSelected ? 8 : 4,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    isSelected ? item.activeIcon : item.icon,
                    size: 22,
                    color: isSelected
                        ? AppTheme.secondaryOrange
                        : theme.iconTheme.color,
                  ),
                  if (MainNavigationScreen.tabLocked(role, index))
                    const Positioned(
                      right: -6,
                      top: -4,
                      child: Icon(Icons.lock_rounded, size: 11, color: Color(0xFFB45309)),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: isSelected ? 10 : 9.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppTheme.secondaryOrange
                      : theme.textTheme.bodySmall?.color,
                ),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(item.label.tr)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
