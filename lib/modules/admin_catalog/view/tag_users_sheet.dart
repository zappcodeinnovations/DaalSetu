import 'package:daalsetu/l10n/server_text.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../network/api_client.dart';
import '../../../utils/app_snackbar.dart';

/// A User Tag's buyers / sellers (Admin and Super Admin): who has the tag, and tick / untick to assign or
/// remove it. Server: GET / POST `/api/tags/<id>/users/` (only users of the admin's branch scope).
class TagUsersSheet extends StatefulWidget {
  const TagUsersSheet({super.key, required this.tagId, required this.tagName});

  final Object tagId;
  final String tagName;

  /// Opens the sheet; true when the assignment was saved (the list then reloads its counts).
  static Future<bool> show(BuildContext context, Map<String, dynamic> record) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => TagUsersSheet(
        tagId: record['id'],
        tagName: '${record['tag_name'] ?? record['name'] ?? ''}',
      ),
    );
    return saved == true;
  }

  @override
  State<TagUsersSheet> createState() => _TagUsersSheetState();
}

class _TagUsersSheetState extends State<TagUsersSheet> {
  final _search = TextEditingController();
  Timer? _debounce;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<Map<String, dynamic>> _rows = const [];

  /// Ticked users; kept across searches, sent as the full list on Save.
  final Set<int> _checked = {};

  String get _endpoint => '/api/tags/${widget.tagId}/users/';

  @override
  void initState() {
    super.initState();
    _load(first: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _maps(dynamic value) =>
      (value is List ? value : const []).whereType<Map>().map(Map<String, dynamic>.from).toList();

  Future<void> _load({bool first = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final term = _search.text.trim();
      final endpoint = term.isEmpty ? _endpoint : '$_endpoint?search=${Uri.encodeQueryComponent(term)}';
      final response = await ApiClient.get(endpoint: endpoint, requireAuth: true);
      final data = response is Map ? response['data'] : null;
      final assigned = _maps(data is Map ? data['assigned'] : null);
      final available = _maps(data is Map ? data['available'] : null);
      if (!mounted) return;
      setState(() {
        if (first) {
          _checked
            ..clear()
            ..addAll(assigned.map((row) => int.tryParse('${row['id']}') ?? -1));
        }
        _rows = [...assigned, ...available];
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final response = await ApiClient.post(
        endpoint: _endpoint,
        body: {'user_ids': _checked.where((id) => id > 0).toList()},
        requireAuth: true,
      );
      if (!mounted) return;
      AppSnackbar.showSnackBar(
        context,
        SnackBar(content: Text('${response['message'] ?? 'Saved.'}')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        AppSnackbar.showSnackBar(
          context,
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Assigned first.
    final rows = [..._rows]..sort((a, b) {
        final aOn = _checked.contains(int.tryParse('${a['id']}')) ? 0 : 1;
        final bOn = _checked.contains(int.tryParse('${b['id']}')) ? 0 : 1;
        return aOn.compareTo(bOn);
      });
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Users with tag "@tag"'.trParams({'tag': widget.tagName}),
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                key: const Key('tag-users-search'),
                controller: _search,
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search name, mobile or company'.tr,
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 350), _load);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'Tick the buyers / sellers who should have this tag, then Save. @count assigned.'.trParams({'count': '${_checked.length}'}),
                style: theme.textTheme.bodySmall,
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
                      : rows.isEmpty
                          ? Center(child: Text('No buyers or sellers found.'.tr))
                          : ListView.builder(
                              itemCount: rows.length,
                              itemBuilder: (_, index) {
                                final row = rows[index];
                                final id = int.tryParse('${row['id']}') ?? -1;
                                final role = '${row['role'] ?? ''}'.replaceAll('both_sellerandbuyer', 'buyer & seller');
                                final company = '${row['company'] ?? ''}'.trim();
                                return CheckboxListTile(
                                  key: Key('tag-user-$id'),
                                  value: _checked.contains(id),
                                  controlAffinity: ListTileControlAffinity.leading,
                                  title: Text('${row['name'] ?? ''}'), // l10n-ignore: user name from server
                                  subtitle: Text(
                                    [
                                      '${row['mobile'] ?? ''}',
                                      if (company.isNotEmpty) company,
                                      trServer(role),
                                    ].where((part) => part.isNotEmpty).join(' · '),
                                  ),
                                  onChanged: (on) => setState(() {
                                    if (on == true) {
                                      _checked.add(id);
                                    } else {
                                      _checked.remove(id);
                                    }
                                  }),
                                );
                              },
                            ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('tag-users-save'),
                    onPressed: _saving || _loading ? null : _save,
                    icon: _saving
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save_outlined),
                    label: Text('Save'.tr),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
