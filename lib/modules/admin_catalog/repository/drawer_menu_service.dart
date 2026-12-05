import 'package:daalsetu/modules/admin_catalog/model/drawer_menu_model.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:flutter/material.dart';

class DrawerMenuService {
  Future<List<DrawerMenuSection>> fetchMenu() async {
    // Simulated fetch delay to mimic architecture requirements
    await Future.delayed(const Duration(milliseconds: 100));

    return [
      DrawerMenuSection(
        // The top of the menu (no title), under Dashboard - as on the web sidebar.
        sectionTitle: '',
        items: [
          DrawerMenuItem(
            key: 'my_analytics',
            title: 'My Analytic Dashboard',
            icon: Icons.insights_outlined,
            route: AppRoutes.adminContractHistory,
          ),
          DrawerMenuItem(
            key: 'notifications',
            title: 'Notifications',
            icon: Icons.notifications_none_rounded,
            route: AppRoutes.notifications,
          ),
          // Complaints & Issues is switched off (kept, commented out, in case it comes back).
          // DrawerMenuItem(
          //   key: 'complaints',
          //   title: 'Complaints & Issues',
          //   icon: Icons.report_problem_outlined,
          //   route: AppRoutes.adminComplaints,
          // ),
          DrawerMenuItem(
            key: 'registered_company',
            title: 'Registered Company',
            icon: Icons.apartment_rounded,
            route: AppRoutes.sellerCompany,
            requiredRoles: const ['super_admin', 'admin'],
          ),
        ],
      ),
      DrawerMenuSection(
        sectionTitle: 'MASTERS',
        items: [
          DrawerMenuItem(
            key: 'users',
            title: 'User Management',
            icon: Icons.people_alt_outlined,
            route: AppRoutes.users,
            requiredPermissions: const ['view_users', 'manage_users'],
          ),
          DrawerMenuItem(
            key: 'sub_admins',
            title: AdminModules.byKey('salesman').title,
            icon: AdminModules.byKey('salesman').icon,
            route: AppRoutes.adminModule('salesman'),
            requiredPermissions: const ['view_sub_admins', 'create_sub_admins', 'edit_sub_admins', 'delete_sub_admins'],
          ),
          DrawerMenuItem(
            key: 'kyc',
            title: AdminModules.byKey('kyc').title,
            icon: AdminModules.byKey('kyc').icon,
            route: AppRoutes.adminModule('kyc'),
            requiredPermissions: const ['view_kyc', 'manage_kyc'],
          ),
          DrawerMenuItem(
            key: 'category_requests',
            title: AdminModules.byKey('category_requests').title,
            icon: AdminModules.byKey('category_requests').icon,
            route: AppRoutes.adminModule('category_requests'),
            requiredPermissions: const ['manage_categories'],
          ),
          DrawerMenuItem(
            key: 'categories',
            title: AdminModules.byKey('categories').title,
            icon: AdminModules.byKey('categories').icon,
            route: AppRoutes.adminModule('categories'),
            requiredPermissions: const ['view_categories', 'manage_categories'],
          ),
          DrawerMenuItem(
            key: 'sub_categories',
            title: AdminModules.byKey('sub_categories').title,
            icon: AdminModules.byKey('sub_categories').icon,
            route: AppRoutes.adminModule('sub_categories'),
            requiredPermissions: const ['view_categories', 'manage_categories'],
          ),
          DrawerMenuItem(
            key: 'brands',
            title: AdminModules.byKey('brands').title,
            icon: AdminModules.byKey('brands').icon,
            route: AppRoutes.adminModule('brands'),
            requiredPermissions: const ['view_brands', 'manage_brands'],
          ),
          // Tag Master in two sections: Product Tags and User Tags.
          DrawerMenuItem(
            key: 'product_tags',
            title: AdminModules.byKey('product_tags').title,
            icon: AdminModules.byKey('product_tags').icon,
            route: AppRoutes.adminModule('product_tags'),
            requiredPermissions: const ['view_tags', 'manage_tags'],
          ),
          DrawerMenuItem(
            key: 'user_tags',
            title: AdminModules.byKey('user_tags').title,
            icon: Icons.group_work_outlined,
            route: AppRoutes.adminModule('user_tags'),
            requiredPermissions: const ['view_tags', 'manage_tags'],
          ),
          DrawerMenuItem(
            key: 'drivers',
            title: AdminModules.byKey('drivers').title,
            icon: AdminModules.byKey('drivers').icon,
            route: AppRoutes.adminModule('drivers'),
            requiredPermissions: const ['view_drivers', 'manage_drivers'],
          ),
          DrawerMenuItem(
            key: 'vehicles',
            title: AdminModules.byKey('vehicles').title,
            icon: AdminModules.byKey('vehicles').icon,
            route: AppRoutes.adminModule('vehicles'),
            requiredPermissions: const ['view_vehicles', 'manage_vehicles'],
          ),
        ],
      ),
      DrawerMenuSection(
        sectionTitle: 'OFFER',
        items: [
          DrawerMenuItem(
            key: 'create_offer',
            title: 'Create Offer',
            icon: Icons.add_business_rounded,
            route: AppRoutes.adminCreateOffer,
            requiredPermissions: const ['create_offers', 'manage_offers'],
          ),
          DrawerMenuItem(
            key: 'offers',
            title: AdminModules.byKey('offers').title,
            icon: AdminModules.byKey('offers').icon,
            route: AppRoutes.adminModule('offers'),
            requiredPermissions: const ['view_offers', 'view_products', 'create_offers', 'edit_offers', 'delete_offers', 'manage_offers'],
          ),
          DrawerMenuItem(
            key: 'buyer_requirements',
            title: AdminModules.byKey('buyer_requirements').title,
            icon: AdminModules.byKey('buyer_requirements').icon,
            route: AppRoutes.adminModule('buyer_requirements'),
            requiredPermissions: const ['view_offers', 'view_products', 'create_offers', 'edit_offers', 'delete_offers', 'manage_offers'],
          ),
          DrawerMenuItem(
            key: 'offer_images',
            title: AdminModules.byKey('offer_images').title,
            icon: AdminModules.byKey('offer_images').icon,
            route: AppRoutes.adminModule('offer_images'),
            requiredPermissions: const ['view_offer_images', 'manage_offer_images'],
          ),
          DrawerMenuItem(
            key: 'offer_videos',
            title: 'Offer Video',
            icon: AdminModules.byKey('offer_videos').icon,
            route: AppRoutes.adminModule('offer_videos'),
            requiredPermissions: const ['view_offer_videos', 'manage_offer_videos'],
          ),
        ],
      ),
      DrawerMenuSection(
        sectionTitle: 'BRANCHES',
        items: [
          DrawerMenuItem(
            key: 'branch_requests',
            title: AdminModules.byKey('branch_requests').title,
            icon: AdminModules.byKey('branch_requests').icon,
            route: AppRoutes.adminModule('branch_requests'),
            requiredRoles: const ['super_admin', 'admin'],
          ),
          DrawerMenuItem(
            key: 'branches',
            title: AdminModules.byKey('branches').title,
            icon: AdminModules.byKey('branches').icon,
            route: AppRoutes.adminModule('branches'),
            // Backend allows Branch Master and branch settings changes for super admin only (403 otherwise).
            requiredRoles: const ['super_admin'],
          ),
          DrawerMenuItem(
            key: 'branch_settings',
            title: 'Branch Settings',
            icon: Icons.tune_rounded,
            route: AppRoutes.adminBranchSettings,
            // Backend allows Branch Master and branch settings changes for super admin only (403 otherwise).
            requiredRoles: const ['super_admin'],
          ),
        ],
      ),
      DrawerMenuSection(
        sectionTitle: 'DEALS',
        items: [
          DrawerMenuItem(
            key: 'contracts',
            title: 'Contracts',
            icon: Icons.description_outlined,
            route: AppRoutes.adminContracts,
            requiredPermissions: const ['view_orders', 'view_contracts', 'manage_contracts'],
          ),
          DrawerMenuItem(
            key: 'consignments',
            title: 'Consignment Management',
            icon: AdminModules.byKey('consignments').icon,
            route: AppRoutes.adminModule('consignments'),
            requiredPermissions: const ['view_orders', 'view_contracts', 'manage_contracts'],
          ),
          DrawerMenuItem(
            key: 'delivery_challans',
            title: 'Delivery Challans',
            icon: Icons.local_shipping_outlined,
            route: AppRoutes.adminDeliveryChallans,
            requiredPermissions: const ['view_challans', 'create_challans', 'manage_challans', 'view_contracts', 'manage_contracts'],
          ),
          DrawerMenuItem(
            key: 'create_challan',
            title: 'Create Challan',
            icon: Icons.post_add_rounded,
            route: AppRoutes.adminCreateManualDC,
            requiredPermissions: const ['create_challans', 'manage_challans', 'manage_contracts'],
          ),
        ],
      ),
      DrawerMenuSection(
        sectionTitle: 'ACCOUNTING',
        items: [
          DrawerMenuItem(
            key: 'brokerage_bills',
            title: 'Brokerage Bills',
            icon: Icons.receipt_long_outlined,
            route: AppRoutes.adminBrokerageBills,
            requiredRoles: const ['super_admin', 'admin'],
          ),
          DrawerMenuItem(
            key: 'billing_companies',
            title: AdminModules.byKey('billing_companies').title,
            icon: AdminModules.byKey('billing_companies').icon,
            route: AppRoutes.adminModule('billing_companies'),
            requiredRoles: const ['super_admin', 'admin'],
          ),
        ],
      ),
      DrawerMenuSection(
        sectionTitle: 'REPORTS & ANALYTICS',
        items: [
          DrawerMenuItem(
            key: 'branch_reports',
            title: 'Branch Reports',
            icon: Icons.assessment_outlined,
            route: AppRoutes.adminBranchReports,
            requiredPermissions: const ['view_reports'],
          ),
        ],
      ),
      DrawerMenuSection(
        sectionTitle: 'SETTINGS',
        items: [
          DrawerMenuItem(
            key: 'roles',
            title: 'Roles',
            icon: Icons.badge_outlined,
            route: AppRoutes.adminRoles,
            requiredPermissions: const ['view_roles', 'manage_roles'],
          ),
          DrawerMenuItem(
            key: 'policy_sections',
            title: AdminModules.byKey('policy_sections').title,
            icon: AdminModules.byKey('policy_sections').icon,
            route: AppRoutes.adminModule('policy_sections'),
            requiredRoles: const ['super_admin', 'admin'],
          ),
          DrawerMenuItem(
            key: 'permissions_matrix',
            title: 'Permissions',
            icon: Icons.admin_panel_settings_outlined,
            route: AppRoutes.adminPermissionsMatrix,
            requiredRoles: const ['super_admin'],
          ),
        ],
      ),
    ];
  }
}
