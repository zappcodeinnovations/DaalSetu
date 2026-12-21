import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/services/realtime_notification_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../routes/app_routes.dart';
import '../../../services/notification_services.dart';
import '../../admin_catalog/view/admin_module_list_screen.dart';
import '../../admin_catalog/view/offer_interests_dialog.dart';
import '../../kyc_users/view/kyc_user_view.dart';
import '../model/admin_notification_model.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class AdminNotificationController extends GetxController with RealtimeRefresh {
  // ── Observables ──────────────────────────────────────────────────────────
  final isLoading = true.obs;
  final isRefreshing = false.obs;
  final isLoadingMore = false.obs;
  final hasMore = true.obs;
  final unreadCount = 0.obs;

  /// Every notification the server has for this user (the All tab's number), not only those loaded.
  final totalCount = 0.obs;
  int _generation = 0;

  final notifications = <AdminNotificationModel>[].obs;
  final filteredNotifications = <AdminNotificationModel>[].obs;

  final selectedFilter = 'All'.obs;
  final searchQuery = ''.obs;

  int _currentPage = 1;
  final int _pageSize = 15;

  final searchController = TextEditingController();
  final scrollController = ScrollController();

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.notificationCreated}, () => fetchNotifications(isRefresh: true));
    debugPrint("🔔 [ADMIN NOTIFICATIONS] Initializing Controller...");
    fetchNotifications();
    fetchUnreadCount();
    _setupPagination();
  }

  @override
  void onClose() {
    searchController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  void _setupPagination() {
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
              scrollController.position.maxScrollExtent - 200 &&
          !isLoadingMore.value &&
          hasMore.value) {
        loadMoreNotifications();
      }
    });
  }

  // The Unread tab asks the server for unread ones only, so it lists all of them, not just those loaded.
  bool get _unreadOnly => selectedFilter.value == 'Unread';

  Future<(List<AdminNotificationModel>, bool)> _readPage(int page) async {
    final unreadOnly = _unreadOnly;
    final response = await NotificationServices.getNotifications(page: page, pageSize: _pageSize, unreadOnly: unreadOnly);
    final raw = response['results'] is List ? response['results'] as List : (response['data'] is List ? response['data'] as List : []);
    final items = raw.map((item) => AdminNotificationModel.fromJson(item is Map<String, dynamic> ? item : {})).toList();
    final pagination = response['pagination'];
    final unread = response['unread_count'];
    if (unread is int) unreadCount.value = unread;
    if (!unreadOnly && pagination is Map && pagination['count'] is int) totalCount.value = pagination['count'] as int;
    return (items, pagination is Map ? pagination['has_next'] == true : items.length >= _pageSize);
  }

  // ── Fetch Notifications (Initial or Refresh) ──────────────────────────────
  Future<void> fetchNotifications({bool isRefresh = false}) async {
    final generation = ++_generation;
    try {
      if (isRefresh) {
        isRefreshing.value = true;
      } else {
        isLoading.value = true;
      }

      final (items, more) = await _readPage(1);
      if (generation != _generation) return;
      _currentPage = 1;
      hasMore.value = more;
      notifications.assignAll(items);
      applyFilters();
    } catch (e) {
      debugPrint("❌ [ADMIN NOTIFICATIONS] Error fetching notifications: $e");
      AppSnackbar.snackbar(
        "Notifications",
        "Failed to load notifications. Pull down to try again.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1E293B),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      );
    } finally {
      if (generation == _generation) {
        isLoading.value = false;
        isRefreshing.value = false;
      }
    }
  }

  // ── Load More Notifications (Infinite Scroll) ─────────────────────────────
  Future<void> loadMoreNotifications() async {
    if (isLoading.value || isLoadingMore.value || !hasMore.value) return;
    final generation = _generation;

    try {
      isLoadingMore.value = true;
      // On the Unread tab, reading one moves the rest up a place: the page is worked out from what is
      // still unread so none is skipped.
      final page = _unreadOnly
          ? notifications.where((n) => !n.isRead).length ~/ _pageSize + 1
          : _currentPage + 1;
      var (items, more) = await _readPage(page);
      if (generation != _generation) return;
      final shown = {for (final n in notifications) n.id};
      var added = items.where((n) => !shown.contains(n.id)).toList();
      var last = page;
      if (added.isEmpty && more) {
        (items, more) = await _readPage(++last);
        if (generation != _generation) return;
        added = items.where((n) => !shown.contains(n.id)).toList();
      }
      _currentPage = last;
      hasMore.value = more && added.isNotEmpty;
      notifications.addAll(added);
      applyFilters();
    } catch (e) {
      debugPrint("❌ [ADMIN NOTIFICATIONS] Error loading more: $e");
    } finally {
      isLoadingMore.value = false;
    }
  }

  // ── Fetch Unread Count ───────────────────────────────────────────────────
  Future<void> fetchUnreadCount() async {
    try {
      final count = await NotificationServices.getUnreadCount(silent: true);
      unreadCount.value = count;
      debugPrint("🔔 [ADMIN NOTIFICATIONS] Live unread count: $count");
    } catch (e) {
      debugPrint("⚠️ [ADMIN NOTIFICATIONS] Error fetching unread count: $e");
    }
  }

  // ── Mark Single As Read ──────────────────────────────────────────────────
  Future<void> markAsRead(AdminNotificationModel item) async {
    if (item.isRead) return;

    // Optimistic UI update
    item.isRead = true;
    notifications.refresh();
    filteredNotifications.refresh();
    if (unreadCount.value > 0) {
      unreadCount.value--;
    }

    try {
      debugPrint("🔔 [ADMIN NOTIFICATIONS] Marking Notification #${item.id} as read on server...");
      await NotificationServices.markAsRead(item.id);
      debugPrint("✅ [ADMIN NOTIFICATIONS] Notification #${item.id} marked as read.");
    } catch (e) {
      debugPrint("⚠️ [ADMIN NOTIFICATIONS] Error marking as read on server: $e");
    }
  }

  // ── Mark All As Read ─────────────────────────────────────────────────────
  Future<void> markAllAsRead() async {
    if (notifications.isEmpty || unreadCount.value == 0) {
      AppSnackbar.snackbar(
        "Notice",
        "All notifications are already marked as read.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1E293B),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        icon: const Icon(Icons.info_outline, color: Colors.white),
        duration: const Duration(seconds: 3),
      );
      return;
    }

    // Optimistic UI update
    for (var n in notifications) {
      n.isRead = true;
    }
    unreadCount.value = 0;
    notifications.refresh();
    filteredNotifications.refresh();

    try {
      debugPrint("🔔 [ADMIN NOTIFICATIONS] Marking all notifications as read...");
      await NotificationServices.markAllAsRead();

      AppSnackbar.snackbar(
        "Success",
        "All notifications marked as read.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF059669),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        icon: const Icon(Icons.done_all_rounded, color: Colors.white),
        duration: const Duration(seconds: 3),
      );
      debugPrint("✅ [ADMIN NOTIFICATIONS] All notifications marked as read successfully.");
    } catch (e) {
      debugPrint("❌ [ADMIN NOTIFICATIONS] Error marking all as read: $e");
      AppSnackbar.snackbar(
        "Error",
        "Failed to mark all as read. Please try again.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFDC2626),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        icon: const Icon(Icons.error_outline, color: Colors.white),
      );
      // Re-fetch to restore actual state
      fetchNotifications(isRefresh: true);
    }
  }

  // ── Filter Selection ─────────────────────────────────────────────────────
  void setFilter(String filter) {
    final wasUnreadOnly = _unreadOnly;
    selectedFilter.value = filter;
    applyFilters();
    if (wasUnreadOnly != _unreadOnly) fetchNotifications();
  }

  void onSearchChanged(String query) {
    searchQuery.value = query.trim().toLowerCase();
    applyFilters();
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
    applyFilters();
  }

  void applyFilters() {
    var list = notifications.toList();

    // Filter by Tab
    if (selectedFilter.value == 'Unread') {
      list = list.where((n) => !n.isRead).toList();
    } else if (selectedFilter.value == 'Trades') {
      list = list.where((n) {
        final t = n.type.toLowerCase();
        return t.contains('contract') || t.contains('deal') || t.contains('challan') || t.contains('offer');
      }).toList();
    } else if (selectedFilter.value == 'System') {
      list = list.where((n) {
        final t = n.type.toLowerCase();
        return t.contains('kyc') || t.contains('system') || t.contains('rfq');
      }).toList();
    }

    // Filter by Search Query
    if (searchQuery.value.isNotEmpty) {
      final q = searchQuery.value;
      list = list.where((n) {
        final titleMatch = n.title.toLowerCase().contains(q);
        final msgMatch = n.message.toLowerCase().contains(q);
        final typeMatch = n.type.toLowerCase().contains(q);
        return titleMatch || msgMatch || typeMatch;
      }).toList();
    }

    filteredNotifications.assignAll(list);
  }

  // ── Offer / Product ID Extractor ─────────────────────────────────────────
  int? extractOfferId(AdminNotificationModel item) {
    // 1. Check direct relatedProduct (e.g. from deal or contract)
    if (item.relatedProduct != null && item.relatedProduct! > 0) {
      return item.relatedProduct;
    }

    // 2. Check redirect_url for query params or path segments
    if (item.redirectUrl != null && item.redirectUrl!.isNotEmpty) {
      final url = item.redirectUrl!;
      final uri = Uri.tryParse(url);
      if (uri != null) {
        final qOffer = uri.queryParameters['offer_id'] ??
            uri.queryParameters['product_id'] ??
            uri.queryParameters['productId'];
        if (qOffer != null) {
          final parsed = int.tryParse(qOffer);
          if (parsed != null && parsed > 0) return parsed;
        }

        final segments = uri.pathSegments;
        final offerIdx = segments.indexOf('offers');
        if (offerIdx != -1 && segments.length > offerIdx + 1) {
          final parsed = int.tryParse(segments[offerIdx + 1]);
          if (parsed != null && parsed > 0) return parsed;
        }
      }

      final match = RegExp(r'(?:offers\/|offer_id=|product_id=)(\d+)').firstMatch(url);
      if (match != null) {
        return int.tryParse(match.group(1)!);
      }
    }

    // 3. Fallback for offer/deal types where referenceId points to offer
    final t = item.type.toLowerCase();
    if (t.contains('offer') || t.contains('deal') || t.contains('interest')) {
      if (item.referenceId != null && item.referenceId! > 0) {
        return item.referenceId;
      }
    }

    return null;
  }

  // ── Smart Tap Navigation ─────────────────────────────────────────────────
  void handleNotificationTap(AdminNotificationModel item) {
    markAsRead(item);

    final t = item.type.toLowerCase();
    final url = (item.redirectUrl ?? '').toLowerCase();
    final offerId = extractOfferId(item);

    debugPrint("🔔 [ADMIN NOTIFICATIONS] Tapped on #${item.id} (Type: $t, Ref: ${item.referenceId}, RelProd: ${item.relatedProduct}, ExtractedOffer: $offerId, Url: $url)");

    // A consignment notice can carry the offer or a negotiation link too: it opens Consignment
    // Management first (ClickUp 14yjutqj8g4).
    if (RealtimeNotificationService.isConsignmentNotice(type: t, title: item.title, url: url)) {
      Get.toNamed(AppRoutes.adminModule('consignments'));
      return;
    }

    // A negotiation link opens that negotiation; the offer's interest list is the fallback.
    final negotiation = RealtimeNotificationService.negotiationTarget(url);
    if (negotiation != null) {
      RealtimeNotificationService.openNegotiation(negotiation.$1, negotiation.$2, 'admin').then((opened) {
        if (!opened) openOfferManagementModal('${negotiation.$1}', title: item.title);
      });
      return;
    }

    // 1. High Priority: If notification is linked to an Offer or Deal, open the detailed Offer Management Modal
    if (offerId != null) {
      openOfferManagementModal(offerId.toString(), title: item.title);
      return;
    }

    // 2. Buyer Requirements (the old Buyer Offers links too): deals waiting for approval open Deal Approvals.
    if (url.contains('tab=approvals') || url.contains('/buyer-offers')) {
      Get.to(() => const AdminModuleListScreen(moduleKey: 'buyer_offers', showAdminDrawer: false));
      return;
    }
    if (url.contains('/rfqs') || url.startsWith('/rfq/')) {
      Get.to(() => const AdminModuleListScreen(moduleKey: 'buyer_requirements', showAdminDrawer: false));
      return;
    }

    // 3. Delivery Challan / Consignment
    if (t.contains('challan') || url.contains('challan') || t.contains('consignment')) {
      Get.toNamed(AppRoutes.adminDeliveryChallans);
      return;
    }

    // 3. KYC Approval Verification
    if (t.contains('kyc') || url.contains('kyc') || url.contains('user')) {
      Get.to(() => KycUsersScreen());
      return;
    }

    // 4. Contract History
    if (t.contains('contract') || url.contains('contract')) {
      Get.toNamed(AppRoutes.adminContractHistory);
      return;
    }

    // 5. Fallback detail sheet
    Get.bottomSheet(
      _buildNotificationDetailSheet(item),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void openOfferManagementModal(String offerId, {String? title}) {
    Get.dialog(
      OfferInterestsDialog(
        offerId: offerId,
        offerTitle: title ?? 'Offer',
      ),
      barrierDismissible: true,
    );
  }

  Widget _buildNotificationDetailSheet(AdminNotificationModel item) {
    final offerId = extractOfferId(item);
    final isDark = Get.isDarkMode;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF334155) : Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: item.accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.iconData, color: item.accentColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trMessage(item.title),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      trTimeAgo(item.displayTime),
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Text(
            trMessage(item.message),
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 24),

          // Action Button to direct admins to the Offer Management Modal
          if (offerId != null) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF58220),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.handshake_outlined),
                label: Text(
                  "Manage Offer (Negotiation, Accept, Reject)".tr,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                onPressed: () {
                  Get.back();
                  openOfferManagementModal(offerId.toString(), title: item.title);
                },
              ),
            ),
            const SizedBox(height: 12),
          ],

          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
                side: BorderSide(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () => Get.back(),
              child: Text("Close".tr),
            ),
          ),
        ],
      ),
    );
  }
}
