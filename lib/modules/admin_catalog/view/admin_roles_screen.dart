import 'package:daalsetu/modules/admin_catalog/view/admin_drawer.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_permission_toggle_panel.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'package:daalsetu/utils/background_refresh.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

class AdminRolesScreen extends StatefulWidget {
  const AdminRolesScreen({super.key, this.showAdminDrawer = true});

  final bool showAdminDrawer;

  @override
  State<AdminRolesScreen> createState() => _AdminRolesScreenState();
}

class _AdminRolesScreenState extends State<AdminRolesScreen> {
  final _search = TextEditingController();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _roles = const [];
  List<Map<String, dynamic>> _categories = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!BackgroundRefresh.active) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final response = await ApiClient.get(
        endpoint: '/api/admin/roles/',
        requireAuth: true,
      );
      if (response is! Map) throw Exception('Roles were not returned.');
      if (!mounted) return;
      setState(() {
        _roles = _maps(response['results']);
        _categories = permissionCategoryList(response['permission_categories']);
      });
    } catch (error) {
      if (mounted && !BackgroundRefresh.active) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> _maps(Object? value) =>
      (value is List ? value : const [])
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList();

  Future<void> _openEditor([Map<String, dynamic>? role]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminRoleEditorScreen(
          role: role,
          permissionCategories: _categories,
        ),
      ),
    );
    if (changed == true) await _load();
  }

  String _message(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  List<Map<String, dynamic>> get _matchingRoles {
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return _roles;
    return _roles.where((role) {
      return [
        role['name'],
        role['slug'],
        role['description'],
      ].map(permissionText).join(' ').toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    refreshOnOpen: false,
    onRefresh: _load,
    child: _page(context),
  );

  Widget _page(BuildContext context) => Scaffold(
    drawer: widget.showAdminDrawer
        ? const AdminDrawer(activeKey: 'roles')
        : null,
    appBar: HeroHeader(
      leading: widget.showAdminDrawer
          ? Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                tooltip: 'Open navigation menu'.tr,
                onPressed: () => AppShell.openDrawer(activeKey: 'roles'),
              ),
            )
          : IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
              onPressed: () => goBackOrHome(context),
            ),
      title: 'Roles'.tr,
      subtitle: 'Manage administrative roles & permissions'.tr,
      trailing: IconButton(
        tooltip: 'Refresh'.tr,
        onPressed: _load,
        icon: const Icon(Icons.refresh_rounded, color: Colors.white),
      ),
    ),
    floatingActionButton: Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFE65100),
            Color(0xFFF57C00),
            Color(0xFFFFA000),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE65100).withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: _loading ? null : () => _openEditor(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Add Role'.tr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? _RoleFailure(message: _error!, onRetry: _load)
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
              children: [
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Search roles'.tr,
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                if (_matchingRoles.isEmpty)
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.55,
                    child: Center(
                      child: Text(
                        _roles.isEmpty
                            ? 'No roles created yet.'.tr
                            : 'No roles match this search.'.tr,
                      ),
                    ),
                  )
                else
                  ..._matchingRoles.map(
                    (role) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _roleCard(role),
                    ),
                  ),
              ],
            ),
          ),
  );

  Widget _roleCard(Map<String, dynamic> role) {
    final name = permissionText(role['name']).isEmpty
        ? permissionText(role['slug'])
        : permissionText(role['name']);
    final permissions = role['permission_ids'] is List
        ? (role['permission_ids'] as List).length
        : 0;
    final system = role['is_system'] == true;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openEditor(role),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: system
                          ? Colors.purple.withValues(alpha: 0.12)
                          : const Color(0xFFE65100).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      system ? Icons.lock_outline : Icons.badge_outlined,
                      color: system ? Colors.purple : const Color(0xFFE65100),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (permissionText(role['description']).isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            permissionText(role['description']),
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFF475569),
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          [(permissions == 1 ? '@count permission' : '@count permissions').trParams({'count': '$permissions'}), if (system) 'System role'.tr].join(' • '),
                          style: TextStyle(
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  InkWell(
                    onTap: () => _openEditor(role),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                        ),
                      ),
                      child: Text(
                        'Edit'.tr,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                  if (!system) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _confirmDeleteRole(role),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.red.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          'Delete'.tr,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.redAccent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteRole(Map<String, dynamic> role) async {
    final roleId = permissionText(role['id']);
    final roleName = permissionText(role['name']).isNotEmpty
        ? permissionText(role['name'])
        : permissionText(role['slug']);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete @name?'.trParams({'name': roleName})),
        content: Text('Users assigned to it will lose this role.'.tr),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF475569)
                      : const Color(0xFFCBD5E1),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text('Cancel'.tr),
            ),
            primary: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
              child: Text('Delete'.tr),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      AppSnackbar.showInfo(
        message: 'Deleting @name', params: {'name': roleName},
        duration: const Duration(seconds: 1),
      );
      await ApiClient.delete(
        endpoint: '/api/admin/roles/${Uri.encodeComponent(roleId)}/',
        requireAuth: true,
      );
      AppSnackbar.snackbar(
        'Success',
        'Role "@name" deleted successfully.', params: {'name': roleName},
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
      _load();
    } catch (error) {
      AppSnackbar.snackbar(
        'Error',
        error.toString().replaceFirst('Exception: ', ''),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }
}

class AdminRoleEditorScreen extends StatefulWidget {
  const AdminRoleEditorScreen({
    super.key,
    this.role,
    required this.permissionCategories,
  });

  final Map<String, dynamic>? role;
  final List<Map<String, dynamic>> permissionCategories;

  @override
  State<AdminRoleEditorScreen> createState() => _AdminRoleEditorScreenState();
}

class _AdminRoleEditorScreenState extends State<AdminRoleEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late Set<int> _permissionIds;
  bool _saving = false;
  bool _deleting = false;

  bool get _editing => widget.role != null;
  String get _id => permissionText(widget.role?['id']);
  bool get _isSystem => widget.role?['is_system'] == true;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: permissionText(widget.role?['name']));
    _description = TextEditingController(
      text: permissionText(widget.role?['description']),
    );
    _permissionIds = _ids(widget.role?['permission_ids']);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Set<int> _ids(Object? value) => (value is List ? value : const [])
      .map(permissionId)
      .whereType<int>()
      .toSet();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final data = {
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'permission_ids': _permissionIds.toList()..sort(),
    };
    try {
      if (_editing) {
        await ApiClient.patch(
          endpoint: '/api/admin/roles/${Uri.encodeComponent(_id)}/',
          data: data,
          requireAuth: true,
        );
      } else {
        await ApiClient.post(
          endpoint: '/api/admin/roles/',
          body: data,
          requireAuth: true,
        );
      }
      if (!mounted) return;
      AppSnackbar.showSnackBar(context, 
        SnackBar(content: Text(_editing ? 'Role updated.' : 'Role created.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) _showError(_message(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete role?'.tr),
        content: Text('Users assigned to it will lose this role.'.tr),
        actions: [
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Delete'.tr),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Cancel'.tr),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await ApiClient.delete(
        endpoint: '/api/admin/roles/${Uri.encodeComponent(_id)}/',
        requireAuth: true,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) _showError(_message(error));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  String _message(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  void _showError(String text) => AppSnackbar.showSnackBar(context, 
    SnackBar(content: Text(text), backgroundColor: Colors.red.shade700),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: const AppBarLeading(), leadingWidth: AppBarLeading.widthFor(context), 
      title: Text(_editing ? 'Edit Role'.tr : 'Create Role'.tr),
      actions: [
        if (_editing && !_isSystem)
          IconButton(
            tooltip: 'Delete role'.tr,
            onPressed: _deleting ? null : _delete,
            icon: _deleting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete_outline),
          ),
      ],
    ),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
          children: [
            if (_isSystem)
              Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'This is a system role. Its name can be shown here, while the API controls which changes are permitted.'.tr,
                ),
              ),
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: 'Role name'.tr,
                border: OutlineInputBorder(),
              ),
              validator: (value) => permissionText(value).isEmpty
                  ? 'Role name is required.'.tr
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              decoration: InputDecoration(
                labelText: 'Description'.tr,
                border: OutlineInputBorder(),
              ),
              minLines: 2,
              maxLines: 4,
            ),
            const SizedBox(height: 20),
            Text('Permissions'.tr, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            AdminPermissionTogglePanel(
              categories: widget.permissionCategories,
              selectedIds: _permissionIds,
              onChanged: (ids) => setState(() => _permissionIds = ids),
            ),
          ],
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: FilledButton.icon(
        onPressed: _saving ? null : _save,
        icon: _saving
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.save_outlined),
        label: Text(
          _saving
              ? 'Saving'.tr
              : _editing
              ? 'Save Changes'.tr
              : 'Create Role'.tr,
        ),
      ),
    ),
  );
}

class _RoleFailure extends StatelessWidget {
  const _RoleFailure({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 42),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text('Retry'.tr),
          ),
        ],
      ),
    ),
  );
}
