import 'package:daalsetu/l10n/server_text.dart';
import 'package:flutter/material.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:daalsetu/modules/products/model/offer_interest_model.dart';
import 'package:daalsetu/services/product_services.dart';
import 'package:daalsetu/services/seller_services.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/modules/shared/view/offer_interest_negotiation_chat_view.dart';
import 'approve_deal_dialog.dart';
import 'negotiation_page.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/app_date.dart';

class OfferInterestsDialog extends StatefulWidget {
  final String offerId;
  final String offerTitle;
  final String? availableStock;
  final String? sellerOfferAmount;
  final String? dealExpiry;

  /// The offer's price unit (qtl / kg / ton). The rate used to be labelled "/TON" whatever the offer used.
  final String? priceUnit;

  /// Opened by "View Deal History": with one buyer, go straight to that negotiation.
  final bool openOnlyHistory;

  const OfferInterestsDialog({
    super.key,
    required this.offerId,
    required this.offerTitle,
    this.availableStock,
    this.sellerOfferAmount,
    this.dealExpiry,
    this.priceUnit,
    this.openOnlyHistory = false,
  });

  @override
  State<OfferInterestsDialog> createState() => _OfferInterestsDialogState();
}

class _OfferInterestsDialogState extends State<OfferInterestsDialog> {
  bool isLoading = true;
  String? error;
  List<OfferInterestModel> interests = [];
  final Map<int, String> _completedDecisions = {};
  bool _loadingInterests = false;
  int _actionRevision = 0;
  String _role = '';
  late bool _openingHistory = widget.openOnlyHistory;

  String? _loadedTitle;
  String? _loadedStock;
  String? _loadedPrice;
  String? _loadedExpiry;
  bool? _loadedIsExpired;

  bool get isExpired {
    if (_loadedIsExpired == true) return true;
    final raw = _loadedExpiry ?? widget.dealExpiry;
    if (raw != null && raw.trim().isNotEmpty && raw != '-') {
      final dt = DateTime.tryParse(raw.trim())?.toLocal();
      if (dt != null && dt.isBefore(DateTime.now())) {
        return true;
      }
    }
    return false;
  }

  bool get _isAdminRole =>
      const {'admin', 'super_admin', 'sub_admin'}.contains(_role);

  Color get bgColor => Get.theme.scaffoldBackgroundColor;
  Color get cardColor => Get.theme.cardColor;
  Color get textDark => Get.theme.textTheme.bodyLarge?.color ?? Colors.black;
  Color get textLight => Get.theme.textTheme.bodySmall?.color ?? Colors.grey;

  String get displayTitle {
    if (_loadedTitle != null && _loadedTitle!.isNotEmpty) return _loadedTitle!;
    if (widget.offerTitle.isNotEmpty &&
        !widget.offerTitle.startsWith('Offer #') &&
        !widget.offerTitle.toLowerCase().contains('notification') &&
        !widget.offerTitle.toLowerCase().contains('confirmed')) {
      return widget.offerTitle;
    }
    return _loadedTitle ?? 'Offer'.tr;
  }

  String get displayStock {
    if (_loadedStock != null && _loadedStock!.isNotEmpty) return _loadedStock!;
    if (widget.availableStock != null && widget.availableStock!.isNotEmpty) {
      return widget.availableStock!.endsWith('QTL')
          ? widget.availableStock!
          : "${widget.availableStock} QTL";
    }
    return "- QTL";
  }

  String get displayPrice {
    if (_loadedPrice != null && _loadedPrice!.isNotEmpty) return _loadedPrice!;
    if (widget.sellerOfferAmount != null &&
        widget.sellerOfferAmount!.isNotEmpty) {
      final amt = widget.sellerOfferAmount!;
      final unit = (widget.priceUnit ?? '').trim().isEmpty ? 'QTL' : widget.priceUnit!.trim().toUpperCase();
      return amt.startsWith('₹') ? amt : "₹$amt/$unit";
    }
    return "-";
  }

  String get displayExpiry {
    final raw = _loadedExpiry ?? widget.dealExpiry;
    return _formatDealExpiry(raw);
  }

  @override
  void initState() {
    super.initState();
    _loadInterests();
    AppPreferences.getRole().then((role) {
      if (mounted) setState(() => _role = (role ?? '').trim().toLowerCase());
    });
  }

  Future<void> _loadInterests({bool silent = false}) async {
    if (!mounted || _loadingInterests) return;
    _loadingInterests = true;
    final revision = _actionRevision;
    if (!silent) {
      setState(() {
        isLoading = true;
        error = null;
      });
    }

    try {
      final res = await ProductService.getOfferInterests(
        int.parse(widget.offerId),
        silent: silent,
      );

      // Auto-fetch extra offer specifications if not passed directly
      if (_loadedTitle == null) {
        try {
          final prodId = int.tryParse(widget.offerId);
          if (prodId != null) {
            final detail = await SellerServices.getOfferDetail(prodId);
            final map = (detail['product'] is Map)
                ? detail['product']
                : ((detail['data'] is Map)
                      ? detail['data']
                      : ((detail['offer'] is Map) ? detail['offer'] : detail));
            if (map is Map) {
              _loadedTitle =
                  map['title']?.toString() ?? map['product_title']?.toString();
              final stock =
                  map['available_quantity'] ??
                  map['remaining_quantity'] ??
                  map['quantity_qtl'] ??
                  map['quantity'];
              final num? stockNum = num.tryParse(
                (stock ?? '').toString().replaceAll(RegExp(r'[^\d.]'), ''),
              );
              if (stockNum != null && stockNum > 0) {
                _loadedStock = '${stockNum.toStringAsFixed(3)} QTL';
              } else {
                final bags =
                    map['remaining_bag_count'] ??
                    map['original_bag_count'] ??
                    map['bag_count'];
                final packing = map['packing_weight_kg'] ?? map['packing'];
                final num? bNum = num.tryParse(
                  (bags ?? '').toString().replaceAll(RegExp(r'[^\d.]'), ''),
                );
                final num? pNum = num.tryParse(
                  (packing ?? '').toString().replaceAll(RegExp(r'[^\d.]'), ''),
                );
                if (bNum != null && bNum > 0 && pNum != null && pNum > 0) {
                  _loadedStock =
                      '${((bNum * pNum) / 100.0).toStringAsFixed(3)} QTL';
                } else if (stock != null) {
                  _loadedStock = '$stock QTL';
                }
              }
              final amt =
                  map['amount'] ?? map['seller_offer_amount'] ?? map['price'];
              // The rate's own unit; never a made-up TON (quantity units are a different thing).
              final unit = (map['amount_unit'] ?? widget.priceUnit ?? 'QTL')
                  .toString()
                  .toUpperCase();
              if (amt != null) _loadedPrice = '₹$amt/$unit';
              _loadedExpiry =
                  map['deal_expiry_datetime']?.toString() ??
                  map['loading_to']?.toString();
              if (map['is_expired'] == true ||
                  (map['status']?.toString().toLowerCase().contains('expire') ??
                      false) ||
                  (map['deal_status']?.toString().toLowerCase().contains(
                        'expire',
                      ) ??
                      false)) {
                _loadedIsExpired = true;
              }
            }
          }
        } catch (e) {
          debugPrint("Note: Could not fetch additional offer details: $e");
        }
      }

      if (mounted && revision == _actionRevision) {
        setState(() {
          interests = res.map((interest) {
            final completed = _completedDecisions[interest.id];
            return completed == null
                ? interest
                : interest.withStatus(completed);
          }).toList();
          isLoading = false;
        });
        if (_openingHistory) await _openOnlyHistory();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _openingHistory = false;
          if (!silent) error = e.toString();
          isLoading = false;
        });
      }
    } finally {
      _loadingInterests = false;
      if (mounted && revision != _actionRevision) {
        setState(() => isLoading = false);
      }
    }
  }

  /// "View Deal History" with one buyer: that negotiation takes this popup's place, so Back returns to the
  /// products. In every other case the popup shows as usual.
  Future<void> _openOnlyHistory() async {
    if (interests.length == 1 && !interests.single.acceptOrRejectOnly) {
      final role = (await AppPreferences.getRole() ?? '').trim().toLowerCase();
      if (!mounted) return;
      final route = ModalRoute.of(context);
      // Closed while it was loading: open nothing.
      if (route?.isActive != true) return;
      // Something else opened on top: leave it there and show the popup under it.
      if (route!.isCurrent && const {'admin', 'super_admin', 'sub_admin'}.contains(role)) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => NegotiationPage(
              offerId: widget.offerId,
              offerTitle: displayTitle,
              availableStock: displayStock,
              sellerOfferAmount: displayPrice,
              interest: interests.single,
            ),
          ),
        );
        return;
      }
    }
    if (mounted) setState(() => _openingHistory = false);
  }

  void _recordDecision(OfferInterestModel interest, String status) {
    if (!mounted) return;
    setState(() {
      _actionRevision++;
      if (OfferInterestModel.isFinalStatus(status)) {
        _completedDecisions[interest.id] = status;
      }
      interests = interests
          .map(
            (item) => item.id == interest.id ? item.withStatus(status) : item,
          )
          .toList();
    });
  }

  String _formatDealExpiry(String? raw) {
    if (raw == null || raw.trim().isEmpty || raw == '-') return '-';
    final trimmed = raw.trim();

    // 1. Try ISO datetime regex: 2026-10-14T00:00:00...
    final isoMatch = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})',
    ).firstMatch(trimmed);
    if (isoMatch != null) {
      final y = int.tryParse(isoMatch.group(1)!) ?? 0;
      final m = int.tryParse(isoMatch.group(2)!) ?? 1;
      final d = int.tryParse(isoMatch.group(3)!) ?? 1;
      final h = int.tryParse(isoMatch.group(4)!) ?? 0;
      final min = int.tryParse(isoMatch.group(5)!) ?? 0;

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final monthName = (m >= 1 && m <= 12) ? months[m - 1] : '$m';
      final hour12 = h % 12 == 0 ? 12 : h % 12;
      final minuteStr = min.toString().padLeft(2, '0');
      final amPm = h >= 12 ? 'PM' : 'AM';
      return '$d $monthName $y, $hour12:$minuteStr $amPm';
    }

    // 2. Try ISO date only regex: 2026-10-14
    final dateOnlyMatch = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})$',
    ).firstMatch(trimmed);
    if (dateOnlyMatch != null) {
      final y = int.tryParse(dateOnlyMatch.group(1)!) ?? 0;
      final m = int.tryParse(dateOnlyMatch.group(2)!) ?? 1;
      final d = int.tryParse(dateOnlyMatch.group(3)!) ?? 1;
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final monthName = (m >= 1 && m <= 12) ? months[m - 1] : '$m';
      return '$d $monthName $y';
    }

    // 3. Try standard DateTime parsing with DateFormat
    try {
      final dt = DateTime.parse(trimmed).toLocal();
      return DateFormat('d MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return trimmed;
    }
  }

  void _openNegotiationPage(OfferInterestModel interest) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _isAdminRole
            ? NegotiationPage(
                offerId: widget.offerId,
                offerTitle: displayTitle,
                availableStock: displayStock,
                sellerOfferAmount: displayPrice,
                interest: interest,
              )
            : OfferInterestNegotiationChatView(
                productId: int.parse(widget.offerId),
                interestId: interest.interestId,
                isBuyer: false,
                isAdmin: _isAdminRole,
                title: displayTitle,
                onAdminAccept: _isAdminRole ? () => _approveDeal(interest) : null,
                onAdminReject: _isAdminRole ? () => _rejectDeal(interest) : null,
              ),
      ),
    );

    // Reload after returning, including decisions made through the shared chat.
    if (mounted) {
      _loadInterests();
    }
  }

  Future<void> _approveDeal(OfferInterestModel interest) async {
    if (isLoading || !interest.canAcceptForRole(isAdmin: _isAdminRole)) return;
    final status = (interest.status ?? '').trim().toLowerCase();
    late final ApproveDealResult result;
    final adminResult = await showDialog<ApproveDealResult>(
      context: context,
      builder: (ctx) => ApproveDealDialog(
        buyerName: interest.buyerName,
        offerTitle: displayTitle,
      ),
    );
    if (adminResult == null) return;
    result = adminResult;

    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      // Until both have accepted there is nothing to approve: "Accept" answers for the seller.
      if (status == 'interested' || !interest.canAdminFinalAction) {
        final response = await SellerServices.approveBuyerInterest(
          int.parse(widget.offerId),
          interest.interestId,
          remark: result.remark,
          subAdminId: result.subAdminId,
        );
        if (response['success'] != true) {
          throw Exception(response['message'] ?? 'Could not accept interest.');
        }
        final updated = response['interest'];
        _recordDecision(interest, updated is Map
            ? updated['status']?.toString() ?? 'seller_confirmed'
            : 'seller_confirmed');
        AppSnackbar.snackbar(
          'Accepted',
          response['message']?.toString() ?? 'Interest accepted.',
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
      } else {
        await ProductService.confirmOfferDeal(
          productId: int.parse(widget.offerId),
          interestId: interest.interestId,
          decision: "approve",
          superadminRemark: result.remark,
          subAdminId: result.subAdminId,
        );
        _recordDecision(interest, 'deal_confirmed');
        AppSnackbar.snackbar(
          'Success',
          'Deal approved successfully',
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
      }
      await _loadInterests(silent: true);
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
      final message = e.toString().replaceFirst('Exception: ', '');
      AppSnackbar.snackbar(
        'Error',
        message,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _rejectDeal(OfferInterestModel interest) async {
    if (isLoading || !interest.canRejectForRole(isAdmin: _isAdminRole)) return;
    // Before the final approval stage only the rate on the table is rejected; the negotiation goes on.
    final rateOnly =
        (interest.status ?? '').trim().toLowerCase() == 'interested' || interest.canSellerReject;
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
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedReason,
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
      setState(() => isLoading = true);
      try {
        var newStatus = 'rejected';
        var message = 'Deal rejected successfully';
        final remark = '$selectedReason. ${remarkCtrl.text}'.trim();
        if (rateOnly) {
          final response = await SellerServices.rejectBuyerInterest(
            int.parse(widget.offerId),
            interest.interestId,
            remark: remark,
          );
          if (response['success'] != true) {
            throw Exception(
              response['message'] ?? 'Could not reject interest.',
            );
          }
          final updated = response['interest'];
          if (updated is Map) newStatus = updated['status']?.toString() ?? newStatus;
          message = response['message']?.toString() ?? message;
        } else {
          await ProductService.confirmOfferDeal(
            productId: int.parse(widget.offerId),
            interestId: interest.interestId,
            decision: "reject",
            superadminRemark: remark,
          );
        }
        _recordDecision(interest, newStatus);
        AppSnackbar.snackbar(
          'Rejected',
          message,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        await _loadInterests(silent: true);
      } catch (e) {
        if (mounted) setState(() => isLoading = false);
        AppSnackbar.snackbar(
          'Error',
          e.toString(),
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageAutoRefresh(
      onRefresh: () => _loadInterests(silent: true),
      child: _buildDialog(context),
    );
  }

  Widget _buildDialog(BuildContext context) {
    if (_openingHistory) return const Center(child: CircularProgressIndicator());
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFFFFDF8);
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isMobile = screenWidth < 600;

    return Dialog(
      alignment: Alignment.center,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: isMobile ? 16 : 24,
      ),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: mediaQuery.size.height * 0.88,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: dialogBg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Orange Header matching website modal: "Manage Offer: <Title>" + Close "✕"
                _buildHeader(),

                // 2. Offer Summary Section (Available, Seller Offer Amount, Deal Expiry)
                _buildSummaryInfo(isDark),

                // 2b. Expired Warning Banner (Web Parity)
                if (isExpired)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE8E8),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF8B4B4)),
                    ),
                    child: Text(
                      "Deal has expired. You cannot show interest.".tr,
                      style: TextStyle(
                        color: Color(0xFF9B1C1C),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),

                // 3. Responsive Content: Mobile Cards or Tablet Table (Zero Render Overflow)
                Flexible(child: _buildInterestsContent(isDark, isMobile)),

                // 4. Modal Footer: [Close] button
                _buildFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── 1. Orange Header Banner (Web Parity) ───────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF58220), // Website's exact orange brand banner
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "Manage Offer: @title".trParams({'title': displayTitle}),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  // ── 2. Summary Info Section (Web Parity) ───────────────────────────────────
  Widget _buildSummaryInfo(bool isDark) {
    final infoBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFBEB);
    return Container(
      width: double.infinity,
      color: infoBg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white70 : const Color(0xFF334155),
              ),
              children: [
                TextSpan(
                  text: "Available: ".tr,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                  text: trUnits(displayStock),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white70 : const Color(0xFF334155),
              ),
              children: [
                TextSpan(
                  text: "Seller Offer Amount: ".tr,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                  text: trUnits(displayPrice),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white70 : const Color(0xFF334155),
              ),
              children: [
                TextSpan(
                  text: "Deal Expiry: ".tr,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                  text: trMonths(displayExpiry),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. Responsive Content Section ─────────────────────────────────────────
  Widget _buildInterestsContent(bool isDark, bool isMobile) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFF58220)),
      );
    }

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.errorRed),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _loadInterests,
                icon: const Icon(Icons.refresh, size: 16),
                label: Text("Retry".tr),
              ),
            ],
          ),
        ),
      );
    }

    if (interests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            "No interested buyers found for this offer.".tr,
            style: TextStyle(color: textLight, fontSize: 13),
          ),
        ),
      );
    }

    // ── On Mobile Phones: Responsive Card Layout (Zero Horizontal Scroll, Zero Overflow)
    if (isMobile) {
      // shrinkWrap: the dialog is only as tall as its cards (no empty space under a single card).
      return ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        itemCount: interests.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          return _buildMobileInterestCard(interests[index], isDark);
        },
      );
    }

    // ── On Tablet / Desktop: Full Web Table Layout
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 620),
              child: SizedBox(
                width: 680,
                child: Column(
                  children: [
                    _buildTableHeader(isDark),
                    Expanded(
                      child: ListView.builder(
                        itemCount: interests.length,
                        itemBuilder: (context, index) {
                          final item = interests[index];
                          final isLast = index == interests.length - 1;
                          return _buildTableRow(item, isLast, isDark);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Mobile Responsive Interest Card (Zero Overflow Guaranteed) ───────────
  Widget _buildMobileInterestCard(OfferInterestModel interest, bool isDark) {
    final statusStr = interest.statusLabel.toLowerCase();
    final canAccept = interest.canAcceptForRole(isAdmin: _isAdminRole);
    final canReject = interest.canRejectForRole(isAdmin: _isAdminRole);

    final canNegotiate = !interest.acceptOrRejectOnly &&
        (interest.canOpenNegotiation ||
            _isAdminRole ||
            interest.isReadOnly ||
            statusStr != 'rejected');

    final interestCode = interest.transactionId.isNotEmpty
        ? interest.transactionId
        : (interest.buyerName != null && interest.buyerName!.isNotEmpty
              ? interest.buyerName!
              : 'INT-${interest.interestId}');

    final interestAmount = interest.buyerOfferedAmount.isNotEmpty
        ? '₹${interest.buyerOfferedAmount}'
        : '-';

    const goldText = Color(0xFFB45309);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Code and Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "INTERESTED CODE".tr,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: goldText,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      interestCode,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                    if (interest.createdAt != null &&
                        interest.createdAt!.isNotEmpty)
                      Text(
                        AppDate.date(interest.createdAt),
                        style: TextStyle(color: textLight, fontSize: 10),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(statusStr),
            ],
          ),

          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
          ),
          const SizedBox(height: 10),

          // Row 2: Amount & Quantity
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "INTERESTED AMOUNT".tr,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: goldText,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    interestAmount,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textDark,
                    ),
                  ),
                ],
              ),
              if (interest.requiredQuantity != null &&
                  interest.requiredQuantity!.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "REQ QUANTITY".tr,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: textLight,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${interest.requiredQuantity} ${'QTL'.tr}",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textDark,
                      ),
                    ),
                  ],
                ),
            ],
          ),

          const SizedBox(height: 12),

          // Row 3: Action Buttons (Wrap guarantees 0 horizontal overflow)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canNegotiate) _buildNegotiateButton(interest),
              if (canAccept) _buildAcceptButton(interest),
              if (canReject) _buildRejectButton(interest),
            ],
          ),
        ],
      ),
    );
  }

  // ── Action Buttons ────────────────────────────────────────────────────────
  Widget _buildNegotiateButton(OfferInterestModel interest) {
    return InkWell(
      onTap: () => _openNegotiationPage(interest),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFFDBA74)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 13,
              color: Color(0xFFEA580C),
            ),
            const SizedBox(width: 5),
            Text(
              interest.isReadOnly ? "History".tr : "Negotiation".tr,
              style: const TextStyle(
                color: Color(0xFFEA580C),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAcceptButton(OfferInterestModel interest) {
    return InkWell(
      onTap: () => _approveDeal(interest),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF6EE7B7)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_rounded, size: 14, color: Color(0xFF059669)),
            const SizedBox(width: 4),
            Text(
              interest.canAdminFinalAction ? "Approve".tr : "Accept".tr,
              style: const TextStyle(
                color: Color(0xFF059669),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRejectButton(OfferInterestModel interest) {
    return InkWell(
      onTap: () => _rejectDeal(interest),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFFCA5A5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close_rounded, size: 14, color: Color(0xFFDC2626)),
            SizedBox(width: 4),
            Text(
              "Reject".tr,
              style: TextStyle(
                color: Color(0xFFDC2626),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String statusStr) {
    Color bg;
    Color text;
    if (statusStr.contains('accept') || statusStr.contains('confirm')) {
      bg = const Color(0xFFDCFCE7);
      text = const Color(0xFF15803D);
    } else if (statusStr.contains('reject') || statusStr.contains('cancel')) {
      bg = const Color(0xFFFEE2E2);
      text = const Color(0xFFB91C1C);
    } else {
      bg = const Color(0xFFFEF3C7);
      text = const Color(0xFFB45309);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        trServer(statusStr),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: text,
        ),
      ),
    );
  }

  // ── Tablet / Desktop Table Elements ───────────────────────────────────────
  Widget _buildTableHeader(bool isDark) {
    final headerBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFFFFBEB);
    const goldText = Color(0xFFB45309);

    return Container(
      color: headerBg,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              "INTERESTED CODE".tr,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: goldText,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "INTERESTED AMOUNT".tr,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: goldText,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "STATUS".tr,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: goldText,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              "ACTION".tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: goldText,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(OfferInterestModel interest, bool isLast, bool isDark) {
    final statusStr = interest.statusLabel.toLowerCase();
    final canAccept = interest.canAcceptForRole(isAdmin: _isAdminRole);
    final canReject = interest.canRejectForRole(isAdmin: _isAdminRole);

    final canNegotiate = !interest.acceptOrRejectOnly &&
        (interest.canOpenNegotiation ||
            _isAdminRole ||
            interest.isReadOnly ||
            statusStr != 'rejected');

    final interestCode = interest.transactionId.isNotEmpty
        ? interest.transactionId
        : (interest.buyerName != null && interest.buyerName!.isNotEmpty
              ? interest.buyerName!
              : 'INT-${interest.interestId}');

    final interestAmount = interest.buyerOfferedAmount.isNotEmpty
        ? '₹${interest.buyerOfferedAmount}'
        : '-';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFF1F5F9),
                  width: 1,
                ),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. INTERESTED CODE
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  interestCode,
                  style: TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                if (interest.createdAt != null &&
                    interest.createdAt!.isNotEmpty)
                  Text(
                    AppDate.date(interest.createdAt),
                    style: TextStyle(color: textLight, fontSize: 10),
                  ),
              ],
            ),
          ),

          // 2. INTERESTED AMOUNT
          Expanded(
            flex: 2,
            child: Text(
              interestAmount,
              style: TextStyle(
                color: textDark,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),

          // 3. STATUS
          Expanded(flex: 2, child: _buildStatusBadge(statusStr)),

          const SizedBox(width: 8),

          // 4. ACTION (Negotiation | Accept | Reject) with Wrap
          Expanded(
            flex: 5,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 6,
              runSpacing: 4,
              children: [
                if (canNegotiate) _buildNegotiateButton(interest),
                if (canAccept) _buildAcceptButton(interest),
                if (canReject) _buildRejectButton(interest),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 4. Bottom Footer (Web Parity) ──────────────────────────────────────────
  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(color: textLight.withValues(alpha: 0.1)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              foregroundColor: textDark,
              side: BorderSide(color: textLight.withValues(alpha: 0.3)),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              "Close".tr,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
