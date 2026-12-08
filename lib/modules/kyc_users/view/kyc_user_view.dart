import 'kyc_resubmission_dialog.dart';
import 'kyc_review_screen.dart';
import 'package:daalsetu/services/my_kyc_service.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:iconly/iconly.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controller/kyc_user_controller.dart';
import '../model/kyc_user_model.dart';
import 'package:daalsetu/theme/app_theme.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/app_date.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/load_more.dart';
import 'package:daalsetu/widgets/app_calendar_picker.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

class KycUsersScreen extends StatelessWidget {
  KycUsersScreen({super.key});

  final KycController controller = Get.put(KycController());

  // Colors based on active theme
  Color get bgColor => Get.theme.scaffoldBackgroundColor;
  Color get cardColor => Get.theme.cardColor;
  Color get textDark => Get.theme.textTheme.bodyLarge?.color ?? Colors.black;
  Color get textLight => Get.theme.textTheme.bodySmall?.color ?? Colors.grey;
  
  // Status colors
  Color get colorPending => AppTheme.secondaryOrange; 
  Color get colorApproved => AppTheme.successGreen; 
  Color get colorRejected => AppTheme.errorRed; 
  Color get colorTotal => AppTheme.secondaryOrange; 
  Color get colorResubmission => const Color(0xFFD97706);
  Color get colorIncomplete => const Color(0xFF64748B);

  final Color colorRoleBuyer = const Color(0xFF3B82F6);
  final Color colorRoleTransporter = const Color(0xFFA855F7);
  final Color colorRoleSeller = const Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: () => controller.fetchUsers(),
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: HeroHeader(
        title: "KYC Users",
        subtitle: "Manage KYC verification and approvals",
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
              onPressed: () => AppShell.openDrawer(activeKey: 'kyc'),
            );
          },
        ),
        trailing: IconButton(
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          onPressed: () => controller.fetchUsers(),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          _buildSearchAndFilter(context),
          _buildDateFilter(context),
          _buildStatusRail(),
          const SizedBox(height: 4),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return Center(child: CircularProgressIndicator(color: colorTotal));
              }

              final filteredUsers = controller.filteredUsers;
              final hasMore = controller.hasMore.value;
              final loadingMore = controller.isLoadingMore.value;

              if (filteredUsers.isEmpty && !hasMore) {
                return Center(child: Text("No users found.", style: TextStyle(color: textLight)));
              }

              return LoadMoreOnScroll(
                onLoadMore: controller.loadMore,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: filteredUsers.length + (hasMore ? 1 : 0),
                  itemBuilder: (context, index) => index == filteredUsers.length
                      ? LoadMoreFooter(loading: loadingMore, onLoadMore: controller.loadMore)
                      : _buildUserCard(context, filteredUsers[index]),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Obx(() {
        final hasActiveFilter = controller.selectedRole.value != 'all' || controller.selectedFilter.value != 'all';
        final hasSearch = controller.searchQuery.value.isNotEmpty;

        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller.searchController,
                onChanged: controller.onSearchChanged,
                style: TextStyle(color: textDark),
                decoration: InputDecoration(
                  hintText: 'Search users',
                  hintStyle: TextStyle(color: textLight, fontSize: 13),
                  prefixIcon: Icon(IconlyLight.search, color: textLight),
                  suffixIcon: hasSearch
                      ? IconButton(
                          icon: Icon(Icons.close, size: 18, color: textLight),
                          onPressed: () => controller.clearSearch(),
                        )
                      : null,
                  filled: true,
                  fillColor: cardColor,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2),
                      width: 1.2,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2),
                      width: 1.2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colorTotal, width: 1.8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            InkWell(
              onTap: () => _showFilterBottomSheet(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: hasActiveFilter ? colorTotal.withValues(alpha: 0.12) : cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hasActiveFilter
                        ? colorTotal
                        : (isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2)),
                    width: hasActiveFilter ? 1.5 : 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(IconlyLight.filter, color: hasActiveFilter ? colorTotal : textDark, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Filter',
                      style: TextStyle(
                        color: hasActiveFilter ? colorTotal : textDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (hasActiveFilter) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: colorTotal,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  void _showFilterBottomSheet(BuildContext context) {
    final tempRole = controller.selectedRole.value.obs;
    final tempStatus = controller.selectedFilter.value.obs;

    showModalBottomSheet(
      context: context,
      backgroundColor: cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Obx(() => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).padding.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(IconlyLight.filter, color: colorTotal, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Filter KYC Users',
                        style: TextStyle(color: textDark, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: textLight),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'User role',
                style: TextStyle(color: textLight, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChoiceChip('All Roles', 'all', tempRole.value, (val) => tempRole.value = val),
                  _buildFilterChoiceChip('Buyer', 'buyer', tempRole.value, (val) => tempRole.value = val),
                  _buildFilterChoiceChip('Seller', 'seller', tempRole.value, (val) => tempRole.value = val),
                  _buildFilterChoiceChip('Transporter', 'transporter', tempRole.value, (val) => tempRole.value = val),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'KYC status',
                style: TextStyle(color: textLight, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChoiceChip('All Statuses', 'all', tempStatus.value, (val) => tempStatus.value = val),
                  _buildFilterChoiceChip('Pending', 'pending', tempStatus.value, (val) => tempStatus.value = val, color: colorPending),
                  _buildFilterChoiceChip('Approved', 'approved', tempStatus.value, (val) => tempStatus.value = val, color: colorApproved),
                  _buildFilterChoiceChip('Rejected', 'rejected', tempStatus.value, (val) => tempStatus.value = val, color: colorRejected),
                  _buildFilterChoiceChip('Resubmission Required', 'resubmission_required', tempStatus.value, (val) => tempStatus.value = val, color: colorResubmission),
                  _buildFilterChoiceChip('Incomplete', 'incomplete', tempStatus.value, (val) => tempStatus.value = val, color: colorIncomplete),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: textLight.withValues(alpha: 0.3)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        controller.resetFilters();
                        Navigator.pop(ctx);
                      },
                      child: Text('Reset All', style: TextStyle(color: textLight, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorTotal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        controller.selectedRole.value = tempRole.value;
                        controller.selectedFilter.value = tempStatus.value;
                        Navigator.pop(ctx);
                      },
                      child: const Text('Apply Filter', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ));
      },
    );
  }

  Widget _buildFilterChoiceChip(String label, String value, String selectedValue, Function(String) onSelected, {Color? color}) {
    final isSelected = selectedValue.toLowerCase() == value.toLowerCase();
    final activeColor = color ?? colorTotal;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(value),
      selectedColor: activeColor.withValues(alpha: 0.18),
      backgroundColor: bgColor,
      labelStyle: TextStyle(
        color: isSelected ? activeColor : textDark,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
      side: BorderSide(
        color: isSelected ? activeColor : textLight.withValues(alpha: 0.2),
        width: isSelected ? 1.5 : 1,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  /// Registration date range, as on the web KYC list.
  Widget _buildDateFilter(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Obx(() {
        final range = controller.dateRange.value;
        final label = range == null
            ? 'All dates'
            : '${DateFormat('dd MMM yyyy').format(range.start)} – ${DateFormat('dd MMM yyyy').format(range.end)}';
        return InkWell(
          key: const Key('kyc-date-filter'),
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            final now = DateTime.now();
            final picked = await showAppDateRangePicker(
              context: context,
              firstDate: DateTime(2020),
              lastDate: now,
              initialStartDate: range?.start,
              initialEndDate: range?.end,
            );
            if (picked != null) controller.setDateRange(picked);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: range != null
                    ? colorTotal
                    : (isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2)),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Icon(IconlyLight.calendar, size: 18, color: colorTotal),
                const SizedBox(width: 10),
                Text('Registered', style: TextStyle(color: textLight, fontSize: 13)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(color: textDark, fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
                if (range != null)
                  IconButton(
                    tooltip: 'Clear dates',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close, size: 18, color: textLight),
                    onPressed: () => controller.setDateRange(null),
                  )
                else
                  Text('Change', style: TextStyle(color: colorTotal, fontWeight: FontWeight.w600, fontSize: 13)),
              ],
            ),
          ),
        );
      }),
    );
  }

  /// One status rail instead of summary cards plus tabs: each status with its count; tap to filter.
  Widget _buildStatusRail() {
    return Obx(() {
      final items = <(String, String, int?, Color)>[
        ('All', 'all', controller.totalCount, colorTotal),
        ('Pending', 'pending', controller.pendingCount, colorPending),
        ('Approved', 'approved', controller.approvedCount, colorApproved),
        ('Rejected', 'rejected', controller.rejectedCount, colorRejected),
        ('Resubmission', 'resubmission_required', controller.resubmissionCount, colorResubmission),
        ('Incomplete', 'incomplete', controller.incompleteCount, colorIncomplete),
      ];
      return SizedBox(
        height: 64,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, index) {
            final (label, value, count, color) = items[index];
            final selected = controller.selectedFilter.value == value;
            return Semantics(
              button: true,
              selected: selected,
              child: InkWell(
                key: Key('kyc-status-$value'),
                onTap: () => controller.changeFilter(value),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: selected ? color : cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: selected ? color : color.withValues(alpha: 0.35), width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${count ?? 0}',
                        style: GoogleFonts.poppins(
                          color: selected ? Colors.white : color,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: TextStyle(
                          color: selected ? Colors.white : textDark,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildUserCard(BuildContext context, KycUserModel user) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final status = user.kycStatus.toLowerCase();
    final isApproved = status == "approved";
    final isRejected = status == "rejected";
    final isPending = status == "pending";
    final isResubmission = status == 'resubmission_required';

    Color statusColor = colorPending;
    if (isApproved) statusColor = colorApproved;
    if (isRejected) statusColor = colorRejected;
    if (isResubmission) statusColor = colorResubmission;
    if (status == 'incomplete') statusColor = colorIncomplete;

    Color roleColor = colorRoleBuyer;
    if (user.role.toLowerCase() == 'transporter') roleColor = colorRoleTransporter;
    if (user.role.toLowerCase() == 'seller') roleColor = colorRoleSeller;

    final nameParts = user.name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    final initials = nameParts.isEmpty
        ? 'U'
        : (nameParts.length > 1
                ? '${nameParts[0][0]}${nameParts[1][0]}'
                : nameParts[0].substring(0, nameParts[0].length >= 2 ? 2 : 1))
            .toUpperCase();

    String day(String? raw) {
      final parsed = DateTime.tryParse((raw ?? '').trim());
      return parsed == null ? '-' : DateFormat('dd MMM yyyy').format(parsed.toLocal());
    }

    String filled(String? value) => (value ?? '').trim();
    String titleCase(String value) => value
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');

    final branchText = [
      if (filled(user.branchName).isNotEmpty) filled(user.branchName),
      if (filled(user.branchCode).isNotEmpty) '(${filled(user.branchCode)})',
    ].join(' ');
    final branchStatus = user.branchStatus.toLowerCase();
    final branch = branchText.isEmpty
        ? ''
        : (branchStatus == 'approved' || branchStatus == 'none' ? branchText : '$branchText, ${titleCase(branchStatus)}');
    final gst = filled(user.companyGst).isNotEmpty ? filled(user.companyGst) : filled(user.gstNumber);
    final pan = user.panMasked.isNotEmpty ? user.panMasked : filled(user.panNumber);
    final location = [filled(user.city), filled(user.state), filled(user.pincode)].where((part) => part.isNotEmpty).join(', ');
    final reason = filled(user.kycRejectionReason).isNotEmpty ? filled(user.kycRejectionReason) : user.adminRemarks;
    final lineColor = isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2);

    Widget fact(String label, String value) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFFAF5F0),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(color: textLight, fontSize: 11, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(
                value.isEmpty ? '-' : value,
                style: TextStyle(color: textDark, fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        );
    Widget factRow(Widget left, Widget right) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [Expanded(child: left), const SizedBox(width: 10), Expanded(child: right)],
            ),
          ),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: lineColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Who: initials, name, role, user ID, and the KYC status.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: roleColor.withValues(alpha: 0.14),
                  child: Text(
                    initials,
                    style: GoogleFonts.poppins(color: roleColor, fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: GoogleFonts.poppins(color: textDark, fontSize: 15.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            titleCase(user.role),
                            style: TextStyle(color: roleColor, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          if (user.username.isNotEmpty)
                            Text('ID ${user.username}', style: TextStyle(color: textLight, fontSize: 12)),
                          if (user.accountStatus.isNotEmpty && user.accountStatus.toLowerCase() != 'active')
                            Text(
                              titleCase(user.accountStatus),
                              style: TextStyle(color: colorRejected, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    titleCase(user.kycStatus.isEmpty ? 'pending' : user.kycStatus),
                    style: TextStyle(color: statusColor, fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: lineColor),
          // What the admin checks before approving.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
            child: Column(
              children: [
                factRow(fact('Company', filled(user.companyName)), fact('Branch', branch)),
                factRow(fact('PAN', pan), fact('GST', gst)),
                factRow(fact('Mobile', user.mobile.isEmpty ? '' : '+91 ${user.mobile}'), fact('Email', user.email)),
                factRow(fact('Location', location), fact('Registered', day(user.dateJoined))),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(child: fact('KYC submitted', day(user.kycSubmittedAt))),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Row(
                          children: [
                            SizedBox(
                              width: 30,
                              height: 30,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    value: user.kycScore / 100,
                                    color: colorApproved,
                                    backgroundColor: colorApproved.withValues(alpha: 0.18),
                                    strokeWidth: 3,
                                  ),
                                  Text(
                                    '${user.kycScore}',
                                    style: TextStyle(color: textDark, fontSize: 9.5, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('KYC score', style: TextStyle(color: textLight, fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (reason.isNotEmpty && (isRejected || isResubmission))
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(reason, style: TextStyle(color: statusColor, fontSize: 12.5)),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: lineColor),
          // Actions: a submitted (Pending) KYC is approved, rejected (with a reason) or sent back for
          // corrections; the server refuses the other statuses. Details, documents and history are on Review.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: isPending
                ? Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              key: Key('kyc-approve-${user.id}'),
                              onPressed: () => _confirmApprove(user),
                              icon: const Icon(IconlyLight.tick_square, size: 18),
                              label: const Text('Approve'),
                              style: FilledButton.styleFrom(
                                backgroundColor: colorApproved,
                                minimumSize: const Size(0, 44),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildActionButton(
                                IconlyLight.close_square, 'Reject', colorRejected, () => _showRejectDialog(context, user.id)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionButton(
                                Icons.assignment_return_outlined, 'Resubmit', colorResubmission,
                                () => _requestResubmission(context, user)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: _buildActionButton(IconlyLight.show, 'Review', colorTotal, () => _openReview(user))),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: _buildActionButton(IconlyLight.show, 'Review', colorTotal, () => _openReview(user))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildActionButton(
                            IconlyLight.time_circle, 'History', colorRoleTransporter, () => _openReview(user)),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _requestResubmission(BuildContext context, KycUserModel user) async {
    final result = await askKycResubmission(context, kycCorrectionChoices);
    if (result == null) return;
    try {
      final response = await MyKycService.requestResubmission(user.id, result.remarks, result.fields);
      AppSnackbar.showSuccess(message: '${response['message'] ?? 'Saved.'}');
      controller.fetchUsers();
    } catch (e) {
      AppSnackbar.showError(message: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _openReview(KycUserModel user) async {
    final changed = await Get.to(() => KycReviewScreen(userId: user.id));
    if (changed == true) controller.fetchUsers();
  }

  Widget _buildActionButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          border: Border.all(color: color.withValues(alpha: 0.45)),
          borderRadius: BorderRadius.circular(12),
          color: color.withValues(alpha: 0.06),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  // Replaced by the KYC details screen (kept for reference).
  // ignore: unused_element
  void _showViewDialog(BuildContext context, KycUserModel user) {
    String formatTimestamp(String? iso) {
      return AppDate.dateTime(iso, empty: "-");
    }

    String formatVal(String? val) {
      if (val == null || val.trim().isEmpty || val == 'null' || val == 'N/A') return "-";
      return val;
    }

    Get.dialog(
      AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("User Details", style: TextStyle(color: textDark, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow("Name", formatVal(user.name)),
                _detailRow("Email", formatVal(user.email)),
                _detailRow("Mobile", formatVal(user.mobile)),
                _detailRow("Role", formatVal(user.role)),
                _detailRow("First Name", formatVal(user.firstName)),
                _detailRow("Last Name", formatVal(user.lastName)),
                _detailRow("PAN Number", formatVal(user.panNumber)),
                _detailRow("GST Number", formatVal(user.gstNumber)),
                _detailRow("Company", formatVal(user.companyName)),
                _detailRow("Company GST", formatVal(user.companyGst)),
                _detailRow("Country", formatVal(user.country)),
                _detailRow("State / Province", formatVal(user.state)),
                _detailRow("City", formatVal(user.city)),
                _detailRow("Complete Address", formatVal(user.fullAddress)),
                _detailRow(
                  "Branch Membership",
                  user.branchCode == null || user.branchCode!.isEmpty
                      ? user.branchStatus
                      : '${user.branchStatus} (${user.branchCode})',
                ),
                _detailRow("Account Status", user.accountStatus.isNotEmpty ? user.accountStatus : "active"),
                _detailRow("KYC Status", user.kycStatus.isNotEmpty ? user.kycStatus : "pending"),
                _detailRow("Submitted At", formatTimestamp(user.kycSubmittedAt)),
                _detailRow("Approved At", formatTimestamp(user.kycApprovedAt)),
                _detailRow("Rejected At", formatTimestamp(user.kycRejectedAt)),
                _detailRow("Rejection Reason", formatVal(user.kycRejectionReason)),
                _detailRow("Date Joined", formatTimestamp(user.dateJoined ?? user.kycSubmittedAt)),
              ],
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Get.back(),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorTotal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text(
                "Close",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: TextStyle(color: textLight, fontSize: 13))),
          Expanded(child: Text(value, style: TextStyle(color: textDark, fontSize: 13, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  // Replaced by the KYC details screen (kept for reference).
  // ignore: unused_element
  void _showHistoryDialog(BuildContext context, KycUserModel user) {
    Get.dialog(
      AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("KYC History", style: TextStyle(color: textDark)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow("Submitted At", user.kycSubmittedAt != null ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(user.kycSubmittedAt!).toLocal()) : "N/A"),
            if (user.kycApprovedAt != null)
              _detailRow("Approved At", DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(user.kycApprovedAt!).toLocal())),
            if (user.kycRejectedAt != null)
              _detailRow("Rejected At", DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(user.kycRejectedAt!).toLocal())),
            if (user.kycRejectionReason != null && user.kycRejectionReason!.isNotEmpty)
              _detailRow("Reject Reason", user.kycRejectionReason!),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Get.back(),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorTotal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text(
                "Close",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      )
    );
  }

  void _confirmApprove(KycUserModel user) {
    Get.dialog(
      AlertDialog(
        title: const Text('Approve KYC'),
        content: Text('Approve KYC for ${user.name}?'),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Get.back(), child: const Text('Cancel')),
            primary: FilledButton(
              onPressed: () {
                Get.back();
                controller.approve(user.id);
              },
              child: const Text('Approve'),
            ),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(BuildContext context, int userId) {
    final TextEditingController reasonController = TextEditingController();

    Get.dialog(
      AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(IconlyLight.danger, color: colorRejected),
            const SizedBox(width: 8),
            Text("Reject KYC", style: TextStyle(color: textDark)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            TextField(
              controller: reasonController,
              maxLines: 3,
              style: TextStyle(color: textDark),
              decoration: InputDecoration(
                hintText: "Enter rejection reason",
                hintStyle: TextStyle(color: textLight),
                filled: true,
                fillColor: bgColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(
              onPressed: () => Get.back(),
              child: Text("Cancel", style: TextStyle(color: textLight)),
            ),
            primary: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: colorRejected, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) {
                AppSnackbar.snackbar("Error", "Please enter rejection reason", backgroundColor: colorRejected, colorText: Colors.white);
                return;
              }
              Get.back(); // close dialog
              controller.reject(userId, reason);
            },
              child: const Text("Reject", style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
