import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/widgets/page_auto_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/l10n/app_translations.dart';
import 'package:iconly/iconly.dart';

import '../../../theme/app_theme.dart';
import '../controller/contract_controller.dart';
import 'package:daalsetu/widgets/load_more.dart';
import '../model/contract_model.dart';
import './contract_details_view.dart';
import '../../admin_catalog/view/transport_bids_sheet.dart';
import '../../admin_guide/admin_task_guide.dart';
import 'package:daalsetu/widgets/app_shell.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import 'package:daalsetu/widgets/buyer_branch_dropdown.dart';
import 'package:daalsetu/utils/app_date.dart';

class ContractsScreen extends StatefulWidget {
  final String? initialFilter;
  const ContractsScreen({super.key, this.initialFilter});

  static bool isContractInTransit(ContractModel item) {
    final statusNorm = item.status.toLowerCase().replaceAll(' ', '_');
    if (statusNorm == 'completed' ||
        statusNorm == 'cancelled' ||
        statusNorm == 'received') {
      return false;
    }
    // The server knows whether a challan is on the road; the signs below are for older responses.
    if (item.isInTransit != null) return item.isInTransit!;
    return statusNorm == 'in_transit' ||
        statusNorm == 'transit' ||
        statusNorm == 'dispatched' ||
        statusNorm == 'on_the_way' ||
        statusNorm == 'transport' ||
        statusNorm == 'ready_for_loading' ||
        item.truckNumber?.isNotEmpty == true ||
        item.driverName?.isNotEmpty == true ||
        item.transporterName?.isNotEmpty == true ||
        item.hasDeliveryChallan == true ||
        item.transporterVisibleAt?.isNotEmpty == true ||
        item.readyForLoadingAt?.isNotEmpty == true ||
        item.activeBidCount > 0;
  }

  @override
  State<ContractsScreen> createState() => _ContractsScreenState();
}

class _ContractsScreenState extends State<ContractsScreen> {
  final ContractController controller = Get.put(ContractController());
  final TextEditingController searchController = TextEditingController();
  late final RxString selectedFilter;
  final selectedContracts = <int>{}.obs;
  final isSelectionMode = false.obs;
  // Backend contract statuses: active, reserved (or active with bids), in_transit, received, completed, cancelled.
  static const _allFilters = ['All', 'Active', 'Reserved', 'In Transit', 'Received', 'Completed', 'Cancelled'];
  static const _activeFilters = ['All', 'Active', 'Reserved', 'In Transit', 'Received'];

  /// Status chips of the open tab: Active (in progress) / Completed (none) / All (every status).
  List<String> get filters {
    switch (controller.contractTab.value) {
      case 'completed':
        return const [];
      case 'all':
        return _allFilters;
      default:
        return _activeFilters;
    }
  }
  String _userRole = '';

  @override
  void initState() {
    super.initState();
    searchController.text = controller.searchText; // the list kept from last time was searched for this
    selectedFilter = (widget.initialFilter ?? 'All').obs;
    // Dashboard links open the matching tab: Completed -> Completed tab, Cancelled -> All, others -> Active.
    final initialTab = switch (selectedFilter.value) {
      'Completed' => 'completed',
      'Cancelled' => 'all',
      _ => 'active',
    };
    if (initialTab == 'completed') selectedFilter.value = 'All';
    if (controller.contractTab.value != initialTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.selectTab(initialTab));
    }
    _loadRole();
    // Opened from the dashboard's In Transit card: ask for the same contracts the card counted.
    if (selectedFilter.value == 'In Transit') {
      controller.deliveryFilter = 'in_transit';
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.fetchContracts());
    }
  }

  /// Reloads from the server when the In Transit tab is entered or left.
  void _applyServerFilter() {
    final wanted = selectedFilter.value == 'In Transit' ? 'in_transit' : null;
    if (controller.deliveryFilter == wanted) return;
    controller.deliveryFilter = wanted;
    controller.fetchContracts();
  }

  Future<void> _loadRole() async {
    final role = await AppPreferences.getRole();
    if (mounted) {
      setState(() {
        _userRole = (role ?? '').trim().toLowerCase();
      });
    }
  }

  bool get _isSuperAdmin => _userRole == 'super_admin';

  /// Buyers, sellers and transporters see this page too; the work guide is for admins.
  bool get _hasGuide => const {'admin', 'super_admin', 'sub_admin'}.contains(_userRole);

  List<ContractModel> get filteredContracts {
    var contracts = controller.contracts.toList();
    if (selectedFilter.value != 'All') {
      final filterNorm = selectedFilter.value.toLowerCase().replaceAll(' ', '_');
      if (filterNorm == 'in_transit') {
        contracts = contracts.where((item) => ContractsScreen.isContractInTransit(item)).toList();
      } else {
        contracts = contracts.where((item) {
          final statusNorm = _effectiveStatus(item).toLowerCase().replaceAll(' ', '_');
          return statusNorm == filterNorm;
        }).toList();
      }
    }
    final query = searchController.text.trim().toLowerCase();
    // The server has searched (company names too); what is typed since then narrows what is shown.
    if (query.isNotEmpty && query != controller.answeredSearch.toLowerCase()) {
      contracts = contracts.where((item) {
        return item.productTitle.toLowerCase().contains(query) ||
            item.productCategory.toLowerCase().contains(query) ||
            item.contractId.toLowerCase().contains(query) ||
            item.displayBuyerId.toLowerCase().contains(query) ||
            item.displaySellerId.toLowerCase().contains(query);
      }).toList();
    }
    return contracts;
  }

  /// Filters on both tabs: start / completion date range, category and sort (applied by the server).
  Future<void> _openFilters() async {
    final current = Map<String, String>.from(controller.contractFilters);
    String dateField = current['date_field'] ?? 'start';
    String? dateFrom = current['date_from'];
    String? dateTo = current['date_to'];
    String? category = current['category'];
    String sort = current['sort'] ?? '';
    final categories = <String, String>{
      for (final c in controller.contracts)
        if (c.categoryId != null && c.productCategory.isNotEmpty) '${c.categoryId}': c.productCategory,
    };
    if (category != null && !categories.containsKey(category)) categories[category] = 'Selected category'.tr;

    Future<String?> pickDate(String? value) async {
      final picked = await showDatePicker(
        context: context,
        initialDate: DateTime.tryParse(value ?? '') ?? DateTime.now(),
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
      );
      return picked == null ? value : picked.toIso8601String().substring(0, 10);
    }

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(sheetContext).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Filters'.tr, style: Theme.of(sheetContext).textTheme.titleMedium),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: InputDecoration(labelText: 'Category'.tr, border: const OutlineInputBorder()),
                items: [
                  DropdownMenuItem(value: '', child: Text('All categories'.tr)),
                  for (final e in categories.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setSheet(() => category = (v ?? '').isEmpty ? null : v),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.date_range_outlined, size: 18),
                      label: Text(dateFrom == null ? 'From'.tr : AppDate.date(dateFrom)),
                      onPressed: () async {
                        final v = await pickDate(dateFrom);
                        setSheet(() => dateFrom = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.date_range_outlined, size: 18),
                      label: Text(dateTo == null ? 'To'.tr : AppDate.date(dateTo)),
                      onPressed: () async {
                        final v = await pickDate(dateTo);
                        setSheet(() => dateTo = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: sort,
                decoration: InputDecoration(labelText: 'Sort by'.tr, border: const OutlineInputBorder()),
                items: [
                  DropdownMenuItem(value: '', child: Text('Default'.tr)),
                  DropdownMenuItem(value: 'newest', child: Text('Newest'.tr)),
                  DropdownMenuItem(value: 'oldest', child: Text('Oldest'.tr)),
                  DropdownMenuItem(value: 'updated', child: Text('Recently updated'.tr)),
                ],
                onChanged: (v) => setSheet(() => sort = v ?? ''),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(sheetContext, <String, String>{}),
                      child: Text('Clear Filters'.tr),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(sheetContext, <String, String>{
                        if (dateFrom != null || dateTo != null) 'date_field': dateField,
                        if (dateFrom != null) 'date_from': dateFrom!,
                        if (dateTo != null) 'date_to': dateTo!,
                        if (category != null) 'category': category!,
                        if (sort.isNotEmpty) 'sort': sort,
                      }),
                      child: Text('Apply'.tr),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (result == null) return;
    if (result.isEmpty) {
      controller.clearFilters();
    } else {
      controller.applyFilters(result);
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageAutoRefresh(
    onRefresh: () => controller.fetchContracts(silent: true),
    child: AdminTaskTourHost(
      task: AdminTask.acceptBid,
      whenReady: () => AdminTaskGuide.loaded(controller.isLoading),
      nothingToWorkOn: () => filteredContracts.isEmpty,
      builder: _buildPageContent,
    ),
  );

  Widget _buildPageContent(BuildContext context, AdminTaskTour tour) {
    return PopScope(
      canPop: !isSelectionMode.value,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isSelectionMode.value) {
          isSelectionMode.value = false;
          selectedContracts.clear();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: HeroHeader(
          leading: AppBarLeading(
            child: Navigator.canPop(context)
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                    onPressed: () => Get.back(),
                  )
                : null,
          ),
          titleWidget: Obx(
            () => Text(
              isSelectionMode.value
                  ? '@count selected'.trParams({'count': '${selectedContracts.length}'})
                  : 'Contracts'.tr,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          trailing: Obx(() {
            if (!isSelectionMode.value) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_hasGuide) tour.helpButton(color: Colors.white),
                  IconButton(
                    tooltip: 'Refresh'.tr,
                    onPressed: controller.fetchContracts,
                    icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
                  ),
                ],
              );
            }
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Select all'.tr,
                  onPressed: () {
                    if (selectedContracts.length ==
                        controller.contracts.length) {
                      selectedContracts.clear();
                    } else {
                      selectedContracts
                        ..clear()
                        ..addAll(controller.contracts.map((item) => item.id));
                    }
                  },
                  icon: const Icon(Icons.select_all_rounded, color: Colors.white, size: 21),
                ),
                IconButton(
                  tooltip: 'Close selection'.tr,
                  onPressed: () {
                    selectedContracts.clear();
                    isSelectionMode.value = false;
                  },
                  icon: const Icon(Icons.close_rounded, color: Colors.white, size: 21),
                ),
              ],
            );
          }),
        ),
        body: Column(
          children: [
            if (controller.userRole.value == 'buyer')
              BuyerBranchDropdown(onBranchChanged: controller.fetchContracts),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Obx(
                      () => Container(
                        key: const Key('contract-tabs'),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? const Color(0xFF334155)
                                : const Color(0xFFCBD5E1),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            for (final entry in const [
                              ('all', 'All'),
                              ('active', 'Active Contracts'),
                              ('completed', 'Completed'),
                            ])
                              Expanded(
                                flex: entry.$1 == 'active' ? 4 : (entry.$1 == 'completed' ? 3 : 2),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    selectedFilter.value = 'All';
                                    controller.deliveryFilter = null;
                                    controller.selectTab(entry.$1);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                    decoration: BoxDecoration(
                                      color: controller.contractTab.value == entry.$1
                                          ? Theme.of(context).colorScheme.primary
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Center(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          entry.$2.tr,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: controller.contractTab.value == entry.$1
                                                ? Colors.white
                                                : Theme.of(context).textTheme.bodyMedium?.color,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Obx(
                    () => IconButton.filledTonal(
                      key: const Key('contract-filters'),
                      tooltip: 'Filters'.tr,
                      onPressed: _openFilters,
                      icon: Badge(
                        isLabelVisible: controller.contractFilters.isNotEmpty,
                        label: Text('${controller.contractFilters.length}'),
                        child: const Icon(Icons.tune_rounded),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF334155)
                        : const Color(0xFFCBD5E1),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: TextField(
                          controller: searchController,
                          onChanged: (text) {
                            controller.search(text);
                            selectedFilter.refresh();
                          },
                          decoration: InputDecoration(
                            hintText: 'Search contracts'.tr,
                            isDense: true,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(right: 4),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(IconlyLight.search, color: Colors.white, size: 19),
                    ),
                  ],
                ),
              ),
            ),
            Obx(() => filters.isEmpty
                ? const SizedBox.shrink()
                : SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final filter = filters[index];
                  return Obx(
                    () => ChoiceChip(
                      label: Text(filter.tr),
                      selected: selectedFilter.value == filter,
                      onSelected: (_) {
                        selectedFilter.value = filter;
                        _applyServerFilter();
                      },
                    ),
                  );
                },
              ),
            )),
            const SizedBox(height: 10),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value && controller.contracts.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                final contracts = filteredContracts;
                final hasMore = controller.hasMore.value;
                final loadingMore = controller.isLoadingMore.value;
                return contracts.isEmpty && !hasMore
                    ? _emptyState(tour)
                    : RefreshIndicator(
                        onRefresh: controller.fetchContracts,
                        child: LoadMoreOnScroll(
                          onLoadMore: controller.loadMore,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                            itemCount: contracts.length + (hasMore ? 1 : 0),
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (_, index) => index == contracts.length
                                ? LoadMoreFooter(loading: loadingMore, onLoadMore: controller.loadMore)
                                : _contractCard(contracts[index], index == 0 ? tour : null),
                          ),
                        ),
                      );
              }),
            ),
          ],
        ),
      ),
    );
  }

  /// [tour]: on the first card, whose parts the guide points at.
  Widget _contractCard(ContractModel contract, AdminTaskTour? tour) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Obx(() {
      final selected = selectedContracts.contains(contract.id);
      return InkWell(
        key: tour?.key('contract'),
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (isSelectionMode.value) {
            _toggleSelection(contract.id);
          } else {
            Get.to(() => const ContractDetailScreen(), arguments: contract.id);
          }
        },
        onLongPress: () {
          isSelectionMode.value = true;
          selectedContracts.add(contract.id);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary.withValues(alpha: .12)
                : theme.cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : (isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2)),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isSelectionMode.value) ...[
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 9),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _text(contract.productTitle),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${'Category:'.tr} ${_text(contract.productCategory)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (contract.productBrand.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            '${'Brand:'.tr} ${contract.productBrand}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _statusBadge(_effectiveStatus(contract)),
                      // MoM 15: contracts with new transport bids are listed first.
                      if (contract.activeBidCount > 0)
                        Container(
                          key: const Key('contract-new-bids'),
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.amber.shade700),
                          ),
                          child: Text(
                            (contract.activeBidCount == 1 ? '@count new bid' : '@count new bids').trParams({'count': '${contract.activeBidCount}'}),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _infoLine(
                Icons.tag_rounded,
                'Contract ID'.tr,
                _text(contract.contractId),
              ),
              const SizedBox(height: 6),
              // Start -> expected (or actual) completion, and the last update.
              _infoLine(
                Icons.event_outlined,
                'Timeline'.tr,
                contract.completedAt.isNotEmpty
                    ? '${'Created'.tr} → ${AppDate.date(contract.startDate)}\n'
                        '${'Completed'.tr} → ${AppDate.dateTime(contract.completedAt)}'
                        '${contract.durationLabel.isEmpty ? '' : ' (${contract.durationLabel})'}'
                    : '${'Created'.tr} → ${AppDate.date(contract.startDate)}\n'
                        '${'Expected'.tr} → ${AppDate.date(contract.expectedCompletionDate)}'
                        '${contract.isOverdue ? ' (overdue)'.tr : ''}\n'
                        '${'Updated'.tr} → ${AppDate.dateTime(contract.lastUpdatedAt)}',
              ),
              const Divider(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _partyCompact(
                      Icons.person_outline_rounded,
                      'Seller'.tr,
                      contract.sellerName.isNotEmpty ? contract.sellerName : contract.displaySellerId,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _partyCompact(
                      Icons.business_center_outlined,
                      'Buyer'.tr,
                      contract.buyerName.isNotEmpty ? contract.buyerName : contract.displayBuyerId,
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // No deal price is sent to a transporter.
                  if (contract.dealAmount.isNotEmpty)
                    Flexible(
                      child: _metric(
                        'Deal amount'.tr,
                        '₹${_text(contract.dealAmount)}'
                            '${contract.amountUnit.isEmpty ? '' : '/${contract.amountUnit}'}',
                        theme.colorScheme.primary,
                      ),
                    ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: _metric(
                      'Quantity'.tr,
                      '${_text(contract.dealQuantity)}'
                          '${contract.quantityUnit.isEmpty ? '' : ' ${contract.quantityUnit}'}',
                      theme.colorScheme.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_isSuperAdmin) ...[
                    OutlinedButton.icon(
                      key: tour?.key('bids'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        visualDensity: VisualDensity.compact,
                        side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: Icon(Icons.local_shipping_outlined, size: 14, color: theme.colorScheme.primary),
                      label: Text(
                        'Transporter Bids'.tr,
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                      onPressed: () {
                        showTransportBidsSheet(context, {
                          'id': contract.id,
                          'contract_id': contract.contractId,
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Align(
                      alignment: _isSuperAdmin ? Alignment.centerRight : Alignment.centerLeft,
                      // Pill-shaped button; the whole card is tappable, this makes the action visible.
                      child: Container(
                        key: _isSuperAdmin ? null : tour?.key('details'),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: theme.colorScheme.primary),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Tap to view complete details'.tr,
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.chevron_right_rounded, size: 16, color: theme.colorScheme.primary),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _partyCompact(IconData icon, String label, String name) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.tr, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10)),
              const SizedBox(height: 1),
              Text(
                _text(name),
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoLine(IconData icon, String label, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 8),
      SizedBox(
        width: 88,
        child: Text(label.tr, style: Theme.of(context).textTheme.bodySmall),
      ),
      Expanded(
        child: Text(AppTranslations.localizeDigits(trMeasure(value)), style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    ],
  );

  Widget _metric(String label, String value, Color color) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 120),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.tr, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          AppTranslations.localizeDigits(trMeasure(value)),
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _statusBadge(String status) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        trServer(_text(status)).toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _emptyState(AdminTaskTour tour) => ListView(
    children: [
      const SizedBox(height: 90),
      const Icon(Icons.description_outlined, size: 60),
      const SizedBox(height: 12),
      Text(
        key: tour.key('empty'),
        'No contracts found'.tr,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
    ],
  );

  void _toggleSelection(int id) {
    if (selectedContracts.contains(id)) {
      selectedContracts.remove(id);
    } else {
      selectedContracts.add(id);
    }
    if (selectedContracts.isEmpty) isSelectionMode.value = false;
  }

  String _text(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? '—' : text;
  }

  /// Mirrors the web panel: active contracts that have incoming transporter bids are Reserved.
  static String _effectiveStatus(ContractModel contract) {
    final raw = contract.status.trim().toLowerCase();
    if (raw == 'active' && contract.isInTransit == true) return 'In Transit';
    if (raw == 'active' && contract.activeBidCount > 0) {
      return 'reserved';
    }
    return contract.status;
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return AppTheme.successGreen;
      case 'reserved':
        return Colors.amber.shade700;
      case 'in transit':
        return AppTheme.secondaryOrange;
      case 'pending':
        return AppTheme.secondaryOrange;
      case 'cancelled':
        return AppTheme.errorRed;
      case 'completed':
        return AppTheme.primaryGold;
      default:
        return AppTheme.textMuted;
    }
  }
}
