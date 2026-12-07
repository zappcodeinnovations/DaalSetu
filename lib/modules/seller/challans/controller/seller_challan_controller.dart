import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../services/seller_services.dart';
import '../model/seller_challan_model.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../../utils/challan_filter.dart';
import 'package:daalsetu/widgets/dispatch_bills_section.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class SellerChallanController extends GetxController with RealtimeRefresh {
  var isLoading = false.obs;
  var challansList = <SellerChallanModel>[].obs;
  var filter = const ChallanFilter().obs;
  var companies = <String>[].obs;
  var isFetchingMore = false.obs;

  /// False on a server without the company and date filters: they stay hidden instead of doing nothing.
  var hasServerFilters = false.obs;

  int _page = 1;
  bool _hasNext = false;

  /// Only the latest load may fill the list: filters can change while one is still running.
  int _load = 0;

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.challanUpdated, RealtimeSocket.notificationCreated}, () => fetchChallans(silent: true));
    fetchChallans();
  }

  void applyFilter(ChallanFilter next) {
    if (next == filter.value) return;
    filter.value = next;
    fetchChallans();
  }

  List<SellerChallanModel> _read(Map<String, dynamic> response) {
    final names = response['companies'];
    if (names is List) {
      companies.assignAll(names.map((name) => name.toString()));
      hasServerFilters.value = true;
    }
    final rows = response['results'] ?? response['data'];
    return [for (final row in rows is List ? rows : const []) SellerChallanModel.fromJson(row as Map<String, dynamic>)];
  }

  bool _next(Map<String, dynamic> response) =>
      response['pagination'] is Map && response['pagination']['has_next'] == true;

  Future<void> fetchChallans({bool silent = false}) async {
    if (silent && (isLoading.value || isFetchingMore.value)) return;
    final load = silent ? _load : ++_load;
    if (!silent) {
      isLoading.value = true;
      isFetchingMore.value = false;
    }
    try {
      final response = await SellerServices.getDeliveryChallanPage(1, filter.value);
      if (load != _load) return;
      final fresh = _read(response);
      if (silent && _page > 1) {
        // Keep the pages already scrolled in.
        final ids = fresh.map((challan) => challan.id).toSet();
        challansList.assignAll([...fresh, ...challansList.where((challan) => !ids.contains(challan.id))]);
      } else {
        _page = 1;
        _hasNext = _next(response);
        challansList.assignAll(fresh);
      }
    } catch (e) {
      if (load == _load) AppSnackbar.snackbar("Error", e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (load == _load) isLoading.value = false;
    }
  }

  Future<void> fetchNextPage() async {
    if (!_hasNext || isLoading.value || isFetchingMore.value) return;
    final load = _load;
    isFetchingMore.value = true;
    try {
      final response = await SellerServices.getDeliveryChallanPage(_page + 1, filter.value);
      if (load != _load) return;
      challansList.addAll(_read(response));
      _page++;
      _hasNext = _next(response);
    } catch (e) {
      if (load == _load) AppSnackbar.snackbar("Error", e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (load == _load) isFetchingMore.value = false;
    }
  }

  Future<void> dispatchChallan(int challanId) async {
    // Optional bill files go with the dispatch (MoM point 23).
    final bills = await askDispatchBills();
    if (bills == null) return;
    try {
      Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
      final res = await SellerServices.dispatchDeliveryChallan(challanId, billPaths: bills);
      if (Get.isDialogOpen ?? false) Get.back();

      AppSnackbar.snackbar("Success", res['message'] ?? "Challan dispatched successfully", snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.green, colorText: Colors.white);
      fetchChallans();
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      AppSnackbar.snackbar("Error", e.toString(), snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
    }
  }
}
