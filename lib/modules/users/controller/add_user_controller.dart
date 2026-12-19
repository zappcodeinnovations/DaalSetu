import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../network/api_client.dart';
import '../../../utils/app_snackbar.dart';
import './user_controller.dart';

/// One choice of the Create / Edit User forms (role, tag, custom role, category).
class UserFormOption {
  const UserFormOption(this.value, this.label);

  final String value;
  final String label;

  int? get id => int.tryParse(value);
}

/// The choices of the Create / Edit User forms, exactly as the web User Management page offers them
/// (GET /api/users/form-options/): roles the admin may create, user tags, custom roles for a Sub Admin,
/// brands, main categories for a buyer, and the admin's own branch.
class UserFormOptions {
  const UserFormOptions({
    this.createRoles = const [],
    this.roles = const [],
    this.tags = const [],
    this.accessRoles = const [],
    this.brands = const [],
    this.categories = const [],
    this.activeBranchCode = '',
    this.maxTags = 15,
  });

  final List<UserFormOption> createRoles;
  final List<UserFormOption> roles;
  final List<UserFormOption> tags;
  final List<UserFormOption> accessRoles;
  final List<String> brands;
  final List<UserFormOption> categories;
  final String activeBranchCode;
  final int maxTags;

  static List<UserFormOption> _options(dynamic raw, String valueKey, String labelKey) => [
        for (final item in (raw is List ? raw : const []))
          if (item is Map) UserFormOption('${item[valueKey]}', '${item[labelKey] ?? item[valueKey]}'),
      ];

  factory UserFormOptions.fromJson(Map data) => UserFormOptions(
        createRoles: _options(data['create_roles'], 'value', 'label'),
        roles: _options(data['roles'], 'value', 'label'),
        tags: _options(data['tags'], 'id', 'name'),
        accessRoles: _options(data['access_roles'], 'id', 'name'),
        brands: [for (final brand in (data['brands'] is List ? data['brands'] as List : const [])) '$brand'],
        categories: _options(data['categories'], 'id', 'name'),
        activeBranchCode: '${data['active_branch_code'] ?? ''}',
        maxTags: int.tryParse('${data['max_tags'] ?? 15}') ?? 15,
      );

  static Future<UserFormOptions> load() async {
    final data = await ApiClient.get(endpoint: '/api/users/form-options/', requireAuth: true);
    return data is Map ? UserFormOptions.fromJson(data) : const UserFormOptions();
  }
}

/// Multipart values the server reads: a list as "1,2,3" (tags, custom roles) or as JSON (categories).
String commaIds(Iterable<int> ids) => ids.join(',');
String jsonIds(Iterable<int> ids) => jsonEncode(ids.toList());

class AddUserController extends GetxController {
  var isLoading = false.obs;
  final optionsLoading = true.obs;
  final options = const UserFormOptions().obs;

  /// Selected user tags (up to 15), custom roles (Sub Admin) and categories (Buyer).
  final selectedTagIds = <int>{}.obs;
  final selectedAccessRoleIds = <int>{}.obs;
  final selectedCategoryIds = <int>{}.obs;

  @override
  void onInit() {
    loadOptions();
    super.onInit();
  }

  Future<void> loadOptions() async {
    optionsLoading.value = true;
    try {
      options.value = await UserFormOptions.load();
    } catch (e) {
      debugPrint('User form options error: $e');
    } finally {
      optionsLoading.value = false;
    }
  }

  /// Resets controller state to clean initial values.
  void reset() {
    selectedTagIds.clear();
    selectedAccessRoleIds.clear();
    selectedCategoryIds.clear();
    isLoading.value = false;
  }

  /// Creates the user through the same server handler as the web Create New User form
  /// (POST /api/users/create/), so the same rules apply.
  Future<bool> createUser({
    required String mobile,
    required String email,
    required String firstName,
    String? lastName,
    required String role,
    required String password,
    String? branchCode,
    String? panNumber,
    String? gstNumber,
    Map<String, File?> documents = const {},
    VoidCallback? onSuccess,
  }) async {
    try {
      isLoading.value = true;
      final isBuyer = role == 'buyer' || role == 'both_sellerandbuyer';
      final fields = <String, String>{
        'first_name': firstName,
        'last_name': lastName ?? '',
        'email': email,
        'mobile': mobile,
        'role': role,
        'password': password,
        'char_password': password,
        'branch_code': (branchCode ?? '').toUpperCase(),
        'pan_number': (panNumber ?? '').toUpperCase(),
        'gst_number': (gstNumber ?? '').toUpperCase(),
        'tag_ids': commaIds(selectedTagIds),
        if (role == 'sub_admin') 'access_role_ids': commaIds(selectedAccessRoleIds),
        if (isBuyer) 'assigned_category_ids': jsonIds(selectedCategoryIds),
      };
      final response = await ApiClient.postMultipart(
        endpoint: '/api/users/create/',
        fields: fields,
        files: {
          for (final entry in documents.entries)
            if (entry.value != null) entry.key: entry.value!.path,
        },
        requireAuth: true,
      );

      if (response['success'] == true) {
        if (Get.isRegistered<UserController>()) {
          Get.find<UserController>().fetchUsers();
        }
        reset();
        onSuccess?.call();
        AppSnackbar.showSuccess(message: '${response['message'] ?? 'User created successfully'}'); // l10n-ignore: server text; fallback is a key
        Future.delayed(const Duration(milliseconds: 900), () => Get.back(result: true));
        return true;
      }
      AppSnackbar.showError(message: '${response['message'] ?? 'Something went wrong'}'); // l10n-ignore: server text; fallback is a key
      return false;
    } catch (e) {
      AppSnackbar.showError(message: e.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally {
      isLoading.value = false;
    }
  }
}
