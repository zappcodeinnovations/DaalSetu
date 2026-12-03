import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:daalsetu/modules/admin_catalog/model/admin_record.dart';
import 'package:daalsetu/network/api_client.dart';

class AdminPageResult {
  const AdminPageResult({
    required this.records,
    required this.hasNext,
    required this.total,
  });

  final List<AdminRecord> records;
  final bool hasNext;
  final int? total;
}

class AdminCatalogRepository {
  const AdminCatalogRepository(this.config);

  final AdminModuleConfig config;

  Future<AdminPageResult> fetch({
    required int page,
    required int pageSize,
    String search = '',
    String filter = '',
    String dateFrom = '',
    String dateTo = '',
  }) async {
    final query = <String, String>{
      ...config.staticQuery,
      // Servers that know these filter by them; the app also filters what it got, so every list agrees.
      if (dateFrom.isNotEmpty) 'date_from': dateFrom,
      if (dateTo.isNotEmpty) 'date_to': dateTo,
      'page': '$page',
      'page_size': '$pageSize',
      if (search.isNotEmpty && config.searchParameter != null)
        config.searchParameter!: search,
      if (filter.isNotEmpty && config.filterParameter != null)
        config.filterParameter!: filter,
    };
    final endpoint = Uri(
      path: config.listEndpoint,
      queryParameters: query,
    ).toString();
    final response = await ApiClient.get(endpoint: endpoint, requireAuth: true);
    final decoded = _decodeList(response);
    var records = decoded.$1;
    if (config.clientFilter != null) {
      records = records.where(config.clientFilter!).toList();
    }
    return AdminPageResult(
      records: records.map(AdminRecord.new).toList(),
      hasNext: decoded.$2,
      total: decoded.$3,
    );
  }

  Future<AdminRecord> detail(AdminRecord record) async {
    final id = config.recordId(record);
    if (config.detailEndpoint == null || id.isEmpty) return record;
    final response = await ApiClient.get(
      endpoint: config.detailEndpoint!(id),
      requireAuth: true,
    );
    if (response is Map) {
      final map = Map<String, dynamic>.from(response);
      // Detail payloads come as {"data": {...}}, {"buyer_offer": {...}} or the object itself.
      for (final key in const ['data', 'buyer_offer', 'result', 'item']) {
        final data = map[key];
        if (data is Map) return AdminRecord(Map<String, dynamic>.from(data));
      }
      return AdminRecord(map);
    }
    return record;
  }

  /// [files] maps field keys to local file paths; when present the request is multipart.
  Future<void> create(Map<String, dynamic> body, {Map<String, String> files = const {}}) async {
    Map<String, dynamic> response = {};
    if (files.isNotEmpty) {
      response = await ApiClient.postMultipart(
        endpoint: config.createEndpoint!,
        fields: _formFields(body),
        files: files,
        requireAuth: true,
      );
    } else {
      final res = await ApiClient.post(
        endpoint: config.createEndpoint!,
        body: body,
        requireAuth: true,
      );
      response = res;
    }

    if ((config.key == 'sub_categories' || config.key == 'categories') &&
        (files['image']?.isNotEmpty ?? false)) {
      final dynamic data = response['data'] is Map ? response['data'] : response;
      final newId = data is Map ? data['id'] : null;
      if (newId != null) {
        try {
          await ApiClient.postMultipart(
            endpoint: '/api/categories/$newId/image/',
            fields: {},
            files: {'image': files['image']!},
            requireAuth: true,
          );
        } catch (_) {}
      }
    }
  }

  Future<void> update(String id, Map<String, dynamic> body, {Map<String, String> files = const {}}) async {
    final endpoint = config.updateEndpoint!(id);
    if (files.isNotEmpty) {
      await ApiClient.postMultipart(
        endpoint: endpoint,
        method: config.updateMethod == AdminRequestMethod.post ? 'POST' : 'PATCH',
        fields: _formFields(body),
        files: files,
        requireAuth: true,
      );
    } else if (config.updateMethod == AdminRequestMethod.post) {
      await ApiClient.post(endpoint: endpoint, body: body, requireAuth: true);
    } else {
      await ApiClient.patch(endpoint: endpoint, data: body, requireAuth: true);
    }

    if ((config.key == 'sub_categories' || config.key == 'categories') &&
        (files['image']?.isNotEmpty ?? false)) {
      try {
        await ApiClient.postMultipart(
          endpoint: '/api/categories/$id/image/',
          fields: {},
          files: {'image': files['image']!},
          requireAuth: true,
        );
      } catch (_) {}
    }
  }

  /// Multipart bodies are flat strings; lists go as comma-separated ids (the backend accepts both).
  Map<String, String> _formFields(Map<String, dynamic> body) => {
        for (final entry in body.entries)
          if (entry.value != null)
            entry.key: entry.value is List ? (entry.value as List).join(',') : '${entry.value}',
      };

  /// [password]: the signed-in user's own account password, for a module whose delete asks for it
  /// (Branch Master); it goes in a POST body like the web page sends it.
  Future<void> delete(String id, {String? password}) async {
    final endpoint = config.deleteEndpoint!(id);
    if (config.key == 'users' || password != null) {
      await ApiClient.post(
        endpoint: endpoint,
        body: password == null ? const {} : {'password': password},
        requireAuth: true,
        suppressErrorDialog: password != null,
      );
      return;
    }
    await ApiClient.delete(endpoint: endpoint, requireAuth: true);
  }

  (List<Map<String, dynamic>>, bool, int?) _decodeList(dynamic response) {
    if (response is List) {
      return (
        response.whereType<Map>().map(Map<String, dynamic>.from).toList(),
        false,
        response.length,
      );
    }
    if (response is! Map) {
      throw Exception('Invalid ${config.title} response');
    }
    final map = Map<String, dynamic>.from(response);
    dynamic raw = map['results'] ??
        map['data'] ??
        map['items'] ??
        map['brands'] ??
        map['buyer_offers'] ??
        map['contracts'];
    if (raw is Map) {
      raw = raw['results'] ?? raw['data'] ?? raw['items'] ?? raw['brands'];
    }
    if (raw is! List) {
      if (map.containsKey('id')) return ([map], false, 1);
      return (const [], false, 0);
    }
    // DRF pages use next/count; the parity APIs use {"pagination": {"has_next", "count"}}.
    final pagination = map['pagination'] is Map ? map['pagination'] as Map : const {};
    final next = map['next'];
    final hasNext = pagination.isNotEmpty
        ? pagination['has_next'] == true
        : next != null && next.toString().isNotEmpty;
    final count = int.tryParse((pagination['count'] ?? map['count'] ?? map['total'] ?? '').toString());
    return (
      raw.whereType<Map>().map(Map<String, dynamic>.from).toList(),
      hasNext,
      count,
    );
  }
}
