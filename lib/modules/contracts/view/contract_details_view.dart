import 'package:daalsetu/l10n/server_text.dart';
import 'dart:io';
import 'package:daalsetu/utils/app_date.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:daalsetu/modules/downloads/service/downloads_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:daalsetu/comman/api_url.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/modules/contracts/model/contract_details_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/l10n/app_translations.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/routes/app_routes.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controller/contract_controller.dart';
import 'package:daalsetu/modules/admin_catalog/view/transport_bids_sheet.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';
import 'contract_edit_view.dart';
import '../services/contract_pdf.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/services/contract_services.dart';
import 'package:daalsetu/utils/money_format.dart';
import 'package:daalsetu/widgets/back_navigation.dart';

class ContractDetailScreen extends StatefulWidget {
  const ContractDetailScreen({super.key});

  @override
  State<ContractDetailScreen> createState() => _ContractDetailScreenState();
}

class _ContractDetailScreenState extends State<ContractDetailScreen> {
  late final ContractController controller;
  late final int contractId;
  String _userRole = '';

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<ContractController>()
        ? Get.find<ContractController>()
        : Get.put(ContractController());
    final rawArgs = Get.arguments;
    contractId = rawArgs is int
        ? rawArgs
        : int.tryParse(rawArgs?.toString() ?? '') ?? 0;

    if (controller.userRole.value.isNotEmpty) {
      _userRole = controller.userRole.value.trim().toLowerCase();
    }
    _loadRole();
    Future.microtask(() => controller.fetchContractDetail(contractId));
  }

  Future<void> _loadRole() async {
    final role = await AppPreferences.getRole();
    if (mounted) {
      final normalized = (role ?? '').trim().toLowerCase();
      if (_userRole != normalized) {
        setState(() {
          _userRole = normalized;
        });
      }
    }
  }

  bool get _isSuperAdmin {
    final role = _userRole.isNotEmpty
        ? _userRole
        : controller.userRole.value.trim().toLowerCase();
    return role == 'super_admin' || role == 'admin';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HeroHeader(
        title: 'Contract Details'.tr,
        subtitle: 'Deal summary & legal agreement'.tr,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        trailing: IconButton(
          tooltip: 'Download PDF'.tr,
          icon: const Icon(Icons.download_rounded, color: Colors.white),
          onPressed: () {
            final contract = controller.contractDetail.value;
            if (contract != null) {
              _downloadContractPdf(context, contract);
            }
          },
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value ||
            controller.contractDetail.value == null ||
            controller.contractDetail.value!.id != contractId) {
          return const Center(child: CircularProgressIndicator());
        }
        final contract = controller.contractDetail.value!;
        return RefreshIndicator(
          onRefresh: () => controller.fetchContractDetail(contractId),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: [
              _header(contract),
              // MoM 14: choose, once, the company printed on the bill.
              BillCompanyCard(
                key: ValueKey('bill-company-${contract.id}-${contract.billCompany['selected']}'),
                contractId: contract.id,
                info: contract.billCompany,
                onSaved: () => controller.fetchContractDetail(contractId),
              ),
              _section('Product & deal'.tr, [
                _item(
                  'Offer'.tr,
                  () {
                    final title = contract.productTitle.trim();
                    return title.isNotEmpty ? title : '-';
                  }(),
                ),
                if (contract.productBrand.isNotEmpty)
                  _item('Brand'.tr, contract.productBrand),
                _item('Category'.tr, contract.productCategory),
                // No deal price is sent to a transporter.
                if (contract.dealAmount.isNotEmpty)
                  _item(
                    'Deal amount'.tr,
                    contract.amountUnit.isEmpty
                        ? '₹${contract.dealAmount}'
                        : '₹${contract.dealAmount}/${contract.amountUnit}',
                  ),
                if ((contract.tradeValue ?? '').isNotEmpty) _item('Trade value'.tr, '₹${contract.tradeValue}'),
                if ((contract.sellerQuantity ?? '').isNotEmpty)
                  _item('Seller offered quantity'.tr, '${contract.sellerQuantity} ${contract.quantityUnit}'.trim()),
                if ((contract.buyerOfferAmount ?? '').isNotEmpty)
                  _item('Buyer offered rate'.tr, '₹${contract.buyerOfferAmount}'),
                if ((contract.buyerRequiredQuantity ?? '').isNotEmpty)
                  _item('Buyer required quantity'.tr, '${contract.buyerRequiredQuantity} ${contract.quantityUnit}'.trim()),
                if ((contract.dealDate ?? '').isNotEmpty) _item('Deal date'.tr, contract.dealDate),
                _item(
                  'Deal quantity'.tr,
                  '${contract.dealQuantity} ${contract.quantityUnit}'.trim(),
                ),
                if (_calculateTotalPrice(contract).isNotEmpty)
                  _item('Total deal price'.tr, _calculateTotalPrice(contract)),
                if (contract.quantityQtl.isNotEmpty && contract.quantityQtl != contract.dealQuantity)
                  _item('Quantity (Qtl)'.tr, contract.quantityQtl),
                if (contract.bagCount != null && contract.bagCount != 0)
                  _item('Bag count'.tr, contract.bagCount),
                if (contract.bags.isNotEmpty && contract.bags != contract.bagCount?.toString())
                  _item('Bags'.tr, contract.bags),
                if (contract.packingWeightKg.isNotEmpty)
                  _item('Packing weight'.tr, '${contract.packingWeightKg} kg'),
              ]),
              if (_isSuperAdmin) _transporterSection(contract),
              _partySection(
                title: 'Buyer'.tr,
                displayPartyId: contract.displayBuyerId,
                name: contractPersonName(contract.buyerPersonName, contract.buyerName),
                partyId: contract.buyerId,
                mobile: contract.buyerMobile,
                email: contract.buyerEmail,
                company: contractCompanyName(contract.buyerCompany, contract.buyerName, contract.buyerPersonName),
                gst: contract.buyerGst,
                address: contract.buyerAddress,
                uniqueId: contract.buyerUniqueId,
              ),
              _partySection(
                title: 'Seller'.tr,
                displayPartyId: contract.displaySellerId,
                name: contractPersonName(contract.sellerPersonName, contract.sellerName),
                partyId: contract.sellerId,
                mobile: contract.sellerMobile,
                email: contract.sellerEmail,
                company: contractCompanyName(contract.sellerCompany, contract.sellerName, contract.sellerPersonName),
                gst: contract.sellerGst,
                address: contract.sellerAddress,
                mappedId: contract.sellerMappedId,
              ),
              if (contract.loadingFrom.isNotEmpty || contract.loadingTo.isNotEmpty)
                _section('Logistics Route'.tr, [
                  if (contract.loadingFrom.isNotEmpty)
                    _item('Pickup Location'.tr, contract.loadingFrom),
                  if (contract.loadingTo.isNotEmpty)
                    _item('Delivery Location'.tr, contract.loadingTo),
                  if (contract.deliveryPeriod.isNotEmpty)
                    _item('Delivery Period'.tr, contract.deliveryPeriod)
                  else if ((contract.deliveryDate ?? '').isNotEmpty)
                    _item('Delivery Date'.tr, contract.deliveryDate),
                  if ((contract.loadingFromDate ?? '').isNotEmpty || (contract.loadingToDate ?? '').isNotEmpty)
                    _item(
                      'Loading Dates'.tr,
                      [contract.loadingFromDate, contract.loadingToDate]
                          .where((value) => (value ?? '').isNotEmpty)
                          .map((value) => _date(value!))
                          .join(' - '),
                    ),
                  if (contract.readyForLoadingAt.isNotEmpty)
                    _item(
                      'Ready for loading at'.tr,
                      _date(contract.readyForLoadingAt),
                    ),
                  if (contract.transporterVisibleAt.isNotEmpty)
                    _item(
                      'Transporter visible at'.tr,
                      _date(contract.transporterVisibleAt),
                    ),
                ]),
              if (contract.editHistory.isNotEmpty)
                _section('Contract Changes'.tr, [
                  for (final change in contract.editHistory)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        [
                          trMonths((change['timestamp'] ?? change['at'] ?? change['created_at'] ?? '').toString()),
                          trMessage((change['message'] ?? change['note'] ?? change['summary'] ?? change['changes'] ?? '').toString()),
                        ].where((part) => part.trim().isNotEmpty).join('  -  '),
                      ),
                    ),
                ]),
              _section('Transaction Notes'.tr, [
                _item('Buyer Note'.tr, contract.buyerRemark),
                _item('Seller Note'.tr, contract.sellerRemark),
                _item('Admin Note'.tr, contract.adminRemark),
              ]),
              // Sent to admins only, same card as the web Contract Details.
              if (contract.confirmedByAdminId != null ||
                  contract.createdByUserId != null ||
                  contract.assignedSubAdminId != null ||
                  contract.confirmedBranchId != null)
                _section('Administration'.tr, [
                  _item('Admin Remark'.tr, contract.adminRemark),
                  _item('Confirmed By Admin'.tr, _withId(contract.confirmedByAdminName, contract.confirmedByAdminId)),
                  _item('Branch'.tr, _withId(contract.confirmedBranchName, contract.confirmedBranchId)),
                  _item('Created By'.tr, _withId(contract.createdByUserName, contract.createdByUserId)),
                  _item('Assigned Sub Admin'.tr, _withId(contract.assignedSubAdminName, contract.assignedSubAdminId)),
                ]),
              if (contract.qualityTags.isNotEmpty ||
                  contract.sellerBranch.isNotEmpty ||
                  contract.buyerBranch.isNotEmpty)
                _section('Product Details'.tr, [
                  if (contract.qualityTags.isNotEmpty) _item('Quality Tags'.tr, contract.qualityTags.join(', ')),
                  if (contract.sellerBranch.isNotEmpty) _item('Seller Branch'.tr, contract.sellerBranch),
                  if (contract.buyerBranch.isNotEmpty) _item('Buyer Branch'.tr, contract.buyerBranch),
                ]),
              _section('Timeline'.tr, [
                _item('Created'.tr, _date(contract.createdAt)),
                _item('Confirmed'.tr, _date(contract.confirmedAt)),
                if (contract.readyForLoadingAt.isNotEmpty)
                  _item('Ready For Loading'.tr, _date(contract.readyForLoadingAt)),
                _item('Updated'.tr, _date(contract.updatedAt)),
                // Start, expected and actual completion are kept apart (expected is only the plan).
                _item('Start Date'.tr, AppDate.date(contract.timeline['start_date'])),
                _item(
                  'Expected Completion'.tr,
                  '${AppDate.date(contract.timeline['expected_completion_date'])}'
                      '${contract.timeline['is_overdue'] == true ? ' (overdue)'.tr : ''}',
                ),
                _item('Completed At'.tr, AppDate.dateTime(contract.timeline['completed_at'])),
                if ('${contract.timeline['duration_label'] ?? ''}'.isNotEmpty)
                  _item('Duration'.tr, '${contract.timeline['duration_label']}'),
              ]),
              _section('Activity History'.tr, [
                if (contract.activity.isEmpty)
                  _item('Activity'.tr, 'No activity recorded yet.'.tr)
                else
                  for (final row in contract.activity)
                    _item(
                      AppDate.dateTime(row['at']),
                      row['action'] == 'status_changed'
                          ? '${'Status:'.tr} ${trServer('${row['from_status_label'] ?? '-'}')} → ${trServer('${row['to_status_label'] ?? '-'}')} (${row['by'] ?? 'System'.tr})'
                          : '${trMessage('${row['note'] ?? row['action']}')} (${row['by'] ?? 'System'.tr})',
                    ),
              ]),
            ],
          ),
        );
      }),
      bottomNavigationBar: Obx(() {
        if (controller.isLoading.value) return const SizedBox.shrink();
        final contract = controller.contractDetail.value;
        final bool showCreateDC = _isSuperAdmin &&
            contract != null &&
            contract.status.toLowerCase() == 'active' &&
            !controller.hasDeliveryChallan.value &&
            !controller.isCheckingChallan.value;

        return SafeArea(
          minimum: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        if (contract != null) _downloadContractPdf(context, contract);
                      },
                      icon: const Icon(Icons.picture_as_pdf_outlined, color: AppTheme.primaryGold),
                      label: Text(
                        'Download PDF'.tr,
                        style: const TextStyle(color: AppTheme.primaryGold, fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.primaryGold, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  if (_isSuperAdmin) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          final contract = controller.contractDetail.value;
                          if (contract != null) Get.to(() => ContractEditView(contract: contract));
                        },
                        icon: const Icon(Icons.edit_note_rounded),
                        label: Text('Edit contract'.tr),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (showCreateDC) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      await Get.toNamed(AppRoutes.adminCreateDC, arguments: contractId);
                      await controller.fetchContractDetail(contractId);
                    },
                    icon: const Icon(Icons.local_shipping_outlined),
                    label: Text('Create Delivery Challan'.tr),
                  ),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }

  String _calculateTotalPrice(ContractDetailModel contract) {
    final rate = double.tryParse(contract.dealAmount.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
    final qty = double.tryParse(contract.dealQuantity.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0.0;
    if (rate > 0 && qty > 0) {
      return formatInr(rate * qty);
    }
    return '';
  }

  Widget _header(ContractDetailModel contract) {
    final color = _statusColor(contract.status);
    final contractTitle = contract.contractId.isNotEmpty
        ? '${'Contract:'.tr} ${contract.contractId}'
        : 'Contract'.tr;
    final totalPrice = _calculateTotalPrice(contract);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contractTitle,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (totalPrice.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${'Total:'.tr} ${AppTranslations.localizeDigits(totalPrice)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? const Color(0xFFFFA726) : const Color(0xFFE65100),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                trServer(_label(contract.status)),
                style: TextStyle(color: color, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title.tr,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _partySection({
    required String title,
    required String displayPartyId,
    required String name,
    int? partyId,
    String? mobile,
    String? email,
    String? company,
    String? gst,
    String? address,
    String? uniqueId,
    String? mappedId,
  }) {
    final theme = Theme.of(context);
    final isMobileNumeric = mobile != null && RegExp(r'^\+?[0-9]{7,15}$').hasMatch(mobile.trim());
    final phoneToDisplay = isMobileNumeric ? mobile.trim() : (RegExp(r'^\+?[0-9]{7,15}$').hasMatch(name.trim()) ? name.trim() : null);

    // Main heading is the party name (e.g. Mariegold farm / Agrofarm)
    String headingName = name.trim();
    if (headingName.isEmpty && displayPartyId.isNotEmpty) {
      if (displayPartyId.contains('(')) {
        headingName = displayPartyId.split('(').first.trim();
      } else {
        headingName = displayPartyId.trim();
      }
    }

    // Build subtitle entity ID string (e.g. "ID: BUY-20261105-F9PJ" / "ID: SEL7C2A76102D"),
    // displaying the clean public code and hiding internal database user IDs.
    String? subtitleId;
    final idCode = (uniqueId != null && uniqueId.isNotEmpty)
        ? uniqueId
        : ((mappedId != null && mappedId.isNotEmpty)
            ? mappedId
            : (displayPartyId.isNotEmpty ? displayPartyId : null));

    if (idCode != null && idCode.isNotEmpty) {
      subtitleId = idCode.startsWith('ID:') ? idCode : 'ID: $idCode';
    } else if (partyId != null && partyId != 0) {
      subtitleId = 'ID: $partyId';
    }

    // Company line (e.g. "Company: Test company" / "Company: Agrotech")
    final companyName = (company ?? '').trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person_outline_rounded, size: 20),
                const SizedBox(width: 8),
                Text(
                  title.tr,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppTheme.primaryGold.withValues(alpha: 0.15),
                  child: const Icon(Icons.person, color: AppTheme.primaryGold),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headingName.isNotEmpty ? headingName : '—',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      if (subtitleId != null && subtitleId.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitleId,
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      if (companyName.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          '${'Company:'.tr} $companyName',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (phoneToDisplay != null && phoneToDisplay.isNotEmpty)
              InkWell(
                onTap: () async {
                  final uri = Uri.parse('tel:$phoneToDisplay');
                  if (await canLaunchUrl(uri)) await launchUrl(uri);
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.phone, size: 16, color: AppTheme.primaryGold),
                      const SizedBox(width: 10),
                      Text(
                        phoneToDisplay,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (email != null && email.isNotEmpty)
              InkWell(
                onTap: () async {
                  final uri = Uri.parse('mailto:$email');
                  if (await canLaunchUrl(uri)) await launchUrl(uri);
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.email_outlined, size: 16, color: AppTheme.primaryGold),
                      const SizedBox(width: 10),
                      Text(
                        email,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            // GST number and address, as on the web contract details.
            if ((gst ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.receipt_long_outlined, size: 16, color: AppTheme.primaryGold),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${'GST:'.tr} $gst', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13))),
                  ],
                ),
              ),
            if ((address ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: AppTheme.primaryGold),
                    const SizedBox(width: 10),
                    Expanded(child: Text(address!, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _transporterSection(ContractDetailModel contract) {
    final hasTransporter = (contract.transporterName != null && contract.transporterName!.trim().isNotEmpty) ||
        (contract.bidAmount != null && contract.bidAmount!.trim().isNotEmpty);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_shipping_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Transporter Bids'.tr,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            if (hasTransporter) ...[
              if (contract.transporterName != null && contract.transporterName!.trim().isNotEmpty)
                _item('Assigned Transporter'.tr, contract.transporterName!),
              if (contract.transporterMobile != null && contract.transporterMobile!.trim().isNotEmpty)
                _item('Transporter Mobile'.tr, contract.transporterMobile!),
              if (contract.bidAmount != null && contract.bidAmount!.trim().isNotEmpty)
                _item('Accepted Bid Amount'.tr, '₹${contract.bidAmount}'),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: () => _openTransportBids(contract),
                icon: const Icon(Icons.gavel_outlined, size: 18),
                label: Text(
                  'Manage Bids (Accept / Reject)'.tr,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasTransporter
                  ? 'Tap above to view other bids or update transporter bid status.'.tr
                  : 'Tap above to view pending bids from transporters and Accept or Reject them.'.tr,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                    fontSize: 11,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openTransportBids(ContractDetailModel contract) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => TransportBidsSheet(
        contractId: contract.id,
        contractNumber: contract.contractId,
      ),
    );
    if (changed == true && mounted) {
      await controller.fetchContractDetail(contract.id);
    }
  }

  String _withId(String name, int? id) {
    if (name.trim().isNotEmpty) return name.trim();
    if (id != null) return 'Ref'.tr;
    return '-';
  }

  Widget _item(String label, Object? rawValue) {
    final value = rawValue?.toString().trim() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label.tr,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: Text(
              AppTranslations.localizeDigits(value.isEmpty ? '—' : trMeasure(value)),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  String _label(String value) {
    if (value.trim().isEmpty) return '—';
    return value
        .split('_')
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }

  String _date(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    final local = parsed.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppTheme.primaryGold;
      case 'cancelled':
        return AppTheme.errorRed;
      case 'pending':
        return AppTheme.secondaryOrange;
      default:
        return AppTheme.successGreen;
    }
  }

  Future<void> _downloadContractPdf(
    BuildContext context,
    ContractDetailModel contract,
  ) async {
    try {
      AppSnackbar.showSnackBar(context, 
        const SnackBar(
          content: Text('Preparing contract PDF'),
          duration: Duration(seconds: 1),
        ),
      );

      final contractNumber = contract.contractId.isNotEmpty
          ? contract.contractId
          : 'Contract_${contract.id}';
      final fileName =
          '${contractNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.pdf';
      final file = File('${Directory.systemTemp.path}/$fileName');

      // 1. Try downloading directly from backend
      bool downloaded = false;
      try {
        final token = await AppPreferences.getAccessToken();
        if (token != null && token.isNotEmpty) {
          final endpoints = [
            '${ApiUrls.baseUrl}/api/contracts/${contract.id}/?download=pdf',
            '${ApiUrls.baseUrl}/api/contracts/${contract.id}/pdf/',
          ];
          for (final url in endpoints) {
            final res = await http.get(
              Uri.parse(url),
              headers: {'Authorization': 'Bearer $token'},
            );
            // Verify the response is genuinely a PDF file (starts with '%PDF-')
            if (res.statusCode == 200 &&
                res.bodyBytes.length >= 4 &&
                res.bodyBytes[0] == 0x25 &&
                res.bodyBytes[1] == 0x50 &&
                res.bodyBytes[2] == 0x44 &&
                res.bodyBytes[3] == 0x46) {
              await file.writeAsBytes(res.bodyBytes, flush: true);
              downloaded = true;
              break;
            }
          }
        }
      } catch (_) {}

      // 2. Client-side fallback generator if backend has no direct PDF endpoint
      if (!downloaded) {
        final doc = buildContractPdf(contract, contractNumber);
        await file.writeAsBytes(await doc.save(), flush: true);
      }

      await DownloadsService.saveBytes(
        fileName: fileName,
        bytes: await file.readAsBytes(),
        mimeType: 'application/pdf',
      );

      if (context.mounted) {
        AppSnackbar.showSnackBar(context, 
          const SnackBar(
            content: Text('Contract PDF downloaded successfully.'),
          ),
        );
      }

      try {
        final result = await OpenFilex.open(file.path, type: 'application/pdf');
        if (result.type != ResultType.done) {
          await SharePlus.instance.share(
            ShareParams(
              files: [XFile(file.path, mimeType: 'application/pdf')],
              subject: 'Contract $contractNumber',
            ),
          );
        }
      } catch (_) {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'application/pdf')],
            subject: 'Contract $contractNumber',
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.showSnackBar(context, 
          SnackBar(content: Text('Could not download PDF: @error'.trParams({'error': '$e'}))),
        );
      }
    }
  }

}

/// Lets the buyer / seller choose, once, which of their companies is printed on
/// the contract, delivery challans and bills (MoM point 14).
class BillCompanyCard extends StatefulWidget {
  const BillCompanyCard({
    super.key,
    required this.contractId,
    required this.info,
    required this.onSaved,
  });

  final int contractId;
  final Map<String, dynamic> info;
  final VoidCallback onSaved;

  @override
  State<BillCompanyCard> createState() => _BillCompanyCardState();
}

class _BillCompanyCardState extends State<BillCompanyCard> {
  int? _companyId;
  bool _saving = false;

  List<Map<String, dynamic>> get _options => (widget.info['options'] is List
          ? widget.info['options'] as List
          : const [])
      .whereType<Map>()
      .map((option) => Map<String, dynamic>.from(option))
      .toList();

  @override
  void initState() {
    super.initState();
    final current = widget.info['current_company_id'];
    final ids = _options.map((o) => o['id']).toSet();
    _companyId = current is int && ids.contains(current)
        ? current
        : (_options.isNotEmpty ? _options.first['id'] as int? : null);
  }

  String _label(Map<String, dynamic> option) {
    final parts = <String>['${option['legal_name'] ?? ''}'];
    if ('${option['gst_number'] ?? ''}'.isNotEmpty) parts.add('GST ${option['gst_number']}');
    if ('${option['city'] ?? ''}'.isNotEmpty) parts.add('${option['city']}');
    return parts.join(' · ');
  }

  Future<void> _save() async {
    final selected = _options.firstWhereOrNull((o) => o['id'] == _companyId);
    if (selected == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Confirm bill company'.tr),
        content: Text('Print "@value" on the bill for this deal? This cannot be changed later.'.trParams({'value': '${selected['legal_name']}'})),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text('Cancel'.tr)),
            primary: FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text('Confirm'.tr)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _saving = true);
    try {
      final response = await ContractService.selectBillCompany(widget.contractId, _companyId!);
      AppSnackbar.showSuccess(message: response['message']?.toString() ?? 'Bill company saved.');
      widget.onSaved();
    } catch (error) {
      AppSnackbar.showError(message: error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final party = '${widget.info['party'] ?? ''}';
    if (party.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final canSelect = widget.info['can_select'] == true;
    final myCompany = '${widget.info['${party}_company_name'] ?? ''}';

    if (!canSelect) {
      if (widget.info['selected'] != true || myCompany.isEmpty) return const SizedBox.shrink();
      return Card(
        margin: const EdgeInsets.only(bottom: 14),
        child: ListTile(
          leading: const Icon(Icons.business_rounded),
          title: Text('Company on the bill'.tr),
          subtitle: Text(myCompany),
          trailing: const Icon(Icons.lock_outline, size: 18),
        ),
      );
    }

    return Card(
      key: const Key('bill-company-card'),
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.business_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Choose your company for the bill'.tr,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'This name will appear on your contract, delivery challans, and bills. You can select it only once.'.tr,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _companyId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Company'.tr,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final option in _options)
                  DropdownMenuItem<int>(
                    value: option['id'] as int?,
                    child: Text(_label(option),),
                  ),
              ],
              onChanged: _saving ? null : (value) => setState(() => _companyId = value),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('bill-company-save'),
                onPressed: _saving || _companyId == null ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check_rounded),
                label: Text('Save (one time)'.tr),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
