import 'dart:async';

import 'package:flutter/foundation.dart';
import '../model/contract_details_model.dart';
import 'package:get/get.dart';
import '../../../services/contract_services.dart';
import '../model/contract_model.dart';
import '../../../utils/app_snackbar.dart';
import '../../../utils/app_preferences.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class ContractController extends GetxController with RealtimeRefresh {
  var isLoading = false.obs;
  bool _fetchingContracts = false;

  /// CONTRACT LIST
  var contracts = <ContractModel>[].obs;

  /// The list loads a page at a time.
  var hasMore = false.obs;
  var isLoadingMore = false.obs;
  int _page = 1;
  int _generation = 0;

  /// Text typed in the search box, and the one the list on screen was answered for (searched on the server).
  String searchText = '';
  String answeredSearch = '';
  Timer? _searchDebounce;

  void search(String text) {
    searchText = text.trim();
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      if (searchText != answeredSearch) fetchContracts();
    });
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    super.onClose();
  }

  Future<List<ContractModel>> _readPage(int page, String term, {bool silent = false}) => ContractService.fetchContracts(
        page: page,
        silent: silent,
        delivery: deliveryFilter,
        // The In Transit chip lists every in-transit contract (the dashboard's rule), whatever the tab.
        tab: deliveryFilter == null ? contractTab.value : null,
        filters: {...contractFilters, if (term.isNotEmpty) 'search': term},
      );

  Future<void> loadMore() async {
    if (!hasMore.value || _fetchingContracts || isLoadingMore.value || isClosed) return;
    final generation = _generation;
    isLoadingMore.value = true;
    try {
      final result = await _readPage(_page + 1, answeredSearch);
      if (isClosed || generation != _generation) return;
      _page += 1;
      hasMore.value = ContractService.lastHasNext;
      final shown = {for (final contract in contracts) contract.id};
      contracts.addAll(result.where((contract) => !shown.contains(contract.id)));
    } catch (e) {
      if (!isClosed) AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoadingMore.value = false;
    }
  }

  /// CONTRACT DETAIL
  Rxn<ContractDetailModel> contractDetail = Rxn<ContractDetailModel>();

  /// DELIVERY CHALLAN STATUS FOR DETAIL VIEW
  final hasDeliveryChallan = false.obs;
  final deliveryChallanId = Rxn<int>();
  final deliveryChallanNumber = ''.obs;
  final isCheckingChallan = false.obs;
  final userRole = ''.obs;

  @override
  void onInit() {
    _loadUserRole();
    fetchContracts();
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.negotiationUpdated, RealtimeSocket.challanUpdated, RealtimeSocket.notificationCreated}, () => fetchContracts(silent: true));
  }

  Future<void> _loadUserRole() async {
    try {
      final role = await AppPreferences.getRole();
      userRole.value = role?.trim().toLowerCase() ?? '';
    } catch (_) {}
  }

  /// ===============================
  /// FETCH CONTRACT LIST
  /// ===============================
  /// "in_transit" while the In Transit tab is open (the server applies the dashboard's rule), else null.
  String? deliveryFilter;

  /// Contract Management tabs: "active" (in progress) or "completed".
  final contractTab = 'active'.obs;

  /// Server filters: date_field (start / completion), date_from, date_to, category, sort.
  final contractFilters = <String, String>{}.obs;

  void selectTab(String tab) {
    if (contractTab.value == tab) return;
    contractTab.value = tab;
    contracts.clear();
    isLoading.value = true;
    fetchContracts();
  }

  void applyFilters(Map<String, String> filters) {
    contractFilters
      ..clear()
      ..addAll({for (final e in filters.entries) if (e.value.trim().isNotEmpty) e.key: e.value.trim()});
    fetchContracts();
  }

  void clearFilters() {
    if (contractFilters.isEmpty) return;
    contractFilters.clear();
    fetchContracts();
  }

  bool _refetchAfter = false;

  Future<void> fetchContracts({bool silent = false}) async {
    if (isClosed) return;
    if (_fetchingContracts) {
      // A filter change while a load is running must not be dropped: load again once it is done.
      if (!silent) _refetchAfter = true;
      return;
    }
    if (silent && isLoading.value) return;
    // A background reload leaves a list that was scrolled further as it is.
    if (silent && (_page > 1 || isLoadingMore.value)) return;
    _fetchingContracts = true;
    _generation++;
    final term = searchText;
    try {
      if (!silent) isLoading.value = true;

      final result = await _readPage(1, term, silent: silent);

      if (!isClosed) {
        _page = 1;
        answeredSearch = term;
        hasMore.value = ContractService.lastHasNext;
        contracts.assignAll(result);
      }
    } catch (e) {
      if (!silent && !isClosed) AppSnackbar.snackbar("Error", e.toString());
    } finally {
      _fetchingContracts = false;
      if (!isClosed && !silent) isLoading.value = false;
      if (_refetchAfter && !isClosed) {
        _refetchAfter = false;
        fetchContracts();
      }
    }
  }

  /// ===============================
  /// FETCH CONTRACT DETAIL
  /// ===============================
  Future<void> fetchContractDetail(int contractId) async {
    try {
      isLoading.value = true;
      isCheckingChallan.value = true;
      hasDeliveryChallan.value = false;
      deliveryChallanId.value = null;
      deliveryChallanNumber.value = '';

      final result = await ContractService.getContractDetail(contractId);
      contractDetail.value = result;
      await checkDeliveryChallanStatus(result);
    } catch (e) {
      debugPrint("⚠️ [ContractController] fetchContractDetail notice: $e");
      if (contractDetail.value == null) {
        Future.microtask(() {
          AppSnackbar.snackbar(
            "Notice",
            "Contract details unavailable from server.",
            snackPosition: SnackPosition.BOTTOM,
          );
        });
      }
    } finally {
      isLoading.value = false;
      isCheckingChallan.value = false;
    }
  }

  /// ===============================
  /// CHECK DELIVERY CHALLAN STATUS
  /// ===============================
  Future<void> checkDeliveryChallanStatus(ContractDetailModel contract) async {
    if (contract.hasDeliveryChallan) {
      hasDeliveryChallan.value = true;
      deliveryChallanId.value = contract.deliveryChallanId;
      deliveryChallanNumber.value = contract.deliveryChallanNumber ?? '';
      return;
    }

    if (userRole.value.isEmpty) {
      await _loadUserRole();
    }

    final role = userRole.value;
    final isAdmin = role.isEmpty || const {'admin', 'super_admin', 'sub_admin'}.contains(role);
    if (!isAdmin) {
      hasDeliveryChallan.value = false;
      return;
    }

    try {
      isCheckingChallan.value = true;
      final challan = await ContractService.checkDeliveryChallanExists(
        contractId: contract.id,
        contractCode: contract.contractId,
        interestId: contract.interestId,
      );
      if (challan != null) {
        hasDeliveryChallan.value = true;
        deliveryChallanId.value = challan['id'] is int
            ? challan['id'] as int
            : int.tryParse(challan['id']?.toString() ?? '');
        deliveryChallanNumber.value = (challan['challan_number'] ?? '').toString();
      } else {
        hasDeliveryChallan.value = false;
        deliveryChallanId.value = null;
        deliveryChallanNumber.value = '';
      }
    } catch (e) {
      debugPrint("⚠️ [ContractController] checkDeliveryChallanStatus error: $e");
    } finally {
      isCheckingChallan.value = false;
    }
  }

  /// ===============================
  /// UPDATE CONTRACT STATUS
  /// ===============================
  Future<bool> updateContractStatus({
    required int contractId,
    required String status,
    required String adminRemark,
  }) async {
    try {
      isLoading.value = true;

      await ContractService.updateContractStatus(
        contractId: contractId,
        status: status,
        adminRemark: adminRemark,
      );

      AppSnackbar.snackbar("Success", "Contract updated successfully");

      await fetchContracts();
      await fetchContractDetail(contractId);
      return true;
    } catch (e) {
      Future.microtask(() {
        AppSnackbar.snackbar("Error", e.toString());
      });
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// ===============================
  /// DELETE CONTRACT
  /// ===============================
  Future<void> deleteContract(int contractId) async {
    try {
      isLoading.value = true;

      final response = await ContractService.deleteContract(contractId);
      contracts.removeWhere((c) => c.id == contractId);
      AppSnackbar.snackbar("Success", response["message"] ?? "Contract deleted");
    } catch (e) {
      Future.microtask(() {
        AppSnackbar.snackbar("Error", e.toString());
      });
    } finally {
      isLoading.value = false;
    }
  }
}
