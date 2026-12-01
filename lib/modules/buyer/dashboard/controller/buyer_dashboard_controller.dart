import '../model/buyer_dashboard_model.dart';
import '../../../../services/buyer_services.dart';
import 'package:get/get.dart';

import '../../../../network/api_client.dart';
import '../../../../comman/api_url.dart';
import '../../../../services/category_services.dart';
import '../../../category/model/category_model.dart';
import '../../offers/model/buyer_offer_model.dart';
import 'package:daalsetu/services/realtime_socket.dart';

typedef BuyerDashboardLoader =
    Future<Map<String, dynamic>> Function({String? range});
typedef BuyerCategoryLoader = Future<List<CategoryModel>> Function();
typedef BuyerOffersLoader = Future<List<dynamic>> Function();

class BuyerDashboardController extends GetxController with RealtimeRefresh {
  BuyerDashboardController({
    BuyerDashboardLoader? dashboardLoader,
    BuyerCategoryLoader? categoryLoader,
    BuyerOffersLoader? offersLoader,
  }) : _dashboardLoader = dashboardLoader ?? BuyerServices.getDashboard,
       _categoryLoader = categoryLoader ?? CategoryService.fetchBuyerCategories,
       _offersLoader = offersLoader ?? _defaultOffersLoader;

  final BuyerDashboardLoader _dashboardLoader;
  final BuyerCategoryLoader _categoryLoader;
  final BuyerOffersLoader _offersLoader;
  var isLoading = true.obs;
  var isError = false.obs;
  var errorMessage = ''.obs;

  Rx<BuyerDashboardModel?> dashboardData = Rx<BuyerDashboardModel?>(null);
  var selectedRange = '7D'.obs;
  var isRangeLoading = false.obs;
  var categories = <CategoryModel>[].obs;
  /// False until the first category request finishes, so an empty list is not shown as an endless spinner.
  var categoriesLoaded = false.obs;
  var activeOffers = <BuyerOfferModel>[].obs;
  var isOffersLoading = false.obs;
  var isSearching = false.obs;
  var searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.dashboardUpdated, RealtimeSocket.notificationCreated}, () => fetchDashboardData());
    fetchDashboardData();
  }

  Future<void> setRange(String range) async {
    if (selectedRange.value == range) return;
    selectedRange.value = range;
    await fetchDashboardData(range: range);
  }

  /// The slider shows only sellers' offers this buyer can still make an offer on: the server matches
  /// branch, category and User Tag with the seller and, with `live=1`, keeps only active, open, unexpired
  /// offers with stock left. Buyer requirements (RFQs) never appear in it.
  static Future<List<dynamic>> _defaultOffersLoader() async {
    final response = await ApiClient.get(
      endpoint: '${ApiUrls.products}?live=1',
      requireAuth: true,
      suppressErrorDialog: true,
    );
    final rows = response is Map
        ? (response['results'] ?? response['data'] ?? const [])
        : response;
    return [
      for (final row in (rows is List ? rows : const []))
        if (row is Map) {...row, 'source_type': 'product'},
    ];
  }

  /// Filters a list of raw items or models to return only valid, in-stock,
  /// non-expired, and actionable offers for the dashboard carousel.
  static List<BuyerOfferModel> filterValidOffers(List<dynamic> rawItems) {
    final seen = <String>{};
    final valid = <BuyerOfferModel>[];

    for (final raw in rawItems) {
      if (raw == null) continue;
      final BuyerOfferModel offer;
      var sellerOffer = false;
      if (raw is BuyerOfferModel) {
        offer = raw;
      } else if (raw is Map) {
        offer = BuyerOfferModel.fromJson(Map<String, dynamic>.from(raw));
        sellerOffer = raw['source_type'] == 'product';
      } else {
        continue;
      }

      // 1. Exclude out-of-stock
      if (offer.isOutOfStock) continue;

      // 2. Exclude expired deals (flag, status or a past expiry date)
      if (offer.hasExpired) continue;

      // 3. Exclude inactive or hidden items
      if (!offer.isActive) continue;

      // 4. Exclude confirmed or rejected items. Not for a seller's offer from the live list: there the
      // status can be this buyer's own interest (rejected / seller confirmed), yet the offer is still open and
      // the buyer can make a new offer on it (MoM point 11) - the server already sent only live offers.
      if (!sellerOffer && (offer.isRejected || offer.isConfirmed)) continue;

      final title = (offer.displayTitle ?? offer.title ?? '').trim();
      if (title.isEmpty) continue;

      final key =
          '${offer.productId ?? offer.id ?? offer.interestId ?? title}-$title';
      if (!seen.contains(key)) {
        seen.add(key);
        valid.add(offer);
      }
    }

    return valid;
  }

  Future<void> fetchDashboardData({String? range}) async {
    final effectiveRange = range ?? selectedRange.value;
    final isInitialLoad = dashboardData.value == null;
    try {
      if (isInitialLoad) {
        isLoading(true);
      } else {
        isRangeLoading(true);
      }
      isError(false);
      errorMessage('');

      final data = await _dashboardLoader(range: effectiveRange);

      // If the API nests it in a body key, we extract it.
      final actualData = data.containsKey('body') ? data['body'] : data;
      if (actualData is! Map) {
        throw const FormatException('Invalid buyer dashboard response');
      }

      dashboardData.value = BuyerDashboardModel.fromJson(
        Map<String, dynamic>.from(actualData),
      );
    } catch (e) {
      if (isInitialLoad) {
        isError(true);
        errorMessage(ApiClient.userFriendlyErrorMessage(e.toString()));
      }
    } finally {
      isLoading(false);
      isRangeLoading(false);
    }

    // Categories are independent of dashboard analytics. A dashboard API
    // failure must not stop this section from refreshing.
    try {
      final cats = await _categoryLoader();
      categories.assignAll(cats);
    } catch (_) {
      // Keep the existing category list on a transient request failure.
    } finally {
      categoriesLoaded(true);
    }

    // Load and filter valid active offers for the dashboard banner/carousel
    try {
      isOffersLoading(true);
      final rawOffers = await _offersLoader();
      // Only offers (never the buyer's own requirements as a stand-in when there are none).
      activeOffers.assignAll(filterValidOffers(rawOffers));
    } catch (_) {
      // Keep the current slider on a transient error.
    } finally {
      isOffersLoading(false);
    }
  }
}
