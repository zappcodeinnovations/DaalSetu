import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:iconly/iconly.dart';
import '../model/user_model.dart';
import './add_user_screen.dart';
import './edit_user_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/user_controller.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/admin_common_widgets.dart';
import 'package:daalsetu/widgets/ledger.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

// ─────────────────────────────────────────────────────────────────────────────
// USER MANAGEMENT SCREEN
// ─────────────────────────────────────────────────────────────────────────────
class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  late final UserController controller;
  final TextEditingController _searchCtrl = TextEditingController();

  // Solid fill that keeps white text at 4.5:1; the deeper orange is the ink on light cards.
  static const Color _solid = Color(0xFFD14700);
  static const Color _inkOrange = Color(0xFFB34700);
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  @override
  void initState() {
    super.initState();
    controller = Get.put(UserController());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _name(UserModel user) => user.fullName.isNotEmpty ? user.fullName : user.username;

  String _kycLabel(String status) {
    final s = status.trim().toLowerCase();
    if (s.isEmpty) return 'KYC pending'.tr;
    return 'KYC ${s.replaceAll('_', ' ')}'.tr;
  }

  int _roleCount(String role) => role == 'all'
      ? controller.totalCount
      : controller.users.where((u) => u.role.toLowerCase().trim() == role).length;

  // ═══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: controller.fetchUsers,
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: 'User Management'.tr,
        leading: Builder(
          builder: (ctx) {
            if (Navigator.of(ctx).canPop()) {
              return IconButton(
                tooltip: 'Back'.tr,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                onPressed: () => Navigator.of(ctx).maybePop(),
              );
            }
            return IconButton(
              tooltip: 'Open menu'.tr,
              icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 24),
              onPressed: () => AppShell.openDrawer(activeKey: 'users'),
            );
          },
        ),
        trailing: IconButton(
          tooltip: 'Refresh'.tr,
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          onPressed: controller.fetchUsers,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: _solid,
        foregroundColor: Colors.white,
        onPressed: () async {
          final result = await Get.to(() => const AddUserScreen());
          if (result == true) await controller.fetchUsers();
        },
        icon: const Icon(IconlyLight.add_user, size: 20),
        label: Text('Add User'.tr, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: AdminSearchBar(
              controller: _searchCtrl,
              hint: 'Search by name, mobile or email'.tr,
              onChanged: controller.setSearch,
              onClear: controller.clearSearch,
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.users.isEmpty) {
                return Center(child: CircularProgressIndicator(color: theme.colorScheme.primary));
              }
              final users = controller.filteredUsers;
              final selectedRole = controller.selectedRole.value;
              return RefreshIndicator(
                onRefresh: controller.fetchUsers,
                color: theme.colorScheme.primary,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(child: _summaryStrip(context)),
                    SliverToBoxAdapter(child: _roleFilters(context, selectedRole)),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                      sliver: SliverToBoxAdapter(
                        child: Text(
                          users.length == 1 ? '1 user'.tr : '@count users'.trParams({'count': '${users.length}'}),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _muted(context),
                            fontFeatures: _tabular,
                          ),
                        ),
                      ),
                    ),
                    if (users.isEmpty)
                      SliverFillRemaining(hasScrollBody: false, child: _emptyState(context))
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                        sliver: SliverList.separated(
                          itemCount: users.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (ctx, i) => _userCard(ctx, users[i]),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Color _muted(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textMutedLight;

  Color _ink(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;

  Color _rule(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? AppTheme.borderColor : const Color(0xFFE2E8F0);

  // ── Figure strip: the whole register at a glance ───────────────────────────
  Widget _summaryStrip(BuildContext context) {
    final theme = Theme.of(context);
    final figures = [
      ('Total'.tr, controller.totalCount),
      ('KYC approved'.tr, controller.kycApprovedCount),
      ('KYC pending'.tr, controller.kycPendingCount),
      ('Active'.tr, controller.activeCount),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _rule(context)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < figures.length; i++) ...[
              if (i > 0) VerticalDivider(width: 1, thickness: 1, color: _rule(context)),
              Expanded(
                child: Semantics(
                  label: '${figures[i].$1}: ${figures[i].$2}',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text(
                        '${figures[i].$2}',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: i == 0
                              ? (theme.brightness == Brightness.dark ? AppTheme.primaryGold : _inkOrange)
                              : _ink(context),
                          fontFeatures: _tabular,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        figures[i].$1,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: _muted(context)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Role filter: one chip per role, with its count ─────────────────────────
  Widget _roleFilters(BuildContext context, String selectedRole) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: UserController.roleFilters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final role = UserController.roleFilters[i];
          final selected = selectedRole == role;
          return ChoiceChip(
            label: Text('${UserController.roleLabel(role)}  ${_roleCount(role)}'),
            selected: selected,
            showCheckmark: false,
            selectedColor: _solid,
            shape: const StadiumBorder(),
            labelStyle: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : _ink(context),
              fontFeatures: _tabular,
            ),
            onSelected: (_) => controller.setRole(role),
          );
        },
      ),
    );
  }

  Widget _emptyState(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.people_outline_rounded, size: 48, color: _muted(context)),
          const SizedBox(height: 12),
          Text(
            'No users found'.tr,
            style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: _ink(context)),
          ),
        ],
      ),
    ),
  );

  // ── User card: a slip with the person, their contact rows and their state ──
  Widget _userCard(BuildContext context, UserModel user) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final name = _name(user);
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final email = (user.email ?? '').trim();
    final mobile = user.mobile.trim();

    return Container(
      key: Key('user-card-${user.id}'),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _rule(context)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.toNamed('/users-details', arguments: user),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.primaryGold.withValues(alpha: isDark ? 0.22 : 0.18),
                      backgroundImage: user.profileImage != null ? NetworkImage(user.profileImage!) : null,
                      child: user.profileImage == null
                          ? Text(
                              initial,
                              style: GoogleFonts.poppins(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: isDark ? AppTheme.primaryGold : _inkOrange,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                              color: _ink(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            UserController.roleLabel(user.role),
                            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: _muted(context)),
                          ),
                        ],
                      ),
                    ),
                    _actionsMenu(context, user),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (mobile.isNotEmpty || email.isNotEmpty) ...[
                        const LedgerRule(),
                        if (mobile.isNotEmpty) LedgerRow('Mobile'.tr, mobile),
                        if (email.isNotEmpty) LedgerRow('Email'.tr, email),
                      ],
                      const LedgerRule(),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          StatusPill(_kycLabel(user.kycStatus), tone: statusTone(user.kycStatus)),
                          StatusPill(
                            user.isActive ? 'Active'.tr : 'Inactive'.tr,
                            tone: user.isActive ? StatusTone.good : StatusTone.quiet,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionsMenu(BuildContext context, UserModel user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final danger = isDark ? const Color(0xFFEF9A9A) : const Color(0xFFB71C1C);
    PopupMenuItem<String> item(String value, IconData icon, String label, {Color? color, Key? key}) =>
        PopupMenuItem<String>(
          key: key,
          value: value,
          child: Row(children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 10),
            Text(label, style: color == danger ? TextStyle(color: danger) : null),
          ]),
        );
    return PopupMenuButton<String>(
      tooltip: 'Actions for @name'.trParams({'name': _name(user)}),
      icon: Icon(Icons.more_vert_rounded, color: _muted(context), size: 22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (val) => _handleAction(val, user),
      itemBuilder: (_) => [
        item('view', Icons.visibility_outlined, 'View Details'.tr),
        item('edit', Icons.edit_outlined, 'Edit User'.tr, key: const Key('user-menu-edit')),
        item('activate', Icons.check_circle_outline, 'Activate'.tr, color: AppTheme.successGreen),
        item('deactivate', Icons.block_rounded, 'Deactivate'.tr, color: AppTheme.secondaryOrange),
        const PopupMenuDivider(),
        item('delete', Icons.delete_outline_rounded, 'Delete User'.tr, color: danger),
      ],
    );
  }

  void _handleAction(String action, UserModel user) {
    switch (action) {
      case 'view':
        Get.toNamed('/users-details', arguments: user);
        break;
      case 'edit':
        EditUserScreen.open(user.id);
        break;
      case 'activate':
        _showStatusDialog(user, 'active');
        break;
      case 'deactivate':
        _showStatusDialog(user, 'inactive');
        break;
      case 'delete':
        _showDeleteDialog(user);
        break;
    }
  }

  void _showStatusDialog(UserModel user, String newStatus) {
    final reasonCtrl = TextEditingController();
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(newStatus == 'active'
            ? 'Activate User'.tr
            : 'Deactivate User'.tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'User: @name'.trParams({'name': user.fullName.isNotEmpty ? user.fullName : user.username})),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(
                labelText: 'Reason (optional)'.tr,
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Get.back(), child: Text('Cancel'.tr)),
            primary: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _solid, foregroundColor: Colors.white),
              onPressed: () {
                Get.back();
                controller.updateUserStatus(user.id, newStatus, reasonCtrl.text.trim());
              },
              child: Text(newStatus == 'active' ? 'Activate'.tr : 'Deactivate'.tr),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(UserModel user) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('Delete User'.tr),
        content: Text(
          'Are you sure you want to delete\n"@name"?\n\nThis cannot be undone.'.trParams({
            'name': user.fullName.isNotEmpty ? user.fullName : user.username,
          }),
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Get.back(), child: Text('Cancel'.tr)),
            primary: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorRed,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Get.back();
                controller.deleteUser(user.id);
              },
              child: Text('Delete'.tr),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Legacy alias — keeps old routes/code working ──────────────────────────────
class UserScreen extends StatelessWidget {
  const UserScreen({super.key});
  @override
  Widget build(BuildContext context) => const UserManagementScreen();
}
