import 'package:daalsetu/l10n/server_text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../services/buyer_services.dart';
import '../../products/model/offer_interest_model.dart';
import '../../../services/product_services.dart';
import '../../../services/seller_services.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/global_error_handler.dart';
import 'package:daalsetu/utils/admin_on_behalf.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/services/realtime_socket.dart';

/// One live chat for a ProductInterest.  It intentionally powers both the
/// buyer's My Interests route and the seller's Buyer Interests route so the
/// same thread, counter-proposal format, refresh behaviour and action rules apply to
/// both parties.
class OfferInterestNegotiationChatView extends StatefulWidget {
  final int productId;
  final int interestId;
  final bool isBuyer;
  final bool allowDecisions;
  final bool isAdmin;
  final String? title;
  final String? availableStock;
  final String? sellerOfferAmount;
  final String? initialRequestedQty;
  final String? initialOfferedPrice;
  final String? initialCreatedAt;
  final String? priceUnit;
  final String? quantityUnit;
  final Future<void> Function()? onAdminAccept;
  final Future<void> Function()? onAdminReject;

  const OfferInterestNegotiationChatView({
    super.key,
    required this.productId,
    required this.interestId,
    required this.isBuyer,
    this.allowDecisions = true,
    this.isAdmin = false,
    this.title,
    this.availableStock,
    this.sellerOfferAmount,
    this.initialRequestedQty,
    this.initialOfferedPrice,
    this.initialCreatedAt,
    this.priceUnit,
    this.quantityUnit,
    this.onAdminAccept,
    this.onAdminReject,
  });

  @override
  State<OfferInterestNegotiationChatView> createState() =>
      _OfferInterestNegotiationChatViewState();

  /// The banner text of a status event ("Buyer Confirmed the Deal", ...).
  static String statusBannerTitle({
    required String role,
    required String status,
    required String action,
    String? remark,
  }) {
    final cleanStatus = status.isNotEmpty
        ? status
        : (action.isNotEmpty ? action : (remark ?? ''));
    final lower = cleanStatus.toLowerCase();
    if (lower.contains('confirm') ||
        lower.contains('approv') ||
        lower.contains('accept') ||
        lower.contains('won')) {
      if (lower.contains('buyer') || role == 'buyer') return 'Buyer Confirmed the Deal'.tr;
      if (lower.contains('seller') || role == 'seller') return 'Seller Confirmed the Deal'.tr;
      return 'Deal Confirmed'.tr;
    }
    if (lower.contains('reject') || lower.contains('cancel') || lower.contains('lost')) {
      if (lower.contains('buyer') || role == 'buyer') return 'Buyer Rejected Negotiation'.tr;
      if (lower.contains('seller') || role == 'seller') return 'Seller Rejected Negotiation'.tr;
      return 'Negotiation Closed'.tr;
    }
    if (lower.contains('negotiat') || lower.contains('counter') || lower.contains('pend')) {
      return 'Negotiation In Progress'.tr;
    }
    return cleanStatus.isNotEmpty
        ? cleanStatus[0].toUpperCase() + cleanStatus.substring(1)
        : 'System Notification'.tr;
  }
}

class _OfferInterestNegotiationChatViewState
    extends State<OfferInterestNegotiationChatView> {
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();
  final _bagsController = TextEditingController();
  final _packingController = TextEditingController(text: '30');
  // Optional counter Delivery Period.
  DateTime? _counterDeliveryFrom;
  DateTime? _counterDeliveryTo;
  final _scrollController = ScrollController();

  Map<String, dynamic>? _thread;
  Timer? _pollTimer;
  int _pollTicks = 0;
  RealtimeListener? _live;
  bool _loading = true;
  bool _sending = false;
  bool _loadingInBackground = false;
  // A reload asked for while one was running (a sent counter, a live event): it runs right after.
  bool _reloadQueued = false;
  // Until the server answers, the values handed over by the list are not shown as the negotiation.
  bool _threadLoaded = false;
  bool _showPacking = false;
  int _decisionRevision = 0;
  // The counter-offer form lives in a bottom sheet; _tick makes it rebuild with the page.
  final ValueNotifier<int> _tick = ValueNotifier<int>(0);
  bool _composerOpen = false;
  /// Why the last counter was refused; shown inside the counter sheet, where it cannot be missed.
  String? _composerError;

  void _setComposerError(String? message) {
    if (!mounted) return;
    setState(() => _composerError = message);
    _tick.value++;
  }
  bool _snapshotOpen = false;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _tick.value++;
  }

  @override
  void initState() {
    super.initState();
    if (widget.availableStock != null ||
        widget.sellerOfferAmount != null ||
        widget.initialRequestedQty != null) {
      _thread = {
        'seller_price': widget.sellerOfferAmount,
        'available_quantity': widget.availableStock,
        'buyer_required_quantity': widget.initialRequestedQty,
        'initial_required_quantity': widget.initialRequestedQty,
        'initial_offered_amount': widget.initialOfferedPrice,
        'created_at': widget.initialCreatedAt,
        'price_unit': widget.priceUnit ?? 'QTL',
        'quantity_unit': widget.quantityUnit ?? 'QTL',
      };
    }
    _load();
    // Live: the other side's counter / accept / reject arrives over the socket and reloads at once.
    // The 5 s poll stays as a fallback while the socket is down (every 30 s while it is up).
    RealtimeSocket.instance.subscribe('negotiation', widget.interestId);
    _live = RealtimeSocket.instance.listen(
      {RealtimeSocket.negotiationUpdated},
      () { if (mounted) _load(silent: true); },
      where: (event) => event['entity_id']?.toString() == '${widget.interestId}',
      debounce: const Duration(milliseconds: 250),
    );
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _pollTicks++;
      final socketUp = RealtimeSocket.instance.connected.value;
      if (AppForeground.isActive && (!socketUp || _pollTicks % 6 == 0)) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _live?.cancel();
    RealtimeSocket.instance.unsubscribe('negotiation', widget.interestId);
    _priceController.dispose();
    _quantityController.dispose();
    _bagsController.dispose();
    _packingController.dispose();
    _scrollController.dispose();
    _tick.dispose();
    super.dispose();
  }

  /// The unique id of the party on the other side of this chat, as the web page shows it.
  String get _otherParty =>
      _plain(_thread?[widget.isBuyer ? 'seller_display_id' : 'buyer_display_id']);

  /// Their messages carry their unique id instead of only "Buyer" / "Seller".
  String _senderName(String role, String fallback) {
    final id = role == 'buyer' || role == 'seller' ? _plain(_thread?['${role}_display_id']) : '';
    return id.isEmpty ? fallback : id;
  }

  List<Map<String, dynamic>> get _messages =>
      ((_thread?['messages'] as List?) ?? const [])
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();

  /// Older API deployments can serialise boolean permissions as strings. Keep
  /// the screen compatible with those responses while current APIs return real
  /// booleans.
  bool? _permission(dynamic value) {
    if (value is bool) return value;
    final normalized = value?.toString().trim().toLowerCase();
    if (const {'true', '1', 'yes'}.contains(normalized)) return true;
    if (const {'false', '0', 'no'}.contains(normalized)) return false;
    return null;
  }

  Future<void> _load({bool silent = false}) async {
    if (_loadingInBackground) {
      _reloadQueued = true;
      return;
    }
    _loadingInBackground = true;
    final revision = _decisionRevision;
    if (!silent && mounted) setState(() => _loading = true);
    final oldCount = _messages.length;
    try {
      final response = await BuyerServices.getOfferInterestThread(
        widget.productId,
        widget.interestId,
      );
      final raw = response['data'];
      if (raw is! Map || !mounted) return;
      final newThread = Map<String, dynamic>.from(raw);
      final productMap =
          (newThread['product'] is Map ? newThread['product'] : null) ??
          (newThread['offer'] is Map ? newThread['offer'] : null) ??
          (newThread['product_detail'] is Map
              ? newThread['product_detail']
              : null);
      if (productMap != null) {
        newThread['seller_price'] ??=
            productMap['amount'] ??
            productMap['seller_price'] ??
            productMap['price'];
        newThread['available_quantity'] ??=
            productMap['available_quantity'] ??
            productMap['remaining_quantity'] ??
            productMap['stock_quantity'] ??
            productMap['quantity'];
        newThread['price_unit'] ??=
            productMap['amount_unit'] ?? productMap['price_unit'];
        newThread['quantity_unit'] ??= productMap['quantity_unit'];
      }

      // Only an older response without the seller's figures needs the extra product request.
      final lacksPrice = newThread['seller_offer_amount'] == null && newThread['seller_price'] == null;
      final lacksQuantity = '${newThread['seller_offer_quantity'] ?? ''}'.trim().isEmpty &&
          newThread['available_quantity'] == null;
      if (widget.productId > 0 && (lacksPrice || lacksQuantity)) {
        try {
          final productDetail = await ProductService.getProductDetail(
            widget.productId,
          );
          newThread['seller_price'] ??= productDetail.amount;
          newThread['available_quantity'] ??=
              productDetail.availableQuantity.isNotEmpty
              ? productDetail.availableQuantity
              : productDetail.remainingQuantity;
          if (newThread['price_unit'] == null ||
              newThread['price_unit'].toString().isEmpty) {
            newThread['price_unit'] = productDetail.amountUnit.isNotEmpty
                ? productDetail.amountUnit
                : 'QTL';
          }
          if (newThread['quantity_unit'] == null ||
              newThread['quantity_unit'].toString().isEmpty) {
            newThread['quantity_unit'] = productDetail.quantityUnit.isNotEmpty
                ? productDetail.quantityUnit
                : 'QTL';
          }
        } catch (_) {}
      }

      final newCount = (newThread['messages'] as List?)?.length ?? 0;
      if (!mounted || revision != _decisionRevision) return;
      setState(() {
        _thread = newThread;
        _threadLoaded = true;
      });
      if (!silent || newCount > oldCount) _scrollToLatest();
    } catch (error) {
      if (!silent) {
        AppSnackbar.showError(
          title: 'Negotiation unavailable',
          message: error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      _loadingInBackground = false;
      if (!silent && mounted) setState(() => _loading = false);
      if (_reloadQueued && mounted) {
        _reloadQueued = false;
        _load(silent: true);
      }
    }
  }

  /// The thread the server returned with an action: shown at once, and an older load still running
  /// is not allowed to put the previous state back.
  void _applyReturnedThread(Object? data) {
    if (data is! Map || !mounted) return;
    _decisionRevision++;
    setState(() {
      _thread = {...?_thread, ...Map<String, dynamic>.from(data)};
      _threadLoaded = true;
    });
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final price = _priceController.text.trim();
    final quantity = _quantityController.text.trim();
    final bags = _bagsController.text.trim();
    final packing = _packingController.text.trim();
    final deliveryFrom = _counterDeliveryFrom;
    final deliveryTo = _counterDeliveryTo ?? deliveryFrom;
    if (price.isEmpty && quantity.isEmpty && bags.isEmpty && deliveryFrom == null) {
      AppSnackbar.showWarning(
        title: 'Enter counter terms',
        message: 'Enter a counter price, quantity, bags or delivery period.',
      );
      return;
    }

    // The 2x limit is off on the server (max_quantity is empty): any quantity can be asked; kept for a limit if one returns.
    final maxQty = double.tryParse('${_thread?['max_quantity'] ?? ''}');
    final askedQty = double.tryParse(quantity);
    if (widget.isBuyer && maxQty != null && maxQty > 0 && askedQty != null && askedQty > maxQty) {
      _setComposerError(
        'You can ask for up to @value (twice the available quantity). Please enter a smaller quantity.'.trParams({'value': '${_thread?['max_quantity']}'}),
      );
      return;
    }
    _setComposerError(null);
    setState(() => _sending = true);
    try {
      final sent = await BuyerServices.sendOfferInterestMessage(
        widget.productId,
        widget.interestId,
        counterPrice: price,
        counterQuantity: quantity,
        counterBagCount: widget.isBuyer ? '' : bags,
        counterPackingWeightKg: widget.isBuyer || bags.isEmpty ? '' : packing,
        counterDeliveryFrom: deliveryFrom == null ? '' : DeliveryPeriodPicker.apiDate(deliveryFrom),
        counterDeliveryTo: deliveryTo == null ? '' : DeliveryPeriodPicker.apiDate(deliveryTo),
      );
      _applyReturnedThread(sent['data']);
      _priceController.clear();
      _quantityController.clear();
      _bagsController.clear();
      if (_composerOpen && mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      if (mounted) {
        setState(() {
          _showPacking = false;
          _counterDeliveryFrom = null;
          _counterDeliveryTo = null;
        });
      }
      await _load(silent: true);
      _scrollToLatest();
    } catch (error) {
      final reason = error.toString().replaceFirst('Exception: ', '');
      if (_composerOpen) {
        // The sheet covers the snackbar, so the reason is shown inside the sheet.
        _setComposerError(reason);
      } else {
        AppSnackbar.showError(title: 'Could not send counter', message: reason);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<bool> _confirmDecision({required bool accept, bool proposal = false}) async {
    final approved = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 10),
        contentPadding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
        title: Text(
          proposal
              ? (accept ? 'Accept this proposal?' : 'Reject this proposal?').tr
              : (widget.isBuyer ? (accept ? 'Accept offer?' : 'Reject offer?') : (accept ? 'Accept buyer interest?' : 'Reject buyer interest?')).tr,
        ),
        content: Text(
          proposal
              ? (accept
                    ? 'Both Seller and Buyer must accept to finalize this deal.'.tr
                    : 'Closing this negotiation cannot be undone.'.tr)
              : accept
              ? 'This will move the negotiation to the next confirmation step.'.tr
              : 'This action cannot be undone.'.tr,
        ),
        actions: [
          SizedBox(
            width: double.maxFinite,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.back(result: false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('Cancel'.tr),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accept ? Colors.green : Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Get.back(result: true),
                    child: Text(accept ? 'Accept'.tr : 'Reject'.tr),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return approved == true;
  }

  /// Seller / Buyer answers a proposal. Their Reject closes this negotiation; an Admin proposal completes
  /// when both of them accept.
  Future<void> _respondToProposal(String proposalId, {required bool accept}) async {
    if (_sending || proposalId.isEmpty) return;
    if (!await _confirmDecision(accept: accept, proposal: true)) return;
    setState(() => _sending = true);
    try {
      final result = await BuyerServices.respondToOfferProposal(
        widget.productId,
        widget.interestId,
        proposalId: proposalId,
        accept: accept,
      );
      if (!mounted) return;
      _applyReturnedThread(result['data']);
      AppSnackbar.showSuccess(
        title: accept ? 'Accepted' : 'Rejected',
        message: result['message']?.toString() ?? 'Your response is recorded.',
      );
      await _load(silent: true);
      _scrollToLatest();
    } catch (error) {
      AppSnackbar.showError(
        title: accept ? 'Could not accept' : 'Could not reject',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
      // The proposal may have changed meanwhile (a counter, or the other party's answer): show the latest.
      await _load(silent: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _decide({required bool accept}) async {
    if (_sending) return;
    final verb = accept ? 'accept' : 'reject';
    if (widget.isAdmin) {
      final action = accept ? widget.onAdminAccept : widget.onAdminReject;
      if (action == null) return;
      setState(() => _sending = true);
      try {
        await action();
        await _load(silent: true);
      } finally {
        if (mounted) setState(() => _sending = false);
      }
      return;
    }
    // Rejecting goes through the proposal response, which refuses a rate that has changed meanwhile.
    if (!accept && (_permission(_thread?['can_reject_proposal']) ?? false)) {
      await _respondToProposal(
        _thread?['latest_proposal_id']?.toString() ?? '',
        accept: false,
      );
      return;
    }
    if (!await _confirmDecision(accept: accept)) return;

    setState(() => _sending = true);
    try {
      final result = widget.isBuyer
          ? accept
                ? await BuyerServices.confirmOfferInterest(
                    widget.productId,
                    widget.interestId,
                    remark: '',
                  )
                : await BuyerServices.rejectOfferInterest(
                    widget.productId,
                    widget.interestId,
                    remark: '',
                  )
          : accept
          ? await SellerServices.approveBuyerInterest(
              widget.productId,
              widget.interestId,
              remark: '',
            )
          : await SellerServices.rejectBuyerInterest(
              widget.productId,
              widget.interestId,
              remark: '',
            );
      if (result['success'] != true) {
        throw Exception(result['message'] ?? 'Could not $verb this interest.');
      }
      if (!mounted) return;
      _decisionRevision++;
      final updatedInterest = result['interest'];
      final acceptedStatus = updatedInterest is Map
          ? updatedInterest['status']?.toString()
          : null;
      setState(
        () => _thread = {
          ...?_thread,
          'status': accept && acceptedStatus != null
              ? acceptedStatus
              : accept
              ? (widget.isBuyer ? 'buyer_confirmed' : 'seller_confirmed')
              : 'rejected',
          'is_read_only': true,
          'can_reply': false,
          'can_buyer_accept': false,
          'can_buyer_reject': false,
          'can_seller_accept': false,
          'can_seller_reject': false,
          'can_seller_action': false,
        },
      );
      AppSnackbar.showSuccess(
        title: accept ? 'Accepted' : 'Rejected',
        message: result['message'] ?? (accept ? 'Negotiation accepted successfully.' : 'Negotiation rejected successfully.'),
      );
      await _load(silent: true);
    } catch (error) {
      AppSnackbar.showError(
        title: 'Could not $verb',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final thread = _thread;
    final title =
        widget.title ?? thread?['product_title']?.toString() ?? 'Negotiation'.tr;
    final status = thread?['status']?.toString().toLowerCase() ?? '';
    final isFinal = OfferInterestModel.isFinalStatus(status);
    final adminActions = OfferInterestModel.fromJson(thread ?? {});
    final isReadOnly =
        isFinal || (_permission(thread?['is_read_only']) ?? false);
    final canReply =
        !isReadOnly && (_permission(thread?['can_reply']) ?? false);
    final canAccept =
        !isFinal &&
        (widget.isAdmin
            ? widget.allowDecisions &&
                  widget.onAdminAccept != null &&
                  adminActions.canAcceptForRole(isAdmin: true)
            : widget.allowDecisions && widget.isBuyer
            ? (_permission(thread?['can_buyer_accept']) ?? false)
            : widget.allowDecisions &&
                  !isReadOnly &&
                  (_permission(thread?['can_seller_accept']) ??
                      _permission(thread?['can_seller_action']) ??
                      status == 'interested'));
    // While an Admin proposal is open, Accept / Reject sit on its card (Seller and Buyer answer it
    // separately); a rejection of any proposal keeps the negotiation open.
    final adminProposalOpen = _permission(thread?['pending_admin_proposal']) ?? false;
    final canRejectProposal =
        !widget.isAdmin &&
        widget.allowDecisions &&
        !isReadOnly &&
        (_permission(thread?['can_reject_proposal']) ?? false);
    final canReject =
        !isFinal &&
        !(adminProposalOpen && !widget.isAdmin) &&
        (canRejectProposal ||
            (widget.isAdmin
                ? widget.allowDecisions &&
                      widget.onAdminReject != null &&
                      adminActions.canRejectForRole(isAdmin: true)
                : widget.allowDecisions && widget.isBuyer
                ? (_permission(thread?['can_buyer_reject']) ?? false)
                : widget.allowDecisions &&
                      !isReadOnly &&
                      (_permission(thread?['can_seller_reject']) ??
                          _permission(thread?['can_seller_action']) ??
                          status == 'interested')));

    return Scaffold(
      appBar: HeroHeader(
        title: title,
        // Whose chat this is: one offer has a separate negotiation with every Buyer.
        subtitle: _otherParty.isEmpty ? null : '${widget.isBuyer ? 'Seller'.tr : 'Buyer'.tr} $_otherParty',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        trailing: IconButton(
          onPressed: _sending ? null : _load,
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          tooltip: 'Refresh negotiation'.tr,
        ),
      ),
      body: _loading && !_threadLoaded
          ? const Center(child: CircularProgressIndicator())
          : thread == null
          ? Center(child: Text('Negotiation is not available.'.tr))
          : Column(
              children: [
                // Compact deal summary (tap to see every detail); the chat keeps all the room.
                _dealSnapshot(context, thread),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () {
                      if (_snapshotOpen) {
                        setState(() => _snapshotOpen = false);
                      }
                    },
                    child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
                      children: [
                        _initialInterest(context, thread),
                        ..._buildMessageWidgets(context),
                        if (_messages.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'No counter proposals yet.'.tr,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                ),
                if (thread['deal_expired'] == true ||
                    thread['seller_confirmation_pending'] == true)
                  _waitingBar(thread['blocked_reason']?.toString()),
                if (MediaQuery.of(context).size.height < 680 && (canAccept || canReject || canReply))
                  _compactActionBar(canAccept, canReject, canReply)
                else ...[
                  if (canAccept || canReject) _decisionBar(canAccept, canReject),
                  if (canReply) _counterBar(),
                ],
                if (!isReadOnly &&
                    !canAccept &&
                    !canReject &&
                    !canReply &&
                    thread['deal_expired'] != true)
                  // MoM point 2: the sender waits up to 120 s for an answer, then may revise the offer.
                  thread['waiting_for_response'] == true
                      ? ReviseCountdownBar(
                          key: ValueKey('revise-${thread['revise_wait_seconds']}'),
                          seconds: int.tryParse('${thread['revise_wait_seconds'] ?? 0}') ?? 0,
                          windowSeconds: int.tryParse('${thread['response_window_seconds'] ?? 120}') ?? 120,
                          onDone: () => _load(silent: true),
                        )
                      : _waitingBar(),
              ],
            ),
    );
  }

  /// "150 bags × 30 kg" for the quantity being negotiated; empty without a bag count.
  static String _bagsLine(Object? rawBags, Object? rawWeight) {
    final bags = int.tryParse('${rawBags ?? ''}');
    if (bags == null || bags <= 0) return '';
    final count = '${NumberFormat('#,##0', 'en_IN').format(bags)} bags';
    final weight = double.tryParse('${rawWeight ?? ''}');
    if (weight == null || weight <= 0) return count;
    return '$count × ${weight == weight.roundToDouble() ? weight.toStringAsFixed(0) : weight} ${'KG'.tr}';
  }

  /// Price, quantity and delivery at a glance: the current offer big, the seller's side small.
  /// Tap the header to open the full details.
  Widget _dealSnapshot(BuildContext context, Map<String, dynamic> thread) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final status = (thread['status']?.toString() ?? 'pending').replaceAll('_', ' ');
    final priceUnit = trUnits((thread['price_unit'] ?? thread['amount_unit'] ?? 'QTL').toString().toUpperCase());
    final qtyUnit = trUnits((thread['quantity_unit'] ?? 'QTL').toString().toUpperCase());

    String money(dynamic raw) {
      final clean = (raw ?? '').toString().replaceAll('\u20b9', '').replaceAll(',', '').trim();
      if (clean.isEmpty || clean == '-') return '-';
      final value = double.tryParse(clean);
      return value == null ? clean : '\u20b9${NumberFormat('#,##0.00', 'en_IN').format(value)}';
    }

    String qty(dynamic raw) {
      final clean = (raw ?? '').toString().replaceAll(',', '').trim();
      if (clean.isEmpty || clean == '-') return '-';
      final value = double.tryParse(clean);
      return value == null ? clean : value.toStringAsFixed(3);
    }

    final agreed = thread['deal_agreed'] == true;
    final sellerPrice = money(
      thread['seller_offer_amount'] ?? thread['seller_price'] ?? thread['seller_amount'] ?? thread['product_amount'],
    );
    // Agreed deal terms once someone accepted; otherwise the latest proposal.
    final currentPrice = money(
      (agreed ? thread['agreed_amount'] : null) ??
          thread['latest_offered_amount'] ??
          thread['offered_amount'] ??
          thread['buyer_offered_amount'] ??
          thread['amount'],
    );
    final sellerQtyRaw = thread['seller_offer_quantity'];
    final hasSellerQty = sellerQtyRaw != null && sellerQtyRaw.toString().trim().isNotEmpty;
    final available = qty(
      hasSellerQty ? sellerQtyRaw : (thread['available_quantity'] ?? thread['available_stock']),
    );
    final currentQty = qty(
      (agreed ? thread['agreed_quantity'] : null) ??
          thread['latest_offered_quantity'] ??
          thread['buyer_required_quantity'] ??
          thread['required_quantity'] ??
          thread['quantity'],
    );
    final sellerDelivery = DeliveryPeriodPicker.periodText(
      thread['offer_delivery_from']?.toString(),
      thread['offer_delivery_to']?.toString(),
    );
    final currentDelivery = DeliveryPeriodPicker.periodText(
      (agreed ? thread['agreed_delivery_date'] : thread['delivery_date'])?.toString(),
      (agreed ? thread['agreed_delivery_date_to'] : thread['delivery_date_to'])?.toString(),
    );

    final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final inkColor = isDark ? Colors.white : const Color(0xFF0F172A);
    const accent = Color(0xFFEA580C);

    Widget tile({
      required IconData icon,
      required String label,
      required String value,
      required String reference,
      required bool changed,
      String detail = '',
    }) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A2235) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: changed
                  ? accent.withValues(alpha: 0.55)
                  : (isDark ? const Color(0xFF2D3B55) : const Color(0xFFE2E8F0)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 13, color: accent),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: mutedColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  color: changed ? accent : inkColor,
                ),
              ),
              if (detail.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: inkColor),
                ),
              ],
              if (reference.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  reference,
                  style: TextStyle(fontSize: 10, color: mutedColor),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final deliveryValue = currentDelivery.isNotEmpty ? currentDelivery : (sellerDelivery.isNotEmpty ? sellerDelivery : '-');
    return Container(
      key: const Key('negotiation-snapshot'),
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: isDark ? theme.cardColor : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF2C394F) : const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            key: const Key('negotiation-snapshot-toggle'),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            onTap: () => setState(() => _snapshotOpen = !_snapshotOpen),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
              child: Row(
                children: [
                  // The title and status badge share the room left of "Details"; the badge used to be
                  // squeezed to a quarter of it ("Interest...") because a Spacer competed for the space.
                  Expanded(
                    child: Row(
                      children: [
                  Flexible(
                    child: Text(
                      'Deal summary'.tr,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: inkColor),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        status.isEmpty ? 'Pending'.tr : '${status[0].toUpperCase()}${status.substring(1)}',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.green),
                      ),
                    ),
                  ),
                      ],
                    ),
                  ),
                  Text(
                    _snapshotOpen ? 'Less'.tr : 'Details'.tr,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: mutedColor),
                  ),
                  Icon(_snapshotOpen ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: mutedColor),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  tile(
                    icon: Icons.payments_outlined,
                    label: '${'Price'.tr} / $priceUnit',
                    value: currentPrice,
                    reference: sellerPrice == '-' ? '' : '${'Seller'.tr} $sellerPrice',
                    changed: currentPrice != '-' && sellerPrice != '-' && currentPrice != sellerPrice,
                  ),
                  const SizedBox(width: 8),
                  tile(
                    icon: Icons.inventory_2_outlined,
                    label: 'Quantity'.tr,
                    value: currentQty == '-' ? '-' : '$currentQty $qtyUnit',
                    detail: _bagsLine(thread['required_bag_count'], thread['packing_weight_kg']),
                    // A made deal: the figure above is the deal's quantity, there is nothing to compare it with.
                    reference: available == '-' || thread['status'] == 'deal_confirmed'
                        ? ''
                        : (hasSellerQty ? '${'Seller offered'.tr} $available' : '${'Available'.tr} $available'),
                    changed: false,
                  ),
                  const SizedBox(width: 8),
                  tile(
                    icon: Icons.event_outlined,
                    label: 'Delivery'.tr,
                    value: deliveryValue,
                    reference: sellerDelivery.isNotEmpty && sellerDelivery != deliveryValue ? 'Seller @value'.trParams({'value': sellerDelivery}) : '',
                    changed: currentDelivery.isNotEmpty && sellerDelivery.isNotEmpty && currentDelivery != sellerDelivery,
                  ),
                ],
              ),
            ),
          ),
          if (_snapshotOpen)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
              child: SingleChildScrollView(child: _summary(context, thread)),
            ),
        ],
      ),
    );
  }

  /// Accept / Reject / Counter in one slim row (used on short phones).
  Widget _compactActionBar(bool canAccept, bool canReject, bool canReply) {
    final theme = Theme.of(context);
    Widget slot(Widget child) => Expanded(child: SizedBox(height: 44, child: child));
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    final buttons = <Widget>[
      if (canAccept)
        slot(
          FilledButton(
            key: const Key('compact-accept'),
            onPressed: _sending ? null : () => _decide(accept: true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
              padding: EdgeInsets.zero,
              shape: shape,
            ),
            child: Text(widget.isAdmin ? 'Approve'.tr : 'Accept'.tr, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      if (canReject)
        slot(
          OutlinedButton(
            key: const Key('compact-reject'),
            onPressed: _sending ? null : () => _decide(accept: false),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFD32F2F),
              side: const BorderSide(color: Color(0xFFD32F2F), width: 1.4),
              padding: EdgeInsets.zero,
              shape: shape,
            ),
            child: Text('Reject'.tr, style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
      if (canReply)
        slot(
          FilledButton(
            key: const Key('open-counter-sheet'),
            onPressed: _sending ? null : _openCounterSheet,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF58220),
              foregroundColor: Colors.white,
              padding: EdgeInsets.zero,
              shape: shape,
            ),
            child: Text('Counter'.tr, style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
    ];
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.5))),
        ),
        child: Row(
          children: [
            for (var i = 0; i < buttons.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              buttons[i],
            ],
          ],
        ),
      ),
    );
  }

  /// One button at the bottom opens the counter-offer form, so the chat is never squeezed by it.
  Widget _counterBar() {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.5))),
        ),
        child: SizedBox(
          height: 48,
          child: FilledButton.icon(
            key: const Key('open-counter-sheet'),
            onPressed: _sending ? null : _openCounterSheet,
            icon: const Icon(Icons.swap_horiz_rounded, size: 20),
            label: Text('Make a counter offer'.tr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF58220),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openCounterSheet() async {
    final theme = Theme.of(context);
    _composerOpen = true;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => ValueListenableBuilder<int>(
        valueListenable: _tick,
        builder: (context, _, __) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 4),
                  child: Text(
                    'Counter offer'.tr,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: theme.textTheme.bodyLarge?.color),
                  ),
                ),
                _composer(context),
              ],
            ),
          ),
        ),
      ),
    );
    _composerOpen = false;
    _composerError = null;
  }

  Widget _summary(BuildContext context, Map<String, dynamic> thread) {
    final status =
        thread['status']?.toString().replaceAll('_', ' ') ?? 'Pending';
    final agreed = thread['deal_agreed'] == true;
    final sellerPrice =
        thread['seller_offer_amount'] ??
        thread['seller_price'] ??
        thread['seller_amount'] ??
        thread['amount'] ??
        thread['product_amount'] ??
        '-';
    final sellerOfferedQty = thread['seller_offer_quantity'];
    final hasSellerOfferedQty =
        sellerOfferedQty != null && sellerOfferedQty.toString().trim().isNotEmpty;
    final priceUnit = (thread['price_unit'] ?? thread['amount_unit'] ?? 'QTL')
        .toString()
        .toUpperCase();
    final availableQty =
        (hasSellerOfferedQty ? sellerOfferedQty : null) ??
        thread['available_quantity'] ??
        thread['available_stock'] ??
        thread['quantity'] ??
        '-';
    // Once someone accepted, the accepted proposal is the deal: show its price, quantity and date.
    final currentOffer =
        (agreed ? thread['agreed_amount'] : null) ??
        thread['latest_offered_amount'] ??
        thread['offered_amount'] ??
        thread['amount'] ??
        '-';
    final currentQty =
        (agreed ? thread['agreed_quantity'] : null) ??
        thread['latest_offered_quantity'] ??
        thread['buyer_required_quantity'] ??
        thread['required_quantity'] ??
        thread['quantity'] ??
        '-';
    final qtyUnit = trUnits((thread['quantity_unit'] ?? 'QTL').toString().toUpperCase());
    final buyerRemark =
        thread['buyer_remark'] ?? thread['remark'] ?? thread['initial_remark'];

    String formatPrice(dynamic raw) {
      if (raw == null ||
          raw.toString().trim().isEmpty ||
          raw.toString().trim() == '-') {
        return '-';
      }
      final clean = raw
          .toString()
          .replaceAll('₹', '')
          .replaceAll(',', '')
          .trim();
      final numVal = double.tryParse(clean);
      if (numVal != null) {
        return NumberFormat('#,##0.00', 'en_IN').format(numVal);
      }
      return clean;
    }

    String formatQty(dynamic raw) {
      if (raw == null ||
          raw.toString().trim().isEmpty ||
          raw.toString().trim() == '-') {
        return '-';
      }
      final clean = raw.toString().replaceAll(',', '').trim();
      final numVal = double.tryParse(clean);
      if (numVal != null) {
        if (clean.contains('.')) {
          final decimals = clean.split('.')[1].length;
          return numVal.toStringAsFixed(decimals < 3 ? 3 : decimals);
        }
        return numVal.toStringAsFixed(3);
      }
      return clean;
    }

    final pSeller = formatPrice(sellerPrice);
    final qAvail = formatQty(availableQty);
    final pOffer = formatPrice(currentOffer);
    final qOffer = formatQty(currentQty);

    String titleCase(String text) {
      if (text.isEmpty) return text;
      return text
          .split(' ')
          .map((w) {
            if (w.isEmpty) return w;
            return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
          })
          .join(' ');
    }

    Widget row(
      String label,
      String value, {
      Color? valueColor,
      bool bold = true,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Label and value both wrap, so large text sizes never overflow the row.
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                  color: valueColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  "Negotiation Summary".tr,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.green.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  trServer(titleCase(status)),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          row(
            "Seller Price:".tr,
            pSeller == '-' ? '₹-' : "₹$pSeller / ${trUnits(priceUnit)}",
          ),
          row(
            thread['status'] == 'deal_confirmed'
                ? "Deal Qty:".tr
                : (hasSellerOfferedQty ? "Seller Offered Qty:".tr : "Available Qty:".tr),
            qAvail == '-' ? '-' : "$qAvail $qtyUnit",
          ),
          if (DeliveryPeriodPicker.periodText(thread['offer_delivery_from']?.toString(), thread['offer_delivery_to']?.toString()).isNotEmpty)
            row(
              "Seller Delivery:".tr,
              DeliveryPeriodPicker.periodText(thread['offer_delivery_from']?.toString(), thread['offer_delivery_to']?.toString()),
            ),
          row(agreed ? "Agreed Price:".tr : "Current Offer:".tr, pOffer == '-' ? '₹-' : "₹$pOffer / ${trUnits(priceUnit)}"),
          row(agreed ? "Agreed Qty:".tr : "Current Qty:".tr, qOffer == '-' ? '-' : "$qOffer $qtyUnit"),
          if (DeliveryPeriodPicker.periodText(
            (agreed ? thread['agreed_delivery_date'] : thread['delivery_date'])?.toString(),
            (agreed ? thread['agreed_delivery_date_to'] : thread['delivery_date_to'])?.toString(),
          ).isNotEmpty)
            row(
              agreed ? "Agreed Delivery:".tr : "Current Delivery:".tr,
              DeliveryPeriodPicker.periodText(
                (agreed ? thread['agreed_delivery_date'] : thread['delivery_date'])?.toString(),
                (agreed ? thread['agreed_delivery_date_to'] : thread['delivery_date_to'])?.toString(),
              ),
            ),
          if (agreed && (thread['agreed_by']?.toString() ?? '').isNotEmpty)
            row("Accepted by:".tr, trServer(titleCase(thread['agreed_by'].toString())), bold: false),
          if (buyerRemark != null &&
              buyerRemark.toString().trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Buyer Remark".tr,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    buyerRemark.toString().trim(),
                    style: GoogleFonts.inter(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _initialInterest(BuildContext context, Map<String, dynamic> thread) {
    final buyerId =
        thread['buyer_display_id'] ??
        thread['buyer_unique_id'] ??
        thread['buyer_code'] ??
        (thread['buyer'] is Map
            ? (thread['buyer']['unique_id'] ?? thread['buyer']['name'])
            : null) ??
        'Buyer'.tr;
    final rawPrice =
        thread['initial_offered_amount'] ??
        thread['buyer_offered_amount'] ??
        thread['offered_amount'] ??
        '-';
    final priceUnit = (thread['price_unit'] ?? thread['amount_unit'] ?? 'QTL')
        .toString()
        .toUpperCase();
    final rawQuantity =
        thread['initial_required_quantity'] ??
        thread['initial_quantity'] ??
        thread['buyer_required_quantity'] ??
        thread['requested_quantity'] ??
        thread['required_quantity'] ??
        '-';
    final qtyUnit = trUnits((thread['quantity_unit'] ?? 'QTL').toString().toUpperCase());
    final timestamp = _formatNegotiationDateTime(
      thread['created_at'] ??
          thread['interest_created_at'] ??
          thread['submitted_at'] ??
          thread['timestamp'] ??
          (_messages.isNotEmpty ? _messages.first['created_at'] : null),
    );

    final cleanPrice = rawPrice
        .toString()
        .replaceAll('₹', '')
        .replaceAll(',', '')
        .trim();
    final numPrice = double.tryParse(cleanPrice);
    final displayPrice = numPrice != null
        ? NumberFormat('#,##0.00', 'en_IN').format(numPrice)
        : rawPrice;

    final cleanQty = rawQuantity.toString().replaceAll(',', '').trim();
    final numQty = double.tryParse(cleanQty);
    final displayQty = numQty != null
        ? (cleanQty.contains('.')
              ? numQty.toStringAsFixed(
                  cleanQty.split('.')[1].length < 3
                      ? 3
                      : cleanQty.split('.')[1].length,
                )
              : numQty.toStringAsFixed(3))
        : rawQuantity;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * .82,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).dividerColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '@buyerId submitted initial offer:'.trParams({'buyerId': '$buyerId'}),
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              displayPrice == '-'
                  ? "Price: ₹-".tr
                  : 'Price: ₹@displayPrice/@priceUnit'.trParams({'displayPrice': '$displayPrice', 'priceUnit': trUnits(priceUnit)}),
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              displayQty == '-'
                  ? "${'Requested:'.tr} -"
                  : "${'Requested:'.tr} $displayQty $qtyUnit",
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Theme.of(context).textTheme.bodyMedium?.color,
              ),
            ),
            if (_packingLine(thread).isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                _packingLine(thread),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
            ],
            if (DeliveryPeriodPicker.periodText(
              thread['initial_delivery_date']?.toString(),
              thread['initial_delivery_date_to']?.toString(),
            ).isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                '${'Delivery:'.tr} ${DeliveryPeriodPicker.periodText(thread['initial_delivery_date']?.toString(), thread['initial_delivery_date_to']?.toString())}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
            ],
            if (timestamp.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                timestamp,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatNegotiationDateTime(dynamic raw) {
    if (raw == null ||
        raw.toString().trim().isEmpty ||
        raw.toString().trim() == '-') {
      return '';
    }
    final trimmed = raw.toString().trim();

    DateTime? dt = DateTime.tryParse(trimmed);

    if (dt == null && trimmed.contains(' ')) {
      final isoCandidate = trimmed.replaceFirst(' ', 'T');
      dt = DateTime.tryParse(isoCandidate);
    }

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
      ];
      for (final fmt in formats) {
        try {
          final parsed = fmt.parseLoose(trimmed);
          dt = DateTime.utc(
            parsed.year,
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

  List<Widget> _buildMessageWidgets(BuildContext context) {
    final widgets = <Widget>[];
    String? lastStatusKey;

    for (int i = 0; i < _messages.length; i++) {
      final msg = _messages[i];
      String text(dynamic value) =>
          value == null || value.toString().trim().isEmpty || value == 'null'
          ? ''
          : value.toString().trim();

      // "Seller accepted the Admin proposal": a small note, not a status banner.
      if (text(msg['action']) == 'proposal_response') {
        lastStatusKey = null;
        widgets.add(_proposalResponseNote(msg));
        continue;
      }

      final price = text(msg['counter_price']);
      final quantity = text(msg['counter_quantity']);
      final bags = text(msg['counter_bag_count']);
      final delivery = text(msg['counter_delivery_from']);
      final remark = text(msg['remark'] ?? msg['comment'] ?? msg['message']);
      final action = text(msg['action']).replaceAll('_', ' ');
      final status = text(msg['to_status']).replaceAll('_', ' ');
      final role =
          (msg['actor_role'] ?? msg['sender_role'])?.toString().toLowerCase() ??
          '';

      final hasProposalTerms =
          price.isNotEmpty ||
          quantity.isNotEmpty ||
          bags.isNotEmpty ||
          delivery.isNotEmpty;

      final lowerRemark = remark.toLowerCase().trim();
      final lowerAction = action.toLowerCase().trim();
      final lowerStatus = status.toLowerCase().trim();

      final isStatusEvent = !hasProposalTerms &&
          (role == 'system' ||
              role.isEmpty ||
              lowerRemark.startsWith('status') ||
              lowerRemark.contains('confirmed') ||
              lowerRemark.contains('approved') ||
              lowerRemark.contains('rejected') ||
              lowerRemark.contains('cancelled') ||
              lowerRemark.contains('accepted') ||
              lowerAction.contains('confirm') ||
              lowerAction.contains('approv') ||
              lowerAction.contains('reject') ||
              lowerAction.contains('cancel') ||
              lowerAction.contains('status') ||
              lowerAction.contains('accept') ||
              lowerStatus.isNotEmpty);

      final isProposal =
          hasProposalTerms || (!isStatusEvent && remark.isNotEmpty);

      if (isProposal) {
        lastStatusKey = null; // reset status dedup on new proposal
        widgets.add(_bubble(context, msg));
      } else {
        // Pure status event or notification log
        final timeRaw = text(
          msg['timestamp'] != null && msg['timestamp'].toString().isNotEmpty
              ? msg['timestamp']
              : msg['created_at'],
        );
        final statusDesc = status.isNotEmpty
            ? status
            : (action.isNotEmpty ? action : remark);
        // One confirmation event can be logged twice with slightly different seconds / wording
        // ("buyer confirmed" status + "status changed to buyer confirmed" action). Same banner
        // text at the same displayed minute is the same event, so it is shown once.
        final onBehalf = adminOnBehalfTitle(msg);
        final bannerTitle = onBehalf.isNotEmpty
            ? onBehalf
            : statusBannerTitle(role: role, status: status, action: action, remark: remark);
        final currentKey = "${bannerTitle}_${_formatNegotiationDateTime(timeRaw)}";

        if (currentKey == lastStatusKey && statusDesc.isNotEmpty) {
          continue;
        }
        lastStatusKey = currentKey;

        widgets.add(
          _statusEventBanner(
            context,
            role: role,
            status: status,
            action: action,
            remark: remark,
            time: timeRaw,
            onBehalfTitle: onBehalf,
          ),
        );
      }
    }

    return widgets;
  }

  /// The banner text of a status event ("Buyer Confirmed the Deal", ...).
  static String statusBannerTitle({
    required String role,
    required String status,
    required String action,
    String? remark,
  }) {
    final cleanStatus = status.isNotEmpty
        ? status
        : (action.isNotEmpty ? action : (remark ?? ''));
    final lower = cleanStatus.toLowerCase();
    if (lower.contains('confirm') ||
        lower.contains('approv') ||
        lower.contains('accept') ||
        lower.contains('won')) {
      if (lower.contains('buyer') || role == 'buyer') return 'Buyer Confirmed the Deal'.tr;
      if (lower.contains('seller') || role == 'seller') return 'Seller Confirmed the Deal'.tr;
      return 'Deal Confirmed'.tr;
    }
    if (lower.contains('reject') || lower.contains('cancel') || lower.contains('lost')) {
      if (lower.contains('buyer') || role == 'buyer') return 'Buyer Rejected Negotiation'.tr;
      if (lower.contains('seller') || role == 'seller') return 'Seller Rejected Negotiation'.tr;
      return 'Negotiation Closed'.tr;
    }
    if (lower.contains('negotiat') || lower.contains('counter') || lower.contains('pend')) {
      return 'Negotiation In Progress'.tr;
    }
    return cleanStatus.isNotEmpty
        ? cleanStatus[0].toUpperCase() + cleanStatus.substring(1)
        : 'System Notification'.tr;
  }

  Widget _statusEventBanner(
    BuildContext context, {
    required String role,
    required String status,
    required String action,
    String? remark,
    required String? time,
    String onBehalfTitle = '',
  }) {
    final cleanStatus = status.isNotEmpty
        ? status
        : (action.isNotEmpty ? action : (remark ?? ''));
    final lower = cleanStatus.toLowerCase();
    final formattedTime = _formatNegotiationDateTime(time);

    // Determine semantic status color, icon & readable label
    Color bannerColor = const Color(0xFF64748B); // Slate neutral
    IconData bannerIcon = Icons.info_outline_rounded;
    String displayTitle = '';

    if (lower.contains('confirm') ||
        lower.contains('approv') ||
        lower.contains('accept') ||
        lower.contains('won')) {
      bannerColor = const Color(0xFF10B981); // Emerald green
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
      bannerColor = const Color(0xFFEF4444); // Red
      bannerIcon = Icons.cancel_outlined;
      if (lower.contains('buyer') || role == 'buyer') {
        displayTitle = 'Buyer Rejected Negotiation'.tr;
      } else if (lower.contains('seller') || role == 'seller') {
        displayTitle = 'Seller Rejected Negotiation'.tr;
      } else {
        displayTitle = 'Negotiation Closed'.tr;
      }
    } else if (lower.contains('negotiat') ||
        lower.contains('counter') ||
        lower.contains('pend')) {
      bannerColor = const Color(0xFFF59E0B); // Amber
      bannerIcon = Icons.sync_rounded;
      displayTitle = 'Negotiation In Progress'.tr;
    } else {
      bannerColor = const Color(0xFF3B82F6); // Blue
      bannerIcon = Icons.notifications_none_rounded;
      displayTitle = cleanStatus.isNotEmpty
          ? (cleanStatus[0].toUpperCase() + cleanStatus.substring(1)).tr
          : 'System Notification'.tr;
    }

    if (onBehalfTitle.isNotEmpty) displayTitle = onBehalfTitle;

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.88,
        ),
        decoration: BoxDecoration(
          color: bannerColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: bannerColor.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(bannerIcon, size: 15, color: bannerColor),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    displayTitle,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: bannerColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            if (formattedTime.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                formattedTime,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// "Bags: 1,800 × 25 kg" from the thread's requested bags and packing weight.
  static String _packingLine(Map<String, dynamic> thread) {
    // The first offer's bags and packing (later counters change the live ones).
    final bags = int.tryParse('${thread['initial_required_bag_count'] ?? thread['required_bag_count'] ?? ''}');
    final packing = double.tryParse('${thread['initial_packing_weight_kg'] ?? thread['packing_weight_kg'] ?? ''}');
    if (bags == null || bags <= 0) return '';
    final bagsText = NumberFormat('#,##0', 'en_IN').format(bags);
    if (packing == null || packing <= 0) return '${'Bags:'.tr} $bagsText';
    final kg = packing == packing.roundToDouble()
        ? packing.toStringAsFixed(0)
        : packing.toString();
    return '${'Bags:'.tr} $bagsText × $kg ${'KG'.tr}';
  }

  static String _plain(dynamic value) =>
      value == null || value.toString().trim().isEmpty || value.toString() == 'null'
      ? ''
      : value.toString().trim();

  Widget _proposalResponseNote(Map<String, dynamic> msg) {
    final role = (msg['responder_role'] ?? msg['actor_role'] ?? '').toString();
    final who = role.isEmpty ? 'Someone' : role[0].toUpperCase() + role.substring(1);
    final accepted = (msg['decision'] ?? '').toString().toLowerCase().startsWith('accept');
    final subject = msg['is_admin_proposal'] == true ? (accepted ? '@who accepted the Admin proposal' : '@who rejected the Admin proposal') : (accepted ? '@who accepted the proposal' : '@who rejected the proposal');
    final time = _formatNegotiationDateTime(msg['timestamp'] ?? msg['created_at']);
    final onBehalf = adminOnBehalfTitle(msg);
    final line = onBehalf.isNotEmpty
        ? onBehalf
        : subject.trParams({'who': who.tr});
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = accepted
        ? (isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32))
        : (isDark ? const Color(0xFFE57373) : const Color(0xFFC62828));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Center(
        child: Text(
          '$line${time.isNotEmpty ? ' · $time' : ''}',
          key: Key('negotiation-response-${msg['proposal_id'] ?? ''}-$role'),
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
        ),
      ),
    );
  }

  Widget _bubble(BuildContext context, Map<String, dynamic> message) {
    final role =
        (message['actor_role'] ?? message['sender_role'])
            ?.toString()
            .toLowerCase() ??
        '';
    // The server says who wrote it (own messages on the right); older responses fall back to the role.
    final mine = message['is_mine'] is bool
        ? message['is_mine'] as bool
        : widget.isAdmin
        ? role.contains('admin')
        : widget.isBuyer
        ? role == 'buyer'
        : role == 'seller';
    final proposalId = _plain(message['proposal_id']);
    final proposalStatus = _plain(message['proposal_status']).toLowerCase();
    final isAdminProposal = message['is_admin_proposal'] == true;
    final canRespond =
        isAdminProposal &&
        message['is_latest_proposal'] == true &&
        proposalStatus == 'pending' &&
        !widget.isAdmin &&
        widget.allowDecisions &&
        proposalId.isNotEmpty &&
        (_permission(_thread?['can_reject_proposal']) ?? false);
    final canAcceptProposal =
        canRespond && (_permission(_thread?['can_accept_proposal']) ?? false);
    String text(dynamic value) =>
        value == null || value.toString().trim().isEmpty || value == 'null'
        ? ''
        : value.toString();
    final price = text(message['counter_price']);
    final quantity = text(message['counter_quantity']);
    final bags = text(message['counter_bag_count']);
    final packing = text(message['counter_packing_weight_kg']);
    final remark = text(
      message['remark'] ?? message['comment'] ?? message['message'],
    );
    final action = text(message['action']).replaceAll('_', ' ');
    final status = text(message['to_status']).replaceAll('_', ' ');
    // Every changed parameter is shown as its own labelled, highlighted row.
    final changes = <MapEntry<String, String>>[
      if (price.isNotEmpty)
        MapEntry('Target Price'.tr, '₹$price / ${trUnits('${message['price_unit'] ?? ''}')}'),
      if (quantity.isNotEmpty)
        MapEntry('Quantity'.tr, '$quantity ${trUnits('${message['quantity_unit'] ?? ''}')}'),
      if (bags.isNotEmpty) MapEntry('Bags:'.tr, '$bags × $packing ${'KG'.tr}'),
      if (text(message['counter_delivery_from']).isNotEmpty)
        MapEntry(
          'Delivery Date'.tr,
          DeliveryPeriodPicker.periodText(
            text(message['counter_delivery_from']),
            text(message['counter_delivery_to']),
          ),
        ),
    ];
    final body = <String>[
      if (remark.isNotEmpty) remark,
      if (status.isNotEmpty && (price.isNotEmpty || quantity.isNotEmpty))
        'Status: @status'.trParams({'status': trServer(status)}),
    ].join('\n');

    if (changes.isEmpty &&
        (body.isEmpty ||
            body.toLowerCase().startsWith('status') ||
            body.toLowerCase().contains('confirmed'))) {
      final timeRaw = text(
        message['timestamp'] != null &&
                message['timestamp'].toString().isNotEmpty
            ? message['timestamp']
            : message['created_at'],
      );
      return _statusEventBanner(
        context,
        role: role,
        status: status,
        action: action,
        remark: remark,
        time: timeRaw,
      );
    }

    final forParty = adminCounterLabel(message);
    final roleLabel = forParty.isNotEmpty
        ? forParty
        : role.isEmpty
        ? 'System'.tr
        : (role[0].toUpperCase() + role.substring(1)).tr;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: _messageCard(
        context,
        mine: mine,
        title: mine
            ? 'You · @who'.trParams({'who': roleLabel})
            : (forParty.isEmpty ? _senderName(role, roleLabel) : roleLabel),
        kindLabel: proposalId.isNotEmpty && isAdminProposal ? 'Admin Proposal'.tr : '',
        body: body.isEmpty && changes.isEmpty ? action : body,
        changes: changes,
        time:
            message['timestamp']?.toString() ??
            message['created_at']?.toString(),
        proposalStatus: proposalStatus,
        waitingFor: _plain(message['waiting_for']),
        // An Admin proposal tracks the Seller's and the Buyer's answers separately.
        responses: isAdminProposal
            ? [
                MapEntry('Seller response'.tr, _plain(message['seller_response'])),
                MapEntry('Buyer response'.tr, _plain(message['buyer_response'])),
              ]
            : const [],
        onAccept: canAcceptProposal
            ? () => _respondToProposal(proposalId, accept: true)
            : null,
        onReject: canRespond
            ? () => _respondToProposal(proposalId, accept: false)
            : null,
      ),
    );
  }

  static String _titleCase(String value) =>
      value.isEmpty ? '' : value[0].toUpperCase() + value.substring(1).toLowerCase();

  Widget _proposalStatusChip(String status) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color tone = switch (status) {
      'accepted' || 'completed' => const Color(0xFF2E7D32),
      'rejected' || 'cancelled' => const Color(0xFFC62828),
      'countered' => const Color(0xFF546E7A),
      _ => const Color(0xFFB45309),
    };
    return Container(
      key: Key('negotiation-status-$status'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: isDark ? .28 : .12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tone.withValues(alpha: .5)),
      ),
      child: Text(
        trServer(_titleCase(status)),
        style: GoogleFonts.inter(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : tone,
        ),
      ),
    );
  }

  Widget _messageCard(
    BuildContext context, {
    required bool mine,
    required String title,
    required String body,
    required String? time,
    List<MapEntry<String, String>> changes = const [],
    String kindLabel = '',
    String proposalStatus = '',
    String waitingFor = '',
    List<MapEntry<String, String>> responses = const [],
    VoidCallback? onAccept,
    VoidCallback? onReject,
  }) {
    final formattedTime = _formatNegotiationDateTime(time);
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * .78,
      ),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: mine
            ? const Color(0xFFF58220).withValues(alpha: .15)
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(mine ? 16 : 4),
          bottomRight: Radius.circular(mine ? 4 : 16),
        ),
        border: Border.all(
          color: mine
              ? const Color(0xFFF58220).withValues(alpha: .3)
              : Theme.of(context).dividerColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (kindLabel.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                kindLabel,
                key: const Key('negotiation-proposal-kind'),
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFFFFB366)
                      : const Color(0xFFB45309),
                ),
              ),
            ),
          for (final change in changes) ...[
            const SizedBox(height: 6),
            Container(
              key: Key('negotiation-change-${change.key}'),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF58220).withValues(alpha: .14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFF58220).withValues(alpha: .45),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    change.key,
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      // Dark amber on light cards, light amber on dark ones.
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFFFFB366)
                          : const Color(0xFFB45309),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      change.value,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(body, style: GoogleFonts.inter(fontSize: 13, height: 1.35)),
          ],
          if (proposalStatus.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _proposalStatusChip(proposalStatus),
                if (proposalStatus == 'pending' && waitingFor.isNotEmpty)
                  Text(
                    'Waiting for @who'.trParams({'who': trServer(waitingFor)}),
                    style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w500),
                  ),
              ],
            ),
          ],
          for (final response in responses)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${response.key}: ${_titleCase(response.value.isEmpty ? 'pending' : response.value).tr}',
                key: Key('negotiation-${response.key.toLowerCase().replaceAll(' ', '-')}'),
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          if (onAccept != null || onReject != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onAccept != null)
                  ElevatedButton.icon(
                    key: const Key('negotiation-proposal-accept'),
                    onPressed: _sending ? null : onAccept,
                    icon: const Icon(Icons.check, size: 16),
                    label: Text('Accept'.tr),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                if (onAccept != null && onReject != null) const SizedBox(width: 8),
                if (onReject != null)
                  OutlinedButton.icon(
                    key: const Key('negotiation-proposal-reject'),
                    onPressed: _sending ? null : onReject,
                    icon: const Icon(Icons.close, size: 16),
                    label: Text('Reject'.tr),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFC62828),
                      side: const BorderSide(color: Color(0xFFC62828), width: 1.4),
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (formattedTime.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              formattedTime,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
            ),
          ],
        ],
      ),
    );
  }

  Widget _decisionBar(bool canAccept, bool canReject) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          if (canAccept)
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _sending ? null : () => _decide(accept: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    elevation: 1,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.isAdmin
                              ? 'Approve Deal'.tr
                              : widget.isBuyer
                              ? 'Accept'.tr
                              : 'Accept Interest'.tr,
                          maxLines: 1,
                          softWrap: false,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (canAccept && canReject) const SizedBox(width: 12),
          if (canReject)
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _sending ? null : () => _decide(accept: false),
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: Color(0xFFD32F2F),
                  ),
                  label: Text(
                    'Reject'.tr,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFD32F2F),
                    side: const BorderSide(
                      color: Color(0xFFD32F2F),
                      width: 1.5,
                    ),
                    backgroundColor: isDark ? Colors.transparent : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _waitingBar([String? message]) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: Text(
          (message ?? '').isNotEmpty
              ? message!
              : 'Waiting for the other party to respond.'.tr,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _composer(BuildContext context) {
    final rawPriceUnit = _thread?['price_unit']?.toString().toUpperCase() ?? '';
    final priceUnit = rawPriceUnit.isNotEmpty ? rawPriceUnit : 'QTL';
    final rawQuantityUnit =
        _thread?['quantity_unit']?.toString().toUpperCase() ?? '';
    final quantityUnit = rawQuantityUnit.isNotEmpty ? rawQuantityUnit : 'QTL';

    InputDecoration inputDecoration({
      required String label,
      String? hint,
      String? suffixText,
    }) => InputDecoration(
      labelText: label,
      hintText: hint ?? 'Optional'.tr,
      suffixText: suffixText,
      counterText: '',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      filled: true,
      fillColor: Theme.of(context).cardColor,
      labelStyle: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600),
      hintStyle: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade400),
      suffixStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Colors.grey.shade700,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Theme.of(context).dividerColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.6),
        ),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
        borderSide: BorderSide(color: Color(0xFFF58220), width: 1.5),
      ),
    );

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_showPacking && !widget.isBuyer)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _bagsController,
                        keyboardType: TextInputType.number,
                        maxLength: 10,
                        decoration: inputDecoration(
                          label: 'Counter Bags'.tr,
                          hint: 'Optional'.tr,
                          suffixText: 'bags'.tr,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _packingController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        maxLength: 10,
                        decoration: inputDecoration(
                          label: 'Packing Weight'.tr,
                          hint: 'KG',
                          suffixText: 'KG'.tr,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                if (!widget.isBuyer)
                  IconButton(
                    onPressed: () =>
                        setState(() => _showPacking = !_showPacking),
                    icon: Icon(
                      _showPacking
                          ? Icons.inventory_2
                          : Icons.inventory_2_outlined,
                      color: const Color(0xFFF58220),
                    ),
                    tooltip: 'Bags & packing'.tr,
                  ),
                Expanded(
                  child: TextField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    maxLength: 10,
                    decoration: inputDecoration(
                      label: 'Counter Price (₹)'.tr,
                      hint: 'Optional'.tr,
                      suffixText: '/${trUnits(priceUnit)}',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _quantityController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    maxLength: 10,
                    onChanged: (_) {
                      if (_composerError != null) _setComposerError(null);
                    },
                    decoration: inputDecoration(
                      label: 'Counter Qty'.tr,
                      hint: 'Optional'.tr,
                      suffixText: quantityUnit,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DeliveryPeriodPicker(
              label: 'Counter Delivery Period (optional)'.tr,
              from: _counterDeliveryFrom,
              to: _counterDeliveryTo,
              onChanged: (from, to) => setState(() {
                _counterDeliveryFrom = from;
                _counterDeliveryTo = to;
              }),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 13,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.isBuyer
                          ? 'Bags are calculated automatically from the seller\'s packing configuration. You can ask for up to twice the available quantity@value. Free text messages are disabled.'.trParams({'value': (_thread?['max_quantity'] ?? '').toString().isNotEmpty ? ' (${_thread!['max_quantity']} $quantityUnit)' : ''})
                          : "Seller packing changes require both Bags and Packing Weight; quantity is calculated automatically.".tr,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_composerError != null)
              Container(
                key: const Key('counter-error'),
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline, size: 16, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _composerError!,
                        style: GoogleFonts.inter(fontSize: 12, color: Colors.red.shade800, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  _sending ? 'Submitting'.tr : 'Submit Negotiation'.tr,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF58220),
                  foregroundColor: Colors.white,
                  elevation: 1,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// "Waiting for the other party to respond ... You can revise your offer in N s" with a live countdown; when
/// it ends, [onDone] reloads the negotiation so the counter box opens (MoM point 2).
class ReviseCountdownBar extends StatefulWidget {
  const ReviseCountdownBar({super.key, required this.seconds, required this.windowSeconds, required this.onDone});

  final int seconds;
  final int windowSeconds;
  final VoidCallback onDone;

  @override
  State<ReviseCountdownBar> createState() => _ReviseCountdownBarState();
}

class _ReviseCountdownBarState extends State<ReviseCountdownBar> {
  late int _left = widget.seconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left -= 1);
      if (_left <= 0) {
        _timer?.cancel();
        widget.onDone();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = _left < 0 ? 0 : _left;
    return SafeArea(
      top: false,
      child: Container(
        key: const Key('revise-countdown'),
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF0284C7).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF0284C7).withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.hourglass_top_rounded, color: Color(0xFF0284C7)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Waiting for the other party to respond (@windowSeconds s). You can revise your offer in @left s.'.trParams({'windowSeconds': '${widget.windowSeconds}', 'left': '$left'}),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF075985)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
