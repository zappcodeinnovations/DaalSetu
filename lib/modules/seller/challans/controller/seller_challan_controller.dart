import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../services/seller_services.dart';
import '../model/seller_challan_model.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:daalsetu/widgets/dispatch_bills_section.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class SellerChallanController extends GetxController with RealtimeRefresh {
  var isLoading = false.obs;
  var challansList = <SellerChallanModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.challanUpdated, RealtimeSocket.notificationCreated}, () => fetchChallans(silent: true));
    fetchChallans();
  }

  Future<void> fetchChallans({bool silent = false}) async {
    try {
      if (!silent) isLoading.value = true;
      final data = await SellerServices.getDeliveryChallans();
      challansList.value = data.map((e) => SellerChallanModel.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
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
