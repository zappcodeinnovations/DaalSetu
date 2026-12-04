import 'package:get/get.dart';
import '../../../../services/buyer_services.dart';
import '../../../../utils/app_snackbar.dart';
import '../model/buyer_delivery_challan_model.dart';
import 'package:daalsetu/utils/background_refresh.dart';

class BuyerDeliveryChallanController extends GetxController {
  var isLoading = false.obs;
  var isDetailLoading = false.obs;
  var isReceiving = false.obs;
  var challans = <BuyerDeliveryChallanModel>[].obs;
  var currentChallan = Rxn<BuyerDeliveryChallanModel>();
  var errorMessage = "".obs;
  
  var isSearching = false.obs;
  var searchQuery = "".obs;
  var selectedStatus = "All Statuses".obs;

  final List<String> statusOptions = const [
    "All Statuses",
    "Draft",
    "Dispatched",
    "Delivered",
    "Cancelled",
  ];
  
  int currentPage = 1;
  bool hasNextPage = false;
  var isFetchingMore = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchChallans();
  }

  void applyStatusFilter(String status) {
    selectedStatus.value = status;
    fetchChallans(isRefresh: true);
  }

  void clearFilter() {
    selectedStatus.value = "All Statuses";
    searchQuery.value = "";
    isSearching.value = false;
    fetchChallans(isRefresh: true);
  }

  Future<void> fetchChallans({bool isRefresh = false}) async {
    if (BackgroundRefresh.active) return _refreshQuietly();
    if (isRefresh) {
      currentPage = 1;
      challans.clear();
      hasNextPage = false;
    }

    if (currentPage == 1) {
      isLoading.value = true;
    } else {
      isFetchingMore.value = true;
    }
    
    errorMessage.value = "";

    try {
      final statusParam = selectedStatus.value == "All Statuses" ? "" : selectedStatus.value;
      final response = await BuyerServices.getDeliveryChallans(
        page: currentPage, 
        query: searchQuery.value,
        status: statusParam,
      );
      
      if (response['success'] == true && response['results'] != null) {
        List<BuyerDeliveryChallanModel> newChallans = (response['results'] as List)
            .map((item) => BuyerDeliveryChallanModel.fromJson(item))
            .toList();
            
        if (currentPage == 1) {
          challans.assignAll(newChallans);
        } else {
          challans.addAll(newChallans);
        }

        if (response['pagination'] != null) {
          hasNextPage = response['pagination']['has_next'] ?? false;
        }
      } else {
        errorMessage.value = response['message'] ?? "Failed to fetch challans.";
      }
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
      isFetchingMore.value = false;
    }
  }
  
  /// The first page again, without clearing the list or losing the pages scrolled in.
  Future<void> _refreshQuietly() async {
    if (isLoading.value || isFetchingMore.value) return;
    final status = selectedStatus.value, query = searchQuery.value;
    final response = await BuyerServices.getDeliveryChallans(
      page: 1,
      query: query,
      status: status == "All Statuses" ? "" : status,
    );
    // Searched or filtered meanwhile: that load shows the right list.
    if (status != selectedStatus.value || query != searchQuery.value || isLoading.value) return;
    if (response['success'] != true || response['results'] == null) return;
    final fresh = (response['results'] as List).map((item) => BuyerDeliveryChallanModel.fromJson(item)).toList();
    if (currentPage == 1) {
      challans.assignAll(fresh);
      if (response['pagination'] != null) hasNextPage = response['pagination']['has_next'] ?? false;
    } else {
      final ids = fresh.map((challan) => challan.id).toSet();
      challans.assignAll([...fresh, ...challans.where((challan) => !ids.contains(challan.id))]);
    }
    errorMessage.value = "";
  }

  void fetchNextPage() {
    if (hasNextPage && !isFetchingMore.value && !isLoading.value) {
      currentPage++;
      fetchChallans();
    }
  }

  Future<void> fetchChallanDetails(int challanId) async {
    // A background reload keeps the challan on screen until the new one is here.
    final quiet = BackgroundRefresh.active;
    if (!quiet) {
      isDetailLoading.value = true;
      errorMessage.value = "";
      currentChallan.value = null;
    }

    try {
      final response = await BuyerServices.getDeliveryChallanDetails(challanId);
      if (response['success'] == true && response['data'] != null) {
        currentChallan.value = BuyerDeliveryChallanModel.fromJson(response['data']);
      } else if (response['success'] == true) {
         // Fallback if data is not wrapped in 'data'
         currentChallan.value = BuyerDeliveryChallanModel.fromJson(response);
      } else {
        if (!quiet) errorMessage.value = response['message'] ?? "Failed to fetch challan details.";
      }
    } catch (e) {
      if (!quiet) errorMessage.value = e.toString();
    } finally {
      isDetailLoading.value = false;
    }
  }

  /// [closeDetails] is true when called from the details page (it is closed afterwards); the list's
  /// quick action passes false so the list stays open.
  Future<void> receiveChallan(int challanId, String remarks, {bool closeDetails = true}) async {
    isReceiving.value = true;
    try {
      final response = await BuyerServices.receiveDeliveryChallan(challanId, remarks);
      if (response['success'] == true) {
        if (closeDetails) Get.back(); // Go back from details page
        AppSnackbar.showSuccess(
          title: "Success",
          message: "Challan received successfully.",
        );
        fetchChallans(isRefresh: true); // Refresh list
      } else {
        AppSnackbar.showError(
          title: "Error",
          message: response['message'] ?? "Failed to receive challan.",
        );
      }
    } catch (e) {
      AppSnackbar.showError(
        title: "Error",
        message: e.toString(),
      );
    } finally {
      isReceiving.value = false;
    }
  }
}
