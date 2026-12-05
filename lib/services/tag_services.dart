import 'package:flutter/foundation.dart';
import '../comman/api_url.dart';
import '../modules/users/model/tag_model.dart';
import '../network/api_client.dart';

class TagService {

  /// ===============================
  /// FETCH TAG LIST
  /// ===============================
  /// User Tags for the create / edit user form (Product Tags are for offers and brands), every page.
  static Future<List<Tag>> fetchTags() async {
    try {
      final rows = <dynamic>[];
      for (var page = 1; page <= 50; page++) {
        final dynamic response = await ApiClient.get(
          endpoint: '${ApiUrls.tagsList}?tag_type=user&page=$page',
          requireAuth: true,
        );

        if (response == null) {
          throw Exception("Invalid Tag List response");
        }

        // The API wraps the list as {success, message, data: {results|list}}.
        final body = Map<String, dynamic>.from(response);
        final data = body['data'];
        if (data is List) {
          rows.addAll(data);
          break;
        } else if (data is Map && data['results'] is List) {
          rows.addAll(data['results'] as List);
          if (data['next'] == null) break;
        } else if (body['results'] is List) {
          rows.addAll(body['results'] as List);
          break;
        } else {
          break;
        }
      }
      final tags = rows
          .whereType<Map>()
          .where((e) => '${e['tag_type'] ?? 'user'}' == 'user')
          .map((e) => Tag.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      // The list comes newest first (Tag Master); the picker reads better by name.
      tags.sort((a, b) => a.tagName.toLowerCase().compareTo(b.tagName.toLowerCase()));
      return tags;
    } catch (e) {
      debugPrint("❌ Fetch Tags Error: $e");
      rethrow;
    }
  }
}
