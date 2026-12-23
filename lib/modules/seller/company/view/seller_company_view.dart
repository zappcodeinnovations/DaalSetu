import 'package:daalsetu/l10n/server_text.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';

import '../../../../theme/app_theme.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../../network/api_client.dart';
import '../controller/seller_company_controller.dart';
import '../model/seller_company_model.dart';
import 'add_company_view.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/authenticated_network_image.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/company_filter_bar.dart';
import 'package:daalsetu/widgets/ledger.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

/// Registered Company. A user sees their companies with each one's approval status (Pending / Approved /
/// Rejected, with the reason). An Admin / Super Admin also reviews the companies users submit here, in the
/// Approvals tab (All / Pending / Approved / Rejected) - the same section as on the web page.
class SellerCompanyView extends StatelessWidget {
  const SellerCompanyView({super.key});

  static const Color primaryColor = AppTheme.primaryGold;

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: () async {
      final company = Get.find<SellerCompanyController>();
      // Reviewers see the pending count on both tabs.
      await Future.wait([
        if (company.isReviewer.value) company.fetchApprovals(page: company.approvalPage.value),
        if (!company.isReviewer.value || !company.showApprovals.value) company.fetchCompanies(),
      ]);
    },
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final controller = Get.put(SellerCompanyController());
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: AppBarLeading(
          child: Navigator.canPop(context)
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                  onPressed: () => Get.back(),
                )
              : null,
        ),
        title: "Registered Company".tr,
      ),
      floatingActionButton: Obx(() {
        if (controller.isReviewer.value && controller.showApprovals.value) return const SizedBox.shrink();
        return FloatingActionButton(
          onPressed: () {
            controller.clearForm();
            Get.to(() => const AddCompanyView());
          },
          backgroundColor: AppTheme.secondaryOrange,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: const CircleBorder(),
          child: const Icon(Icons.add_rounded, size: 28),
        );
      }),
      body: Obx(() {
        if (!controller.isReviewer.value) return _companiesList(context, controller);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  key: const Key('company-admin-tabs'),
                  segments: [
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: Text('Approvals (@value)'.trParams({'value': '${controller.approvalCounts['pending'] ?? 0}'})),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.apartment_rounded, size: 18),
                      label: Text('My Companies'.tr),
                    ),
                  ],
                  selected: {controller.showApprovals.value},
                  showSelectedIcon: false,
                  onSelectionChanged: (value) => controller.showApprovals.value = value.first,
                ),
              ),
            ),
            Expanded(
              child: controller.showApprovals.value
                  ? _approvalsList(context, controller)
                  : _companiesList(context, controller),
            ),
          ],
        );
      }),
    );
  }

  // ---------------------------------------------------------------- the user's own companies

  Widget _companiesList(BuildContext context, SellerCompanyController controller) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: controller.fetchCompanies,
      color: primaryColor,
      backgroundColor: theme.cardColor,
      child: Obx(() {
        if (controller.isLoading.value && controller.companies.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: primaryColor));
        }

        if (controller.companies.isEmpty) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.7,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(IconlyLight.home, size: 64, color: theme.disabledColor),
                    const SizedBox(height: 16),
                    Text("No companies found".tr, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        controller.clearForm();
                        Get.to(() => const AddCompanyView());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _solid,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text("Add First Company".tr, style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final shown = controller.filteredCompanies;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            CompanyFilterBar(
              search: controller.companySearch,
              filter: controller.companyFilter,
              count: controller.companyCount,
            ),
            const SizedBox(height: 14),
            if (shown.isEmpty)
              CompanyFiltersEmpty(onClear: controller.clearCompanyFilters)
            else
              for (final company in shown) ...[_buildCompanyCard(context, company), const SizedBox(height: 14)],
          ],
        );
      }),
    );
  }

  static const Color _solid = Color(0xFFD14700); // white text keeps 4.5:1 on it
  static Color _ink(ThemeData theme) =>
      theme.brightness == Brightness.dark ? AppTheme.primaryGold : const Color(0xFFB34700);

  /// A company as a slip: name and status on top, its registration details as label / value lines, then
  /// what can be done with it.
  Widget _buildCompanyCard(BuildContext context, SellerCompanyModel company) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final controller = Get.find<SellerCompanyController>();
    final city = [company.city, company.state].map((s) => s.trim()).where((s) => s.isNotEmpty).join(', ');
    final details = <(String, String)>[
      ('Type'.tr, company.companyType.trim()),
      ('Established'.tr, company.yearOfEstablishment > 0 ? '${company.yearOfEstablishment}' : ''),
      ('City'.tr, city),
      ('GST'.tr, (company.gstNumber).trim()),
    ].where((row) => row.$2.isNotEmpty).toList();

    return Container(
      key: Key('company-card-${company.id}'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: company.isPrimary
              ? AppTheme.primaryGold.withValues(alpha: isDark ? 0.55 : 0.9)
              : (isDark ? AppTheme.borderColor : const Color(0xFFE2E8F0)),
          width: company.isPrimary ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  company.legalName,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Delete company'.tr,
                onPressed: () => controller.deleteCompany(company),
                icon: const Icon(Icons.delete_outline_rounded),
                style: IconButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  backgroundColor: Colors.red.withValues(alpha: isDark ? 0.14 : 0.06),
                  minimumSize: const Size(38, 38),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ApprovalStatusChip(status: company.approvalStatus, label: company.approvalStatusLabel),
              CompanyVerifiedPill(verified: company.isVerified),
              if (company.isPrimary) CompanyPrimaryPill(key: Key('company-primary-${company.id}')),
            ],
          ),
          if (!company.isUsable) ...[const SizedBox(height: 12), _statusMessage(company)],
          if (details.isNotEmpty) ...[
            const SizedBox(height: 4),
            const LedgerRule(),
            for (final (label, value) in details) LedgerRow(label, value),
          ],
          const LedgerRule(),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  controller.populateFields(company);
                  Get.to(() => const AddCompanyView());
                },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(company.isRejected ? "Correct & resubmit".tr : "Edit".tr),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _ink(theme),
                  side: const BorderSide(color: AppTheme.secondaryOrange),
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
              if (!company.isPrimary && company.isUsable) ...[
                // Only an approved company can be the primary one.
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => controller.setPrimaryCompany(company.id),
                  icon: const Icon(Icons.star_border_rounded, size: 18),
                  label: Text("Set Primary".tr),
                  style: TextButton.styleFrom(
                    foregroundColor: isDark ? const Color(0xFFA5D6A7) : const Color(0xFF1B5E20),
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// What the owner is told about a company waiting for approval or rejected.
  Widget _statusMessage(SellerCompanyModel company) {
    final color = company.isRejected ? const Color(0xFFB42318) : const Color(0xFFB45309);
    final message = company.approvalMessage.isNotEmpty
        ? company.approvalMessage
        : (company.isRejected
              ? 'Your company submission has been rejected. Please review the reason and contact Admin or follow the existing correction/resubmission process.'.tr
              : 'Your company submission is pending approval. Please wait for Admin/Super Admin approval.'.tr);
    return Container(
      key: Key('company-status-message-${company.id}'),
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          if (company.isRejected && company.rejectionReason.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Reason: @reason'.trParams({'reason': company.rejectionReason}), style: TextStyle(color: color, fontSize: 12.5)),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- the admin's approvals

  Widget _approvalsList(BuildContext context, SellerCompanyController controller) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: () => controller.fetchApprovals(page: controller.approvalPage.value),
      color: primaryColor,
      backgroundColor: theme.cardColor,
      child: Obx(() {
        final rows = controller.approvals;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < SellerCompanyController.approvalFilters.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Builder(
                      builder: (_) {
                        final filter = SellerCompanyController.approvalFilters[i];
                        final selected = controller.approvalFilter.value == filter;
                        final count = controller.approvalCounts[filter] ?? 0;
                        final label = SellerCompanyController.approvalFilterLabels[filter] ?? '';
                        return ChoiceChip(
                          key: Key('approval-filter-$filter'),
                          label: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '$count ',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: selected ? Colors.white : null,
                                  ),
                                ),
                                TextSpan(
                                  text: label.tr,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: selected ? Colors.white : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: _solid,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          onSelected: (_) => controller.setApprovalFilter(filter),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('approval-search'),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search companies'.tr,
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(999)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: Color(0xFFE5C77D)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: AppTheme.secondaryOrange, width: 1.6),
                ),
              ),
              onSubmitted: controller.searchApprovals,
            ),
            const SizedBox(height: 12),
            if (controller.approvalsLoading.value && rows.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator(color: primaryColor)),
              )
            else if (controller.approvalsError.value.isNotEmpty && rows.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Column(
                  children: [
                    Text(controller.approvalsError.value, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    TextButton(onPressed: controller.fetchApprovals, child: Text('Try again'.tr)),
                  ],
                ),
              )
            else if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Text(
                    controller.approvalFilter.value == 'pending'
                        ? 'No company is waiting for approval.'.tr
                        : 'No companies here.'.tr,
                    key: const Key('approvals-empty'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              )
            else
              for (final row in rows) ...[_approvalCard(context, controller, row), const SizedBox(height: 12)],
            if (controller.approvalTotalPages.value > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: controller.approvalPage.value > 1
                        ? () => controller.fetchApprovals(page: controller.approvalPage.value - 1)
                        : null,
                    child: Text('Previous'.tr),
                  ),
                  Text('Page @page of @total'.trParams({'page': '${controller.approvalPage.value}', 'total': '${controller.approvalTotalPages.value}'})),
                  TextButton(
                    onPressed: controller.approvalPage.value < controller.approvalTotalPages.value
                        ? () => controller.fetchApprovals(page: controller.approvalPage.value + 1)
                        : null,
                    child: Text('Next'.tr),
                  ),
                ],
              ),
          ],
        );
      }),
    );
  }

  Widget _approvalCard(BuildContext context, SellerCompanyController controller, Map<String, dynamic> row) {
    final theme = Theme.of(context);
    final id = int.tryParse('${row['id']}') ?? 0;
    final owner = row['owner'] is Map ? Map<String, dynamic>.from(row['owner'] as Map) : <String, dynamic>{};
    final branch = row['branch'] is Map ? Map<String, dynamic>.from(row['branch'] as Map) : null;
    final documents = (row['documents'] as List? ?? const []).whereType<Map>().toList();
    final history = (row['history'] as List? ?? const []).whereType<Map>().toList();
    final status = '${row['approval_status'] ?? ''}';
    final reason = '${row['rejection_reason'] ?? ''}'.trim();
    final ownerName = '${owner['name'] ?? ''}'.trim().isNotEmpty ? '${owner['name']}' : '${owner['username'] ?? ''}';

    return Container(
      key: Key('approval-card-$id'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${row['legal_name'] ?? ''}',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              ApprovalStatusChip(status: status, label: '${row['approval_status_label'] ?? status}'),
            ],
          ),
          const SizedBox(height: 8),
          _detail(
            theme,
            'Owner'.tr,
            [ownerName, '${owner['username'] ?? ''}'].where((v) => v.trim().isNotEmpty).toSet().join(' · '),
          ),
          _detail(
            theme,
            'Contact'.tr,
            ['${owner['mobile'] ?? ''}', '${owner['email'] ?? ''}'].where((v) => v.trim().isNotEmpty).join(' · '),
          ),
          _detail(theme, 'GST'.tr, '${row['gst_number'] ?? ''}'),
          _detail(theme, 'PAN', '${row['pan_number'] ?? ''}'),
          _detail(theme, 'Branch'.tr, branch == null ? '' : '${branch['code'] ?? ''} ${branch['name'] ?? ''}'.trim()),
          _detail(theme, 'Address'.tr, '${row['address'] ?? ''}'),
          _detail(theme, 'Submitted'.tr, _date(row['submitted_at'])),
          if ('${row['reviewed_by'] ?? ''}'.trim().isNotEmpty)
            _detail(theme, 'Reviewed'.tr, '${row['reviewed_by']} · ${_date(row['reviewed_at'])}'),
          if (reason.isNotEmpty) _detail(theme, 'Reason'.tr, reason),
          if (documents.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final doc in documents)
                  ActionChip(
                    avatar: const Icon(Icons.description_outlined, size: 16),
                    label: Text(trServer('${doc['label'] ?? 'Document'}')),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        fullscreenDialog: true,
                        builder: (_) =>
                            _CompanyDocumentViewer(title: trServer('${doc['label'] ?? 'Document'}'), url: '${doc['url'] ?? ''}'),
                      ),
                    ),
                  ),
              ],
            ),
          ] else
            _detail(theme, 'Documents'.tr, 'None uploaded'.tr),
          if (history.isNotEmpty)
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              // Its own Material: the tile paints on it, not hidden under the card's colour.
              child: Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('History'.tr, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  children: [
                    for (final entry in history)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            [
                              trServer('${entry['action'] ?? ''}'),
                              if ('${entry['by'] ?? ''}'.isNotEmpty) 'by @name'.trParams({'name': '${entry['by']}'}),
                              trMonths('${entry['at_display'] ?? ''}'),
                              if ('${entry['reason'] ?? ''}'.isNotEmpty) 'Reason: @reason'.trParams({'reason': '${entry['reason']}'}),
                            ].where((v) => v.trim().isNotEmpty).join(' · '),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (status == 'pending') ...[
            const SizedBox(height: 10),
            Obx(() {
              final busy = controller.decidingId.value == id;
              return Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: Key('reject-company-$id'),
                      onPressed: busy ? null : () => _reject(context, controller, id, '${row['legal_name'] ?? ''}'),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text('Reject'.tr),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFB42318),
                        side: const BorderSide(color: Color(0xFFB42318)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: Key('approve-company-$id'),
                      onPressed: busy ? null : () => _approve(context, controller, id, '${row['legal_name'] ?? ''}'),
                      icon: busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text('Approve'.tr),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1D6B34)),
                    ),
                  ),
                ],
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _detail(ThemeData theme, String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }

  static String _date(dynamic raw) {
    final parsed = DateTime.tryParse('${raw ?? ''}');
    if (parsed == null) return '';
    final local = parsed.toLocal();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1].tr} ${local.year}, '
        '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  Future<void> _approve(BuildContext context, SellerCompanyController controller, int id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Approve company'.tr),
        content: Text('Approve "@name"? Once approved, the user can start using this company immediately.'.trParams({'name': name})),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text('Cancel'.tr)),
            primary: FilledButton(
            key: const Key('approve-company-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Approve'.tr),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _runDecision(controller, id, 'approve');
  }

  Future<void> _reject(BuildContext context, SellerCompanyController controller, int id, String name) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _RejectReasonDialog(companyName: name),
    );
    if (reason == null) return;
    await _runDecision(controller, id, 'reject', reason: reason);
  }

  Future<void> _runDecision(SellerCompanyController controller, int id, String action, {String reason = ''}) async {
    try {
      final message = await controller.decideCompany(id, action, reason: reason);
      AppSnackbar.showSuccess(message: message);
    } catch (e) {
      AppSnackbar.showError(message: ApiClient.userFriendlyErrorMessage(e.toString()));
    }
  }
}

/// Reject asks for the reason (required; the user sees it).
class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog({required this.companyName});

  final String companyName;

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Reject "@companyName"'.trParams({'companyName': widget.companyName})),
      content: TextField(
        key: const Key('reject-company-reason'),
        controller: _reason,
        autofocus: true,
        maxLines: 3,
        maxLength: 1000,
        decoration: InputDecoration(
          labelText: 'Reason (the user sees this)'.tr,
          errorText: _error,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
      ),
      actions: [
        DialogActionPair(
          cancel: OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text('Cancel'.tr)),
          primary: FilledButton(
          key: const Key('reject-company-confirm'),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB42318)),
          onPressed: () {
            final text = _reason.text.trim();
            if (text.isEmpty) {
              setState(() => _error = 'Please enter the reason for rejecting this company.'.tr);
              return;
            }
            Navigator.of(context).pop(text);
          },
            child: Text('Reject company'.tr),
          ),
        ),
      ],
    );
  }
}

/// A company document (GST certificate / PAN card), loaded with the login token.
class _CompanyDocumentViewer extends StatelessWidget {
  const _CompanyDocumentViewer({required this.title, required this.url});

  final String title;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        // The app theme sets its own icon and title colours, which cannot be seen on black.
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
      ),
      body: InteractiveViewer(
        minScale: 0.8,
        maxScale: 6,
        child: Center(
          child: AuthenticatedNetworkImage(
            url: url,
            fit: BoxFit.contain,
            fallback: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'This document cannot be shown here. Open it from the Registered Company page on the web.'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
