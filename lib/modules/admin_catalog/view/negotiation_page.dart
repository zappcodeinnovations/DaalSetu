import 'package:daalsetu/l10n/server_text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:daalsetu/modules/products/model/offer_interest_model.dart';
import 'package:daalsetu/services/buyer_services.dart';
import 'package:daalsetu/services/product_services.dart';
import 'package:daalsetu/services/seller_services.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/utils/global_error_handler.dart';

import 'package:daalsetu/modules/shared/view/offer_interest_negotiation_chat_view.dart'
    show ReviseCountdownBar;

import 'approve_deal_dialog.dart';
import 'on_behalf_actions.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/utils/admin_on_behalf.dart';

class NegotiationPage extends StatefulWidget {
  final String offerId;
  final String offerTitle;
  final String? availableStock;
  final String? sellerOfferAmount;
  final OfferInterestModel interest;

  const NegotiationPage({
    super.key,
    required this.offerId,
    required this.offerTitle,
    this.availableStock,
    this.sellerOfferAmount,
    required this.interest,
  });

  @override
  State<NegotiationPage> createState() => _NegotiationPageState();
}

class _NegotiationPageState extends State<NegotiationPage> {
  final TextEditingController _negPriceCtrl = TextEditingController();
  final TextEditingController _negQtyCtrl = TextEditingController();
  final TextEditingController _negMessageCtrl = TextEditingController();
  DateTime? _negDeliveryFrom;
  DateTime? _negDeliveryTo;
  // Whom the next proposal is sent as: '' = the Admin, 'seller' or 'buyer'.
  String _sendAs = '';
  bool _proposalPrefilled = false;
  bool _isLoading = false;
  bool _isLoadingThread = false;
  bool _threadRefreshInProgress = false;
  Map<String, dynamic>? _thread;
  Timer? _refreshTimer;
  OfferInterestModel get _liveInterest =>
      _thread == null ? widget.interest : OfferInterestModel.fromJson(_thread!);
  bool get _canApprove => _liveInterest.canAcceptForRole(isAdmin: true);
  bool get _canReject => _liveInterest.canRejectForRole(isAdmin: true);

  Color get bgColor => Get.theme.scaffoldBackgroundColor;
  Color get cardColor => Get.theme.cardColor;
  Color get textDark => Get.theme.textTheme.bodyLarge?.color ?? Colors.black;
  Color get textLight => Get.theme.textTheme.bodySmall?.color ?? Colors.grey;

  @override
  void initState() {
    super.initState();
    _loadThread();
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (AppForeground.isActive) _loadThread(silent: true);
    });
  }

  Future<void> _loadThread({bool silent = false}) async {
    if (!mounted || _threadRefreshInProgress) return;
    _threadRefreshInProgress = true;
    if (!silent) setState(() => _isLoadingThread = true);
    try {
      final response = await BuyerServices.getOfferInterestThread(
        int.tryParse(widget.offerId) ?? 0,
        widget.interest.interestId,
      );
      final raw = response['data'];
      if (raw is Map && mounted) {
        setState(() {
          _thread = Map<String, dynamic>.from(raw);
          _prefillProposal();
        });
      }
    } catch (e) {
      debugPrint('Could not load negotiation thread: $e');
    } finally {
      _threadRefreshInProgress = false;
      if (!silent && mounted) setState(() => _isLoadingThread = false);
    }
  }

  /// The proposal form starts from the current terms (price, quantity, delivery period).
  void _prefillProposal() {
    final thread = _thread;
    if (_proposalPrefilled || thread == null) return;
    _proposalPrefilled = true;
    String plain(dynamic v) => v == null || v.toString() == 'null' ? '' : v.toString().trim();
    _negPriceCtrl.text = plain(thread['offered_amount']);
    _negQtyCtrl.text = plain(thread['required_quantity']);
    final today = DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);
    final from = DateTime.tryParse(plain(thread['delivery_date']));
    final to = DateTime.tryParse(plain(thread['delivery_date_to']));
    // A delivery date already in the past cannot be proposed again.
    if (from != null && !from.isBefore(startOfToday)) {
      _negDeliveryFrom = from;
      _negDeliveryTo = to != null && !to.isBefore(from) ? to : from;
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _negPriceCtrl.dispose();
    _negQtyCtrl.dispose();
    _negMessageCtrl.dispose();
    super.dispose();
  }

  /// Answers for the Buyer (or, on a pending Admin proposal, for either party) and shows the result.
  Future<void> _answerFor(String party, bool accept, bool adminProposal) async {
    if (_isLoading) return;
    final reason = await askOnBehalfReason(context, party: party, accept: accept);
    if (reason == null || !mounted) return;
    setState(() => _isLoading = true);
    try {
      final productId = int.parse(widget.offerId);
      final proposalId = _thread?['latest_proposal_id']?.toString() ?? '';
      final response = adminProposal
          ? await BuyerServices.respondToOfferProposal(
              productId,
              widget.interest.interestId,
              proposalId: proposalId,
              accept: accept,
              onBehalfOf: party,
            )
          : await SellerServices.answerForBuyer(
              productId,
              widget.interest.interestId,
              accept: accept,
              proposalId: proposalId,
              reason: reason,
            );
      AppSnackbar.snackbar(
        'Done',
        response['message']?.toString() ?? 'Recorded.',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        e.toString().replaceFirst('Exception: ', ''),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      _proposalPrefilled = false;
      await _loadThread(silent: true);
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _approveDeal() async {
    if (_isLoading || !_canApprove) return;
    final result = await showDialog<ApproveDealResult>(
      context: context,
      builder: (ctx) => ApproveDealDialog(
        buyerName: widget.interest.buyerName,
        offerTitle: widget.offerTitle,
        requireSubAdmin: _thread?['needs_sub_admin_choice'] != false,
      ),
    );

    if (result != null && mounted) {
      setState(() => _isLoading = true);
      try {
        // Until both have accepted there is nothing to approve: "Accept" answers for the seller.
        if (_liveInterest.status == 'interested' || !_liveInterest.canAdminFinalAction) {
          final response = await SellerServices.approveBuyerInterest(
            int.parse(widget.offerId),
            widget.interest.interestId,
            remark: result.remark,
            subAdminId: result.subAdminId,
          );
          if (response['success'] != true) {
            throw Exception(
              response['message'] ?? 'Could not accept interest.',
            );
          }
        } else {
          await ProductService.confirmOfferDeal(
            productId: int.parse(widget.offerId),
            interestId: widget.interest.interestId,
            decision: "approve",
            superadminRemark: result.remark,
            subAdminId: result.subAdminId,
          );
        }
        AppSnackbar.snackbar(
          'Success',
          'Deal approved successfully',
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
        if (mounted) Navigator.of(context).pop(true);
      } catch (e) {
        setState(() => _isLoading = false);
        final message = e.toString().replaceFirst('Exception: ', '');
        AppSnackbar.snackbar(
          'Error',
          message,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    }
  }

  Future<void> _rejectDeal() async {
    if (_isLoading || !_canReject) return;
    // Before the final approval stage only the rate on the table is rejected; the negotiation goes on.
    final rateOnly = _liveInterest.status == 'interested' || _liveInterest.canSellerReject;
    final remarkCtrl = TextEditingController();
    String selectedReason = 'Price too low';
    final reasons = [
      'Price too low',
      'Quantity not available',
      'Buyer not verified',
      'Other',
    ];

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rateOnly ? "Reject Rate".tr : "Reject Deal".tr,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.errorRed,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    rateOnly
                        ? "Rejecting the current rate".tr
                        : 'Rejecting deal with @value'.trParams({'value': widget.interest.buyerName ?? 'Buyer'.tr}),
                    style: TextStyle(color: textDark),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedReason,
                    dropdownColor: cardColor,
                    style: TextStyle(color: textDark),
                    decoration: InputDecoration(
                      labelText: "Reason".tr,
                      labelStyle: TextStyle(color: textLight),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: textLight.withValues(alpha: 0.3),
                        ),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderSide: BorderSide(color: AppTheme.errorRed),
                      ),
                    ),
                    items: reasons
                        .map((r) => DropdownMenuItem(value: r, child: Text(r.tr)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setModalState(() => selectedReason = v);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: remarkCtrl,
                    style: TextStyle(color: textDark),
                    decoration: InputDecoration(
                      labelText: "Remarks (Optional)".tr,
                      labelStyle: TextStyle(color: textLight),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: textLight.withValues(alpha: 0.3),
                        ),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderSide: BorderSide(color: AppTheme.errorRed),
                      ),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.errorRed,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(
                            "Reject".tr,
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: textDark,
                            side: BorderSide(
                              color: textLight.withValues(alpha: 0.3),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text("Cancel".tr),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (result == true && mounted) {
      setState(() => _isLoading = true);
      try {
        if (rateOnly) {
          final response = await SellerServices.rejectBuyerInterest(
            int.parse(widget.offerId),
            widget.interest.interestId,
            remark: '$selectedReason. ${remarkCtrl.text}'.trim(),
          );
          if (response['success'] != true) {
            throw Exception(
              response['message'] ?? 'Could not reject interest.',
            );
          }
          AppSnackbar.snackbar(
            'Rejected',
            response['message']?.toString() ?? 'Rate rejected.',
            backgroundColor: Colors.red,
            colorText: Colors.white,
          );
          // The negotiation is still open: stay on it.
          _proposalPrefilled = false;
          await _loadThread(silent: true);
          if (mounted) setState(() => _isLoading = false);
          return;
        } else {
          await ProductService.confirmOfferDeal(
            productId: int.parse(widget.offerId),
            interestId: widget.interest.interestId,
            decision: "reject",
            superadminRemark: '$selectedReason. ${remarkCtrl.text}'.trim(),
          );
        }
        AppSnackbar.snackbar(
          'Rejected',
          'Deal rejected successfully',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        if (mounted) Navigator.of(context).pop(true);
      } catch (e) {
        setState(() => _isLoading = false);
        AppSnackbar.snackbar(
          'Error',
          e.toString(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    }
  }

  Future<void> _submitNegotiation() async {
    final priceText = _negPriceCtrl.text.trim();
    final qtyText = _negQtyCtrl.text.trim();
    final deliveryFrom = _negDeliveryFrom;
    final deliveryTo = _negDeliveryTo ?? deliveryFrom;

    String? problem;
    if ((double.tryParse(priceText) ?? 0) <= 0) {
      problem = 'Enter the price for the proposal.';
    } else if ((double.tryParse(qtyText) ?? 0) <= 0) {
      problem = 'Enter the quantity for the proposal.';
    } else if (deliveryFrom == null || deliveryTo == null) {
      problem = 'Pick the delivery period for the proposal.';
    }
    if (problem != null) {
      AppSnackbar.snackbar(
        'Required Fields',
        problem,
        backgroundColor: Colors.orange.shade800,
        colorText: Colors.white,
      );
      return;
    }

    final sendAs = _selectedSendAs;
    setState(() => _isLoading = true);
    try {
      final res = sendAs.isEmpty
          ? await BuyerServices.sendAdminProposal(
              int.parse(widget.offerId),
              widget.interest.interestId,
              price: priceText,
              quantity: qtyText,
              deliveryFrom: DeliveryPeriodPicker.apiDate(deliveryFrom!),
              deliveryTo: DeliveryPeriodPicker.apiDate(deliveryTo!),
              message: _negMessageCtrl.text,
            )
          : await SellerServices.sendCounterOfferMessage(
              int.parse(widget.offerId),
              widget.interest.interestId,
              counterPrice: priceText,
              counterQuantity: qtyText,
              counterDeliveryFrom: DeliveryPeriodPicker.apiDate(deliveryFrom!),
              counterDeliveryTo: DeliveryPeriodPicker.apiDate(deliveryTo!),
              onBehalfOf: sendAs,
              reason: _negMessageCtrl.text,
            );

      AppSnackbar.snackbar(
        'Proposal sent',
        res['message']?.toString() ?? 'Admin proposal sent to Seller and Buyer.',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );

      _negMessageCtrl.clear();
      // The next proposal starts from whatever the terms are after this round.
      _proposalPrefilled = false;
      await _loadThread();
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      AppSnackbar.snackbar(
        'Could not send proposal',
        msg,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: HeroHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        title: "Negotiation: @title".trParams({'title': widget.offerTitle}),
        subtitle: 'Live negotiation • auto-refresh'.tr,
        trailing: IconButton(
          tooltip: 'Refresh negotiation'.tr,
          onPressed: _isLoading ? null : _loadThread,
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildLayout(),
    );
  }

  Widget _buildLayout() {
    // For smaller screens we can just scroll the whole thing, but a Column is better
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadThread,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _buildSummaryCard(),
                const SizedBox(height: 20),
                _buildNegotiationLog(),
              ],
            ),
          ),
        ),
        if (!_liveInterest.isFinal) _buildAdminFooter(),
      ],
    );
  }

  /// The Admin proposal form while the Admin can send one; otherwise the reason to wait.
  Widget _buildAdminFooter() {
    final thread = _thread;
    if (thread == null) return const SizedBox.shrink();
    if (sendAsOptions(thread).isNotEmpty) return _buildScrollableForm();
    if (thread['deal_expired'] == true) return _buildBottomForm();
    if (thread['pending_admin_proposal'] != true) return const SizedBox.shrink();
    if (thread['waiting_for_response'] == true) {
      final seconds = int.tryParse('${thread['revise_wait_seconds'] ?? 0}') ?? 0;
      return ReviseCountdownBar(
        key: ValueKey('revise-$seconds'),
        seconds: seconds,
        windowSeconds: int.tryParse('${thread['response_window_seconds'] ?? 120}') ?? 120,
        onDone: () => _loadThread(silent: true),
      );
    }
    final reason = thread['blocked_reason']?.toString() ?? '';
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        color: const Color(0xFFF57C00).withValues(alpha: 0.08),
        child: Text(
          reason.isNotEmpty
              ? reason
              : 'Waiting for the Seller and the Buyer to respond to the Admin proposal.'.tr,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  String get _selectedSendAs {
    final options = sendAsOptions(_thread ?? const {});
    if (options.contains(_sendAs)) return _sendAs;
    return options.isEmpty ? '' : options.first;
  }

  /// The form leaves room for the log, and scrolls when the keyboard takes the space.
  Widget _buildScrollableForm() => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
        child: SingleChildScrollView(child: _buildBottomForm()),
      );

  String get _currentQuantityUnit {
    final raw = _thread?['quantity_unit']?.toString().toUpperCase();
    return raw != null && raw.isNotEmpty ? raw : 'QTL';
  }

  String get _currentPriceUnit {
    final raw = _thread?['price_unit']?.toString().toUpperCase();
    if (raw != null && raw.isNotEmpty) return raw;
    final offerAmt = widget.sellerOfferAmount ?? '';
    if (offerAmt.contains('/')) {
      return offerAmt.split('/').last.trim();
    }
    return 'QTL';
  }

  String _formatPrice(String? raw, {String? unit}) {
    if (raw == null || raw.trim().isEmpty || raw == '-') return '-';
    var clean = raw.trim();
    if (!clean.startsWith('₹')) clean = '₹$clean';
    if (!clean.contains('/')) {
      final u = unit ?? _currentPriceUnit;
      clean = '$clean/$u';
    }
    return trUnits(clean);
  }

  String _formatQty(String? raw) {
    if (raw == null || raw.trim().isEmpty || raw == '-') return '-';
    var clean = raw.trim();
    final upper = clean.toUpperCase();
    if (!upper.contains('QTL') &&
        !upper.contains('TON') &&
        !upper.contains('KG')) {
      clean = '$clean QTL';
    }
    return trUnits(clean);
  }

  Widget _buildSummaryCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFFFF7ED);
    final headerBorder = isDark ? Colors.white12 : const Color(0xFFFED7AA);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFE0B2), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Highlighted Table/Card Header (Distinct Background, Bold Styling, Clean Bottom Border)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: headerBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              border: Border(
                bottom: BorderSide(color: headerBorder, width: 1.5),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    "Negotiation Summary".tr,
                    style: TextStyle(
                      color: textDark,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFFFE0B2),
                    ),
                  ),
                  child: Text(
                    trServer((_liveInterest.status ?? 'Interested').replaceAll('_', ' ').toUpperCase()),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFEA580C),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildSummaryRow(
                  "Seller Price:".tr,
                  _formatPrice(widget.sellerOfferAmount),
                ),
                const SizedBox(height: 10),
                _buildSummaryRow(
                  "Available Qty:".tr,
                  _formatQty(widget.availableStock),
                ),
                const SizedBox(height: 10),
                _buildSummaryRow(
                  "Current Offer:".tr,
                  _formatPrice(_liveInterest.buyerOfferedAmount),
                ),
                const SizedBox(height: 10),
                _buildSummaryRow(
                  "Current Qty:".tr,
                  _formatQty(_liveInterest.requiredQuantity),
                ),
                if (widget.interest.condition != null &&
                    widget.interest.condition!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Divider(color: textLight.withValues(alpha: 0.15)),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Buyer Remark: ".tr,
                        style: TextStyle(
                          color: textDark.withValues(alpha: 0.85),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          widget.interest.condition!,
                          style: TextStyle(
                            color: textDark,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: textLight.withValues(alpha: 0.15)),
          if (_canApprove || _canReject)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _liveInterest.canAdminFinalAction ||
                            (_liveInterest.canAdminFinalReject && !_liveInterest.canSellerReject)
                        ? "Final Approval".tr
                        : "Seller Action (on behalf)".tr,
                    style: TextStyle(
                      color: textDark.withValues(alpha: 0.85),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  if (_dealExpired) ...[
                    const SizedBox(height: 8),
                    Text(
                      _expiredReason,
                      style: TextStyle(
                        color: Colors.orange.shade800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (_canApprove)
                        Expanded(
                          child: FilledButton.icon(
                            icon: const Icon(Icons.check, size: 16),
                            label: Text(
                              "Accept".tr,
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.successGreen,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            // Expired offers cannot be accepted until reactivated.
                            onPressed: _dealExpired ? null : _approveDeal,
                          ),
                        ),
                      if (_canApprove && _canReject) const SizedBox(width: 12),
                      if (_canReject)
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.close, size: 16),
                            label: Text(
                              "Reject".tr,
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.errorRed,
                              side: const BorderSide(
                                color: AppTheme.errorRed,
                                width: 1.5,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: _rejectDeal,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          OnBehalfActions(thread: _thread ?? const {}, onAnswer: _answerFor),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: textDark.withValues(alpha: 0.85),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: textDark,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  String get _displayBuyerCode {
    // The web log names the buyer by its display id (e.g. BUY-20261010-SKGT).
    final fromThread =
        _thread?['buyer_display_id'] ??
        _thread?['buyer_company_name'] ??
        _thread?['buyer_company'] ??
        _thread?['company_name'] ??
        _thread?['buyer_name'] ??
        _thread?['buyer_code'] ??
        _thread?['buyer_username'];
    if (fromThread != null && fromThread.toString().trim().isNotEmpty) {
      final name = fromThread.toString().trim();
      if (RegExp(r'^buyer\s+(\d+)$', caseSensitive: false).hasMatch(name)) {
        return name.replaceAllMapped(
          RegExp(r'^buyer\s+(\d+)$', caseSensitive: false),
          (m) => 'Buyer #@value'.trParams({'value': '${m[1]}'}),
        );
      }
      return name;
    }
    if (widget.interest.buyerName != null &&
        widget.interest.buyerName!.trim().isNotEmpty) {
      final name = widget.interest.buyerName!.trim();
      if (RegExp(r'^buyer\s+(\d+)$', caseSensitive: false).hasMatch(name)) {
        return name.replaceAllMapped(
          RegExp(r'^buyer\s+(\d+)$', caseSensitive: false),
          (m) => 'Buyer #@value'.trParams({'value': '${m[1]}'}),
        );
      }
      return name;
    }
    return 'Buyer'.tr;
  }

  String _formatTimestamp(String? raw) {
    if (raw == null || raw.trim().isEmpty || raw == '-') return '';
    final trimmed = raw.trim();

    DateTime? dt;

    // 1. Try standard ISO 8601 parsing
    dt = DateTime.tryParse(trimmed);

    // 2. If it contains a space between date and time (e.g. "2026-10-17 05:19:28")
    if (dt == null && trimmed.contains(' ')) {
      final isoCandidate = trimmed.replaceFirst(' ', 'T');
      dt = DateTime.tryParse(isoCandidate);
    }

    // 3. If ISO parsed as naive (isUtc == false) and had no explicit timezone offset,
    // backend timestamps are UTC by contract in Django (USE_TZ = True).
    // An ISO string without 'Z', '+', or '-' (after time) must be treated as UTC.
    if (dt != null && !dt.isUtc) {
      final hasTz = RegExp(
        r'(Z|[+-]\d{2}:?\d{2})$',
        caseSensitive: false,
      ).hasMatch(trimmed);
      if (!hasTz) {
        dt = DateTime.utc(
          dt.year,
          dt.month,
          dt.day,
          dt.hour,
          dt.minute,
          dt.second,
          dt.millisecond,
          dt.microsecond,
        );
      }
    }

    // 4. Try parsing common formats like "Jul 29, 2026 10:48 AM", "16 Oct 16:50", "16 Oct 2026 16:50"
    if (dt == null) {
      final formats = [
        DateFormat('MMM d, yyyy h:mm a'),
        DateFormat('MMM dd, yyyy h:mm a'),
        DateFormat('MMM d, yyyy hh:mm a'),
        DateFormat('MMM dd, yyyy hh:mm a'),
        DateFormat('d MMM yyyy, h:mm a'),
        DateFormat('dd MMM yyyy, h:mm a'),
        DateFormat('d MMM yyyy, hh:mm a'),
        DateFormat('dd MMM yyyy, hh:mm a'),
        DateFormat('dd-MM-yyyy hh:mm a'),
        DateFormat('dd/MM/yyyy hh:mm a'),
        DateFormat('yyyy-MM-dd HH:mm:ss'),
        DateFormat('yyyy-MM-dd HH:mm'),
        DateFormat('dd-MM-yyyy HH:mm'),
        DateFormat('dd/MM/yyyy HH:mm'),
        DateFormat('d MMM HH:mm'),
        DateFormat('dd MMM HH:mm'),
        DateFormat('d MMM, HH:mm'),
        DateFormat('dd MMM, HH:mm'),
        DateFormat('d MMM yyyy HH:mm'),
        DateFormat('dd MMM yyyy HH:mm'),
        DateFormat('d MMM yyyy'),
        DateFormat('dd MMM yyyy'),
        DateFormat('MMM d, yyyy'),
        DateFormat('MMM dd, yyyy'),
      ];
      for (final fmt in formats) {
        try {
          final parsed = fmt.parseLoose(trimmed);
          final year = parsed.year <= 1970 ? DateTime.now().year : parsed.year;
          // Backend strftime format '%b %d, %Y %I:%M %p' produces UTC representation
          dt = DateTime.utc(
            year,
            parsed.month,
            parsed.day,
            parsed.hour,
            parsed.minute,
            parsed.second,
          );
          break;
        } catch (_) {}
      }
    }

    if (dt != null) {
      // Same as the web negotiation log: "18 Oct 16:24" in local time.
      return trMonths(DateFormat('dd MMM HH:mm').format(dt.toLocal()));
    }

    return trimmed;
  }

  Widget _buildNegotiationLog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final messages = (_thread?['messages'] as List?) ?? [];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFE0B2), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Highlighted Header (Web Parity Orange Header with Bottom Border)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFEA580C), Color(0xFFF57C00)],
              ),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.history, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      "Negotiation Log".tr,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                if (_isLoadingThread)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else
                  IconButton(
                    icon: const Icon(
                      Icons.refresh,
                      color: Colors.white,
                      size: 18,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: _loadThread,
                    tooltip: 'Refresh Log'.tr,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Initial Offer Card (Buyer)
                _buildInitialOfferCard(),

                // 2. Ongoing Counter-Proposals
                if (messages.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  ...messages.map((m) {
                    if (m is! Map) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildProposalCard(Map<String, dynamic>.from(m)),
                    );
                  }),
                ] else if (!_isLoadingThread) ...[
                  const SizedBox(height: 20),
                  Center(
                    child: Text(
                      "No further negotiation proposals yet.".tr,
                      style: TextStyle(
                        color: textLight,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialOfferCard() {
    final buyerCode = _displayBuyerCode;
    final createdAtRaw =
        _thread?['created_at']?.toString() ?? widget.interest.createdAt;
    final formattedDate = _formatTimestamp(createdAtRaw);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: textLight.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: textLight.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  "@code (Initial Offer)".trParams({'code': buyerCode}),
                  style: TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (formattedDate.isNotEmpty)
                Text(
                  formattedDate,
                  style: TextStyle(
                    color: textLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "Price: @value".trParams({'value': _formatPrice(widget.interest.buyerOfferedAmount)}),
            style: TextStyle(
              color: textDark,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          if (widget.interest.requiredQuantity != null) ...[
            const SizedBox(height: 2),
            Text(
              "Requested: @value".trParams({'value': _formatQty(widget.interest.requiredQuantity)}),
              style: TextStyle(
                color: textDark,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
          if (_requestedPacking().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              _requestedPacking(),
              style: TextStyle(color: textLight, fontSize: 12),
            ),
          ],
          if (widget.interest.condition != null &&
              widget.interest.condition!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              "Remark: @value".trParams({'value': '${widget.interest.condition}'}),
              style: TextStyle(
                color: textLight,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// "Bags: 1,800 × 25 kg" from the thread's requested bags and packing weight.
  String _requestedPacking() {
    final bags = int.tryParse('${_thread?['required_bag_count'] ?? ''}');
    final packing = double.tryParse('${_thread?['packing_weight_kg'] ?? ''}');
    if (bags == null || bags <= 0) return '';
    final bagsText = NumberFormat('#,##0', 'en_IN').format(bags);
    if (packing == null || packing <= 0) return 'Bags: @count'.trParams({'count': bagsText});
    final kg = packing == packing.roundToDouble()
        ? packing.toStringAsFixed(0)
        : packing.toString();
    return 'Bags: @count × @kg kg'.trParams({'count': bagsText, 'kg': kg});
  }

  /// "Seller accepted the Admin proposal": a small note between the proposals.
  Widget _buildProposalResponseNote(Map<String, dynamic> msg) {
    final role = (msg['responder_role'] ?? msg['actor_role'] ?? '').toString();
    final who = role.isEmpty ? 'Someone' : role[0].toUpperCase() + role.substring(1);
    final accepted = (msg['decision'] ?? '').toString().toLowerCase().startsWith('accept');
    final adminProposal = msg['is_admin_proposal'] == true;
    final time = _formatTimestamp((msg['timestamp'] ?? msg['created_at'])?.toString());
    final onBehalf = adminOnBehalfTitle(msg);
    final line = onBehalf.isNotEmpty
        ? onBehalf
        : (adminProposal
                ? (accepted ? '@who accepted the Admin proposal' : '@who rejected the Admin proposal')
                : (accepted ? '@who accepted the proposal' : '@who rejected the proposal'))
            .trParams({'who': who.tr});
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = accepted
        ? (isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32))
        : (isDark ? const Color(0xFFE57373) : const Color(0xFFC62828));
    return Center(
      child: Text(
        '$line${time.isNotEmpty ? ' \u00b7 $time' : ''}', // l10n-ignore: line is translated where it is built
        key: Key('admin-negotiation-response-${msg['proposal_id'] ?? ''}-$role'),
        textAlign: TextAlign.center,
        style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildProposalStatusChip(String status) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color tone = switch (status) {
      'accepted' || 'completed' => const Color(0xFF2E7D32),
      'rejected' || 'cancelled' => const Color(0xFFC62828),
      'countered' => const Color(0xFF546E7A),
      _ => const Color(0xFFB45309),
    };
    return Container(
      key: Key('admin-negotiation-status-$status'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: isDark ? .28 : .12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tone.withValues(alpha: .5)),
      ),
      child: Text(
        trServer(status[0].toUpperCase() + status.substring(1)),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : tone,
        ),
      ),
    );
  }

  Widget _buildProposalCard(Map<String, dynamic> msg) {
    if ((msg['action'] ?? '').toString() == 'proposal_response') {
      return _buildProposalResponseNote(msg);
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final role = (msg['actor_role'] ?? '').toString().toLowerCase();
    // The server says who wrote it: the Admin's own proposals sit on the right, everyone else's on the left.
    final mine = msg['is_mine'] is bool ? msg['is_mine'] as bool : role == 'admin';
    final forParty = adminCounterLabel(msg);
    final isAdminProposal = msg['is_admin_proposal'] == true || (role == 'admin' && forParty.isEmpty);
    final proposalStatus = (msg['proposal_status'] ?? '').toString().toLowerCase();
    final waitingFor = (msg['waiting_for'] ?? '').toString();
    final message = (msg['message'] ?? msg['remark'] ?? msg['comment'] ?? '').toString().trim();

    String textVal(dynamic v) =>
        v == null || v.toString().trim() == 'null' ? '' : v.toString().trim();
    final price = textVal(msg['counter_price']);
    final quantity = textVal(msg['counter_quantity']);
    final bags = textVal(msg['counter_bag_count']);
    final packingKg = textVal(msg['counter_packing_weight_kg']);
    final status = textVal(msg['to_status']).replaceAll('_', ' ');
    final action = textVal(msg['action']).replaceAll('_', ' ');
    final timeRaw = textVal(msg['created_at']).isNotEmpty
        ? textVal(msg['created_at'])
        : textVal(msg['timestamp']);
    final formattedTime = _formatTimestamp(timeRaw);

    final deliveryText = DeliveryPeriodPicker.periodText(
      textVal(msg['counter_delivery_from']),
      textVal(msg['counter_delivery_to']),
    );
    final bool isProposal =
        price.isNotEmpty || quantity.isNotEmpty || bags.isNotEmpty || deliveryText.isNotEmpty;
    if (!isProposal) {
      return _buildStatusBanner(
        msg,
        status: status,
        action: action,
        time: formattedTime,
      );
    }

    final cardBg = mine
        ? (isDark ? const Color(0xFF2C1E14) : const Color(0xFFFFF7ED))
        : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC));
    final cardBorder = mine
        ? const Color(0xFFFDBA74)
        : textLight.withValues(alpha: 0.2);
    final who = forParty.isNotEmpty
        ? forParty
        : role == 'seller'
        ? 'Seller'.tr
        : role == 'admin'
        ? 'Admin'.tr
        : _displayBuyerCode;
    final roleTitle = mine ? 'You · @who'.trParams({'who': who}) : who;
    final kindTitle = isAdminProposal ? 'Admin Proposal'.tr : '';
    final titleColor = mine ? const Color(0xFFEA580C) : textDark;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(mine ? 14 : 4),
            bottomRight: Radius.circular(mine ? 4 : 14),
          ),
          border: Border.all(color: cardBorder, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        role == 'admin'
                            ? Icons.admin_panel_settings_outlined
                            : Icons.person_outline,
                        size: 15,
                        color: titleColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          roleTitle,
                          style: TextStyle(
                            color: titleColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (formattedTime.isNotEmpty)
                  Text(
                    formattedTime,
                    style: TextStyle(
                      color: textLight,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            if (kindTitle.isNotEmpty) Text(
              kindTitle,
              key: const Key('admin-negotiation-proposal-kind'),
              style: TextStyle(
                color: isDark ? const Color(0xFFFFB366) : const Color(0xFFB45309),
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(height: 8),
            if (price.isNotEmpty)
              Text(
                "Price: @value".trParams({'value': _formatPrice(price)}),
                style: TextStyle(
                  color: textDark,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            if (bags.isNotEmpty || packingKg.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                "Bags: @value".trParams({'value': '${bags.isNotEmpty ? '@count bags'.trParams({'count': bags}) : ''}${packingKg.isNotEmpty ? ' ($packingKg ${'KG'.tr})' : ''}'}),
                style: TextStyle(
                  color: textDark,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
            if (quantity.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                "Quantity: @value".trParams({'value': _formatQty(quantity)}),
                style: TextStyle(
                  color: textDark,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
            if (deliveryText.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                "Delivery Period: @period".trParams({'period': deliveryText}),
                style: TextStyle(
                  color: textDark,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
            if (message.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                message,
                style: TextStyle(color: textDark, fontSize: 13, height: 1.35),
              ),
            ],
            if (proposalStatus.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildProposalStatusChip(proposalStatus),
                  if (proposalStatus == 'pending' && waitingFor.isNotEmpty)
                    Text(
                      'Waiting for @who'.trParams({'who': trServer(waitingFor)}),
                      style: TextStyle(color: textLight, fontSize: 11.5, fontWeight: FontWeight.w500),
                    ),
                ],
              ),
            ] else if (status.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                trServer(status.toUpperCase()),
                style: TextStyle(color: textLight, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
            // An Admin proposal tracks the Seller's and the Buyer's answers separately.
            if (isAdminProposal) ...[
              const SizedBox(height: 6),
              Text(
                'Seller response: @value'.trParams({'value': _responseLabel(msg['seller_response']).tr}),
                key: const Key('admin-negotiation-seller-response'),
                style: TextStyle(color: textDark, fontSize: 12, fontWeight: FontWeight.w600),
              ),
              Text(
                'Buyer response: @value'.trParams({'value': _responseLabel(msg['buyer_response']).tr}),
                key: const Key('admin-negotiation-buyer-response'),
                style: TextStyle(color: textDark, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _responseLabel(dynamic raw) {
    final value = (raw ?? '').toString().trim();
    return value.isEmpty ? 'Pending'.tr : value[0].toUpperCase() + value.substring(1).toLowerCase();
  }

  Widget _buildStatusBanner(
    Map<String, dynamic> msg, {
    required String status,
    required String action,
    required String time,
  }) {
    final cleanStatus = status.isNotEmpty ? status : action;
    final lower = cleanStatus.toLowerCase();
    final role = (msg['actor_role'] ?? '').toString().toLowerCase();

    Color bannerColor = const Color(0xFF64748B);
    IconData bannerIcon = Icons.info_outline_rounded;
    String displayTitle = '';

    if (lower.contains('confirm') ||
        lower.contains('approv') ||
        lower.contains('accept') ||
        lower.contains('won')) {
      bannerColor = const Color(0xFF10B981);
      bannerIcon = Icons.check_circle_outline_rounded;
      if (lower.contains('buyer') || role == 'buyer') {
        displayTitle = 'Buyer Confirmed the Deal'.tr;
      } else if (lower.contains('seller') || role == 'seller') {
        displayTitle = 'Seller Confirmed the Deal'.tr;
      } else {
        displayTitle = 'Deal Confirmed'.tr;
      }
    } else if (lower.contains('reject') ||
        lower.contains('cancel') ||
        lower.contains('lost')) {
      bannerColor = const Color(0xFFEF4444);
      bannerIcon = Icons.cancel_outlined;
      if (lower.contains('buyer') || role == 'buyer') {
        displayTitle = 'Buyer Rejected Negotiation'.tr;
      } else if (lower.contains('seller') || role == 'seller') {
        displayTitle = 'Seller Rejected Negotiation'.tr;
      } else {
        displayTitle = 'Negotiation Closed'.tr;
      }
    } else {
      bannerColor = const Color(0xFFF59E0B);
      bannerIcon = Icons.sync_rounded;
      displayTitle = cleanStatus.isNotEmpty
          ? trServer(cleanStatus[0].toUpperCase() + cleanStatus.substring(1))
          : 'Status Updated'.tr;
    }

    final onBehalf = adminOnBehalfTitle(msg);
    if (onBehalf.isNotEmpty) displayTitle = onBehalf;

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: bannerColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: bannerColor.withValues(alpha: 0.25)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(bannerIcon, size: 15, color: bannerColor),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    displayTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: bannerColor,
                    ),
                  ),
                ),
              ],
            ),
            if (time.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                time,
                style: TextStyle(
                  fontSize: 10,
                  color: textLight,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool get _dealExpired => _thread?['deal_expired'] == true;

  String get _expiredReason {
    final reason = _thread?['blocked_reason']?.toString() ?? '';
    return reason.isNotEmpty
        ? trMessage(reason)
        : 'Deal has expired. Negotiation and accept stay closed until the offer is reactivated.'.tr;
  }

  Widget _buildBottomForm() {
    if (_dealExpired) {
      // No negotiation on an expired offer (either side) until it is reactivated.
      return SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: Colors.orange.withValues(alpha: 0.08),
          child: Text(
            _expiredReason,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.orange.shade900,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final priceUnit = _currentPriceUnit;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFFFE0B2), width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 14,
        bottom: MediaQuery.of(context).padding.bottom + 14,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _selectedSendAs.isEmpty ? 'Send Admin Proposal'.tr : 'Send Counter Offer'.tr,
            style: TextStyle(
              color: textDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (sendAsOptions(_thread ?? const {}).any((option) => option.isNotEmpty)) ...[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final option in sendAsOptions(_thread ?? const {}))
                  ChoiceChip(
                    label: Text(switch (option) {
                      'seller' => 'For Seller'.tr,
                      'buyer' => 'For Buyer'.tr,
                      _ => 'As Admin'.tr,
                    }),
                    selected: _selectedSendAs == option,
                    onSelected: (_) => setState(() => _sendAs = option),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: _buildInput(
                  label: "Price (₹)".tr,
                  hint: "Price".tr,
                  controller: _negPriceCtrl,
                  suffix: "/$priceUnit",
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInput(
                  label: "Quantity".tr,
                  hint: "Quantity".tr,
                  controller: _negQtyCtrl,
                  suffix: _currentQuantityUnit,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DeliveryPeriodPicker(
            label: "Delivery Period".tr,
            from: _negDeliveryFrom,
            to: _negDeliveryTo,
            onChanged: (from, to) => setState(() {
              _negDeliveryFrom = from;
              _negDeliveryTo = to;
            }),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _negMessageCtrl,
            maxLength: 500,
            maxLines: 2,
            minLines: 1,
            style: TextStyle(color: textDark, fontSize: 13, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              labelText: 'Message (optional)'.tr,
              isDense: true,
              counterText: '',
              filled: true,
              fillColor: bgColor,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: textLight.withValues(alpha: 0.3)),
                borderRadius: BorderRadius.circular(8),
              ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFFF58220), width: 1.5),
                borderRadius: BorderRadius.all(Radius.circular(8)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Submit Negotiation Button (Signature Saffron)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEA580C), Color(0xFFF57C00)],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF57C00).withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _isLoading ? null : _submitNegotiation,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.send_rounded, size: 18, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        "Send Proposal".tr,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    String? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: textDark.withValues(alpha: 0.85),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(
            color: textDark,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: textLight.withValues(alpha: 0.6),
              fontSize: 12,
            ),
            suffixText: suffix,
            suffixStyle: TextStyle(
              color: textLight,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 11,
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: textLight.withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(8),
            ),
            focusedBorder: const OutlineInputBorder(
              borderSide: BorderSide(color: Color(0xFFF58220), width: 1.5),
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            filled: true,
            fillColor: bgColor,
          ),
        ),
      ],
    );
  }
}
