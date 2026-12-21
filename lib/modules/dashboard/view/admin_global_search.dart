import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../routes/app_routes.dart';
import '../../../services/users_services.dart';
import '../../admin_catalog/controller/drawer_controller.dart' as admin;
import '../../admin_catalog/model/drawer_menu_model.dart';
import '../../admin_catalog/repository/drawer_menu_service.dart';
import '../../../utils/app_preferences.dart';
import '../../users/controller/user_controller.dart';
import '../../users/model/user_model.dart';
import 'admin_dashboard_sections.dart';

/// One search for the admin panel: its pages (the side menu this admin may open) and its users.
class AdminGlobalSearchScreen extends StatefulWidget {
  const AdminGlobalSearchScreen({super.key});

  @override
  State<AdminGlobalSearchScreen> createState() => _AdminGlobalSearchScreenState();
}

class _AdminGlobalSearchScreenState extends State<AdminGlobalSearchScreen> {
  final _field = TextEditingController();
  List<DrawerMenuItem> _menuItems = const [];
  String _role = '';
  List<UserModel> _users = const [];
  bool _usersLoading = true;
  bool _usersFailed = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadPages();
    _loadUsers();
  }

  /// The side menu's pages this admin may open. Read here, not through the menu's controller: creating that
  /// controller from this screen tied it to this screen, and the menu then rebuilt it mid-build later.
  Future<void> _loadPages() async {
    try {
      final role = (await AppPreferences.getRole() ?? '').toLowerCase();
      final sections = await DrawerMenuService().fetchMenu();
      final menu = Get.isRegistered<admin.DrawerController>() ? Get.find<admin.DrawerController>() : null;
      final codes = menu?.permissionCodes.toSet() ?? <String>{};
      if (!mounted) return;
      setState(() {
        _role = role;
        _menuItems = [
          for (final section in sections)
            for (final item in section.items)
              if (item.route.isNotEmpty && item.isVisibleFor(role, codes)) item,
        ];
      });
    } catch (_) {
      // Without the menu the search still finds users.
    }
  }

  /// Where a page opens (a Sub Admin's Buyer Requirements is its Deal Approvals tab, as in the menu).
  String _routeFor(DrawerMenuItem item) =>
      item.key == 'buyer_requirements' && _role == 'sub_admin' ? AppRoutes.adminModule('buyer_offers') : item.route;

  Future<void> _loadUsers() async {
    setState(() {
      _usersLoading = true;
      _usersFailed = false;
    });
    try {
      final users = await UserService.getUsers();
      if (!mounted) return;
      setState(() => _users = users);
    } catch (_) {
      // Without the users permission (a Sub Admin) the search still finds pages.
      if (mounted) setState(() => _usersFailed = true);
    } finally {
      if (mounted) setState(() => _usersLoading = false);
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  List<DrawerMenuItem> _pages(String q) =>
      [for (final item in _menuItems) if (item.title.toLowerCase().contains(q)) item];

  List<UserModel> _matchingUsers(String q) => _users
      .where((u) =>
          u.fullName.toLowerCase().contains(q) ||
          u.username.toLowerCase().contains(q) ||
          u.mobile.contains(q) ||
          (u.email?.toLowerCase().contains(q) ?? false))
      .take(20)
      .toList();

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    final q = _query.trim().toLowerCase();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: p.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: p.ink),
        titleSpacing: 0,
        title: TextField(
          controller: _field,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: (v) => setState(() => _query = v),
          style: GoogleFonts.inter(fontSize: 15, color: p.ink),
          decoration: InputDecoration(
            hintText: 'Search pages and users'.tr,
            hintStyle: GoogleFonts.inter(fontSize: 15, color: p.muted),
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              tooltip: 'Clear search'.tr,
              icon: const Icon(Icons.close_rounded),
              onPressed: () => setState(() {
                _field.clear();
                _query = '';
              }),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: p.line),
        ),
      ),
      body: q.isEmpty
          ? DashEmpty('Type a page name, or a user\'s name, mobile or email'.tr, icon: Icons.search_rounded)
          : Builder(builder: (context) {
              final pages = _pages(q);
              final users = _matchingUsers(q);
              return ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _heading(context, 'Pages'.tr),
                  if (pages.isEmpty)
                    DashEmpty('No page matches'.tr, icon: Icons.web_asset_off_outlined)
                  else
                    for (final item in pages)
                      ListTile(
                        minVerticalPadding: 12,
                        leading: Icon(item.icon, color: p.muted),
                        title: Text(item.title.tr, style: GoogleFonts.inter(fontSize: 14.5, color: p.ink)),
                        trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
                        onTap: () => Get.offNamed(_routeFor(item)),
                      ),
                  _heading(context, 'Users'.tr),
                  if (_usersLoading)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
                    )
                  else if (_usersFailed)
                    Center(child: DashLink('Users could not be loaded. Try again'.tr, onTap: _loadUsers))
                  else if (users.isEmpty)
                    DashEmpty('No user matches'.tr, icon: Icons.person_search_outlined)
                  else
                    for (final u in users)
                      ListTile(
                        minVerticalPadding: 12,
                        leading: CircleAvatar(
                          backgroundColor: DashPalette.gold.withValues(alpha: 0.2),
                          child: Text(
                            u.fullName.isEmpty ? '?' : u.fullName[0].toUpperCase(),
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: p.ink),
                          ),
                        ),
                        title: Text(u.fullName, style: GoogleFonts.inter(fontSize: 14.5, color: p.ink)),
                        subtitle: Text(
                          '${UserController.roleLabel(u.role)}, ${u.mobile}',
                          style: GoogleFonts.inter(fontSize: 12.5, color: p.muted),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
                        onTap: () => Get.toNamed(AppRoutes.usersDetails, arguments: u),
                      ),
                ],
              );
            }),
    );
  }

  Widget _heading(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Text(text, style: dashTitle(context).copyWith(fontSize: 14)),
      );
}
