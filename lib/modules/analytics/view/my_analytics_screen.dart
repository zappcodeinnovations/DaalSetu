import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_drawer.dart';
import 'package:daalsetu/network/api_client.dart';
import 'package:daalsetu/utils/app_date.dart';
import 'package:daalsetu/utils/money_format.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/ledger.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/services/realtime_socket.dart';
import '../../../utils/app_snackbar.dart';

/// "My Analytics" (MoM point 30): the web /contracts/history/ page for every role.
/// The server scopes it: admins see their branch/team, sellers the contracts they
/// sold, buyers the ones they bought, transporters the ones they carry.
class MyAnalyticsScreen extends StatefulWidget {
  const MyAnalyticsScreen({super.key});

  @override
  State<MyAnalyticsScreen> createState() => _MyAnalyticsScreenState();
}

class _MyAnalyticsScreenState extends State<MyAnalyticsScreen> {
  static const _endpoint = '/api/contracts/history/';

  final searchController = TextEditingController();
  final contractController = TextEditingController();
  final buyerController = TextEditingController();
  final sellerController = TextEditingController();

  bool loading = true;
  bool loadingMore = false;
  bool hasNext = false;
  String? error;
  int page = 1;
  int tradeGroup = 0;

  /// The filters of the list on screen. The auto refresh and "Load more" use these, not what has been
  /// typed since without pressing Apply.
  Map<String, String> _applied = const {};

  /// Bumped when the filter choices arrive, so an open filter sheet shows them.
  final ValueNotifier<int> _choices = ValueNotifier<int>(0);

  /// Counts the visible loads, so an older answer cannot overwrite a newer one.
  int _request = 0;
  String status = '';
  String brand = '';
  String category = '';
  String branch = '';
  String subAdmin = '';
  DateTime? dateFrom;
  DateTime? dateTo;

  /// 'admin' or 'party' (seller / buyer / transporter), as the server reports it.
  String roleView = 'party';

  /// The server sends no money to a user who is only a transporter.
  bool priceHidden = false;
  List<Map<String, dynamic>> records = const [];
  List<Map<String, dynamic>> kpis = const [];
  List<Map<String, dynamic>> brandWise = const [];
  List<Map<String, dynamic>> categoryWise = const [];
  List<Map<String, dynamic>> productWise = const [];
  List<Map<String, dynamic>> statuses = const [];
  List<Map<String, dynamic>> brands = const [];
  List<Map<String, dynamic>> categories = const [];
  List<Map<String, dynamic>> branches = const [];
  List<Map<String, dynamic>> subAdmins = const [];

  bool get isAdminView => roleView == 'admin';

  @override
  void initState() {
    super.initState();
    loadInitial();
  }

  @override
  void dispose() {
    searchController.dispose();
    contractController.dispose();
    buyerController.dispose();
    sellerController.dispose();
    _choices.dispose();
    super.dispose();
  }

  String _message(Object value) =>
      value.toString().replaceFirst('Exception: ', '');

  List<Map<String, dynamic>> _maps(dynamic value) =>
      (value is List ? value : const [])
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();

  Future<void> loadInitial() async {
    await Future.wait([loadOptions(), load(reset: true)]);
  }

  Future<void> loadOptions() async {
    try {
      final response = await ApiClient.get(
        endpoint: '$_endpoint?view=options',
        requireAuth: true,
      );
      final data = response is Map ? response['data'] : null;
      if (!mounted || data is! Map) return;
      setState(() {
        statuses = _maps(data['statuses']);
        brands = _maps(data['brands']);
        categories = _maps(data['categories']);
        branches = _maps(data['branches']);
        subAdmins = _maps(data['sub_admins']);
      });
      _choices.value++;
    } catch (_) {
      // The analytics remain useful even if filter choices cannot be loaded.
    }
  }

  Map<String, String> _typedFilters() => {
        if (searchController.text.trim().isNotEmpty) 'search': searchController.text.trim(),
        if (contractController.text.trim().isNotEmpty) 'contract_id': contractController.text.trim(),
        if (buyerController.text.trim().isNotEmpty) 'buyer': buyerController.text.trim(),
        if (sellerController.text.trim().isNotEmpty) 'seller': sellerController.text.trim(),
        if (status.isNotEmpty) 'status': status,
        if (brand.isNotEmpty) 'brand': brand,
        if (category.isNotEmpty) 'category': category,
        if (branch.isNotEmpty) 'branch': branch,
        if (subAdmin.isNotEmpty) 'sub_admin': subAdmin,
        if (dateFrom != null) 'date_from': _date(dateFrom!),
        if (dateTo != null) 'date_to': _date(dateTo!),
      };

  /// [reset] reads the first page again. [quiet] (auto refresh) does so without a spinner, keeps the
  /// pages brought in with "Load more" and says nothing when it fails.
  Future<void> load({required bool reset, bool quiet = false}) async {
    if (quiet) {
      if (loading || loadingMore) return;
    } else if (reset) {
      _request++;
      _applied = _typedFilters();
      setState(() {
        loading = true;
        loadingMore = false;
        error = null;
        page = 1;
      });
    } else {
      if (loadingMore || !hasNext) return;
      setState(() => loadingMore = true);
    }
    final request = _request;
    final requestedPage = reset ? 1 : page + 1;
    try {
      final endpoint = Uri(path: _endpoint, queryParameters: {'page': '$requestedPage', ..._applied}).toString();
      final response = await ApiClient.get(endpoint: endpoint, requireAuth: true, suppressErrorDialog: quiet);
      if (!mounted || request != _request || response is! Map) return;
      final pagination = response['pagination'] is Map ? response['pagination'] as Map : const {};
      final freshRows = _maps(response['results']);
      setState(() {
        if (reset) {
          roleView = '${response['role_view'] ?? 'party'}';
          priceHidden = response['price_hidden'] == true;
          kpis = _maps(response['kpis']);
          brandWise = _maps(response['brand_wise']);
          categoryWise = _maps(response['category_wise']);
          productWise = _maps(response['product_wise']);
          error = null;
        }
        if (quiet && page > 1) {
          final fresh = freshRows.map(_recordId).toSet();
          records = [...freshRows, ...records.where((row) => !fresh.contains(_recordId(row)))];
        } else {
          records = reset ? freshRows : [...records, ...freshRows];
          page = requestedPage;
          hasNext = pagination['has_next'] == true;
        }
      });
    } catch (exception) {
      if (!mounted || quiet || request != _request) return;
      if (reset) {
        setState(() => error = _message(exception));
      } else {
        AppSnackbar.showSnackBar(
          context,
          SnackBar(
            content: Text(_message(exception)),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted && !quiet && request == _request) {
        setState(() {
          loading = false;
          loadingMore = false;
        });
      }
    }
  }

  String _recordId(Map<String, dynamic> row) => '${row['id'] ?? row['contract_id']}';

  String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  Future<void> pickDate(bool isFrom) async {
    final now = DateTime.now();
    // A range that ends before it starts would show nothing: "To" starts at "From", "From" ends at "To".
    // These are figures of what already happened, so nothing after today can be picked.
    final first = isFrom || dateFrom == null ? DateTime(2020) : dateFrom!;
    final last = !isFrom || dateTo == null ? DateTime(now.year, now.month, now.day) : dateTo!;
    var initial = (isFrom ? dateFrom : dateTo) ?? now;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (selected != null && mounted) {
      setState(() {
        if (isFrom) {
          dateFrom = selected;
        } else {
          dateTo = selected;
        }
      });
    }
  }

  Future<void> resetFilters() async {
    setState(() {
      searchController.clear();
      contractController.clear();
      buyerController.clear();
      sellerController.clear();
      status = '';
      brand = '';
      category = '';
      branch = '';
      subAdmin = '';
      dateFrom = null;
      dateTo = null;
    });
    await load(reset: true);
  }

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    // Totals move slowly: a longer timer; a notification or a dashboard event reloads at once.
    interval: const Duration(seconds: 30),
    refreshOnOpen: false,
    events: const {RealtimeSocket.notificationCreated, RealtimeSocket.dashboardUpdated},
    onRefresh: () => load(reset: true, quiet: true),
    child: _page(context),
  );

  Widget _page(BuildContext context) => Scaffold(
    drawer: const AdminDrawer(activeKey: 'my_analytics'),
    appBar: HeroHeader(
      leading: AppBarLeading(
        child: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                onPressed: () => Get.back(),
              )
            : null,
      ),
      title: "My Analytics".tr,
      trailing: IconButton(
        tooltip: 'Refresh'.tr,
        onPressed: loading ? null : () => load(reset: true),
        icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
      ),
    ),
    body: loading && records.isEmpty
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: () => load(reset: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                Row(
                  children: [
                    Expanded(child: _search()),
                    const SizedBox(width: 10),
                    _filterButton(),
                  ],
                ),
                if (_appliedChips().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 4, children: _appliedChips()),
                ],
                if (kpis.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _overview(),
                ],
                if (!priceHidden && _tradeGroups.isNotEmpty) ...[
                  _heading('Trade by'.tr),
                  _trade(),
                ],
                _heading('Contracts'.tr),
                if (error != null) _errorCard(),
                if (error == null && records.isEmpty) _emptyCard(),
                ...records.map(_recordCard),
                if (hasNext) _loadMoreButton(),
              ],
            ),
          ),
  );

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _search() => TextField(
    controller: searchController,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => load(reset: true),
    decoration: InputDecoration(
      hintText: 'Search contracts'.tr,
      prefixIcon: const Icon(Icons.search_rounded),
      suffixIcon: IconButton(
        tooltip: 'Search'.tr,
        onPressed: () => load(reset: true),
        icon: const Icon(Icons.arrow_forward_rounded),
      ),
    ),
  );

  /// The applied filters (the search text has its own field).
  int get _filterCount {
    final keys = _applied.keys.where((key) => key != 'search').toSet();
    if (keys.contains('date_from')) keys.remove('date_to');
    return keys.length;
  }

  Widget _filterButton() => Badge(
    isLabelVisible: _filterCount > 0,
    label: Text('$_filterCount'),
    backgroundColor: const Color(0xFFD14700),
    textColor: Colors.white,
    child: IconButton.outlined(
      key: const Key('analytics-filters'),
      tooltip: 'Filters'.tr,
      onPressed: _openFilters,
      icon: const Icon(Icons.tune_rounded),
      style: IconButton.styleFrom(
        fixedSize: const Size(54, 54),
        foregroundColor: const Color(0xFFB34700),
        backgroundColor: Theme.of(context).cardColor,
        side: const BorderSide(color: Color(0xFFF57C00), width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );

  String _nameOf(List<Map<String, dynamic>> options, String key, String value, String Function(Map<String, dynamic>) labelOf) {
    for (final option in options) {
      if ('${option[key]}' == value) return labelOf(option).trim();
    }
    return value;
  }

  /// What the list on screen is filtered by; the cross takes one filter off.
  List<Widget> _appliedChips() {
    String name(Map<String, dynamic> item) => '${item['name'] ?? ''}';
    Widget chip(String id, String label, VoidCallback clear) => InputChip(
      key: Key('applied-$id'),
      label: Text(label),
      labelStyle: GoogleFonts.inter(color: const Color(0xFF7A2E00), fontWeight: FontWeight.w600, fontSize: 12.5),
      backgroundColor: const Color(0xFFFFF1E0),
      deleteIconColor: const Color(0xFF7A2E00),
      side: const BorderSide(color: Color(0xFFF5C08A)),
      shape: const StadiumBorder(),
      deleteButtonTooltipMessage: 'Remove'.tr,
      onDeleted: () {
        setState(clear);
        load(reset: true);
      },
    );
    final from = _applied['date_from'], to = _applied['date_to'];
    return [
      if (_applied['status'] case final value?)
        chip('status', _nameOf(statuses, 'value', value, (item) => trServer('${item['label'] ?? item['value']}')), () => status = ''),
      if (_applied['brand'] case final value?) chip('brand', _nameOf(brands, 'id', value, name), () => brand = ''),
      if (_applied['category'] case final value?) chip('category', _nameOf(categories, 'id', value, name), () => category = ''),
      if (_applied['branch'] case final value?) chip('branch', _nameOf(branches, 'id', value, name), () => branch = ''),
      if (_applied['sub_admin'] case final value?)
        chip('sub_admin', _nameOf(subAdmins, 'id', value, _userLabel), () => subAdmin = ''),
      if (_applied['contract_id'] case final value?) chip('contract_id', 'Contract @value'.trParams({'value': value}), contractController.clear),
      if (_applied['buyer'] case final value?) chip('buyer', 'Buyer: @value'.trParams({'value': value}), buyerController.clear),
      if (_applied['seller'] case final value?) chip('seller', 'Seller: @value'.trParams({'value': value}), sellerController.clear),
      if (from != null || to != null)
        chip('dates', '@from to @to'.trParams({'from': AppDate.date(from, empty: 'Start'.tr), 'to': AppDate.date(to, empty: 'today'.tr)}), () {
          dateFrom = null;
          dateTo = null;
        }),
    ];
  }

  /// Puts the fields back to what the list is filtered by (the sheet was closed without applying).
  void _showApplied() {
    DateTime? date(String key) => DateTime.tryParse(_applied[key] ?? '');
    status = _applied['status'] ?? '';
    brand = _applied['brand'] ?? '';
    category = _applied['category'] ?? '';
    branch = _applied['branch'] ?? '';
    subAdmin = _applied['sub_admin'] ?? '';
    contractController.text = _applied['contract_id'] ?? '';
    buyerController.text = _applied['buyer'] ?? '';
    sellerController.text = _applied['seller'] ?? '';
    dateFrom = date('date_from');
    dateTo = date('date_to');
  }

  Future<void> _openFilters() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (statuses.isEmpty) loadOptions();
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) => ValueListenableBuilder<int>(
          valueListenable: _choices,
          builder: (sheetContext, _, __) => _filterSheet(sheetContext, (change) {
            if (!mounted) return;
            setState(change);
            if (sheetContext.mounted) setSheet(() {});
          }),
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'apply') {
      await load(reset: true);
    } else if (action == 'reset') {
      await resetFilters();
    } else {
      setState(_showApplied);
    }
  }

  Widget _filterSheet(BuildContext sheetContext, void Function(VoidCallback) change) {
    final theme = Theme.of(sheetContext);
    Widget group(String title) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(title, style: theme.textTheme.titleSmall),
    );
    Widget statusChip(String value, String label) => ChoiceChip(
      key: Key('status-$value'),
      label: Text(label),
      selected: status == value,
      showCheckmark: false,
      selectedColor: const Color(0xFFD14700),
      backgroundColor: theme.cardColor,
      labelStyle: GoogleFonts.inter(
        color: status == value ? Colors.white : theme.textTheme.bodyLarge?.color,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      side: BorderSide(color: status == value ? const Color(0xFFD14700) : theme.dividerColor),
      shape: const StadiumBorder(),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) => change(() => status = value),
    );
    const gap = SizedBox(height: 12);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
            child: Row(
              children: [
                Expanded(child: Text('Filters'.tr, style: theme.textTheme.titleLarge)),
                IconButton(
                  tooltip: 'Close'.tr,
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: theme.colorScheme.onSurface.withValues(alpha: .1)),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (statuses.isNotEmpty) ...[
                    group('Status'.tr),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        statusChip('', 'All'.tr),
                        for (final item in statuses) statusChip('${item['value'] ?? ''}', trServer('${item['label'] ?? item['value'] ?? ''}')),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  _dropdown(
                    label: 'Brand'.tr,
                    value: brand,
                    options: brands,
                    valueOf: (item) => '${item['id'] ?? ''}',
                    labelOf: (item) => '${item['name'] ?? ''}',
                    onChanged: (value) => change(() => brand = value),
                  ),
                  gap,
                  _dropdown(
                    label: 'Category'.tr,
                    value: category,
                    options: categories,
                    valueOf: (item) => '${item['id'] ?? ''}',
                    // Sub-categories are indented under their main category.
                    labelOf: (item) => '${item['is_main'] == false ? '   ' : ''}${item['name'] ?? ''}',
                    onChanged: (value) => change(() => category = value),
                  ),
                  if (branches.length > 1 || isAdminView) ...[
                    gap,
                    _dropdown(
                      label: 'Branch'.tr,
                      value: branch,
                      options: branches,
                      valueOf: (item) => '${item['id'] ?? ''}',
                      labelOf: (item) => '${item['name'] ?? ''}',
                      onChanged: (value) => change(() => branch = value),
                    ),
                  ],
                  if (isAdminView) ...[
                    gap,
                    _dropdown(
                      label: 'Sub admin'.tr,
                      value: subAdmin,
                      options: subAdmins,
                      valueOf: (item) => '${item['id'] ?? ''}',
                      labelOf: _userLabel,
                      onChanged: (value) => change(() => subAdmin = value),
                    ),
                  ],
                  gap,
                  TextField(controller: contractController, decoration: InputDecoration(labelText: 'Contract ID'.tr)),
                  if (isAdminView) ...[
                    gap,
                    TextField(controller: buyerController, decoration: InputDecoration(labelText: 'Buyer'.tr)),
                    gap,
                    TextField(controller: sellerController, decoration: InputDecoration(labelText: 'Seller'.tr)),
                  ],
                  group('Contract date'.tr),
                  Row(
                    children: [
                      Expanded(child: _dateButton('From date'.tr, dateFrom, () async {
                        await pickDate(true);
                        change(() {});
                      })),
                      const SizedBox(width: 12),
                      Expanded(child: _dateButton('To date'.tr, dateTo, () async {
                        await pickDate(false);
                        change(() {});
                      })),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: theme.colorScheme.onSurface.withValues(alpha: .1)),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    key: const Key('filters-apply'),
                    onPressed: () => Navigator.pop(sheetContext, 'apply'),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text('Apply Filters'.tr)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    key: const Key('filters-reset'),
                    onPressed: () => Navigator.pop(sheetContext, 'reset'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                    child: Text('Reset'.tr),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required List<Map<String, dynamic>> options,
    required String Function(Map<String, dynamic>) valueOf,
    required String Function(Map<String, dynamic>) labelOf,
    required ValueChanged<String> onChanged,
  }) {
    // A choice that is not in the list (yet) shows as "All" instead of failing.
    final known = options.any((option) => valueOf(option) == value) ? value : '';
    return DropdownButtonFormField<String>(
      key: ValueKey('$label:$known:${options.length}'),
      initialValue: known,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(value: '', child: Text('All'.tr)),
        ...options.map(
          (option) => DropdownMenuItem(
            value: valueOf(option),
            child: Text(labelOf(option),),
          ),
        ),
      ],
      onChanged: (next) => onChanged(next ?? ''),
    );
  }

  String _userLabel(Map<String, dynamic> user) {
    final name = '${user['name'] ?? ''}'.trim();
    if (name.isNotEmpty) return name;
    final first = '${user['first_name'] ?? ''}'.trim();
    final last = '${user['last_name'] ?? ''}'.trim();
    final display = '$first $last'.trim();
    return display.isEmpty
        ? '${user['username'] ?? '-'}'
        : display;
  }

  Widget _dateButton(String label, DateTime? value, VoidCallback onPressed) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: const Icon(Icons.calendar_month_outlined, size: 18),
    label: FittedBox(fit: BoxFit.scaleDown, child: Text(value == null ? label : AppDate.date(_date(value)))),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
      side: BorderSide(color: Theme.of(context).dividerColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );

  static bool _isCount(Map<String, dynamic> kpi) => int.tryParse('${kpi['value']}'.replaceAll(',', '')) != null;

  /// The statement: the money lines, a rule, then how the contracts stand.
  Widget _overview() {
    final amounts = kpis.where((kpi) => !_isCount(kpi)).toList();
    final counts = kpis.where(_isCount).toList();
    return Card(
      key: const Key('analytics-overview'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < amounts.length; i++)
              LedgerRow(trServer('${amounts[i]['label'] ?? '-'}'), '${amounts[i]['value'] ?? '-'}', total: i == 0),
            if (amounts.isNotEmpty && counts.isNotEmpty) const LedgerRule(),
            if (counts.isNotEmpty)
              LayoutBuilder(
                builder: (context, box) {
                  final columns = counts.length < 4 ? counts.length : 4;
                  return Wrap(
                    runSpacing: 12,
                    children: [
                      for (final kpi in counts) SizedBox(width: box.maxWidth / columns, child: _count(kpi)),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _count(Map<String, dynamic> kpi) => Column(
    children: [
      Text(
        '${kpi['value']}',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      Text(
        trServer('${kpi['label'] ?? ''}'.replaceAll(RegExp(r'\s*Contracts$'), '')),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );

  List<(String, List<Map<String, dynamic>>)> get _tradeGroups => [
    if (brandWise.isNotEmpty) ('Brand'.tr, brandWise),
    if (categoryWise.isNotEmpty) ('Category'.tr, categoryWise),
    if (productWise.isNotEmpty) ('Product'.tr, productWise),
  ];

  /// One list at a time (brand, category or product), each row with its share of the traded value.
  Widget _trade() {
    final groups = _tradeGroups;
    final chosen = tradeGroup < groups.length ? tradeGroup : 0;
    final rows = groups[chosen].$2;
    final values = rows.map((row) => double.tryParse('${row['trade_value'] ?? 0}') ?? 0).toList();
    final sum = values.fold<double>(0, (all, value) => all + value);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (groups.length > 1) ...[
          SegmentedButton<int>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: const Color(0xFFD14700),
              selectedForegroundColor: Colors.white,
              side: BorderSide(color: theme.dividerColor),
              minimumSize: const Size(0, 44),
            ),
            segments: [for (var i = 0; i < groups.length; i++) ButtonSegment(value: i, label: Text(groups[i].$1))],
            selected: {chosen},
            onSelectionChanged: (picked) => setState(() => tradeGroup = picked.first),
          ),
          const SizedBox(height: 10),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  LedgerRow('${rows[i]['name'] ?? '-'}', formatInr(values[i])),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: sum > 0 ? values[i] / sum : 0,
                      minHeight: 6,
                      color: theme.colorScheme.primary,
                      backgroundColor: theme.colorScheme.primary.withValues(alpha: .12),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(_shareText(sum > 0 ? values[i] / sum : 0, rows[i]['contracts']), style: theme.textTheme.bodySmall),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _shareText(double share, Object? contracts) {
    final count = int.tryParse('${contracts ?? 0}') ?? 0;
    return (count == 1 ? '@percent% of value, @count contract' : '@percent% of value, @count contracts').trParams({'percent': '${(share * 100).round()}', 'count': '$count'});
  }

  Widget _errorCard() => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, size: 44),
          const SizedBox(height: 10),
          Text(error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => load(reset: true),
            icon: const Icon(Icons.refresh_rounded),
            label: Text('Try again'.tr),
          ),
        ],
      ),
    ),
  );

  Widget _emptyCard() => Card(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.insights_outlined, size: 44),
          SizedBox(height: 10),
          Text(
            'No contracts found for these filters.'.tr,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );

  Widget _recordCard(Map<String, dynamic> record) {
    final status = '${record['status'] ?? ''}';
    final theme = Theme.of(context);
    return Card(
      key: ValueKey('contract-${_recordId(record)}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${record['product_title'] ?? '-'}',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text('${record['contract_id'] ?? 'Contract'.tr}', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                if (status.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  StatusPill('${status[0].toUpperCase()}${status.substring(1)}', tone: statusTone(status)),
                ],
              ],
            ),
            const LedgerRule(),
            _line('Quantity'.tr, '${record['deal_quantity'] ?? '-'} ${record['quantity_unit'] ?? ''}'),
            if (record['price_hidden'] != true) ...[
              _line('Rate'.tr, '₹${record['deal_amount'] ?? '-'} / ${record['amount_unit'] ?? ''}'),
              _line('Trade value'.tr, formatInr(record['trade_value'])),
            ],
            const LedgerRule(),
            _line('Brand'.tr, record['brand']),
            _line('Category'.tr, _categoryText(record)),
            // Company names instead of people/IDs for sellers, buyers and transporters (MoM 24).
            if (isAdminView) ...[
              _line('Buyer'.tr, record['buyer_id_display']),
              _line('Seller'.tr, record['seller_id_display']),
            ] else ...[
              _line('Buyer'.tr, record['buyer_company']),
              _line('Seller'.tr, record['seller_company']),
            ],
            _line('Branch'.tr, record['branch']),
            if (isAdminView) ...[
              _line('Sub admin'.tr, record['sub_admin']),
              _line('Confirmed'.tr, record['confirmed_at']),
            ],
          ],
        ),
      ),
    );
  }

  String _categoryText(Map<String, dynamic> record) {
    final main = '${record['category'] ?? ''}'.trim();
    final sub = '${record['product_category'] ?? ''}'.trim();
    if (sub.isEmpty || sub == main) return main.isEmpty ? '-' : main;
    return '$main › $sub';
  }

  Widget _line(String label, Object? value) =>
      LedgerRow(label, (value == null || '$value'.trim().isEmpty) ? '-' : '$value');

  Widget _loadMoreButton() => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: OutlinedButton.icon(
      onPressed: loadingMore ? null : () => load(reset: false),
      icon: loadingMore
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.expand_more_rounded),
      label: Text(loadingMore ? 'Loading'.tr : 'Load more'.tr),
    ),
  );
}
