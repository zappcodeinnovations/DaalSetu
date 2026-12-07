import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../model/notification_model.dart';
import '../../../../services/notification_services.dart';
import '../../../../services/realtime_notification_service.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class SellerNotificationController extends GetxController with RealtimeRefresh {
  var isLoading = true.obs;
  var notificationsList = <AppNotificationModel>[].obs;
  var unreadCount = 0.obs;

  /// The list loads a page at a time.
  var hasMore = false.obs;
  var isLoadingMore = false.obs;
  int _page = 1;

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.notificationCreated}, () => fetchNotifications(silent: true));
    fetchNotifications();
    fetchUnreadCount();
  }

  Future<(List<AppNotificationModel>, bool)> _readPage(int page) async {
    final res = await NotificationServices.getNotifications(page: page);
    final raw = res['results'] is List ? res['results'] as List : (res['data'] is List ? res['data'] as List : []);
    final pagination = res['pagination'];
    return (
      raw.whereType<Map<String, dynamic>>().map((e) => AppNotificationModel.fromJson(e)).toList(),
      pagination is Map && pagination['has_next'] == true,
    );
  }

  Future<void> fetchNotifications({bool silent = false}) async {
    // A background reload leaves a list that was scrolled further as it is.
    if (silent && (_page > 1 || isLoadingMore.value)) return;
    try {
      if (!silent) isLoading(true);
      final (items, more) = await _readPage(1);
      _page = 1;
      hasMore(more);
      notificationsList.value = items;
    } catch (e) {
      // Keep quiet or log error
    } finally {
      isLoading(false);
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value || isLoadingMore.value) return;
    isLoadingMore(true);
    try {
      final (items, more) = await _readPage(_page + 1);
      _page += 1;
      hasMore(more);
      final shown = {for (final n in notificationsList) n.id};
      notificationsList.addAll(items.where((n) => !shown.contains(n.id)));
    } catch (_) {
      // Left as it is; the button stays for another try.
    } finally {
      isLoadingMore(false);
    }
  }

  Future<void> fetchUnreadCount() async {
    try {
      final count = await NotificationServices.getUnreadCount();
      unreadCount.value = count;
    } catch (_) {}
  }

  Future<void> markAsRead(int notificationId) async {
    try {
      // Optimistic in-place update so the list does not reload or flicker
      final index = notificationsList.indexWhere((n) => n.id == notificationId);
      if (index != -1 && notificationsList[index].isRead != true) {
        final current = notificationsList[index];
        notificationsList[index] = AppNotificationModel(
          id: current.id,
          title: current.title,
          message: current.message,
          role: current.role,
          type: current.type,
          referenceId: current.referenceId,
          relatedProduct: current.relatedProduct,
          redirectUrl: current.redirectUrl,
          isRead: true,
          createdAt: current.createdAt,
          timeAgo: current.timeAgo,
        );
        notificationsList.refresh();
        if (unreadCount.value > 0) {
          unreadCount.value--;
        }
      }

      await NotificationServices.markAsRead(notificationId);
      if (Get.isRegistered<RealtimeNotificationService>()) {
        RealtimeNotificationService.to.refreshNow();
      }
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    try {
      await NotificationServices.markAllAsRead();
      AppSnackbar.snackbar("Success", "All notifications marked as read", snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.green, colorText: Colors.white);
      fetchNotifications();
      fetchUnreadCount();
      if (Get.isRegistered<RealtimeNotificationService>()) {
        RealtimeNotificationService.to.refreshNow();
      }
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString(), snackPosition: SnackPosition.BOTTOM);
    }
  }
}

