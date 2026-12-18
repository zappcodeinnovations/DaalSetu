import 'package:daalsetu/modules/admin_catalog/view/admin_module_list_screen.dart';
import 'package:daalsetu/modules/buyer/offers/view/buyer_request_management_view.dart';
import 'package:daalsetu/modules/seller/rfq/view/seller_rfq_list_view.dart';
import 'package:daalsetu/modules/transporter/bidding/view/transporter_bidding_view.dart';
import 'dart:async';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../modules/seller/notifications/model/notification_model.dart';
import '../modules/products/view/product_detail.dart';
import '../modules/buyer/offers/view/buyer_offers_view.dart';
import '../modules/buyer/branch/view/buyer_branch_view.dart';
import '../modules/buyer/delivery_challan/view/buyer_delivery_challan_view.dart';
import '../modules/seller/products/view/seller_product_view.dart';
import '../modules/seller/products/view/seller_offer_interests_view.dart';
import '../modules/seller/branches/view/seller_branches_view.dart';
import '../modules/seller/challans/view/seller_delivery_challan_view.dart';
import '../modules/seller/notifications/view/seller_notification_view.dart';
import '../modules/admin_notifications/view/admin_notification_view.dart';
import '../modules/contracts/view/contract_view.dart';
import '../modules/contracts/view/contract_details_view.dart';
import '../modules/seller/contracts/view/seller_contract_detail_view.dart';
import '../modules/seller/contracts/view/seller_contracts_view.dart';
import '../services/product_services.dart';
import '../utils/app_preferences.dart';
import '../utils/background_refresh.dart';
import 'notification_services.dart';
import 'realtime_socket.dart';
import 'package:daalsetu/utils/global_error_handler.dart';
import 'package:daalsetu/services/push_notification_service.dart';
import '../modules/buyer/branch/controller/buyer_branch_controller.dart';
import '../modules/seller/branches/controller/seller_branch_controller.dart';
import '../modules/branches/controller/branch_controller.dart';
import '../modules/buyer/delivery_challan/view/buyer_delivery_challan_detail_view.dart';
import '../modules/seller/delivery/view/seller_challan_details_view.dart';
import '../routes/app_routes.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import '../modules/admin_catalog/view/negotiation_page.dart';
import '../modules/products/model/offer_interest_model.dart';
import '../modules/shared/view/offer_interest_negotiation_chat_view.dart';
import 'buyer_services.dart';
import '../modules/kyc/view/my_kyc_view.dart';
import '../modules/buyer/offers/controller/buyer_offers_controller.dart';
import 'package:flutter/widgets.dart';

class RealtimeNotificationService extends GetxService {
  static RealtimeNotificationService get to => Get.find<RealtimeNotificationService>();

  Timer? _pollingTimer;
  RealtimeListener? _liveListener;
  final Set<int> _knownNotificationIds = {};
  final Set<int> _dismissedNotificationIds = {};
  bool _isFirstCheck = true;
  bool _storageLoaded = false;
  int _pollingGeneration = 0;
  String? _storageUserId;

  final RxInt unreadCount = 0.obs;
  final RxList<AppNotificationModel> latestNotifications = <AppNotificationModel>[].obs;
  final RxBool isPolling = false.obs;

  /// Currently visible notification banner at the top of the screen
  final Rx<AppNotificationModel?> activeBannerNotification = Rx<AppNotificationModel?>(null);
  final List<AppNotificationModel> _bannerQueue = [];

  static const String _seenIdsPrefKey = "seen_realtime_notification_ids";
  static const String _dismissedIdsPrefKey =
      "dismissed_realtime_notification_ids";

  @override
  void onInit() {
    super.onInit();
    _initService();
  }

  @override
  void onClose() {
    stopPolling();
    super.onClose();
  }

  Future<void> _initService() async {
    // Signed out (login screen): nothing to poll; login starts polling.
    final token = await AppPreferences.getAccessToken();
    if (token == null || token.isEmpty) return;
    await _loadSeenIdsFromStorage();
    startPolling();
  }

  /// Start polling every 5 seconds for responsive real-time notifications
  void startPolling() {
    stopPolling();
    // Signed in: make sure this phone receives push notifications even when the app is closed.
    PushNotificationService.registerForCurrentUser();
    isPolling.value = true;
    // Live updates (WebSocket): a new notification is checked at once; the screens listen too.
    RealtimeSocket.instance.connect();
    _liveListener ??= RealtimeSocket.instance.listen(
      {RealtimeSocket.notificationCreated},
      () => _checkNotifications(),
      debounce: const Duration(milliseconds: 300),
    );
    _checkNotifications(); // Immediate initial check
    var ticks = 0;
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      ticks++;
      // Screen off: Android blocks background network, so skip instead of failing. While the socket
      // is up it brings new notifications at once; the poll is then only a 30 s safety net.
      final socketUp = RealtimeSocket.instance.connected.value;
      if (AppForeground.isActive && (!socketUp || ticks % 6 == 0)) {
        _checkNotifications();
      }
    });
  }

  /// Stop polling
  void stopPolling() {
    _pollingGeneration++;
    _pollingTimer?.cancel();
    _pollingTimer = null;
    isPolling.value = false;
  }

  /// Manual refresh
  Future<void> refreshNow() async {
    await _checkNotifications();
  }

  /// Reset state on logout
  void clearOnLogout() {
    stopPolling();
    _liveListener?.cancel();
    _liveListener = null;
    RealtimeSocket.instance.disconnect();
    activeBannerNotification.value = null;
    _bannerQueue.clear();
    _knownNotificationIds.clear();
    _dismissedNotificationIds.clear();
    _isFirstCheck = true;
    _storageLoaded = false;
    _storageUserId = null;
    unreadCount.value = 0;
    latestNotifications.clear();
  }

  /// Load persisted seen notification IDs from SharedPreferences
  Future<void> _loadSeenIdsFromStorage() async {
    try {
      final userId = await AppPreferences.getUserId();
      if (userId == null || userId.isEmpty) {
        _storageLoaded = true;
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('${_seenIdsPrefKey}_$userId') ?? [];
      final dismissed =
          prefs.getStringList('${_dismissedIdsPrefKey}_$userId') ?? [];
      _knownNotificationIds.clear();
      _dismissedNotificationIds.clear();
      _knownNotificationIds.addAll(list.map((e) => int.tryParse(e)).whereType<int>());
      _dismissedNotificationIds.addAll(
        dismissed.map((e) => int.tryParse(e)).whereType<int>(),
      );
      _storageUserId = userId;
      _storageLoaded = true;
    } catch (_) {
      _storageLoaded = true;
    }
  }

  /// Save known notification IDs to SharedPreferences
  Future<void> _saveSeenIdsToStorage() async {
    try {
      final userId = _storageUserId ?? await AppPreferences.getUserId();
      if (userId == null || userId.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      final idsToSave = _knownNotificationIds.toList();
      if (idsToSave.length > 250) {
        idsToSave.removeRange(0, idsToSave.length - 250);
      }
      await prefs.setStringList(
        '${_seenIdsPrefKey}_$userId',
        idsToSave.map((e) => e.toString()).toList(),
      );
    } catch (_) {}
  }

  Future<void> _saveDismissedIdsToStorage() async {
    try {
      final userId = _storageUserId ?? await AppPreferences.getUserId();
      if (userId == null || userId.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      final idsToSave = _dismissedNotificationIds.toList();
      if (idsToSave.length > 250) {
        idsToSave.removeRange(0, idsToSave.length - 250);
      }
      await prefs.setStringList(
        '${_dismissedIdsPrefKey}_$userId',
        idsToSave.map((e) => e.toString()).toList(),
      );
    } catch (_) {}
  }

  bool _isCurrentPoll(int generation, int sessionVersion) =>
      isPolling.value &&
      generation == _pollingGeneration &&
      sessionVersion == AppPreferences.sessionVersion;

  static const _pageSize = 10;

  /// Popups for one check; anything older stays in the list and in the unread count.
  static const maxPopups = 3;

  bool _checking = false;
  bool _checkAgain = false;

  /// One check at a time: a live event during a check asks for one more after it.
  Future<void> _checkNotifications() async {
    if (_checking) {
      _checkAgain = true;
      return;
    }
    _checking = true;
    try {
      await BackgroundRefresh.run(_readNotifications);
    } finally {
      _checking = false;
    }
    if (_checkAgain) {
      _checkAgain = false;
      await _checkNotifications();
    }
  }

  /// Check notifications from API
  Future<void> _readNotifications() async {
    try {
      if (!isPolling.value) return;
      final generation = _pollingGeneration;
      final sessionVersion = AppPreferences.sessionVersion;
      final token = await AppPreferences.getAccessToken();
      if (token == null || token.isEmpty) {
        return;
      }

      final userId = await AppPreferences.getUserId();
      if (!_isCurrentPoll(generation, sessionVersion)) return;
      if (_storageUserId != userId) {
        _storageLoaded = false;
        _isFirstCheck = true;
      }

      // Ensure storage was loaded before checking
      if (!_storageLoaded) {
        await _loadSeenIdsFromStorage();
      }
      if (!_isCurrentPoll(generation, sessionVersion)) return;

      // 1. Fetch latest notifications
      final res = await NotificationServices.getNotifications(page: 1, pageSize: _pageSize, silent: true);
      if (!_isCurrentPoll(generation, sessionVersion)) return;
      final rawList = (res['results'] is List)
          ? res['results'] as List
          : ((res['data'] is List)
              ? res['data'] as List
              : (res is List ? res as List : []));
      final items = rawList
          .whereType<Map<String, dynamic>>()
          .map((e) => AppNotificationModel.fromJson(e))
          .toList();

      latestNotifications.assignAll(items);

      // 2. Fetch unread count from API and cross-check
      try {
        final count = await NotificationServices.getUnreadCount(silent: true);
        if (!_isCurrentPoll(generation, sessionVersion)) return;
        unreadCount.value = count;
      } catch (_) {
        unreadCount.value = items.where((n) => n.isRead == false).length;
      }

      // If all notifications are read, force count to 0 if API is out of sync. Only when this page holds
      // all of them: older unread ones are not in it.
      if (items.isNotEmpty && items.length < _pageSize && items.every((n) => n.isRead == true)) {
        unreadCount.value = 0;
      }

      // First run handling:
      if (_isFirstCheck) {
        _isFirstCheck = false;
        final prefs = await SharedPreferences.getInstance();
        final hadPriorHistory = userId != null &&
            prefs.containsKey('${_seenIdsPrefKey}_$userId');

        if (!hadPriorHistory) {
          // Cold fresh install: Seed all existing items so user isn't flooded with old history
          for (var n in items) {
            if (n.id != null) {
              _knownNotificationIds.add(n.id!);
            }
          }
          await _saveSeenIdsToStorage();
          return;
        }
      }

      // Identify newly arrived notifications that haven't been shown yet
      final List<AppNotificationModel> newNotifications = [];
      for (var n in items) {
        if (n.id != null && !_knownNotificationIds.contains(n.id!)) {
          _knownNotificationIds.add(n.id!);
          // Only show banner for unread notifications
          if (n.isRead != true) {
            newNotifications.add(n);
          }
        }
      }

      if (newNotifications.isNotEmpty) {
        await _saveSeenIdsToStorage();
        // e.g. "KYC Approved": the locks and the dashboard message change at once, no restart needed.
        if (!_isFirstCheck) KycStatusGate.refreshAccount();
        // Check if any new notification is branch-related and notify branch controllers immediately
        for (var newNotif in newNotifications) {
          if (isBranchNotification(newNotif)) {
            notifyBranchControllers(newNotif);
          }
        }
        // Enqueue pop-up banners for the newest ones (oldest first so order is preserved)
        for (var newNotif in popupsFor(newNotifications).reversed) {
          enqueueBanner(newNotif);
        }
      }
    } catch (_) {
      // Keep silent for background polling
    }
  }

  /// Which of the new notifications (newest first) pop up: the ones with something to read, at most
  /// [maxPopups], so coming back after a while does not bury the screen in banners.
  static List<AppNotificationModel> popupsFor(List<AppNotificationModel> newest) => newest
      .where((n) => '${n.title ?? ''}${n.message ?? ''}'.trim().isNotEmpty)
      .take(maxPopups)
      .toList();

  /// Check whether a notification is related to branch network
  static bool isBranchNotification(AppNotificationModel notification) {
    final title = (notification.title ?? "").toLowerCase();
    final message = (notification.message ?? "").toLowerCase();
    final type = (notification.type ?? "").toLowerCase();
    final url = (notification.redirectUrl ?? "").toLowerCase();

    return type.contains('branch') ||
        title.contains('branch') ||
        message.contains('branch') ||
        url.contains('branch');
  }

  /// Triggers immediate refresh on all active branch controllers
  static void notifyBranchControllers(AppNotificationModel notification) {
    try {
      if (Get.isRegistered<BuyerBranchController>()) {
        Get.find<BuyerBranchController>().handleBranchNotification(notification);
      }
      if (Get.isRegistered<SellerBranchController>()) {
        Get.find<SellerBranchController>().fetchBranches();
      }
      if (Get.isRegistered<BranchController>()) {
        Get.find<BranchController>().fetchBranches();
      }
    } catch (_) {}
  }

  /// Show floating real-time banner on top of the screen (Instance or Static)
  static void showNotificationPopup(AppNotificationModel notification) {
    if (Get.isRegistered<RealtimeNotificationService>()) {
      RealtimeNotificationService.to.enqueueBanner(notification);
    }
  }

  /// Enqueue notification banner for display
  void enqueueBanner(AppNotificationModel notification) {
    // Ignore late API/controller events after logout stopped polling.
    if (!isPolling.value) return;
    if (notification.id != null &&
        _dismissedNotificationIds.contains(notification.id)) {
      return;
    }
    if (isBranchNotification(notification)) {
      notifyBranchControllers(notification);
    }

    if (activeBannerNotification.value == null) {
      activeBannerNotification.value = notification;
    } else {
      // Avoid duplicate banner in queue
      final isAlreadyQueued = _bannerQueue.any((n) => n.id == notification.id && n.id != null);
      if (!isAlreadyQueued && activeBannerNotification.value?.id != notification.id) {
        _bannerQueue.add(notification);
      }
    }
  }

  /// Dismiss current banner and show next in queue if available
  void dismissCurrentBanner() {
    final dismissedId = activeBannerNotification.value?.id;
    if (dismissedId != null) {
      _knownNotificationIds.add(dismissedId);
      _dismissedNotificationIds.add(dismissedId);
      _bannerQueue.removeWhere((item) => item.id == dismissedId);
      unawaited(_saveSeenIdsToStorage());
      unawaited(_saveDismissedIdsToStorage());
    }
    if (_bannerQueue.isNotEmpty) {
      activeBannerNotification.value = _bannerQueue.removeAt(0);
    } else {
      activeBannerNotification.value = null;
    }
  }

  /// User tapped the notification banner card
  Future<void> onBannerTapped(AppNotificationModel notification) async {
    dismissCurrentBanner();

    // Mark as read immediately in background
    if (notification.id != null && notification.isRead != true) {
      // Quietly: if it fails, the next check shows it as unread again.
      unawaited(BackgroundRefresh.run(() => NotificationServices.markAsRead(notification.id!))
          .catchError((_) {}));
      if (unreadCount.value > 0) {
        unreadCount.value--;
      }
    }

    await navigateToTarget(notification);
  }

  /// Trigger a pop-up banner directly for a product
  void triggerProductBanner({
    required int productId,
    required String title,
    String? message,
  }) {
    final notif = AppNotificationModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: "New Product Added",
      message: message ?? "New product added: $title",
      type: "product",
      relatedProduct: productId,
      timeAgo: "Just now",
      isRead: false,
    );
    enqueueBanner(notif);
  }

  static bool _isNavigating = false;

  /// (offer id, interest id) of a `/products/<id>/interests/<id>/negotiation/` link.
  /// A consignment notice ("Consignment Ready", ready for loading). It can also carry the offer or a
  /// negotiation link, so it is checked before those (ClickUp 14yjutqj8g4).
  static bool isConsignmentNotice({String? type, String? title, String? url}) {
    final t = (type ?? '').toLowerCase();
    final heading = (title ?? '').toLowerCase();
    final link = (url ?? '').toLowerCase();
    return t.contains('consignment') ||
        heading.contains('consignment') ||
        heading.contains('ready for loading') ||
        link.contains('/consignment');
  }

  static (int, int)? negotiationTarget(String url) {
    final match = RegExp(r'/products/(\d+)/interests/(\d+)/negotiation').firstMatch(url);
    if (match == null) return null;
    return (int.parse(match.group(1)!), int.parse(match.group(2)!));
  }

  /// Opens one negotiation for whoever is signed in; the thread says which side the viewer is on.
  /// False when it cannot be read (closed to this user, offline), so the usual routing can follow.
  static Future<bool> openNegotiation(int productId, int interestId, String role) async {
    try {
      final raw = (await BuyerServices.getOfferInterestThread(productId, interestId))['data'];
      if (raw is! Map) return false;
      final thread = Map<String, dynamic>.from(raw);
      final viewer = thread['viewer_role']?.toString() ?? '';
      final offerTitle = thread['product_title']?.toString() ?? 'Offer';
      if (viewer == 'admin') {
        Get.to(
          () => NegotiationPage(
            offerId: '$productId',
            offerTitle: offerTitle,
            availableStock: thread['seller_offer_quantity']?.toString(),
            sellerOfferAmount: thread['seller_offer_amount']?.toString(),
            interest: OfferInterestModel.fromJson(thread),
          ),
          preventDuplicates: false,
        );
      } else {
        Get.to(
          () => OfferInterestNegotiationChatView(
            productId: productId,
            interestId: interestId,
            isBuyer: viewer.isEmpty ? role != 'seller' : viewer == 'buyer',
            title: offerTitle,
          ),
          preventDuplicates: false,
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The offer page with Submit Offer, and the form already open unless the Buyer sent an offer before.
  /// False when the offer is not in the Buyer's list, so the usual routing can follow.
  static Future<bool> _openNewOffer(int productId) async {
    try {
      final controller = Get.isRegistered<BuyerOffersController>(tag: 'all')
          ? Get.find<BuyerOffersController>(tag: 'all')
          : Get.put(BuyerOffersController(offerType: 'all'), tag: 'all');
      await controller.fetchOffers(silent: true);
      final offer = controller.offersList
          .firstWhereOrNull((o) => !o.isRfq && (o.productId ?? o.id) == productId);
      if (offer == null) return false;
      final submit = buyerSubmitOfferCallback(offer);
      Get.to(
        () => ProductDetailScreen(
          productId: productId,
          onSubmitOffer: submit,
          isOfferSubmitted: buyerOfferSubmittedCheck(offer),
          isResubmit: offer.hasSubmittedOffer,
        ),
        preventDuplicates: false,
      );
      if (submit != null && !buyerOfferSubmittedCheck(offer)()) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final context = Get.overlayContext;
          if (context != null && context.mounted) submit(context);
        });
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Deep link and redirect the user to the relevant screen based on notification content
  static Future<void> navigateToTarget(AppNotificationModel notification) async {
    if (_isNavigating) return;
    _isNavigating = true;
    Future.delayed(const Duration(milliseconds: 500), () => _isNavigating = false);

    try {
      final title = (notification.title ?? "").toLowerCase();
      final message = (notification.message ?? "").toLowerCase();
      final type = (notification.type ?? "").toLowerCase();
      final url = notification.redirectUrl ?? "";
      final role = (await AppPreferences.getRole() ?? "").trim().toLowerCase();

      // 0. A delivery challan link (e.g. "Dispatch Bill Uploaded") opens that challan,
      //    not a contract: its reference id is not a contract id.
      final challanMatch = RegExp(r'/delivery-challan/(\d+)').firstMatch(url);
      if (challanMatch != null && role != 'transporter') {
        final challanId = int.parse(challanMatch.group(1)!);
        if (role == 'seller') {
          Get.to(() => SellerChallanDetailsView(challanId: challanId), preventDuplicates: false);
        } else if (role == 'buyer' || role == 'both_sellerandbuyer') {
          Get.to(() => BuyerDeliveryChallanDetailView(), arguments: challanId, preventDuplicates: false);
        } else {
          Get.toNamed(AppRoutes.adminDCDetails, arguments: challanId);
        }
        return;
      }

      // An Admin's consignment notice opens Consignment Management, not the offer's negotiation.
      const tradingRoles = {'seller', 'buyer', 'both_sellerandbuyer', 'transporter'};
      if (role.isNotEmpty &&
          !tradingRoles.contains(role) &&
          isConsignmentNotice(type: type, title: title, url: url)) {
        Get.toNamed(AppRoutes.adminModule('consignments'), preventDuplicates: false);
        return;
      }

      // The account's own notices: a rejected or returned KYC opens My KYC; a decided company, and an approved
      // KYC (which asks to register one), open the company screen.
      if (url.startsWith('/kyc/my') || title == 'kyc rejected' || title == 'kyc resubmission required') {
        Get.to(() => const MyKycView(), preventDuplicates: false);
        return;
      }
      if (url.startsWith('/masters/registered-company') && !url.contains('approval_status=pending')) {
        Get.toNamed(
          role == 'transporter' ? AppRoutes.transporterCompany : AppRoutes.sellerCompany,
          preventDuplicates: false,
        );
        return;
      }

      // Transporters cannot open contract details. Freight notifications (price set,
      // counter offer, bid update, dispatch bill) open their bidding screen instead.
      if (role == 'transporter' &&
          (url.contains('/transporter/') ||
              title.contains('transport') ||
              title.contains('dispatch bill'))) {
        final goesToMyDeals = url.contains('my-bids') ||
            title.contains('bid update') ||
            title.contains('dispatch bill');
        Get.to(
          () => TransporterBiddingView(initialTab: goesToMyDeals ? 1 : 0),
          preventDuplicates: false,
        );
        return;
      }

      // Buyer Requirements links (/rfqs/, /rfq/<id>/ and the old Buyer Offers page merged into it) open the
      // requirements list of the signed-in role: a requirement that was deleted since never ends on an error.
      final link = url.toLowerCase();
      if (role != 'transporter' && RegExp(r'^/(rfqs?|buyer-offers)(/|\?|$)').hasMatch(link)) {
        final asSeller = role == 'seller' ||
            (role == 'both_sellerandbuyer' &&
                (link.contains('tab=incoming') ||
                    title == "buyer's requirement" ||
                    title.contains('new broadcast requirement')));
        if (asSeller) {
          Get.to(() => const SellerRfqListView(), preventDuplicates: false);
        } else if (role == 'buyer' || role == 'both_sellerandbuyer') {
          Get.to(
            () => const BuyerRequestManagementView(mode: BuyerRequestMode.requirements, wrapInScaffold: true),
            preventDuplicates: false,
          );
        } else {
          final approvals = link.contains('tab=approvals') || link.startsWith('/buyer-offers');
          Get.to(
            () => AdminModuleListScreen(
              moduleKey: approvals ? 'buyer_offers' : 'buyer_requirements',
              showAdminDrawer: false,
            ),
            preventDuplicates: false,
          );
        }
        return;
      }

      // A negotiation link (counter offer, proposal answers) and a Buyer's "Offer Accepted" open that
      // negotiation, not the offer's details.
      if (role != 'transporter') {
        var negotiation = negotiationTarget(url);
        final interestId = notification.referenceId;
        final offerId = notification.productTargetId;
        if (negotiation == null && type == 'interest' && title == 'offer accepted' && role != 'seller' &&
            offerId != null && interestId != null && interestId > 0) {
          negotiation = (offerId, interestId);
        }
        if (negotiation != null && await openNegotiation(negotiation.$1, negotiation.$2, role)) return;
      }

      // A Seller's new offer has no negotiation yet: the Buyer lands on the offer with the form to answer it open.
      if (type == 'product' && title == 'new product added' && (role == 'buyer' || role == 'both_sellerandbuyer')) {
        final offerId = notification.productTargetId ??
            int.tryParse(RegExp(r'[?&]manage_product=(\d+)').firstMatch(url)?.group(1) ?? '');
        if (offerId != null && await _openNewOffer(offerId)) return;
      }

      // 1. Try to extract contract or deal ID first if notification relates to contract, deal, or accepted offer
      final isContractOrDeal = type.contains('contract') ||
          type.contains('deal') ||
          title.contains('contract') ||
          title.contains('deal') ||
          message.contains('contract') ||
          message.contains('deal') ||
          type.contains('offer_accepted') ||
          type.contains('buyer_offer_accepted') ||
          title.contains('offer accepted') ||
          message.contains('offer accepted') ||
          message.contains('accepted seller response');

      int? contractId;
      if (isContractOrDeal) {
        // A contract link (/contracts/?contract_id=12 or /contracts/12/) is the surest id.
        final linkMatch = RegExp(r'contract_id=(\d+)').firstMatch(url) ??
            RegExp(r'/(?:contracts|mobile/contracts|deals)/(\d+)').firstMatch(url);
        if (linkMatch != null) contractId = int.tryParse(linkMatch.group(1)!);
        // The reference id is a contract id only for contract / deal notifications;
        // interest / offer notifications carry an interest or product id.
        final typeIsContract = type.contains('contract') || type.contains('deal');
        if (typeIsContract) contractId ??= notification.referenceId;
        // Check url for contract or deal ID (e.g. /contracts/12/ or /mobile/contracts/12/ or /deals/12/)
        if (contractId == null && url.isNotEmpty) {
          final contractMatch = RegExp(r'/(?:contracts|mobile/contracts|deals)/(\d+)').firstMatch(url);
          if (contractMatch != null) {
            contractId = int.tryParse(contractMatch.group(1)!);
          }
        }
        // Check message for contract or deal ID (e.g. Contract #12, Deal #12, Contract ID: 12)
        if (contractId == null && notification.message != null) {
          final contractMatch = RegExp(r'(?:contract[:\s#]+|deal[:\s#]+)(\d+)', caseSensitive: false).firstMatch(notification.message!);
          if (contractMatch != null) {
            contractId = int.tryParse(contractMatch.group(1)!);
          }
        }
        // No contract id on an interest / offer notification: open its offer instead (below).
        if (contractId == null && !typeIsContract) {
          // fall through to the product / offer routing
        } else
        // Redirect directly to the Contract Details page
        if (role == 'seller') {
          if (contractId != null && contractId > 0) {
            Get.to(() => SellerContractDetailView(contractId: contractId!), preventDuplicates: false);
          } else {
            Get.to(() => const SellerContractsView(), preventDuplicates: false);
          }
          return;
        } else {
          // Buyer / Admin / general user
          if (contractId != null && contractId > 0) {
            Get.to(() => const ContractDetailScreen(), arguments: contractId, preventDuplicates: false);
          } else {
            Get.to(() => const ContractsScreen(), preventDuplicates: false);
          }
          return;
        }
      }

      // 2. Try to extract product/offer ID
      int? productId = notification.productTargetId;

      // Check url regex
      if (productId == null && url.isNotEmpty) {
        final match = RegExp(r'/(?:products|offers)/(\d+)(?:/|\?|#|$)').firstMatch(url);
        if (match != null) {
          productId = int.tryParse(match.group(1)!);
        }
      }

      // Check message regex for ID (e.g. ID: 129 or #129)
      if (productId == null && notification.message != null) {
        final match = RegExp(r'(?:product|offer)\s*(?:id)?[:\s#]+(\d+)', caseSensitive: false).firstMatch(notification.message!);
        if (match != null) {
          productId = int.tryParse(match.group(1)!);
        }
      }

      // Interest notifications reference the ProductInterest record, while
      // related_product (or manage_product in the URL) identifies the offer.
      final isInterest = type.contains('interest') ||
          title.contains('interest') ||
          message.contains('interest');
      if (isInterest && role == 'seller') {
        int? offerId = notification.productTargetId;
        if (offerId == null && url.isNotEmpty) {
          final match = RegExp(r'[?&]manage_product=(\d+)').firstMatch(url);
          if (match != null) {
            offerId = int.tryParse(match.group(1)!);
          }
        }

        if (offerId != null && offerId > 0) {
          Get.to(() => const SellerOfferInterestsView(), arguments: offerId, preventDuplicates: false);
        } else {
          Get.to(() => const SellerProductView(), preventDuplicates: false);
        }
        return;
      }

      // Is Product / Offer related?
      final isProductOrOffer = type.contains('product') ||
          type.contains('offer') ||
          title.contains('product') ||
          title.contains('offer') ||
          message.contains('product') ||
          message.contains('offer');

      if (isProductOrOffer) {
        if (productId != null && productId > 0) {
          Get.to(() => ProductDetailScreen(productId: productId!), preventDuplicates: false);
          return;
        }

        // If ID not found directly in notification, try searching product by title from message
        // e.g. "New product added: toor dal" -> "toor dal"
        final rawMsg = notification.message ?? "";
        String candidateTitle = "";
        if (rawMsg.contains(":")) {
          candidateTitle = rawMsg.split(":").last.trim().toLowerCase();
        } else if (rawMsg.isNotEmpty) {
          candidateTitle = rawMsg.trim().toLowerCase();
        }

        if (candidateTitle.isNotEmpty) {
          try {
            final products = await ProductService.getProducts();
            final match = products.firstWhereOrNull((p) {
              final pTitle = p.title.toLowerCase().trim();
              return pTitle == candidateTitle ||
                  pTitle.contains(candidateTitle) ||
                  candidateTitle.contains(pTitle);
            });
            if (match != null) {
              Get.to(() => ProductDetailScreen(productId: match.id), preventDuplicates: false);
              return;
            }
          } catch (_) {}
        }

        // Role-based Fallback for Products / Offers
        if (role == 'seller') {
          Get.to(() => const SellerProductView(), preventDuplicates: false);
        } else {
          Get.to(() => const BuyerOffersView(), preventDuplicates: false);
        }
        return;
      }

      // Branch related
      if (type.contains('branch') || title.contains('branch') || message.contains('branch')) {
        notifyBranchControllers(notification);
        if (role == 'seller') {
          Get.to(() => const SellerBranchesView(), preventDuplicates: false);
        } else {
          Get.to(() => const BuyerBranchView(), preventDuplicates: false);
        }
        return;
      }

      // Challan / Transport related
      if (type.contains('challan') ||
          type.contains('transport') ||
          title.contains('challan') ||
          title.contains('dispatch') ||
          message.contains('challan') ||
          message.contains('dispatch')) {
        if (role == 'seller') {
          Get.to(() => const SellerDeliveryChallanView(), preventDuplicates: false);
        } else {
          Get.to(() => const BuyerDeliveryChallanView(), preventDuplicates: false);
        }
        return;
      }

      // Default Fallback: Open Notifications View if not already on it
      final currentRoute = Get.currentRoute.toLowerCase();
      final isAlreadyOnNotif = currentRoute.contains('notification');
      if (!isAlreadyOnNotif) {
        if (role == 'admin') {
          Get.to(() => const AdminNotificationView(), preventDuplicates: false);
        } else {
          Get.to(() => const SellerNotificationView(), preventDuplicates: false);
        }
      }
    } catch (_) {
      // In case of any navigation error, fall back safely to notification view if not already on it
      try {
        final currentRoute = Get.currentRoute.toLowerCase();
        if (!currentRoute.contains('notification')) {
          Get.to(() => const SellerNotificationView(), preventDuplicates: false);
        }
      } catch (_) {}
    }
  }
}
