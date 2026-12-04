import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
import 'package:daalsetu/widgets/page_auto_refresh.dart';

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
    if (company.isReviewer.value && company.showApprovals.value) {
      await company.fetchApprovals(page: company.approvalPage.value);
    } else {
      await company.fetchCompanies();
    }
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
        title: "Registered Company",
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
                      label: Text('Approvals (${controller.approvalCounts['pending'] ?? 0})'),
                    ),
                    const ButtonSegment(
                      value: false,
                      icon: Icon(Icons.apartment_rounded, size: 18),
                      label: Text('My Companies'),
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
                    Text("No companies found", style: theme.textTheme.titleMedium),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        controller.clearForm();
                        Get.to(() => const AddCompanyView());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text("Add First Company", style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: controller.companies.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final company = controller.companies[index];
            return _buildCompanyCard(context, company);
          },
        );
      }),
    );
  }

  Widget _buildCompanyCard(BuildContext context, SellerCompanyModel company) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final controller = Get.find<SellerCompanyController>();

    return Container(
      key: Key('company-card-${company.id}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2),
        ),
        boxShadow: isDark ? [] : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      company.legalName,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Establish: ${company.yearOfEstablishment}",
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    ApprovalStatusChip(status: company.approvalStatus, label: company.approvalStatusLabel),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (company.isPrimary)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    "PRIMARY",
                    style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                )
              else if (company.isUsable) // only an approved company can be the primary one
                TextButton.icon(
                  onPressed: () => controller.setPrimaryCompany(company.id),
                  icon: const Icon(Icons.star_border, size: 14, color: Colors.green),
                  label: const Text(
                    "Set Primary",
                    style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.green.withValues(alpha: 0.05),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
            ],
          ),
          if (!company.isUsable) ...[
            const SizedBox(height: 12),
            _statusMessage(company),
          ],
          const Divider(height: 24),
          _infoRow(IconlyLight.category, company.companyType, theme),
          _infoRow(IconlyLight.location, "${company.city}, ${company.state}", theme),
          _infoRow(IconlyLight.document, "GST: ${company.gstNumber}", theme),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  controller.populateFields(company);
                  Get.to(() => const AddCompanyView());
                },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(company.isRejected ? "Correct & resubmit" : "Edit"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.blue,
                  side: const BorderSide(color: Colors.blue),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => controller.deleteCompany(company),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.red.withValues(alpha: 0.1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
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
            ? 'Your company submission has been rejected. Please review the reason and contact Admin or follow the existing correction/resubmission process.'
            : 'Your company submission is pending approval. Please wait for Admin/Super Admin approval.');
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
          Text(message, style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w600)),
          if (company.isRejected && company.rejectionReason.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Reason: ${company.rejectionReason}', style: TextStyle(color: color, fontSize: 12.5)),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, ThemeData theme) {
    // No icon-only row when the value is missing.
    final value = text.trim();
    if (value.isEmpty || value == ',' || value.endsWith(': ') || value == 'GST:') {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
              ),
            ),
          ),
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
                  for (final filter in SellerCompanyController.approvalFilters)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: Key('approval-filter-$filter'),
                        label: Text(
                          '${SellerCompanyController.approvalFilterLabels[filter]} '
                          '(${controller.approvalCounts[filter] ?? 0})',
                        ),
                        selected: controller.approvalFilter.value == filter,
                        onSelected: (_) => controller.setApprovalFilter(filter),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('approval-search'),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Search companies',
                hintText: 'Company, GST, PAN, owner, mobile',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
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
                    TextButton(onPressed: controller.fetchApprovals, child: const Text('Try again')),
                  ],
                ),
              )
            else if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Text(
                    controller.approvalFilter.value == 'pending'
                        ? 'No company is waiting for approval.'
                        : 'No companies here.',
                    key: const Key('approvals-empty'),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              )
            else
              for (final row in rows) ...[
                _approvalCard(context, controller, row),
                const SizedBox(height: 12),
              ],
            if (controller.approvalTotalPages.value > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: controller.approvalPage.value > 1
                        ? () => controller.fetchApprovals(page: controller.approvalPage.value - 1)
                        : null,
                    child: const Text('Previous'),
                  ),
                  Text('Page ${controller.approvalPage.value} of ${controller.approvalTotalPages.value}'),
                  TextButton(
                    onPressed: controller.approvalPage.value < controller.approvalTotalPages.value
                        ? () => controller.fetchApprovals(page: controller.approvalPage.value + 1)
                        : null,
                    child: const Text('Next'),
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
          _detail(theme, 'Owner', [ownerName, '${owner['username'] ?? ''}'].where((v) => v.trim().isNotEmpty).toSet().join(' · ')),
          _detail(theme, 'Contact', ['${owner['mobile'] ?? ''}', '${owner['email'] ?? ''}'].where((v) => v.trim().isNotEmpty).join(' · ')),
          _detail(theme, 'GST', '${row['gst_number'] ?? ''}'),
          _detail(theme, 'PAN', '${row['pan_number'] ?? ''}'),
          _detail(theme, 'Branch', branch == null ? '' : '${branch['code'] ?? ''} ${branch['name'] ?? ''}'.trim()),
          _detail(theme, 'Address', '${row['address'] ?? ''}'),
          _detail(theme, 'Submitted', _date(row['submitted_at'])),
          if ('${row['reviewed_by'] ?? ''}'.trim().isNotEmpty)
            _detail(theme, 'Reviewed', '${row['reviewed_by']} · ${_date(row['reviewed_at'])}'),
          if (reason.isNotEmpty) _detail(theme, 'Reason', reason),
          if (documents.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final doc in documents)
                  ActionChip(
                    avatar: const Icon(Icons.description_outlined, size: 16),
                    label: Text('${doc['label'] ?? 'Document'}'),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (_) => _CompanyDocumentViewer(title: '${doc['label'] ?? 'Document'}', url: '${doc['url'] ?? ''}'),
                    )),
                  ),
              ],
            )
          ] else
            _detail(theme, 'Documents', 'None uploaded'),
          if (history.isNotEmpty)
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              // Its own Material: the tile paints on it, not hidden under the card's colour.
              child: Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('History', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                children: [
                  for (final entry in history)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          [
                            '${entry['action'] ?? ''}',
                            if ('${entry['by'] ?? ''}'.isNotEmpty) 'by ${entry['by']}',
                            '${entry['at_display'] ?? ''}',
                            if ('${entry['reason'] ?? ''}'.isNotEmpty) 'Reason: ${entry['reason']}',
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
                      label: const Text('Reject'),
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
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Approve'),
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
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 82, child: Text(label, style: theme.textTheme.bodySmall)),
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
    return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}, '
        '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  Future<void> _approve(BuildContext context, SellerCompanyController controller, int id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Approve company'),
        content: Text('Approve "$name"? The user can use it right away.'),
        // The app's rule: the main action first, Cancel second.
        actions: [
          FilledButton(
            key: const Key('approve-company-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Approve'),
          ),
          OutlinedButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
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

/// Pending (amber) / Approved (green) / Rejected (red).
class ApprovalStatusChip extends StatelessWidget {
  const ApprovalStatusChip({super.key, required this.status, required this.label});

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'pending' => const Color(0xFFB45309),
      'rejected' => const Color(0xFFB42318),
      _ => const Color(0xFF1D6B34),
    };
    return Container(
      key: Key('approval-status-$status'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label.isEmpty ? status : label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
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
      title: Text('Reject "${widget.companyName}"'),
      content: TextField(
        key: const Key('reject-company-reason'),
        controller: _reason,
        autofocus: true,
        maxLines: 3,
        maxLength: 1000,
        decoration: InputDecoration(
          labelText: 'Reason (the user sees this)',
          errorText: _error,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
      ),
      actions: [
        FilledButton(
          key: const Key('reject-company-confirm'),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB42318)),
          onPressed: () {
            final text = _reason.text.trim();
            if (text.isEmpty) {
              setState(() => _error = 'Please enter the reason for rejecting this company.');
              return;
            }
            Navigator.of(context).pop(text);
          },
          child: const Text('Reject company'),
        ),
        OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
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
        title: Text(title, style: const TextStyle(fontSize: 16)),
      ),
      body: InteractiveViewer(
        minScale: 0.8,
        maxScale: 6,
        child: Center(
          child: AuthenticatedNetworkImage(
            url: url,
            fit: BoxFit.contain,
            fallback: const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'This document cannot be shown here. Open it from the Registered Company page on the web.',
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
