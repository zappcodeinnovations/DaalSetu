import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:daalsetu/modules/buyer/branch/controller/buyer_branch_controller.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../comman/api_url.dart';
import '../utils/app_preferences.dart';
import '../utils/global_error_handler.dart';
import '../routes/app_routes.dart';
import 'package:get/get.dart';

/// An error safe to show directly in the UI.
///
/// `Exception.toString()` prefixes messages with "Exception:", which used to
/// leak backend-style errors into snackbars throughout the app. API failures
/// now use this type so every panel receives one clean message.
class ApiRequestException implements Exception {
  const ApiRequestException(this.message, {this.fieldErrors, this.statusCode});

  final String message;
  final Map<String, String>? fieldErrors;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  static const Duration _timeout = Duration(seconds: 30);

  static MediaType _resolveMediaType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) {
      return MediaType('image', 'png');
    } else if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    } else if (lower.endsWith('.webp')) {
      return MediaType('image', 'webp');
    } else if (lower.endsWith('.gif')) {
      return MediaType('image', 'gif');
    } else if (lower.endsWith('.pdf')) {
      return MediaType('application', 'pdf');
    } else if (lower.endsWith('.mp4')) {
      return MediaType('video', 'mp4');
    } else if (lower.endsWith('.mov')) {
      return MediaType('video', 'quicktime');
    } else if (lower.endsWith('.avi')) {
      return MediaType('video', 'x-msvideo');
    } else if (lower.endsWith('.webm')) {
      return MediaType('video', 'webm');
    } else if (lower.endsWith('.m4v')) {
      return MediaType('video', 'x-m4v');
    } else if (lower.endsWith('.3gp')) {
      return MediaType('video', '3gpp');
    } else if (lower.endsWith('.mkv')) {
      return MediaType('video', 'x-matroska');
    }
    return MediaType('image', 'jpeg');
  }

  /// ===============================
  /// MULTIPART POST REQUEST
  /// ===============================
  static Future<Map<String, dynamic>> postMultipart({
    required String endpoint,
    required Map<String, String> fields,
    Map<String, String>? files,
    // Several files under one field name, e.g. {'bill_files': [path1, path2]}.
    Map<String, List<String>>? fileLists,
    bool requireAuth = false,
    String method = 'POST', // 'PATCH' for edits that also upload a file
    Duration? timeout,
  }) async {
    try {
      final uri = Uri.parse(ApiUrls.baseUrl + endpoint);
      debugPrint("🔗 API CALL (MULTIPART $method): $endpoint");
      debugPrint("📤 FIELDS: $fields");
      debugPrint("📤 FILES: $files");

      final request = http.MultipartRequest(method, uri);

      // Add headers: remove Content-Type so http.MultipartRequest auto-sets
      // multipart/form-data; boundary=... instead of leaking application/json.
      final headers = await _buildHeaders(requireAuth);
      headers.removeWhere((k, _) => k.toLowerCase() == 'content-type');
      request.headers.addAll(headers);

      // Add form fields
      request.fields.addAll(fields);

      // Add files with explicit media type
      if (files != null) {
        for (var entry in files.entries) {
          if (entry.value.isNotEmpty) {
            request.files.add(
              await http.MultipartFile.fromPath(
                entry.key,
                entry.value,
                contentType: _resolveMediaType(entry.value),
              ),
            );
          }
        }
      }
      if (fileLists != null) {
        for (final entry in fileLists.entries) {
          for (final path in entry.value.where((p) => p.isNotEmpty)) {
            request.files.add(
              await http.MultipartFile.fromPath(
                entry.key,
                path,
                contentType: _resolveMediaType(path),
              ),
            );
          }
        }
      }

      final effectiveTimeout = timeout ?? _timeout;
      final streamedResponse = await request.send().timeout(effectiveTimeout);

      final response = await http.Response.fromStream(streamedResponse);

      return _handleResponse(response);
    } on SocketException catch (e) {
      // The reason (e.g. "Failed host lookup", "Network is unreachable") tells offline from DNS problems.
      debugPrint("❌ NO INTERNET: $endpoint ($e)");
      GlobalErrorHandler.showNoInternet();
      throw const ApiRequestException(
        "No internet connection. Please try again.",
      );
    } on TimeoutException {
      debugPrint("⏳ API TIMEOUT: $endpoint");
      GlobalErrorHandler.showServerError();
      throw const ApiRequestException(
        "The server took too long to respond. Please try again.",
      );
    } catch (e) {
      rethrow;
    }
  }

  /// ===============================
  /// PUT REQUEST
  /// ===============================
  static Future<Map<String, dynamic>> put({
    required String endpoint,
    required Map<String, dynamic> data,
    bool requireAuth = false,
  }) async {
    try {
      final uri = Uri.parse(ApiUrls.baseUrl + endpoint);

      debugPrint("🔗 API CALL (PUT): $endpoint");
      debugPrint("📤 BODY: $data");

      final response = await http
          .put(
            uri,
            headers: await _buildHeaders(requireAuth),
            body: jsonEncode(data),
          )
          .timeout(_timeout);

      debugPrint("📥 STATUS CODE: ${response.statusCode}");
      debugPrint("📥 RESPONSE: ${response.body}");

      return _handleResponse(response);
    } on SocketException catch (e) {
      // The reason (e.g. "Failed host lookup", "Network is unreachable") tells offline from DNS problems.
      debugPrint("❌ NO INTERNET: $endpoint ($e)");
      GlobalErrorHandler.showNoInternet();
      throw const ApiRequestException(
        "No internet connection. Please try again.",
      );
    } on TimeoutException {
      debugPrint("⏳ API TIMEOUT: $endpoint");
      GlobalErrorHandler.showServerError();
      throw const ApiRequestException(
        "The server took too long to respond. Please try again.",
      );
    } catch (e) {
      rethrow;
    }
  }

  /// ===============================
  /// PATCH REQUEST
  /// ===============================
  static Future<Map<String, dynamic>> patch({
    required String endpoint,
    required Map<String, dynamic> data,
    bool requireAuth = false,
  }) async {
    try {
      final uri = Uri.parse(ApiUrls.baseUrl + endpoint);

      debugPrint("🔗 API CALL (PATCH): $endpoint");
      debugPrint("📤 BODY: $data");

      final response = await http
          .patch(
            uri,
            headers: await _buildHeaders(requireAuth),
            body: jsonEncode(data),
          )
          .timeout(_timeout);

      debugPrint("📥 STATUS CODE: ${response.statusCode}");

      return _handleResponse(response);
    } on SocketException catch (e) {
      // The reason (e.g. "Failed host lookup", "Network is unreachable") tells offline from DNS problems.
      debugPrint("❌ NO INTERNET: $endpoint ($e)");
      GlobalErrorHandler.showNoInternet();
      throw const ApiRequestException(
        "No internet connection. Please try again.",
      );
    } on TimeoutException {
      debugPrint("⏳ API TIMEOUT: $endpoint");
      GlobalErrorHandler.showServerError();
      throw const ApiRequestException(
        "The server took too long to respond. Please try again.",
      );
    } catch (e) {
      rethrow;
    }
  }

  /// ===============================
  /// DELETE REQUEST
  /// ===============================
  static Future<Map<String, dynamic>> delete({
    required String endpoint,
    bool requireAuth = false,
  }) async {
    try {
      final uri = Uri.parse(ApiUrls.baseUrl + endpoint);

      debugPrint("🔗 API CALL (DELETE): $endpoint");

      final response = await http
          .delete(uri, headers: await _buildHeaders(requireAuth))
          .timeout(_timeout);

      debugPrint("📥 STATUS CODE: ${response.statusCode}");

      return _handleResponse(response);
    } on SocketException catch (e) {
      // The reason (e.g. "Failed host lookup", "Network is unreachable") tells offline from DNS problems.
      debugPrint("❌ NO INTERNET: $endpoint ($e)");
      GlobalErrorHandler.showNoInternet();
      throw const ApiRequestException(
        "No internet connection. Please try again.",
      );
    } on TimeoutException {
      debugPrint("⏳ API TIMEOUT: $endpoint");
      GlobalErrorHandler.showServerError();
      throw const ApiRequestException(
        "The server took too long to respond. Please try again.",
      );
    } catch (e) {
      rethrow;
    }
  }

  /// ===============================
  /// NORMAL POST REQUEST (JSON)
  /// ===============================
  static Future<Map<String, dynamic>> post({
    required String endpoint,
    required Map<String, dynamic> body,
    bool requireAuth = false,
    bool suppressErrorDialog = false,
  }) async {
    try {
      final uri = Uri.parse(ApiUrls.baseUrl + endpoint);
      debugPrint("🔗 API CALL (POST): $endpoint");

      final response = await http
          .post(
            uri,
            headers: await _buildHeaders(requireAuth),
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      debugPrint("📥 STATUS CODE: ${response.statusCode}");

      return _handleResponse(
        response,
        suppressErrorDialog: suppressErrorDialog,
      );
    } on SocketException catch (e) {
      // The reason (e.g. "Failed host lookup", "Network is unreachable") tells offline from DNS problems.
      debugPrint("❌ NO INTERNET: $endpoint ($e)");
      if (!suppressErrorDialog) GlobalErrorHandler.showNoInternet();
      throw const ApiRequestException(
        "No internet connection. Please try again.",
      );
    } on TimeoutException {
      debugPrint("⏳ API TIMEOUT: $endpoint");
      if (!suppressErrorDialog) GlobalErrorHandler.showServerError();
      throw const ApiRequestException(
        "The server took too long to respond. Please try again.",
      );
    } catch (e) {
      rethrow;
    }
  }

  /// ===============================
  /// GET REQUEST
  /// ===============================
  static Future<dynamic> get({
    required String endpoint,
    bool requireAuth = false,
    bool suppressErrorDialog = false,
  }) async {
    try {
      var uri = Uri.parse(ApiUrls.baseUrl + endpoint);
      if (Get.isRegistered<BuyerBranchController>()) {
        final branchId = Get.find<BuyerBranchController>().selectedFilterBranchId.value;
        if (branchId != null &&
            !uri.queryParameters.containsKey('branch_id') &&
            const {
              '/api/products/',
              '/api/offers/list/',
              '/api/contracts/',
              '/api/buyer/consignments/',
              '/api/buyer/delivery-challans/',
            }.contains(uri.path)) {
          uri = uri.replace(
            queryParameters: {...uri.queryParameters, 'branch_id': '$branchId'},
          );
        }
      }
      debugPrint("🔗 API CALL (GET): ${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}");

      final response = await http
          .get(uri, headers: await _buildHeaders(requireAuth))
          .timeout(_timeout);

      debugPrint("📥 STATUS CODE: ${response.statusCode}");

      return _handleResponse(
        response,
        suppressErrorDialog: suppressErrorDialog,
      );
    } on SocketException catch (e) {
      // The reason (e.g. "Failed host lookup", "Network is unreachable") tells offline from DNS problems.
      debugPrint("❌ NO INTERNET: $endpoint ($e)");
      if (!suppressErrorDialog) GlobalErrorHandler.showNoInternet();
      throw const ApiRequestException(
        "No internet connection. Please try again.",
      );
    } on TimeoutException {
      debugPrint("⏳ API TIMEOUT: $endpoint");
      if (!suppressErrorDialog) GlobalErrorHandler.showServerError();
      throw const ApiRequestException(
        "The server took too long to respond. Please try again.",
      );
    } catch (e) {
      debugPrint("❌ API FAILED (GET): $endpoint");
      debugPrint("⚠️ ERROR: $e");
      rethrow;
    }
  }

  /// ===============================
  /// BUILD HEADERS
  /// ===============================
  static Future<Map<String, String>> _buildHeaders(bool requireAuth) async {
    Map<String, String> headers = {"Content-Type": "application/json"};

    if (requireAuth) {
      final token = await AppPreferences.getAccessToken();

      if (token != null) {
        headers["Authorization"] = "Bearer $token";
        // Buyer & Seller account: this phone's own panel, so it can be the Seller here while the web
        // (or another phone) is the Buyer at the same time. The server ignores it for other roles.
        final panel = await AppPreferences.getActivePanel();
        if (panel == 'buyer' || panel == 'seller') headers["X-Active-Panel"] = panel!;
      } else {
        _triggerSessionExpiryRedirect();
        throw const ApiRequestException("Please sign in again to continue.");
      }
    }

    return headers;
  }

  /// ===============================
  /// HANDLE RESPONSE
  /// ===============================
  static dynamic _handleResponse(
    http.Response response, {
    bool suppressErrorDialog = false,
  }) {
    final statusCode = response.statusCode;
    final body = response.body;

    if (statusCode >= 200 && statusCode < 400) {
      if (body.trim().isEmpty) {
        return <String, dynamic>{
          "success": true,
          "message": "Action successful",
        };
      }
      try {
        return jsonDecode(body);
      } catch (_) {
        return <String, dynamic>{
          "success": true,
          "message": "Action successful",
        };
      }
    } else {
      debugPrint("❌ API RESPONSE ERROR");
      debugPrint("📥 STATUS CODE: $statusCode");
      debugPrint("📥 RESPONSE BODY: $body");

      String errorMessage = "Something went wrong. Please try again.";
      final rawFieldErrors = <String, String>{};
      if (body.trim().startsWith("<") ||
          body.contains("<!doctype") ||
          body.contains("<html")) {
        errorMessage =
            "Server is temporarily unavailable (HTML response). Please try again later.";
      } else {
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map) {
            final messages = <String>[];

            Map? errSource;
            if (decoded['errors'] is Map) {
              errSource = decoded['errors'] as Map;
            } else if (decoded['error'] is Map) {
              errSource = decoded['error'] as Map;
            }

            if (errSource != null) {
              errSource.forEach((key, val) {
                final k = key.toString();
                final text = val is List ? val.join(', ') : val.toString();
                rawFieldErrors[k] = text;
                messages.add(_fieldErrorMessage(k, text));
              });
            } else if (decoded['detail'] is String &&
                decoded['detail'].toString().trim().isNotEmpty) {
              messages.add(decoded['detail']);
            } else if (decoded['error'] is String &&
                decoded['error'].toString().trim().isNotEmpty) {
              messages.add(decoded['error']);
            } else if (decoded['message'] is String &&
                decoded['message'].toString().trim().isNotEmpty) {
              messages.add(decoded['message']);
            } else {
              decoded.forEach((key, val) {
                if (key == 'status' ||
                    key == 'statusCode' ||
                    key == 'status_code' ||
                    key == 'environment' ||
                    key == 'tested_at' ||
                    key == 'http_status' ||
                    key == 'success') {
                  return;
                }

                final k = key.toString();
                if (val is List) {
                  final text = val.join(', ');
                  rawFieldErrors[k] = text;
                  messages.add(_fieldErrorMessage(k, text));
                } else if (val is String && val.trim().isNotEmpty) {
                  rawFieldErrors[k] = val;
                  messages.add(_fieldErrorMessage(k, val));
                } else if (val is Map) {
                  val.forEach((kSub, v) {
                    final composite = '$k.$kSub';
                    final text = v.toString();
                    rawFieldErrors[composite] = text;
                    messages.add(_fieldErrorMessage(composite, text));
                  });
                }
              });
            }

            if (messages.isNotEmpty) {
              errorMessage = userFriendlyErrorMessage(messages.join('\n'));
            }
          } else if (decoded is List) {
            errorMessage = decoded.join('\n');
          } else if (decoded is String && decoded.trim().isNotEmpty) {
            errorMessage = userFriendlyErrorMessage(decoded);
          }
        } catch (_) {
          if (statusCode >= 500) {
            errorMessage =
                "The server is temporarily unavailable. Please try again later.";
          }
        }
      }

      if (statusCode >= 500) {
        if (!suppressErrorDialog) GlobalErrorHandler.showServerError();
        throw ApiRequestException(userFriendlyErrorMessage(errorMessage));
      } else if (statusCode == 400) {
        throw ApiRequestException(
          userFriendlyErrorMessage(errorMessage),
          fieldErrors: rawFieldErrors.isNotEmpty ? rawFieldErrors : null,
        );
      } else if (statusCode == 401) {
        _triggerSessionExpiryRedirect();
        throw ApiRequestException(
          userFriendlyErrorMessage(
            errorMessage.isNotEmpty &&
                    errorMessage != "Something went wrong. Please try again."
                ? errorMessage
                : "Please sign in again to continue.",
          ),
        );
      } else if (statusCode == 403) {
        throw ApiRequestException(
          userFriendlyErrorMessage(
            errorMessage.isNotEmpty &&
                    errorMessage != "Something went wrong. Please try again."
                ? errorMessage
                : "You do not have permission to perform this action.",
          ),
        );
      } else if (statusCode == 404) {
        throw ApiRequestException(
          userFriendlyErrorMessage(
            errorMessage.isNotEmpty &&
                    errorMessage != "Something went wrong. Please try again."
                ? errorMessage
                : "The requested item was not found.",
          ),
          statusCode: statusCode,
        );
      } else {
        throw ApiRequestException(userFriendlyErrorMessage(errorMessage));
      }
    }
  }

  /// Converts common Django/DRF validation output into messages suitable for
  /// every role's snackbar or dialog. Keep this public for unit tests and for
  /// UI code that receives an error outside [ApiClient].
  static String userFriendlyErrorMessage(String message) {
    final cleaned = message
        .replaceFirst(RegExp(r'^Exception:\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final normalized = cleaned.toLowerCase();

    if (normalized.contains('branch') &&
        (normalized.contains('ref code') ||
            normalized.contains('reference code') ||
            normalized.contains('referral code') ||
            normalized.contains('branch_code')) &&
        (normalized.contains('invalid') ||
            normalized.contains('not found') ||
            normalized.contains('does not exist'))) {
      return 'Invalid branch reference code. Please check the code and try again.';
    }
    if (normalized.contains('branch') &&
        (normalized.contains('ref code') ||
            normalized.contains('reference code') ||
            normalized.contains('referral code') ||
            normalized.contains('branch_code')) &&
        normalized.contains('required')) {
      return 'Enter the branch reference code to continue.';
    }
    if (normalized.contains('transporter_id') &&
        normalized.contains('required')) {
      return 'Select a transporter before continuing.';
    }
    if (normalized.contains('invalid credentials')) {
      return 'The mobile number or password is incorrect.';
    }
    if (normalized.contains('html response') ||
        normalized.contains('server error') ||
        normalized.contains('internal server error')) {
      return 'The server is temporarily unavailable. Please try again later.';
    }
    if (normalized.contains('permission denied') ||
        normalized.contains('forbidden')) {
      return 'You do not have permission to perform this action.';
    }
    if (normalized.contains('not found')) {
      return 'The requested item was not found.';
    }
    return cleaned.isEmpty
        ? 'Something went wrong. Please try again.'
        : cleaned;
  }

  static String _fieldErrorMessage(String field, String detail) {
    final normalizedField = field.toLowerCase().replaceAll('-', '_');
    var friendlyDetail = detail.trim();
    if (friendlyDetail.toLowerCase().contains('a valid integer is required') ||
        friendlyDetail.toLowerCase().contains('valid integer is required')) {
      friendlyDetail = 'Please enter a valid number.';
    }

    if (normalizedField == 'branch_code' ||
        normalizedField == 'branch_ref_code' ||
        normalizedField == 'branch_reference_code') {
      return 'Branch reference code: $friendlyDetail';
    }
    if (normalizedField == 'transporter_id') {
      return friendlyDetail.contains('required') ||
              friendlyDetail.contains('valid number')
          ? 'Please select a transporter'
          : 'Transporter: $friendlyDetail';
    }
    if (normalizedField == 'non_field_errors' || normalizedField == 'detail') {
      return friendlyDetail;
    }
    const fieldLabels = <String, String>{
      'phone': 'Mobile number',
      'mobile': 'Mobile number',
      'mobile_number': 'Mobile number',
      'phone_number': 'Phone number',
      'driver_name': 'Driver name',
      'license_number': 'License number',
      'license_expiry': 'License expiry',
      'experience': 'Experience',
      'email': 'Email address',
      'gst_number': 'GST number',
      'pan_number': 'PAN number',
      'aadhar_number': 'Aadhaar number',
      'aadhaar_number': 'Aadhaar number',
      'password': 'Password',
      'confirm_password': 'Confirm password',
      'quantity': 'Quantity',
      'price': 'Price',
      'branch_id': 'Branch',
      'company_id': 'Company',
      'driver_id': 'Driver',
      'vehicle_id': 'Vehicle',
    };
    final readableField =
        fieldLabels[normalizedField] ??
        field
            .replaceAll(RegExp(r'[_\.]'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
    return readableField.isEmpty
        ? friendlyDetail
        : '$readableField: $friendlyDetail';
  }

  static bool _isRedirecting = false;
  static void _triggerSessionExpiryRedirect() {
    if (_isRedirecting) return;
    _isRedirecting = true;
    Future.microtask(() async {
      try {
        await AppPreferences.logout();
      } catch (_) {}
      try {
        if (Get.currentRoute != AppRoutes.login) {
          Get.offAllNamed(AppRoutes.login);
        }
      } finally {
        Future.delayed(const Duration(seconds: 2), () {
          _isRedirecting = false;
        });
      }
    });
  }
}
