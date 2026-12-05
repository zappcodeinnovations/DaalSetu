import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../comman/api_url.dart';
import '../../../../network/api_client.dart';
import '../model/transporter_bid_model.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:daalsetu/services/realtime_socket.dart';

/// Web "Active Shipment Offer's" + "My Deals" over the single API /api/transport-bids/.
class TransporterBiddingController extends GetxController with RealtimeRefresh {
  var isLoadingOffers = false.obs;
  var isLoadingBids = false.obs;
  var offers = <ShipmentOfferModel>[].obs;
  var myBids = <MyBidModel>[].obs;
  var vehicles = <FleetOption>[].obs;
  var drivers = <FleetOption>[].obs;
  var offerSearch = ''.obs;
  var bidStatus = 'all'.obs;
  var bidSearch = ''.obs;
  var offersError = ''.obs;

  @override
  void onInit() {
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.challanUpdated, RealtimeSocket.notificationCreated}, () => Future.wait([fetchOffers(silent: true), fetchMyBids(silent: true)]));
    fetchAllData();
    debounce(offerSearch, (_) => fetchOffers(), time: const Duration(milliseconds: 400));
    debounce(bidSearch, (_) => fetchMyBids(), time: const Duration(milliseconds: 400));
  }

  Future<void> fetchAllData() => Future.wait([fetchOffers(), fetchMyBids()]);

  /// The server refuses bidding (403) until the company profile / KYC is complete.
  String _message(Object e) {
    final text = e.toString().replaceFirst('Exception: ', '');
    if (text == 'Forbidden') return 'Complete your company profile and KYC to view and bid on shipments.';
    return text;
  }

  String _query(String view, Map<String, String> extra) {
    final params = {'view': view, ...extra}..removeWhere((_, v) => v.isEmpty);
    return "${ApiUrls.transportBids}?${Uri(queryParameters: params).query}";
  }

  /// [silent] = the page's auto-refresh: no spinner, and an error keeps what is already on screen.
  Future<void> fetchOffers({bool silent = false}) async {
    try {
      if (!silent) isLoadingOffers(true);
      if (!silent) offersError('');
      final response = await ApiClient.get(endpoint: _query('open', {'search': offerSearch.value}), requireAuth: true);
      final list = response is Map ? response['contracts'] : null;
      offers.value = (list is List ? list : const []).whereType<Map<String, dynamic>>().map(ShipmentOfferModel.fromJson).toList();
    } catch (e) {
      if (!silent) {
        offers.clear();
        offersError(_message(e));
      }
    } finally {
      if (!silent) isLoadingOffers(false);
    }
  }

  Future<void> fetchMyBids({bool silent = false}) async {
    try {
      if (!silent) isLoadingBids(true);
      // Every page (the list is paginated), so a card's count and this list agree.
      Map data = const {};
      final results = <Map<String, dynamic>>[];
      for (var page = 1; page <= 50; page++) {
        final response = await ApiClient.get(
          endpoint: _query('mine', {
            'status': bidStatus.value == 'all' ? '' : bidStatus.value,
            'search': bidSearch.value.trim(),
            'page': '$page',
          }),
          requireAuth: true,
        );
        final pageData = response is Map ? response : const {};
        if (page == 1) data = pageData;
        results.addAll((pageData['results'] as List? ?? []).whereType<Map<String, dynamic>>());
        final pagination = pageData['pagination'];
        if (pagination is! Map || pagination['has_next'] != true) break;
      }
      final parsedBids = results.map(MyBidModel.fromJson).toList();
      // Auto-elevate active/pending bids to the top
      parsedBids.sort((a, b) {
        if (a.isPending && !b.isPending) return -1;
        if (!a.isPending && b.isPending) return 1;
        return 0;
      });
      myBids.value = parsedBids;
      vehicles.value = (data['vehicles'] as List? ?? [])
          .whereType<Map>()
          .map((v) => FleetOption(
                v['id'] as int,
                '${v['vehicle_number']}',
                available: v['available'] != false,
                status: '${v['status_label'] ?? v['vehicle_status'] ?? ''}',
              ))
          .toList();
      drivers.value = (data['drivers'] as List? ?? [])
          .whereType<Map>()
          .map((d) => FleetOption(d['id'] as int, "${d['driver_name']} • ${d['phone_number'] ?? ''}",
              linkedVehicleId: d['assigned_vehicle_id'] is int ? d['assigned_vehicle_id'] as int : null,
              phone: '${d['phone_number'] ?? ''}',
              available: d['available'] != false,
              status: d['available'] == false && '${d['busy_contract'] ?? ''}'.isNotEmpty
                  ? 'Busy - ${d['busy_contract']}'
                  : 'Free',
              details: {
                'Name': '${d['driver_name'] ?? ''}',
                'Phone': '${d['phone_number'] ?? ''}',
                'Email': '${d['email'] ?? ''}',
                'License No.': '${d['license_number'] ?? ''}',
                'License Expiry': '${d['license_expiry'] ?? ''}',
                'Experience': d['experience'] == null ? '' : '${d['experience']} years',
                'Assigned Vehicle': '${d['assigned_vehicle_number'] ?? ''}',
                'Address': '${d['address'] ?? ''}',
              }..removeWhere((_, value) => value.trim().isEmpty)))
          .toList();
    } catch (e) {
      if (!silent) {
        myBids.clear();
        _snack("Error", _message(e), Colors.red);
      }
    } finally {
      if (!silent) isLoadingBids(false);
    }
  }

  void setBidStatus(String status) {
    bidStatus.value = status;
    fetchMyBids();
  }

  /// [action] (MoM 16): null = plain bid, "negotiate" = own price against the admin price.
  Future<bool> placeBid(ShipmentOfferModel offer, String amount, {String? action, String note = ''}) async {
    return _post(ApiUrls.transportBids, {
      "contract_id": offer.id,
      "bid_amount": amount,
      if (action != null) "bid_action": action,
      if (note.trim().isNotEmpty) "note": note.trim(),
    });
  }

  /// Takes the admin's price ("accept_max") or counter offer ("accept_counter").
  Future<bool> acceptAdminAmount(ShipmentOfferModel offer, String action) async {
    return _post(ApiUrls.transportBids, {"contract_id": offer.id, "bid_action": action});
  }

  Future<bool> assignDriver(MyBidModel bid, int vehicleId, int driverId) async {
    return _post(ApiUrls.transportBidDetail(bid.bidId), {"action": "assign_driver", "vehicle_id": vehicleId, "driver_id": driverId});
  }

  /// Anonymised competing bids for one contract (transporter view of the web bid table).
  Future<List<Map<String, dynamic>>> fetchContractBids(int contractPk) async {
    try {
      final response = await ApiClient.get(endpoint: "${ApiUrls.transportBids}?contract_id=$contractPk", requireAuth: true);
      final list = response is Map ? response['bids'] : null;
      final rawList = (list is List ? list : const []).whereType<Map<String, dynamic>>().toList();
      // Auto-elevate active/pending bids to the top
      rawList.sort((a, b) {
        final statusA = '${a['status'] ?? 'pending'}'.toLowerCase();
        final statusB = '${b['status'] ?? 'pending'}'.toLowerCase();
        final isPendingA = statusA == 'pending' || statusA == 'active' || statusA == 'reserved';
        final isPendingB = statusB == 'pending' || statusB == 'active' || statusB == 'reserved';
        if (isPendingA && !isPendingB) return -1;
        if (!isPendingA && isPendingB) return 1;
        return 0;
      });
      return rawList;
    } catch (e) {
      _snack("Error", _message(e), Colors.red);
      return [];
    }
  }

  Future<bool> _post(String endpoint, Map<String, dynamic> body) async {
    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
    try {
      final response = await ApiClient.post(endpoint: endpoint, body: body, requireAuth: true);
      if (Get.isDialogOpen ?? false) Get.back();
      _snack("Success", '${response['message'] ?? 'Done'}', Colors.green);
      await fetchAllData();
      return true;
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      _snack("Error", _message(e), Colors.red);
      return false;
    }
  }

  void _snack(String title, String message, Color color) {
    AppSnackbar.snackbar(title, message, snackPosition: SnackPosition.BOTTOM, backgroundColor: color, colorText: Colors.white);
  }
}
