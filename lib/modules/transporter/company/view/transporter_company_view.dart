import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/widgets/company_filter_bar.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/ledger.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconly/iconly.dart';
import '../controller/transporter_company_controller.dart';
import '../model/company_model.dart';
import './transporter_company_form.dart';
import './transporter_company_detail.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

/// A transporter's companies: the same page as Registered Company for buyers and sellers - search and status
/// filters on top, each company as a slip (name and status, its details, then Edit / Set Primary / Delete).
class TransporterCompanyView extends StatelessWidget {
  TransporterCompanyView({super.key});

  final TransporterCompanyController controller = Get.put(
    TransporterCompanyController(),
  );

  static const Color _solid = Color(0xFFD14700); // white text keeps 4.5:1 on it
  static Color _ink(ThemeData theme) =>
      theme.brightness == Brightness.dark ? AppTheme.primaryGold : const Color(0xFFB34700);

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: () => controller.fetchCompanies(),
    child: _page(context),
  );

  Widget _page(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        title: "My Companies",
        leading: AppBarLeading(
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              size: 20,
              color: Colors.white,
            ),
            onPressed: () => Get.back(),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.to(() => const TransporterCompanyForm()),
        backgroundColor: _solid,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded, size: 22),
        label: Text("Register Company", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15)),
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.companies.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.companies.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  IconlyLight.work,
                  size: 64,
                  color: theme.colorScheme.primary.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 16),
                Text(
                  "No companies registered yet",
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }

        final shown = controller.filteredCompanies;
        return RefreshIndicator(
          onRefresh: () => controller.fetchCompanies(),
          child: ListView(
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
                for (final company in shown) ...[
                  _buildCompanyCard(context, company),
                  const SizedBox(height: 14),
                ],
            ],
          ),
        );
      }),
    );
  }

  Widget _buildCompanyCard(BuildContext context, CompanyModel company) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    String text(String? value) => (value ?? '').trim();
    final location = [company.city, company.state, company.pincode].map(text).where((v) => v.isNotEmpty).join(', ');
    final details = <(String, String)>[
      ('Type', text(company.companyType)),
      ('Established', company.yearOfEstablishment == null ? '' : '${company.yearOfEstablishment}'),
      ('Employees', company.numberOfEmployees == null ? '' : '${company.numberOfEmployees}'),
      ('GST', text(company.gstNumber)),
      ('PAN', text(company.panNumber)),
      ('City', location),
      ('Address', text(company.addressLine1)),
    ].where((row) => row.$2.isNotEmpty).toList();

    return Container(
      key: Key('company-card-${company.id}'),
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Get.to(() => TransporterCompanyDetail(company: company)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The whole name, on as many lines as it needs.
                Text(
                  company.legalName,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ApprovalStatusChip(status: company.approvalStatus, label: company.approvalStatusLabel),
                    CompanyVerifiedPill(verified: company.isVerified == true),
                    if (company.isPrimary) CompanyPrimaryPill(key: Key('company-primary-${company.id}')),
                  ],
                ),
                if (!company.isUsable) ...[
                  const SizedBox(height: 12),
                  _statusMessage(company),
                ],
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  const LedgerRule(),
                  for (final (label, value) in details) LedgerRow(label, value),
                ],
                const LedgerRule(),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => Get.to(() => TransporterCompanyForm(company: company)),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit'),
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
                        label: const Text('Set Primary'),
                        style: TextButton.styleFrom(
                          foregroundColor: isDark ? const Color(0xFFA5D6A7) : const Color(0xFF1B5E20),
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                    const Spacer(),
                    IconButton(
                      tooltip: 'Delete company',
                      onPressed: () => _showDeleteConfirmDialog(context, company.id),
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: isDark ? const Color(0xFFEF9A9A) : const Color(0xFFB71C1C),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        backgroundColor: const Color(0xFFD32F2F).withValues(alpha: 0.08),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// What the owner is told about a company waiting for approval or rejected.
  Widget _statusMessage(CompanyModel company) {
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

  void _showDeleteConfirmDialog(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: const Text("Delete Company?"),
        content: const Text(
          "Are you sure you want to delete this company? This action cannot be undone.",
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Get.back(), child: const Text("Cancel")),
            primary: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
              onPressed: () {
                Get.back();
                controller.deleteCompany(id);
              },
              child: const Text("Delete"),
            ),
          ),
        ],
      ),
    );
  }
}
