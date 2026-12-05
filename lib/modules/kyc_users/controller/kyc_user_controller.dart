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
      if (searchQuery.value.trim().isNotEmpty) {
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

  void clearSearch() {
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

  Future<void> fetchUsers({String? search, String? role, String? status}) async {
    try {
      if (!BackgroundRefresh.active) isLoading.value = true;
      final data = await KycService.fetchKycUsers(
        search: search ?? searchQuery.value,
        role: role ?? selectedRole.value,
        status: status ?? selectedFilter.value,
        dateFrom: dateRange.value == null ? null : _day(dateRange.value!.start),
        dateTo: dateRange.value == null ? null : _day(dateRange.value!.end),
      );
      kycUsers.value = data;
      summary.assignAll(KycService.lastSummary);
    } catch (e) {
      if (Get.context != null) {
        AppSnackbar.snackbar("Error", e.toString());
      }
    } finally {
      isLoading.value = false;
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
