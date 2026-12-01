import '../model/seller_dashboard_model.dart';
import '../../../../services/seller_services.dart';
import '../../../../network/api_client.dart';
import 'package:get/get.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class SellerDashboardController extends GetxController with RealtimeRefresh {
  var isLoading = true.obs;
  var isError = false.obs;
  var errorMessage = ''.obs;

  Rx<SellerDashboardModel?> dashboardData = Rx<SellerDashboardModel?>(null);

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.dashboardUpdated, RealtimeSocket.notificationCreated}, () => fetchDashboardData(silent: true));
    fetchDashboardData();
  }

  Future<void> fetchDashboardData({bool silent = false}) async {
    try {
      if (!silent) isLoading(true);
      isError(false);

      final data = await SellerServices.getDashboard();
      dashboardData.value = SellerDashboardModel.fromJson(data);
    } catch (e) {
      isError(true);
      errorMessage(ApiClient.userFriendlyErrorMessage(e.toString()));
    } finally {
      isLoading(false);
    }
  }
}
