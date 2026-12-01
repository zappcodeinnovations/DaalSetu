import '../model/delivery_challan_model.dart';
import '../../../../services/seller_services.dart';
import 'package:get/get.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:daalsetu/widgets/dispatch_bills_section.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class SellerDeliveryController extends GetxController with RealtimeRefresh {
  var isLoading = true.obs;
  var isDetailLoading = false.obs;
  var challans = <SellerChallanModel>[].obs;
  var selectedChallan = Rxn<Map<String, dynamic>>();

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.challanUpdated, RealtimeSocket.notificationCreated}, () => fetchChallans(silent: true));
    fetchChallans();
  }

  Future<void> fetchChallans({bool silent = false}) async {
    try {
      if (!silent) isLoading(true);
      final data = await SellerServices.getDeliveryChallans();
      challans.assignAll(data.map((e) => SellerChallanModel.fromJson(e)).toList());
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading(false);
    }
  }

  Future<void> fetchChallanDetails(int id) async {
    try {
      isDetailLoading(true);
      final data = await SellerServices.getChallanDetails(id);
      // API wraps the challan as {"success": true, "data": {...}}.
      final payload = data['data'] is Map ? data['data'] as Map : data;
      selectedChallan.value = Map<String, dynamic>.from(payload);
    } catch (e) {
      AppSnackbar.snackbar("Error", "Could not fetch details");
    } finally {
      isDetailLoading(false);
    }
  }

  Future<void> dispatchChallan(int id) async {
    // Optional bill files go with the dispatch (MoM point 23).
    final bills = await askDispatchBills();
    if (bills == null) return;
    try {
      isLoading(true);
      await SellerServices.dispatchChallan(id, billPaths: bills);
      AppSnackbar.snackbar("Success", "Shipment marked as dispatched");
      
      // Refresh list and details if open
      fetchChallans();
      if (selectedChallan.value != null && selectedChallan.value!['id'] == id) {
        fetchChallanDetails(id);
      }
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading(false);
    }
  }
}
