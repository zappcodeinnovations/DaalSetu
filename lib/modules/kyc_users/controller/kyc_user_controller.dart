import 'dart:async';

import '../../../services/kyc_users_services.dart';
import '../../../services/my_kyc_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../model/kyc_user_model.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/background_refresh.dart';

class KycController extends GetxController {
  final isLoading = false.obs;
  final kycUsers = <KycUserModel>[].obs;
  final selectedFilter = "all".obs;
  final selectedRole = "all".obs;
  final searchQuery = "".obs;

  /// Registration date range (both ends included); null = all dates.
  final dateRange = Rxn<DateTimeRange>();
  final searchController = TextEditingController();

  /// The list loads a page at a time.
  final hasMore = false.obs;
  final isLoadingMore = false.obs;
  int _page = 1;
  int _generation = 0;
  // The search the list on screen was answered for: the server has already applied it.
  String _serverSearch = '';
  Timer? _searchDebounce;

  /// Status counts from the server (the whole list, not just the open tab).
  final summary = <String, int>{}.obs;

  int _count(String status) =>
      summary[status] ?? kycUsers.where((u) => u.kycStatus.toLowerCase() == status).length;
  int get pendingCount => _count('pending');
  int get approvedCount => _count('approved');
  int get rejectedCount => _count('rejected');
  int get resubmissionCount => _count('resubmission_required');
  int get incompleteCount => _count('incomplete');
  int get totalCount => summary.isEmpty ? kycUsers.length : summary.values.fold(0, (a, b) => a + b);

  List<KycUserModel> get filteredUsers {
    return kycUsers.where((user) {
      // Filter by tab / status
      if (selectedFilter.value != 'all' &&
          user.kycStatus.trim().toLowerCase() != selectedFilter.value.trim().toLowerCase()) {
        return false;
      }
      // Filter by role
      if (selectedRole.value != 'all') {
        final selRole = selectedRole.value.trim().toLowerCase().replaceAll('_', '');
        final userRole = user.role.trim().toLowerCase().replaceAll('_', '');
        if (userRole.isNotEmpty && !userRole.contains(selRole)) {
          return false;
        }
      }
      // Filter by search query
      if (searchQuery.value.trim().isNotEmpty && searchQuery.value.trim() != _serverSearch) {
        final query = searchQuery.value.trim().toLowerCase();
        final matches = user.name.toLowerCase().contains(query) ||
            user.email.toLowerCase().contains(query) ||
            user.mobile.toLowerCase().contains(query) ||
            user.role.toLowerCase().contains(query) ||
            (user.panNumber?.toLowerCase().contains(query) ?? false) ||
            (user.gstNumber?.toLowerCase().contains(query) ?? false) ||
            (user.companyName?.toLowerCase().contains(query) ?? false) ||
            (user.branchName?.toLowerCase().contains(query) ?? false);
        if (!matches) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  void onInit() {
    // Opened from the dashboard's approvals list: start on that status (for example Pending).
    final args = Get.arguments;
    final status = args is Map ? '${args['kyc_status'] ?? ''}' : '';
    if (status.isNotEmpty) selectedFilter.value = status;
    fetchUsers();
    super.onInit();
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    searchController.dispose();
    super.onClose();
  }

  void changeFilter(String filter) {
    selectedFilter.value = filter;
    fetchUsers(status: filter);
  }

  void setRoleFilter(String role) {
    selectedRole.value = role;
    fetchUsers(role: role);
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 450), () => fetchUsers());
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    searchController.clear();
    searchQuery.value = '';
    fetchUsers(search: '');
  }

  void setDateRange(DateTimeRange? range) {
    dateRange.value = range;
    fetchUsers();
  }

  static String _day(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  void resetFilters() {
    dateRange.value = null;
    selectedRole.value = 'all';
    selectedFilter.value = 'all';
    searchController.clear();
    searchQuery.value = '';
    fetchUsers(search: '', role: 'all', status: 'all');
  }

  Future<List<KycUserModel>> _readPage(int page, String search, {String? role, String? status}) =>
      KycService.fetchKycUsers(
        search: search,
        role: role ?? selectedRole.value,
        status: status ?? selectedFilter.value,
        dateFrom: dateRange.value == null ? null : _day(dateRange.value!.start),
        dateTo: dateRange.value == null ? null : _day(dateRange.value!.end),
        page: page,
      );

  /// Quiet reloads keep the pages the admin has already opened.
  Future<void> fetchUsers({String? search, String? role, String? status}) async {
    if (BackgroundRefresh.active && (isLoading.value || isLoadingMore.value)) return;
    final pages = BackgroundRefresh.active ? _page : 1;
    final generation = ++_generation;
    final term = (search ?? searchQuery.value).trim();
    try {
      if (!BackgroundRefresh.active) isLoading.value = true;
      final data = await _readPage(1, term, role: role, status: status);
      if (generation != _generation) return; // an answer for an older filter or search
      final counts = KycService.lastSummary;
      var page = 1;
      final seen = {for (final user in data) user.id};
      while (page < pages && KycService.lastHasNext) {
        final rows = await _readPage(++page, term, role: role, status: status);
        if (generation != _generation || isClosed) return;
        data.addAll(rows.where((user) => seen.add(user.id)));
      }
      _page = page;
      _serverSearch = term;
      hasMore.value = KycService.lastHasNext;
      kycUsers.value = data;
      summary.assignAll(counts);
    } catch (e) {
      if (generation == _generation && Get.context != null) {
        AppSnackbar.snackbar("Error", e.toString());
      }
    } finally {
      if (generation == _generation) isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (!hasMore.value || isLoading.value || isLoadingMore.value) return;
    final generation = ++_generation;
    isLoadingMore.value = true;
    try {
      final data = await _readPage(_page + 1, _serverSearch);
      if (generation != _generation) return;
      _page += 1;
      hasMore.value = KycService.lastHasNext;
      final shown = {for (final user in kycUsers) user.id};
      kycUsers.addAll(data.where((user) => !shown.contains(user.id)));
    } catch (e) {
      if (Get.context != null) AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<void> approve(int id) async {
    try {
      await KycService.approveKyc(id);
      await fetchUsers();
      AppSnackbar.snackbar("Success", "KYC Approved");
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    }
  }

  Future<void> requestResubmission(int userId, String remarks, List<String> fields) async {
    try {
      isLoading(true);
      await MyKycService.requestResubmission(userId, remarks, fields);
      AppSnackbar.snackbar("Success", "Resubmission requested. The user has been notified.");
      fetchUsers();
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString(), backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isLoading(false);
    }
  }

  Future<void> reject(int userId, String reason) async {
    try {
      isLoading(true);

      await KycService.rejectKyc(userId, reason);

      AppSnackbar.snackbar(
        "Success",
        "KYC rejected successfully",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );

      fetchUsers(); // refresh list
    } catch (e) {
      AppSnackbar.snackbar(
        "Error",
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading(false);
    }
  }
}
