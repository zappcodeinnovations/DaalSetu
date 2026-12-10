import '../model/user_model.dart';
import '../../../services/users_services.dart';
import 'package:get/get.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/background_refresh.dart';

class UserController extends GetxController {
  // ── State ─────────────────────────────────────────────────────────────────
  var isLoading = false.obs;
  var isDeleting = false.obs;

  var users = <UserModel>[].obs;
  var filteredUsers = <UserModel>[].obs;

  var searchQuery = ''.obs;
  var selectedRole = 'all'.obs;

  // ── Stats (computed from users list) ──────────────────────────────────────
  int get totalCount => users.length;
  int get buyerCount =>
      users.where((u) => u.role.toLowerCase() == 'buyer').length;
  int get sellerCount =>
      users.where((u) => u.role.toLowerCase() == 'seller').length;
  int get transporterCount =>
      users.where((u) => u.role.toLowerCase() == 'transporter').length;
  int get kycApprovedCount =>
      users.where((u) => u.kycStatus.toLowerCase() == 'approved').length;
  int get kycPendingCount =>
      users.where((u) => u.kycStatus.toLowerCase() == 'pending').length;
  int get activeCount => users.where((u) => u.isActive).length;

  static const roleFilters = [
    'all',
    'buyer',
    'seller',
    'transporter',
    'both_sellerandbuyer',
  ];

  /// Role chip / dropdown text ("both_sellerandbuyer" -> "Buyer & Seller").
  static String roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'all':
        return 'All';
      case 'buyer':
        return 'Buyer';
      case 'seller':
        return 'Seller';
      case 'transporter':
        return 'Transporter';
      case 'both_sellerandbuyer':
        return 'Buyer & Seller';
      case 'sub_admin':
        return 'Sub Admin';
      default:
        return role.isEmpty ? role : '${role[0].toUpperCase()}${role.substring(1)}';
    }
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    // Opened from a dashboard card (Buyers, Sellers, Transporters): show that role first.
    final args = Get.arguments;
    final role = args is Map ? args['role'] : null;
    if (roleFilters.contains(role)) selectedRole.value = role as String;
    fetchUsers();
    // React to search/filter/user list changes without wrapping entire screen in Obx
    ever(users, (_) => _applyFilter());
    ever(searchQuery, (_) => _applyFilter());
    ever(selectedRole, (_) => _applyFilter());
  }

  // ── Fetch ─────────────────────────────────────────────────────────────────
  Future<void> fetchUsers() async {
    if (isLoading.value) return;
    try {
      if (!BackgroundRefresh.active) isLoading.value = true;
      final data = await UserService.getUsers();
      users.assignAll(data);
      _applyFilter();
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  bool _isSalesman(String role) {
    final r = role.toLowerCase().trim();
    return r == 'salesman' ||
        r == 'sub_admin' ||
        r == 'sub admin' ||
        r == 'subadmin';
  }

  // ── Filter ────────────────────────────────────────────────────────────────
  void _applyFilter() {
    var result = users.toList();

    if (selectedRole.value != 'all') {
      final sel = selectedRole.value.toLowerCase().trim();
      result = result.where((u) {
        if (sel == 'salesman' || sel == 'sub_admin') {
          return _isSalesman(u.role);
        }
        return u.role.toLowerCase().trim() == sel;
      }).toList();
    }

    final q = searchQuery.value.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((u) {
        return u.fullName.toLowerCase().contains(q) ||
            u.mobile.contains(q) ||
            u.username.toLowerCase().contains(q) ||
            (u.email?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    filteredUsers.assignAll(result);
  }

  void setRole(String role) => selectedRole.value = role;
  void setSearch(String query) => searchQuery.value = query;
  void clearSearch() => searchQuery.value = '';

  // ── Delete ────────────────────────────────────────────────────────────────
  Future<void> deleteUser(int userId) async {
    try {
      isDeleting.value = true;
      await UserService.deleteUser(userId);
      users.removeWhere((u) => u.id == userId);
      _applyFilter();
      AppSnackbar.snackbar(
        'Deleted',
        'User deleted successfully',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isDeleting.value = false;
    }
  }

  // ── Update Status ─────────────────────────────────────────────────────────
  Future<void> updateUserStatus(
      int userId, String status, String reason) async {
    try {
      await UserService.updateUserStatus(userId, status, reason);
      await fetchUsers(); // refresh list
      AppSnackbar.snackbar(
        'Updated',
        'User status updated to $status',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
