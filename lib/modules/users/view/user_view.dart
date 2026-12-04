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
  bool _showSearch = false;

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

  Color _roleColor(String role) {
    switch (role.toLowerCase()) {
      case 'buyer':       return Colors.blue;
      case 'seller':      return Colors.purple;
      case 'both_sellerandbuyer': return Colors.brown;
      case 'transporter': return Colors.teal;
      case 'admin':
      case 'sub_admin':   return Colors.deepOrange;
      case 'salesman':    return Colors.indigo;
      default:            return Colors.grey;
    }
  }

  Color _kycColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved': return AppTheme.successGreen;
      case 'rejected': return AppTheme.errorRed;
      default:         return AppTheme.secondaryOrange;
    }
  }

  IconData _kycIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved': return Icons.verified_rounded;
      case 'rejected': return Icons.cancel_rounded;
      default:         return Icons.hourglass_top_rounded;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: controller.fetchUsers,
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      // ── HeroHeader ────────────────────────────────────────────────────────
      appBar: HeroHeader(
        title: 'User Management',
        subtitle: 'Manage platform users, roles & KYC',
        leading: Builder(
          builder: (ctx) {
            final canPop = Navigator.of(ctx).canPop();
            if (canPop) {
              return IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                onPressed: () => Navigator.of(ctx).maybePop(),
              );
            }
            return IconButton(
              icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 24),
              onPressed: () => AppShell.openDrawer(activeKey: 'users'),
            );
          },
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded, color: Colors.white),
              onPressed: () {
                setState(() => _showSearch = !_showSearch);
                if (!_showSearch) {
                  _searchCtrl.clear();
                  controller.clearSearch();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              onPressed: controller.fetchUsers,
            ),
          ],
        ),
      ),

      // ── FAB ─────────────────────────────────────────────────────────────
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFE65100),
              Color(0xFFF57C00),
              Color(0xFFFFA000),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF57C00).withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () async {
              final result = await Get.to(() => const AddUserScreen());
              if (result == true) {
                await controller.fetchUsers();
              }
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(IconlyLight.add_user, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('Add User', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
            ),
          ),
        ),
      ),

      // ── Body: single Obx wrapping everything that depends on Rx ─────────
      body: Obx(() {
        final isLoading = controller.isLoading.value;

        if (isLoading) {
          return Center(
            child: CircularProgressIndicator(
                color: theme.colorScheme.primary),
          );
        }

        final users = controller.filteredUsers;

        return RefreshIndicator(
          onRefresh: controller.fetchUsers,
          color: theme.colorScheme.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_showSearch)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2),
                        width: 1.2,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      style: theme.textTheme.bodyMedium,
                      decoration: InputDecoration(
                        hintText: 'Search by name, mobile, email…',
                        hintStyle: theme.textTheme.bodySmall,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onChanged: controller.setSearch,
                    ),
                  ),
                ),

              // ── Stats Section ────────────────────────────────────────
              _buildStatsSection(context),

              const SizedBox(height: 12),

              // ── Role Filter Chips ─────────────────────────────────────
              _buildRoleFilters(context),

              const SizedBox(height: 10),

              // ── Results count ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  '${users.length} users found',
                  style: theme.textTheme.bodySmall,
                ),
              ),

              // ── User List ─────────────────────────────────────────────
              Expanded(
                child: users.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.people_outline_rounded,
                              size: 60,
                              color:
                                  theme.iconTheme.color?.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No users found',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 150),
                        itemCount: users.length,
                        itemBuilder: (ctx, i) =>
                            _buildUserCard(ctx, users[i]),
                      ),
              ),
            ],
          ),
        );
      }),
    );
  }

  // ── Stats Section ──────────────────────────────────────────────────────────
  Widget _buildStatsSection(BuildContext context) {
    final theme = Theme.of(context);
    final stats = [
      _StatData('Total', controller.totalCount.toString(),
          Icons.people_alt_rounded, theme.colorScheme.primary),
      _StatData('Buyers', controller.buyerCount.toString(),
          Icons.shopping_cart_outlined, Colors.blue),
      _StatData('Sellers', controller.sellerCount.toString(),
          Icons.storefront_outlined, Colors.purple),
      _StatData('Transporters', controller.transporterCount.toString(),
          Icons.local_shipping_outlined, Colors.teal),
      _StatData('KYC ✓', controller.kycApprovedCount.toString(),
          Icons.verified_rounded, Colors.green),
      _StatData('Pending', controller.kycPendingCount.toString(),
          Icons.hourglass_top_rounded, Colors.orange),
      _StatData('Active', controller.activeCount.toString(),
          Icons.online_prediction_rounded, Colors.teal),
    ];

    return SizedBox(
      height: 106,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        scrollDirection: Axis.horizontal,
        itemCount: stats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (ctx, i) => _statCard(ctx, stats[i]),
      ),
    );
  }

  Widget _statCard(BuildContext context, _StatData s) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      width: 92,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(s.icon, color: s.color, size: 18),
          Text(
            s.value,
            style: TextStyle(
              color: s.color,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          Text(
            s.label,
            style:
                theme.textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  // ── Role Filter Chips ──────────────────────────────────────────────────────
  Widget _buildRoleFilters(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectedRole = controller.selectedRole.value;

    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: UserController.roleFilters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final role = UserController.roleFilters[i];
          final isSelected = selectedRole == role;

          return GestureDetector(
            onTap: () => controller.setRole(role),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.secondaryOrange
                    : theme.cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.secondaryOrange
                      : (isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2)),
                  width: isSelected ? 1.5 : 1.2,
                ),
              ),
              child: Text(
                UserController.roleLabel(role),
                style: TextStyle(
                  color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
                  fontWeight: isSelected
                      ? FontWeight.w700
                      : FontWeight.w500,
                  fontSize: 12,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── User Card ──────────────────────────────────────────────────────────────
  Widget _buildUserCard(BuildContext context, UserModel user) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final roleColor = _roleColor(user.role);
    final kycColor = _kycColor(user.kycStatus);

    final initials = (user.fullName.isNotEmpty
            ? user.fullName[0]
            : user.username.isNotEmpty
                ? user.username[0]
                : '?')
        .toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Get.toNamed('/users-details', arguments: user),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // ── Avatar ────────────────────────────────────────────────
              Stack(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: roleColor.withValues(alpha: 0.15),
                    backgroundImage: user.profileImage != null
                        ? NetworkImage(user.profileImage!)
                        : null,
                    child: user.profileImage == null
                        ? Text(
                            initials,
                            style: TextStyle(
                              color: roleColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          )
                        : null,
                  ),
                  if (user.isActive)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: theme.cardColor, width: 2),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(width: 12),

              // ── Info ──────────────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName.isNotEmpty
                          ? user.fullName
                          : user.username,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(Icons.phone_outlined,
                            size: 12,
                            color: theme.textTheme.bodySmall?.color),
                        const SizedBox(width: 4),
                        Text(user.mobile,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(fontSize: 12)),
                      ],
                    ),
                    if ((user.email ?? '').isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(children: [
                        Icon(Icons.email_outlined,
                            size: 12,
                            color: theme.textTheme.bodySmall?.color),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            user.email!,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ]),
                    ],
                    const SizedBox(height: 8),
                    Row(children: [
                      _badge(user.role.toUpperCase(), roleColor),
                      const SizedBox(width: 6),
                      _badge(
                        user.kycStatus.toUpperCase(),
                        kycColor,
                        icon: _kycIcon(user.kycStatus),
                      ),
                    ]),
                  ],
                ),
              ),

              // ── 3-dot menu ────────────────────────────────────────────
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: theme.iconTheme.color?.withValues(alpha: 0.6),
                  size: 20,
                ),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                onSelected: (val) => _handleAction(val, user),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'view',
                    child: Row(children: [
                      Icon(Icons.visibility_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('View Details'),
                    ]),
                  ),
                  const PopupMenuItem(
                    key: Key('user-menu-edit'),
                    value: 'edit',
                    child: Row(children: [
                      Icon(Icons.edit_outlined, size: 18, color: Colors.orange),
                      SizedBox(width: 10),
                      Text('Edit User'),
                    ]),
                  ),
                  const PopupMenuItem(
                    value: 'activate',
                    child: Row(children: [
                      Icon(Icons.check_circle_outline,
                          size: 18, color: Colors.green),
                      SizedBox(width: 10),
                      Text('Activate'),
                    ]),
                  ),
                  const PopupMenuItem(
                    value: 'deactivate',
                    child: Row(children: [
                      Icon(Icons.block_rounded,
                          size: 18, color: Colors.orange),
                      SizedBox(width: 10),
                      Text('Deactivate'),
                    ]),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_outline_rounded,
                          size: 18, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Delete User',
                          style: TextStyle(color: Colors.red)),
                    ]),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color color, {IconData? icon}) =>
      Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 10, color: color),
              const SizedBox(width: 3),
            ],
            Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      );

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
            ? 'Activate User'
            : 'Deactivate User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'User: ${user.fullName.isNotEmpty ? user.fullName : user.username}'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.updateUserStatus(
                  user.id, newStatus, reasonCtrl.text.trim());
            },
            child: Text(
                newStatus == 'active' ? 'Activate' : 'Deactivate'),
          ),
          OutlinedButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel')),
        ],
      ),
    );
  }

  void _showDeleteDialog(UserModel user) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete User'),
        content: Text(
          'Are you sure you want to delete\n"${user.fullName.isNotEmpty ? user.fullName : user.username}"?\n\nThis cannot be undone.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Get.back();
              controller.deleteUser(user.id);
            },
            child: const Text('Delete'),
          ),
          OutlinedButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel')),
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

// ── Stat data helper ──────────────────────────────────────────────────────────
class _StatData {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatData(this.label, this.value, this.icon, this.color);
}
