import 'package:get/get.dart';
import '../../../../services/buyer_services.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../../utils/challan_filter.dart';
import '../model/buyer_delivery_challan_model.dart';
import 'package:daalsetu/utils/background_refresh.dart';

class BuyerDeliveryChallanController extends GetxController {
  var isLoading = false.obs;
  var isDetailLoading = false.obs;
  var isReceiving = false.obs;
  var challans = <BuyerDeliveryChallanModel>[].obs;
  var currentChallan = Rxn<BuyerDeliveryChallanModel>();
  var errorMessage = "".obs;
  
  var filter = const ChallanFilter().obs;

  /// The company names come from the server with the first page.
  var companies = <String>[].obs;

  /// False on a server without the company and date filters: they stay hidden instead of doing nothing.
  var hasServerFilters = false.obs;

  /// Only the latest load may fill the list: filters can change while one is still running.
  int _load = 0;

  int currentPage = 1;
  bool hasNextPage = false;
  var isFetchingMore = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchChallans();
  }

  void applyFilter(ChallanFilter next) {
    if (next == filter.value) return;
    filter.value = next;
    fetchChallans(isRefresh: true);
  }

  Future<Map<String, dynamic>> _request(int page) {
    final query = filter.value.query;
    return BuyerServices.getDeliveryChallans(
      page: page,
      query: query['search'] ?? '',
      status: query['status'] ?? '',
      company: query['company'] ?? '',
      dateFrom: query['date_from'] ?? '',
      dateTo: query['date_to'] ?? '',
    );
  }

  void _readCompanies(Map<String, dynamic> response) {
    final names = response['companies'];
    if (names is! List) return;
    companies.assignAll(names.map((name) => name.toString()));
    hasServerFilters.value = true;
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

    final load = ++_load;
    try {
      final response = await _request(currentPage);
      if (load != _load) return;
      _readCompanies(response);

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
      if (load == _load) errorMessage.value = e.toString();
    } finally {
      if (load == _load) {
        isLoading.value = false;
        isFetchingMore.value = false;
      }
    }
  }
  
  /// The first page again, without clearing the list or losing the pages scrolled in.
  Future<void> _refreshQuietly() async {
    if (isLoading.value || isFetchingMore.value) return;
    final load = _load;
    final response = await _request(1);
    // Searched or filtered meanwhile: that load shows the right list.
    if (load != _load || isLoading.value) return;
    _readCompanies(response);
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
