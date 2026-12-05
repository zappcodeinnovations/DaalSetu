import 'package:get/get.dart';
import '../../../../services/seller_services.dart';
import '../model/seller_contract_model.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class SellerContractController extends GetxController with RealtimeRefresh {
  SellerContractController({this.status});

  /// Only contracts in this status (the dashboard's Active Deals / Active Contracts); null = all.
  final String? status;
  var isLoading = false.obs;
  var contractsList = <SellerContractModel>[].obs;
  bool _fetchingContracts = false;
  List<SellerContractModel> get contracts => contractsList;

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.negotiationUpdated, RealtimeSocket.challanUpdated, RealtimeSocket.notificationCreated}, () => fetchContracts(silent: true));
    fetchContracts();
  }

  Future<void> fetchContracts({bool silent = false}) async {
    if (_fetchingContracts || isClosed) return;
    _fetchingContracts = true;
    try {
      if (!silent) isLoading.value = true;
      final data = await SellerServices.getSellerContracts(silent: silent, status: status);
      if (isClosed) return;
      contractsList.value = data.map((e) => SellerContractModel.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      if (!silent && !isClosed) AppSnackbar.snackbar("Error", e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      _fetchingContracts = false;
      if (!isClosed && !silent) isLoading.value = false;
    }
  }
}
