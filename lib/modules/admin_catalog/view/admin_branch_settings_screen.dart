import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_drawer.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/app_snackbar.dart';

class AdminBranchSettingsScreen extends StatefulWidget {
  const AdminBranchSettingsScreen({super.key});

  @override
  State<AdminBranchSettingsScreen> createState() =>
      _AdminBranchSettingsScreenState();
}

class _AdminBranchSettingsScreenState extends State<AdminBranchSettingsScreen> {
  static const _endpoint = '/api/admin/branch-settings/';

  bool loading = true;
  String? error;
  String? savingKey;
  bool buyerCrossBranchAccess = false;
  bool transporterCrossBranchBidding = false;

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  String _message(Object value) =>
      value.toString().replaceFirst('Exception: ', '');

  Future<void> loadSettings() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final response = await ApiClient.get(
        endpoint: _endpoint,
        requireAuth: true,
      );
      final raw = response is Map ? response['data'] : null;
      if (raw is! Map) throw Exception('Invalid branch settings response.');
      if (!mounted) return;
      setState(() {
        buyerCrossBranchAccess = raw['buyer_cross_branch_access'] == true;
        transporterCrossBranchBidding =
            raw['transporter_cross_branch_bidding'] == true;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() => error = _message(exception));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> updateSetting(String key, bool enabled) async {
    setState(() => savingKey = key);
    try {
      final response = await ApiClient.post(
        endpoint: _endpoint,
        body: {'setting': key, 'enabled': enabled},
        requireAuth: true,
      );
      if (!mounted) return;
      final savedValue = response['enabled'] is bool
          ? response['enabled'] as bool
          : enabled;
      setState(() {
        if (key == 'buyer_cross_branch_access') {
          buyerCrossBranchAccess = savedValue;
        } else {
          transporterCrossBranchBidding = savedValue;
        }
      });
      AppSnackbar.showSnackBar(context, 
        SnackBar(
          content: Text(
            (response['message'] ?? 'Branch setting updated.').toString(),
          ),
        ),
      );
    } catch (exception) {
      if (!mounted) return;
      AppSnackbar.showSnackBar(context, 
        SnackBar(
          content: Text(_message(exception)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => savingKey = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBorder = isDark ? AppTheme.borderColor : const Color(0xFFFFE0B2);

    return Scaffold(
      drawer: const AdminDrawer(activeKey: 'branch_settings'),
      appBar: HeroHeader(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            tooltip: 'Open navigation menu'.tr,
            onPressed: () => AppShell.openDrawer(activeKey: 'branch_settings'),
          ),
        ),
        title: 'Branch Settings'.tr,
        subtitle: 'Configure enterprise cross-branch permissions'.tr,
        trailing: IconButton(
          tooltip: 'Refresh'.tr,
          onPressed: loading || savingKey != null ? null : loadSettings,
          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? _errorView()
          : RefreshIndicator(
              onRefresh: loadSettings,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: cardBorder, width: 1.2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.admin_panel_settings_outlined,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'These global controls affect buyers and transporters across every branch. Only a Super Admin can change them.'.tr,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _settingCard(
                    keyName: 'buyer_cross_branch_access',
                    icon: Icons.shopping_cart_checkout_outlined,
                    title: 'Buyer Cross-Branch Access'.tr,
                    subtitle:
                        'Allow buyers to view offers outside their own branch.'.tr,
                    value: buyerCrossBranchAccess,
                    cardBorder: cardBorder,
                  ),
                  const SizedBox(height: 12),
                  _settingCard(
                    keyName: 'transporter_cross_branch_bidding',
                    icon: Icons.local_shipping_outlined,
                    title: 'Transporter Cross-Branch Bidding'.tr,
                    subtitle:
                        'Allow transporters to bid on contracts from other branches.'.tr,
                    value: transporterCrossBranchBidding,
                    cardBorder: cardBorder,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_rounded, size: 48),
          const SizedBox(height: 12),
          Text(error!, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: loadSettings,
            icon: const Icon(Icons.refresh_rounded),
            label: Text('Try again'.tr),
          ),
        ],
      ),
    ),
  );

  Widget _settingCard({
    required String keyName,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Color cardBorder,
  }) {
    final saving = savingKey == keyName;
    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: cardBorder, width: 1.2),
      ),
      child: SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        secondary: saving
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(subtitle),
        ),
        value: value,
        onChanged: savingKey == null
            ? (enabled) => updateSetting(keyName, enabled)
            : null,
      ),
    );
  }
}
