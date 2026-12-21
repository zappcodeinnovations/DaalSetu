import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../model/admin_challan_model.dart';
import '../service/admin_dc_service.dart';
import '../../../utils/app_snackbar.dart';
import '../../../utils/challan_filter.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class AdminDCListController extends GetxController with RealtimeRefresh {
  final isLoading = false.obs;
  final isRefreshing = false.obs;
  final errorMessage = ''.obs;

  final challans = <AdminChallanModel>[].obs;
  final filteredChallans = <AdminChallanModel>[].obs;

  final filter = const ChallanFilter().obs;

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.challanUpdated, RealtimeSocket.notificationCreated}, () => fetchChallans(isRefresh: true));
    // The dashboard's Pending Dispatches card opens the draft challans it counts.
    final args = Get.arguments;
    if (args is Map && args['status'] is String) {
      final status = args['status'] == 'pending' ? 'draft' : args['status'] as String;
      if (ChallanFilter.statuses.containsKey(status)) filter.value = ChallanFilter(status: status);
    }
    fetchChallans();
  }

  /// The companies the loaded challans show, for the company dropdown.
  List<String> get companies {
    final names = {for (final c in challans) c.companyName}..remove('');
    return names.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  // ── Reactive KPI Counts ──────────────────────────────────────────────────
  int get totalCount => challans.length;

  int get pendingCount => challans.where((c) {
        final s = (c.status ?? '').toLowerCase();
        return s == 'pending' || s == 'draft' || s.isEmpty;
      }).length;

  int get dispatchedCount => challans.where((c) {
        final s = (c.status ?? '').toLowerCase();
        return s == 'dispatched' || s == 'in_transit';
      }).length;

  int get deliveredCount => challans.where((c) {
        final s = (c.status ?? '').toLowerCase();
        return s == 'delivered' || s == 'received';
      }).length;

  /// The card's quick "Mark as Delivered" (same call as the details screen), then the list reloads.
  Future<void> markDelivered(AdminChallanModel challan) async {
    final id = challan.id;
    try {
      final result = await AdminDCService.challanAction(id, 'deliver');
      final ok = result['success'] != false;
      AppSnackbar.snackbar(
        ok ? 'Marked as delivered' : 'Cannot mark delivered',
        (result['message'] ?? (ok ? 'Delivery challan marked as delivered.' : 'Could not mark it delivered.')).toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: ok ? const Color(0xFF059669) : const Color(0xFFDC2626),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
      if (ok) await fetchChallans(isRefresh: true);
    } catch (e) {
      AppSnackbar.snackbar(
        'Cannot mark delivered',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFDC2626),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  // ── Fetch Challans from Service ──────────────────────────────────────────
  Future<void> fetchChallans({bool isRefresh = false}) async {
    try {
      if (isRefresh) {
        isRefreshing.value = true;
      } else {
        isLoading.value = true;
      }
      errorMessage.value = '';

      debugPrint("📦 [AdminDCListController] Fetching challans... (isRefresh: $isRefresh)");
      final list = await AdminDCService.getDeliveryChallans();

      challans.assignAll(list);
      applyFilter();

      debugPrint("✅ [AdminDCListController] Loaded ${challans.length} challans.");
    } catch (e) {
      debugPrint("❌ [AdminDCListController] Error loading challans: $e");
      errorMessage.value = 'Failed to load Delivery Challans: @error'.trParams({'error': '$e'});
      AppSnackbar.snackbar(
        "Notice",
        "Could not load Delivery Challans. Please pull down to refresh.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1E293B),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        icon: const Icon(Icons.info_outline, color: Color(0xFFF5B400)),
        duration: const Duration(seconds: 4),
      );
    } finally {
      isLoading.value = false;
      isRefreshing.value = false;
    }
  }

  void setFilter(ChallanFilter next) {
    filter.value = next;
    applyFilter();
  }

  // ── Apply Combined Filters ───────────────────────────────────────────────
  void applyFilter() {
    final f = filter.value;
    final query = f.search.toLowerCase();

    filteredChallans.assignAll(
      challans.where((item) {
        final itemStatus = (item.status ?? 'pending').toLowerCase();
        final matchesStatus = switch (f.status) {
          '' => true,
          'draft' => itemStatus == 'pending' || itemStatus == 'draft' || itemStatus.isEmpty,
          'dispatched' => itemStatus == 'dispatched' || itemStatus == 'in_transit',
          'delivered' => itemStatus == 'delivered' || itemStatus == 'received',
          _ => itemStatus == f.status,
        };
        if (!matchesStatus) return false;
        if (f.company.isNotEmpty && item.companyName != f.company) return false;
        if (!f.matchesDate(item.createdAt ?? item.challanDate)) return false;
        if (query.isEmpty) return true;
        return [
          item.displayChallanNo,
          item.truckNumber ?? '',
          item.driverName ?? '',
          item.displaySeller,
          item.displayBuyer,
          item.displayCommodity,
        ].any((text) => text.toLowerCase().contains(query));
      }).toList(),
    );
  }
}
