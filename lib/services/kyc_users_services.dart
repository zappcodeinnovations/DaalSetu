import '../modules/kyc_users/model/kyc_user_model.dart';
import '../network/api_client.dart';
import '../comman/api_url.dart';

class KycService {
  /// Status counts of the last list call (Pending, Approved, Rejected, Resubmission Required, Incomplete).
  static Map<String, int> lastSummary = {};

  /// Whether the server has a page after the one read last.
  static bool lastHasNext = false;

  /// Fetch KYC Users: one [page] of the list, with the search, role, status and registration-date filters
  /// the server supports.
  static Future<List<KycUserModel>> fetchKycUsers({
    String? search,
    String? role,
    String? status,
    String? dateFrom,
    String? dateTo,
    int page = 1,
  }) async {
    final queryParams = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (role != null && role.isNotEmpty && role.toLowerCase() != 'all') {
      queryParams['role'] = role.toLowerCase();
    }
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
      queryParams['status'] = status.toLowerCase();
    }
    if (dateFrom != null && dateFrom.isNotEmpty) queryParams['date_from'] = dateFrom;
    if (dateTo != null && dateTo.isNotEmpty) queryParams['date_to'] = dateTo;

    final uri = Uri(path: ApiUrls.kycUsers, queryParameters: {...queryParams, 'page': '$page'});
    final response = await ApiClient.get(endpoint: uri.toString(), requireAuth: true);
    if (page == 1) {
      final summary = response is Map ? response['summary'] : null;
      lastSummary = {
        if (summary is List)
          for (final item in summary)
            if (item is Map) '${item['status']}': (item['count'] as num?)?.toInt() ?? 0,
      };
    }
    final pagination = response is Map ? response['pagination'] : null;
    lastHasNext = pagination is Map && pagination['has_next'] == true;
    final List results = (response is Map ? response['results'] : null) ?? [];
    return results.map((e) => KycUserModel.fromJson(e)).toList();
  }

  /// Approve KYC
  static Future<void> approveKyc(int id) async {
    await ApiClient.post(
      endpoint: "/api/kyc/$id/approve/",
      requireAuth: true,
      body: {},
    );
  }

  /// Reject KYC
  static Future<void> rejectKyc(int id, String reason) async {
    await ApiClient.post(
      endpoint: "/api/kyc/$id/reject/",
      requireAuth: true,
      body: {"rejection_reason": reason},
    );
  }
}
