import '../modules/kyc/model/my_kyc_model.dart';
import '../network/api_client.dart';

/// The user's own KYC (submit / status / correct and resubmit) and the admin review actions.
/// Same endpoints as the web KYC pages.
class MyKycService {
  MyKycService._();

  static Future<MyKycModel> fetch({bool silent = false}) async {
    final response = await ApiClient.get(
      endpoint: '/api/kyc/me/',
      requireAuth: true,
      suppressErrorDialog: silent,
    );
    final data = response is Map ? response['data'] : null;
    return MyKycModel.fromJson(data is Map ? Map<String, dynamic>.from(data) : const {});
  }

  /// [files] maps a document field (pan_document / aadhaar_document / gst_document) to a local path.
  static Future<Map<String, dynamic>> submit({
    required String panNumber,
    required Map<String, String> files,
    Set<String> remove = const {},
  }) {
    return ApiClient.postMultipart(
      endpoint: '/api/kyc/me/submit/',
      requireAuth: true,
      fields: {
        'pan_number': panNumber.trim().toUpperCase(),
        for (final field in remove) 'remove_$field': '1',
      },
      files: files,
    );
  }

  static Future<void> markApprovalPopupSeen() async {
    try {
      await ApiClient.post(endpoint: '/api/kyc/me/popup-seen/', requireAuth: true, body: {});
    } catch (_) {}
  }

  // ------------------------------------------------------------- admin

  static Future<Map<String, dynamic>> adminDetails(int userId) async {
    final response = await ApiClient.get(endpoint: '/api/kyc/$userId/details/', requireAuth: true);
    final data = response is Map ? response['data'] : null;
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  static Future<Map<String, dynamic>> approve(int userId) =>
      ApiClient.post(endpoint: '/api/kyc/$userId/approve/', requireAuth: true, body: {});

  static Future<Map<String, dynamic>> reject(int userId, String remarks) =>
      ApiClient.post(endpoint: '/api/kyc/$userId/reject/', requireAuth: true, body: {'remarks': remarks});

  static Future<Map<String, dynamic>> requestResubmission(int userId, String remarks, List<String> fields) =>
      ApiClient.post(
        endpoint: '/api/kyc/$userId/request-resubmission/',
        requireAuth: true,
        body: {'remarks': remarks, 'correction_fields': fields},
      );
}
