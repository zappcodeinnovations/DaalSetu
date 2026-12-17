import 'package:daalsetu/widgets/app_calendar_picker.dart';
import 'package:daalsetu/widgets/app_search_bar.dart';
import 'package:daalsetu/widgets/delivery_period_picker.dart';
import 'package:flutter/material.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:daalsetu/widgets/requirement_edit_lock.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../services/buyer_services.dart';
import '../../../../services/seller_services.dart';
import '../../../../theme/glass_widgets.dart';
import '../../../../utils/app_snackbar.dart';
import 'buyer_offer_details_view.dart';
import 'edit_buyer_requirement_view.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';

enum BuyerRequestMode { requirements, offers }

/// Role-safe buyer workspaces matching the web panel's request filters.
/// The backend decides which records a buyer may see; this widget only exposes
/// the buyer's own tabs and server-side filters.
class BuyerRequestManagementView extends StatefulWidget {
  final BuyerRequestMode mode;
  final bool? wrapInScaffold;

  const BuyerRequestManagementView({
    super.key,
    required this.mode,
    this.wrapInScaffold,
  });

  @override
  State<BuyerRequestManagementView> createState() =>
      _BuyerRequestManagementViewState();
}

class _BuyerRequestManagementViewState
    extends State<BuyerRequestManagementView> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  // One key per status chip, so the selected one can be scrolled into view.
  final Map<String, GlobalKey> _chipKeys = {};
  final _chipScroll = ScrollController();
  final _dateFormat = DateFormat('yyyy-MM-dd');

  final List<Map<String, dynamic>> _rows = [];
  final List<Map<String, dynamic>> _branches = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasNextPage = false;
  int _currentPage = 1;
  String _error = '';
  String _status = 'all';
  String _branch = 'all';
  bool _autoRefreshing = false;
  int _loadRevision = 0;
  DateTimeRange? _dateRange;

  bool get _isRequirement => widget.mode == BuyerRequestMode.requirements;

  /// Scrolls the horizontal status tabs so the selected one is centred and fully visible.
  void _revealStatusChip() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void reveal() {
        final context = _chipKeys[_status]?.currentContext;
        if (context == null) return;
        Scrollable.ensureVisible(
          context,
          alignment: 0.5,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }

      if (_chipKeys[_status]?.currentContext != null) {
        reveal();
        return;
      }
      // The chip is far off screen and not built yet: bring its area into view first, then centre it.
      final index = _statuses.indexOf(_status);
      if (index < 0 || !_chipScroll.hasClients) return;
      final target = (index * 120.0).clamp(0.0, _chipScroll.position.maxScrollExtent);
      _chipScroll.animateTo(target, duration: const Duration(milliseconds: 200), curve: Curves.easeOut).then((_) {
        if (mounted) WidgetsBinding.instance.addPostFrameCallback((_) => reveal());
      });
    });
  }

  List<String> get _statuses => _isRequirement
      ? const [
          'all',
          'open',
          'negotiation_in_progress',
          'fulfilled',
          'closed',
          'expired',
        ]
      : const [
          'all',
          'requested',
          'negotiating',
          'seller_confirmed',
          'buyer_confirmed',
          'deal_confirmed',
          'rejected',
          'cancelled',
        ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadNextPageWhenNeeded);
    _load();
    _loadBranches();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _chipScroll.dispose();
    super.dispose();
  }

  void _loadNextPageWhenNeeded() {
    if (!_isRequirement ||
        _loading ||
        _loadingMore ||
        !_hasNextPage ||
        !_scrollController.hasClients) {
      return;
    }
    if (_scrollController.position.extentAfter < 280) {
      _load(reset: false);
    }
  }

  Future<void> _loadBranches() async {
    try {
      final response = await SellerServices.getBranches();
      final data = response['data'];
      final candidates = <dynamic>[
        if (data is Map) ...?(data['my_branches'] as List?),
        if (data is Map && data['primary_branch'] is Map)
          data['primary_branch'],
      ];
      final seen = <String>{};
      final mapped = <Map<String, dynamic>>[];
      for (final item in candidates) {
        if (item is! Map) continue;
        final row = Map<String, dynamic>.from(item);
        final id = row['id']?.toString();
        if (id != null && seen.add(id)) mapped.add(row);
      }
      if (mounted) setState(() => _branches.addAll(mapped));
    } catch (_) {
      // Branch filtering remains optional if the account has no branch API access.
    }
  }

  Future<void> _load({bool reset = true}) async {
    if (!reset && (!_isRequirement || _loadingMore || !_hasNextPage)) return;
    _loadRevision++;
    final requestedPage = reset ? 1 : _currentPage + 1;
    setState(() {
      if (reset) {
        _loading = true;
        _error = '';
        _currentPage = 1;
        _hasNextPage = false;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final response = _isRequirement
          ? await BuyerServices.getBuyerRequirements(
              tab: 'my',
              status: _status,
              search: _searchController.text,
              page: requestedPage,
            )
          : await BuyerServices.getBuyerOfferRequests(
              tab: 'my',
              status: _status,
              search: _searchController.text,
              branch: _branch,
              dateFrom: _dateRange == null
                  ? ''
                  : _dateFormat.format(_dateRange!.start),
              dateTo: _dateRange == null
                  ? ''
                  : _dateFormat.format(_dateRange!.end),
            );
      final raw = _isRequirement
          ? response['results']
          : response['buyer_offers'];
      final items = raw is List
          ? raw
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
          : <Map<String, dynamic>>[];
      final pagination = response['pagination'];
      final hasNext =
          _isRequirement && pagination is Map && pagination['has_next'] == true;
      if (mounted) {
        setState(() {
          if (reset) _rows.clear();
          final knownIds = _rows
              .map((row) => (row['id'] ?? row['rfq_id']).toString())
              .toSet();
          for (final item in items) {
            final itemId = (item['id'] ?? item['rfq_id']).toString();
            if (knownIds.add(itemId)) _rows.add(item);
          }
          _currentPage = requestedPage;
          _hasNextPage = hasNext;
        });
      }
    } catch (error) {
      if (mounted) {
        if (reset) {
          setState(
            () => _error = error.toString().replaceFirst('Exception: ', ''),
          );
        } else {
          AppSnackbar.showError(
            title: 'Could not load more requirements',
            message: error.toString().replaceFirst('Exception: ', ''),
          );
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _refreshVisibleRows() async {
    if (_loading || _loadingMore || _autoRefreshing || !mounted) return;
    _autoRefreshing = true;
    final revision = _loadRevision;
    final search = _searchController.text;
    final status = _status;
    final branch = _branch;
    final dateRange = _dateRange;
    final pages = _isRequirement ? _currentPage : 1;
    final refreshed = <Map<String, dynamic>>[];
    final seen = <String>{};
    var hasNext = false;
    var lastPage = 1;
    try {
      for (var page = 1; page <= pages; page++) {
        final response = _isRequirement
            ? await BuyerServices.getBuyerRequirements(
                tab: 'my', status: status, search: search, page: page,
                silent: true,
              )
            : await BuyerServices.getBuyerOfferRequests(
                tab: 'my', status: status, search: search, branch: branch,
                dateFrom: dateRange == null ? '' : _dateFormat.format(dateRange.start),
                dateTo: dateRange == null ? '' : _dateFormat.format(dateRange.end),
                silent: true,
              );
        if (!mounted || revision != _loadRevision) return;
        final raw = response[_isRequirement ? 'results' : 'buyer_offers'];
        if (raw is List) {
          for (final row in raw.whereType<Map>()) {
            if (seen.add((row['id'] ?? row['rfq_id']).toString())) {
              refreshed.add(Map<String, dynamic>.from(row));
            }
          }
        }
        final pagination = response['pagination'];
        hasNext = _isRequirement && pagination is Map && pagination['has_next'] == true;
        lastPage = page;
        if (!hasNext) break;
      }
      if (mounted && revision == _loadRevision &&
          search == _searchController.text && status == _status &&
          branch == _branch && dateRange == _dateRange) {
        setState(() {
          _rows..clear()..addAll(refreshed);
          _error = '';
          _currentPage = lastPage;
          _hasNextPage = hasNext;
        });
      }
    } finally {
      _autoRefreshing = false;
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    // The app's own range picker: the system one clips its typed dates on narrow phones.
    final result = await showAppDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialStartDate: _dateRange?.start,
      initialEndDate: _dateRange?.end,
    );
    if (result != null && mounted) setState(() => _dateRange = result);
  }

  void _showFilters() {
    var selectedStatus = _status;
    var selectedBranch = _branch;
    var statusExpanded = false;
    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, setSheetState) {
          final theme = Theme.of(context);
          return SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Filter ${_isRequirement ? 'requirements' : 'negotiations'}'.tr,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setSheetState(
                          () => statusExpanded = !statusExpanded,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Status'.tr,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _label(selectedStatus).tr,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              Icon(
                                statusExpanded
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                              ),
                            ],
                          ),
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeInOut,
                        child: statusExpanded
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Divider(
                                    height: 1,
                                    color: theme.dividerColor.withValues(alpha: 0.4),
                                  ),
                                  for (final value in _statuses)
                                    if (value != selectedStatus)
                                      InkWell(
                                      onTap: () => setSheetState(() {
                                        selectedStatus = value;
                                        statusExpanded = false;
                                      }),
                                      child: Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 11,
                                        ),
                                        color: selectedStatus == value
                                            ? theme.colorScheme.primary
                                                .withValues(alpha: 0.1)
                                            : Colors.transparent,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              _label(value).tr,
                                              style: TextStyle(
                                                fontWeight:
                                                    selectedStatus == value
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                color: selectedStatus == value
                                                    ? theme.colorScheme.primary
                                                    : null,
                                              ),
                                            ),
                                            if (selectedStatus == value)
                                              Icon(
                                                Icons.check_rounded,
                                                size: 18,
                                                color:
                                                    theme.colorScheme.primary,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
                if (!_isRequirement && _branches.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedBranch,
                    decoration: const InputDecoration(
                      labelText: 'Target branch',
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'all',
                        child: Text('All branches'),
                      ),
                      ..._branches.map((branch) {
                        final id = branch['id']?.toString() ?? '';
                        final name =
                            branch['location_name'] ??
                            branch['branch_name'] ??
                            branch['city'] ??
                            'Branch $id';
                        return DropdownMenuItem(
                          value: id,
                          child: Text(name.toString()),
                        );
                      }),
                    ],
                    onChanged: (value) =>
                        setSheetState(() => selectedBranch = value ?? 'all'),
                  ),
                ],
                if (!_isRequirement) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _pickDateRange,
                    icon: const Icon(Icons.date_range_outlined),
                    label: Text(
                      _dateRange == null
                          ? 'Filter by date range'
                          : '${DateFormat('dd MMM').format(_dateRange!.start)} – ${DateFormat('dd MMM').format(_dateRange!.end)}',
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _status = 'all';
                          _branch = 'all';
                          _dateRange = null;
                        });
                        Get.back();
                        _load();
                        _revealStatusChip();
                      },
                      child: Text('Reset'.tr),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _status = selectedStatus;
                          _branch = selectedBranch;
                        });
                        Get.back();
                        _load();
                        _revealStatusChip();
                      },
                      child: Text('Apply filters'.tr),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        },
      ),
      isScrollControlled: true,
    );
  }

  Future<void> _cancelBuyerOffer(Map<String, dynamic> item) async {
    final id = int.tryParse((item['id'] ?? '').toString());
    if (id == null) return;
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Cancel buyer offer?'),
        content: const Text(
          'This request will no longer be available for negotiation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Get.back(result: true),
            child: const Text('Cancel offer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final response = await BuyerServices.buyerOfferAction(id, {
        'action': 'buyer_cancel',
      });
      AppSnackbar.showSuccess(
        title: 'Cancelled',
        message: response['message'] ?? 'Buyer offer cancelled.',
      );
      _load();
    } catch (error) {
      AppSnackbar.showError(
        title: 'Could not cancel offer',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _showHistory(Map<String, dynamic> item) async {
    Map<String, dynamic> source = item;
    try {
      if (_isRequirement) {
        final reference = item['rfq_id'] ?? item['id'];
        if (reference != null) {
          source = await BuyerServices.getBuyerRequirementDetails(reference);
        }
      } else {
        final id = int.tryParse((item['id'] ?? '').toString());
        if (id != null) source = await BuyerServices.getBuyerOfferDetails(id);
      }
    } catch (error) {
      AppSnackbar.showError(
        title: 'Could not load history',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
      return;
    }
    final raw =
        source['negotiation_history_rows'] ??
        source['negotiations'] ??
        source['history'] ??
        source['responses'] ??
        const [];
    final history = raw is List
        ? raw.whereType<Map>().toList()
        : <Map>[];
    if (history.isEmpty && source['quotations'] is List) {
      for (final quotation in source['quotations'] as List) {
        if (quotation is! Map) continue;
        final quote = Map<String, dynamic>.from(quotation);
        final messages = quote['messages'];
        if (messages is List) {
          for (final message in messages.whereType<Map>()) {
            history.add(Map<String, dynamic>.from(message));
          }
        }
      }
    }
    Get.bottomSheet(
      SafeArea(
        child: Container(
          constraints: BoxConstraints(maxHeight: Get.height * .72),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: BoxDecoration(
            color: Get.theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Negotiation history',
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: history.isEmpty
                    ? const Center(child: Text('No negotiation history yet.'))
                    : ListView.separated(
                        itemCount: history.length,
                        separatorBuilder: (_, __) => const Divider(height: 18),
                        itemBuilder: (_, index) {
                          final row = history[index];
                          final actor =
                              row['actor'] ??
                              row['sender_role'] ??
                              row['role'] ??
                              'Update';
                          final note =
                              row['remark'] ??
                              row['message'] ??
                              row['note'] ??
                              '';
                          final price =
                              row['offered_amount'] ??
                              row['counter_price'] ??
                              row['price'];
                          final qty =
                              row['offered_quantity'] ??
                              row['counter_quantity'] ??
                              row['quantity'];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              actor.toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              [
                                if (price != null) '₹$price',
                                if (qty != null) 'Qty $qty',
                                if (note.toString().trim().isNotEmpty)
                                  note.toString(),
                              ].join(' • '),
                            ),
                            trailing: Text(
                              _formatDate(
                                row['created_at'] ?? row['updated_at'],
                              ),
                              style: const TextStyle(fontSize: 11),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Future<void> _closeBuyerRequirement(Map<String, dynamic> item) async {
    final reference = item['rfq_id'] ?? item['id'];
    if (reference == null) return;
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Close requirement?'),
        content: const Text(
          'Sellers will no longer be able to submit or negotiate quotations.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Keep open'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Get.back(result: true),
            child: const Text('Close requirement'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final response = await BuyerServices.closeBuyerRequirement(reference);
      AppSnackbar.showSuccess(
        title: 'Requirement closed',
        message: response['message'] ?? 'Buyer requirement closed.',
      );
      _load();
    } catch (error) {
      AppSnackbar.showError(
        title: 'Could not close requirement',
        message: error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageAutoRefresh(
      onRefresh: _refreshVisibleRows,
      tabIndex: widget.wrapInScaffold == false && _isRequirement ? 1 : null,
      child: _buildPageContent(context),
    );
  }

  Widget _buildPageContent(BuildContext context) {
    final theme = Theme.of(context);
    final heading = _isRequirement ? 'My Requirements' : 'Negotiations';
    final hasParentScaffold = Scaffold.maybeOf(context) != null;
    final shouldWrap = widget.wrapInScaffold ?? !hasParentScaffold;

    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: AppSearchBar(
                  controller: _searchController,
                  onSubmitted: (_) => _load(),
                  onClear: () {
                    _searchController.clear();
                    _load();
                  },
                  hintText: 'Search $heading'.tr,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Filters',
                onPressed: _showFilters,
                icon: Badge(
                  isLabelVisible:
                      _status != 'all' ||
                      _branch != 'all' ||
                      _dateRange != null,
                  child: const Icon(Icons.tune_rounded),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView.separated(
            controller: _chipScroll,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _statuses.length,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (_, index) {
              final status = _statuses[index];
              return ChoiceChip(
                key: _chipKeys.putIfAbsent(status, GlobalKey.new),
                label: Text(_label(status).tr),
                selected: _status == status,
                onSelected: (selected) {
                  final newStatus = selected ? status : 'all';
                  setState(() => _status = newStatus);
                  _load();
                  _revealStatusChip();
                },
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error.isNotEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 80),
                      Center(child: Text(_error)),
                      TextButton(onPressed: _load, child: Text('Retry'.tr)),
                    ],
                  )
                : _rows.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 80),
                      Center(
                        child: Text(
                          'No ${_isRequirement ? 'requirements' : 'negotiations'} found.'.tr,
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 200),
                    itemCount:
                        _rows.length + (_isRequirement && _loadingMore ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      if (index == _rows.length) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return _card(context, _rows[index], theme);
                    },
                  ),
          ),
        ),
      ],
    );

    if (shouldWrap) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: HeroHeader(
          leading: AppBarLeading(
            child: Navigator.canPop(context)
                ? IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () => Get.back(),
                  )
                : null,
          ),
          title: heading.tr,
          subtitle: "Broadcast commodity demands & inquiries".tr,
        ),
        body: SafeArea(top: false, child: content),
      );
    }

    return content;
  }

  Widget _card(
    BuildContext context,
    Map<String, dynamic> item,
    ThemeData theme,
  ) {
    final id = item['id'] ?? item['rfq_id'] ?? item['transaction_id'] ?? '-';
    final title =
        item['title'] ??
        item['product_title'] ??
        item['commodity'] ??
        'Untitled request';
    final status = item['status']?.toString() ?? 'pending';
    final seller = item['seller_name'] ?? item['seller'] ?? '';
    final qty =
        item['required_quantity'] ??
        item['requested_quantity'] ??
        item['quantity'] ??
        '-';
    final unit = item['quantity_unit'] ?? item['unit'] ?? 'QTL';
    final price =
        item['target_price'] ?? item['requested_amount'] ?? item['amount'];
    final numericId = int.tryParse((item['id'] ?? '').toString());
    final quoteCount =
        item['quotation_count'] ??
        (item['quotations'] is List
            ? (item['quotations'] as List).length
            : null);
    final actionPermissions = item['actions'] is Map
        ? Map<String, dynamic>.from(item['actions'] as Map)
        : const <String, dynamic>{};
    final canCancel =
        !_isRequirement && actionPermissions['can_buyer_cancel'] == true;
    final canClose =
        _isRequirement && actionPermissions['can_close'] == true;
    final permissions = item['permissions'] is Map ? item['permissions'] as Map : actionPermissions;
    final canEdit = _isRequirement && permissions['can_edit'] == true;

    final rfqCode = item['buyer_id'] ??
        item['rfq_code'] ??
        item['rfq_id'] ??
        item['code'] ??
        item['unique_id'] ??
        item['transaction_id'] ??
        (_isRequirement && item['id'] != null ? 'RFQ-${item['id']}' : null);

    final displayIdentifier = _isRequirement
        ? (rfqCode?.toString().isNotEmpty == true
              ? rfqCode.toString()
              : 'RFQ: $id')
        : 'Request: $id';

    String cleanCategoryName(dynamic cat) {
      if (cat == null) return '';
      if (cat is Map) {
        return (cat['name'] ?? cat['category_name'] ?? cat['title'] ?? '').toString();
      }
      final s = cat.toString().trim();
      if (s.startsWith('{') && s.endsWith('}')) {
        final match = RegExp(r'''(?:name|category_name|title)\s*:\s*([^,}]+)''').firstMatch(s);
        if (match != null) {
          return match.group(1)?.trim() ?? '';
        }
      }
      return s;
    }

    final categoryStr = cleanCategoryName(item['category_name'] ?? item['category'] ?? item['commodity']);

    // The delivery period replaced bags and packing on requirements.
    final deliveryPeriod = DeliveryPeriodPicker.periodText(
      item['delivery_from']?.toString(),
      item['delivery_to']?.toString(),
    );

    String? formattedExpiry;
    final rawExpiry = item['expiry_datetime'] ??
        item['expiry_date'] ??
        item['deal_expiry_datetime'] ??
        item['expires_at'];
    if (rawExpiry != null && rawExpiry.toString().trim().isNotEmpty) {
      final s = rawExpiry.toString().trim();
      final dt = DateTime.tryParse(s)?.toLocal();
      if (dt != null) {
        formattedExpiry = DateFormat('dd MMM yyyy, hh:mm a').format(dt);
      } else {
        formattedExpiry = s;
      }
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: numericId == null
          ? null
          : () => Get.to(
              () => BuyerOfferDetailsView(
                offerId: numericId,
                preferBuyerOffer: !_isRequirement,
                preferBuyerRequirement: _isRequirement,
              ),
            ),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title.toString(),
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _statusBadge(status, theme),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              [
                displayIdentifier,
                if (categoryStr.isNotEmpty) categoryStr,
                if (seller.toString().isNotEmpty) 'Seller: $seller',
              ].join(' • '),
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: theme.brightness == Brightness.dark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _infoTile(
                    theme,
                    label: 'Quantity'.tr,
                    value: '$qty $unit',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _infoTile(
                    theme,
                    label: 'Target Price'.tr,
                    value: price != null
                        ? '₹$price / ${item['price_unit'] ?? unit}'
                        : '—',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _infoTile(
                    theme,
                    label: 'Quotations'.tr,
                    value: '${quoteCount ?? 0} ${'received'.tr}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _infoTile(
                    theme,
                    label: 'Expires'.tr,
                    value: (formattedExpiry != null && formattedExpiry.isNotEmpty)
                        ? formattedExpiry.split(',').first.trim()
                        : '—',
                    icon: Icons.schedule,
                  ),
                ),
              ],
            ),
            if (deliveryPeriod.isNotEmpty) ...[
              const SizedBox(height: 10),
              _infoTile(
                theme,
                label: 'Delivery Period'.tr,
                value: deliveryPeriod,
                icon: Icons.local_shipping_outlined,
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                if (canEdit) ...[
                  Expanded(
                    child: RequirementEditLock(
                      permissions: permissions,
                      builder: (context, lockLeft) => OutlinedButton(
                        onPressed: lockLeft > 0 ? null : () async {
                          try {
                            final details = await BuyerServices.getBuyerRequirementDetails(item['id']);
                            if (!mounted) return;
                            final saved = await Get.to<bool>(() => EditBuyerRequirementView(requirement: details));
                            if (saved == true && mounted) await _refreshVisibleRows();
                          } catch (error) {
                            AppSnackbar.showError(message: error.toString());
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          minimumSize: const Size(0, 36),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          side: BorderSide(
                            color: theme.brightness == Brightness.dark
                                ? const Color(0xFF334155)
                                : const Color(0xFFCBD5E1),
                          ),
                          foregroundColor: theme.textTheme.bodyLarge?.color,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(requirementEditLabel('Edit', lockLeft),
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (status.toLowerCase().contains('negotiat') ||
                    (int.tryParse('${quoteCount ?? 0}') ?? 0) > 0) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _showHistory(item),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        side: BorderSide(
                          color: theme.brightness == Brightness.dark
                              ? const Color(0xFF334155)
                              : const Color(0xFFCBD5E1),
                        ),
                        foregroundColor: theme.textTheme.bodyLarge?.color,
                      ),
                      child: Text('History'.tr, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  flex: 2,
                  child: TextButton(
                    onPressed: numericId == null
                        ? null
                        : () => Get.to(
                            () => BuyerOfferDetailsView(
                              offerId: numericId,
                              preferBuyerOffer: !_isRequirement,
                              preferBuyerRequirement: _isRequirement,
                            ),
                          ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      minimumSize: const Size(0, 36),
                      backgroundColor: theme.brightness == Brightness.dark
                          ? const Color(0xFFEA580C).withValues(alpha: 0.2)
                          : const Color(0xFFFFEDD5),
                      foregroundColor: theme.brightness == Brightness.dark
                          ? const Color(0xFFFB923C)
                          : const Color(0xFFC2410C),
                      // Boxed like Edit and History beside it, in its own accent.
                      side: BorderSide(
                        color: theme.brightness == Brightness.dark
                            ? const Color(0xFFFB923C)
                            : const Color(0xFFEA580C),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text('View Details'.tr, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            if (canEdit)
              RequirementEditLock(
                permissions: permissions,
                builder: (context, lockLeft) => lockLeft <= 0
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(requirementEditLockMessage,
                            style: theme.textTheme.bodySmall?.copyWith(fontSize: 12)),
                      ),
              ),
            if (canCancel || canClose) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (canCancel)
                    OutlinedButton(
                      onPressed: () => _cancelBuyerOffer(item),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        minimumSize: const Size(0, 32),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Cancel', style: TextStyle(fontSize: 12)),
                    ),
                  if (canClose) ...[
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => _closeBuyerRequirement(item),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        minimumSize: const Size(0, 32),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Close', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
  );
  }

  Widget _infoTile(
    ThemeData theme, {
    required String label,
    required String value,
    IconData? icon,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFFAF5F0),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: theme.textTheme.bodyMedium?.color),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status, ThemeData theme) {
    final normalized = status.toLowerCase();
    final color = normalized.contains('reject') || normalized.contains('cancel')
        ? Colors.red
        : normalized.contains('confirm') ||
              normalized.contains('fulfill') ||
              normalized.contains('deal')
        ? Colors.green
        : normalized.contains('negotiat')
        ? Colors.orange
        : theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        _label(status),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  String _label(String value) => value
      .split('_')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');

  String _formatDate(dynamic value) {
    if (value == null || value.toString().isEmpty) return '';
    final parsed = DateTime.tryParse(value.toString());
    return parsed == null
        ? value.toString()
        : DateFormat('dd MMM, hh:mm a').format(parsed.toLocal());
  }
}
