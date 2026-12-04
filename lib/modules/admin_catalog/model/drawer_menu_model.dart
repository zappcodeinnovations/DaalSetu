import 'package:flutter/material.dart';

/// A single item in the admin sidebar.
class DrawerMenuSection {
  const DrawerMenuSection({
    required this.sectionTitle,
    required this.items,
  });

  final String sectionTitle;
  final List<DrawerMenuItem> items;
}

class DrawerMenuItem {
  const DrawerMenuItem({
    required this.key,
    required this.title,
    required this.icon,
    required this.route,
    this.requiredRoles = const ['super_admin', 'admin', 'sub_admin'],
    this.requiredPermissions = const [],
  });

  /// Unique identifier — matches AdminModules key where applicable
  final String key;
  final String title;
  final IconData icon;

  /// Named route or empty string for custom navigation
  final String route;

  /// Which roles can see this item
  final List<String> requiredRoles;

  /// A Sub Admin also needs one of these permission codes (the same codes as the web sidebar);
  /// empty = no permission needed.
  final List<String> requiredPermissions;

  bool isVisibleFor(String role, [Set<String> permissions = const {}]) {
    if (!requiredRoles.any((r) => r.toLowerCase() == role.toLowerCase())) return false;
    if (role.toLowerCase() != 'sub_admin' || requiredPermissions.isEmpty) return true;
    return requiredPermissions.any(permissions.contains);
  }
}
