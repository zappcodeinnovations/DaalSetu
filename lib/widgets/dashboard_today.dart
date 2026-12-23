import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../modules/buyer/consignment/view/buyer_consignment_view.dart';
import '../modules/buyer/delivery_challan/view/buyer_delivery_challan_detail_view.dart';
import '../modules/buyer/delivery_challan/view/buyer_delivery_challan_view.dart';
import '../modules/buyer/offers/view/buyer_my_interests_view.dart';
import '../modules/buyer/offers/view/buyer_offer_details_view.dart';
import '../modules/buyer/offers/view/buyer_offers_view.dart';
import '../modules/buyer/offers/view/buyer_request_management_view.dart';
import '../modules/contracts/view/contract_details_view.dart';
import '../modules/contracts/view/contract_view.dart';
import '../modules/seller/challans/view/seller_delivery_challan_view.dart';
import '../modules/seller/contracts/view/seller_contract_detail_view.dart';
import '../modules/seller/contracts/view/seller_contracts_view.dart';
import '../modules/seller/delivery/view/seller_challan_details_view.dart';
import '../modules/seller/products/controller/seller_product_controller.dart';
import '../modules/seller/products/view/add_product_view.dart';
import '../modules/seller/products/view/edit_offer_view.dart';
import '../modules/seller/products/view/seller_product_view.dart';
import '../modules/seller/rfq/view/seller_negotiation_chat_view.dart';
import '../modules/seller/rfq/view/seller_rfq_detail_view.dart';
import '../modules/seller/rfq/view/seller_rfq_list_view.dart';
import '../modules/transporter/bidding/view/transporter_bidding_view.dart';
import '../network/api_client.dart';
import '../routes/app_routes.dart';
import '../services/realtime_notification_service.dart';
import '../services/realtime_socket.dart';
import '../utils/kyc_lock.dart';

const _text = Color(0xFF3B2A12);
const _muted = Color(0xFF7A6746);
const _line = Color(0xFFE2D3B4);
const _panel = Color(0xFFFFFDF8);
const _orange = Color(0xFFF57C00);
const _solid = Color(0xFFD14700);
const _darkOrange = Color(0xFFA33800);

/// One record of the "To do" board or of the shipments / trips list.
class TodayRow {
  TodayRow.fromJson(Map<String, dynamic> json)
      : title = '${json['title'] ?? ''}',
        detail = '${json['detail'] ?? ''}',
        note = '${json['note'] ?? ''}',
        tone = '${json['tone'] ?? ''}',
        action = '${json['action'] ?? 'Open'}',
        screen = '${json['screen'] ?? ''}',
        phone = '${json['phone'] ?? ''}',
        ids = json['ids'] is Map ? Map<String, dynamic>.from(json['ids'] as Map) : const {};

  final String title, detail, note, tone, action, screen, phone;
  final Map<String, dynamic> ids;

  int id(String key) => int.tryParse('${ids[key] ?? ''}') ?? 0;
  String code(String key) => '${ids[key] ?? ''}';
}

/// One list of the board: "Buyers waiting for you", "New loads to bid on" ...
class TodayGroup {
  TodayGroup.fromJson(Map<String, dynamic> json)
      : key = '${json['key'] ?? ''}',
        title = '${json['title'] ?? ''}',
        empty = '${json['empty'] ?? ''}',
        count = int.tryParse('${json['count'] ?? 0}') ?? 0,
        screen = '${json['screen'] ?? ''}',
        items = [
          for (final item in (json['items'] as List? ?? const []))
            if (item is Map) TodayRow.fromJson(Map<String, dynamic>.from(item)),
        ];

  final String key, title, empty, screen;
  final int count;
  final List<TodayRow> items;
}

class TodayData {
  TodayData.fromJson(Map<String, dynamic> json)
      : enabled = json['enabled'] == true,
        total = int.tryParse('${json['total'] ?? 0}') ?? 0,
        selected = '${json['selected'] ?? ''}',
        tasks = [
          for (final group in (json['tasks'] as List? ?? const []))
            if (group is Map) TodayGroup.fromJson(Map<String, dynamic>.from(group)),
        ],
        shipments = json['shipments'] is Map
            ? TodayGroup.fromJson(Map<String, dynamic>.from(json['shipments'] as Map))
            : null;

  /// False until KYC, company and branch are approved: the account card above says why.
  final bool enabled;
  final int total;
  final String selected;
  final List<TodayGroup> tasks;
  final TodayGroup? shipments;
}

typedef TodayLoader = Future<Map<String, dynamic>> Function(String role);

/// Loads GET /api/dashboard/today/ for one role and keeps it current. The tag is the role.
class DashboardTodayController extends GetxController with RealtimeRefresh {
  DashboardTodayController(this.role, {TodayLoader? loader}) : _loader = loader ?? _fetch;

  final String role;
  final TodayLoader _loader;

  final data = Rxn<TodayData>();
  final failed = false.obs;
  final selected = ''.obs;

  static Future<Map<String, dynamic>> _fetch(String role) async {
    final response = await ApiClient.get(
      endpoint: '/api/dashboard/today/?role=$role',
      requireAuth: true,
      suppressErrorDialog: true,
    );
    return Map<String, dynamic>.from((response as Map)['data'] as Map);
  }

  @override
  void onInit() {
    super.onInit();
    refreshOnRealtime({
      RealtimeSocket.dashboardUpdated,
      RealtimeSocket.notificationCreated,
      RealtimeSocket.negotiationUpdated,
      RealtimeSocket.offerUpdated,
      RealtimeSocket.rfqCreated,
      RealtimeSocket.rfqUpdated,
      RealtimeSocket.challanUpdated,
    }, load);
  }

  Future<void> load() async {
    try {
      final next = TodayData.fromJson(await _loader(role));
      // Keep the list the user picked; the server's choice only fills the first load.
      if (!next.tasks.any((group) => group.key == selected.value)) selected.value = next.selected;
      data.value = next;
      failed.value = false;
    } catch (_) {
      // A failed refresh keeps what is on screen.
      failed.value = data.value == null;
    }
  }

  /// For a dashboard's pull to refresh.
  static Future<void> reload(String role) async {
    if (Get.isRegistered<DashboardTodayController>(tag: role)) {
      await Get.find<DashboardTodayController>(tag: role).load();
    }
  }
}

/// Opens a screen unless the account is still locked (same rule as the side menu).
void _guarded(BuildContext context, String key, VoidCallback open) {
  if (!KycLock.guard(context, key)) open();
}

void _createOffer() {
  if (!Get.isRegistered<SellerProductController>()) Get.put(SellerProductController());
  Get.to(() => const AddProductView());
}

/// The daily jobs of a role, two to a line and all one size. A seller's and a buyer's main job
/// (new offer, new requirement) floats over the dashboard instead; a transporter's is the filled one.
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key, required this.role});

  final String role;

  List<(String, IconData, String, VoidCallback)> get _actions => switch (role) {
        'seller' => [
            ('My Offers & Stock', Icons.inventory_2_outlined, 'products', () => Get.to(() => const SellerProductView())),
            ('Buyer Requirements', Icons.request_quote_outlined, 'buyer_requirements',
                () => Get.to(() => const SellerRfqListView())),
            ('Contracts', Icons.handshake_outlined, 'contracts', () => Get.to(() => const SellerContractsView())),
            ('Delivery Challans', Icons.local_shipping_outlined, 'delivery_challans',
                () => Get.to(() => const SellerDeliveryChallanView())),
          ],
        'buyer' => [
            ('Browse Offers', Icons.local_offer_outlined, 'offers',
                () => Get.to(() => const BuyerOffersView(initialIndex: 0))),
            ('My Interests', Icons.favorite_border_rounded, 'my_interests',
                () => Get.to(() => const BuyerMyInterestsView())),
            ('Contracts', Icons.handshake_outlined, 'deals', () => Get.to(() => const ContractsScreen())),
            ('Delivery Challans', Icons.local_shipping_outlined, 'delivery_challans',
                () => Get.to(() => const BuyerDeliveryChallanView())),
          ],
        _ => [
            ('Find Loads', Icons.search_rounded, 'shipment_offers',
                () => Get.to(() => const TransporterBiddingView(showBack: true))),
            ('My Bids', Icons.assignment_turned_in_outlined, 'my_deals',
                () => Get.to(() => const TransporterBiddingView(myBidsOnly: true))),
            ('Vehicles', Icons.directions_bus_outlined, 'vehicles', () => Get.toNamed(AppRoutes.transporterVehicles)),
            ('Drivers', Icons.badge_outlined, 'drivers', () => Get.toNamed(AppRoutes.transporterDrivers)),
          ],
      };

  @override
  Widget build(BuildContext context) {
    final actions = _actions;
    return Column(
      children: [
        for (var i = 0; i < actions.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _button(context, actions[i], filled: i == 0 && role == 'transporter')),
                const SizedBox(width: 8),
                Expanded(child: _button(context, actions[i + 1])),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _button(BuildContext context, (String, IconData, String, VoidCallback) action, {bool filled = false}) {
    return Material(
      color: filled ? _solid : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: filled ? _solid : const Color(0xFFE5C77D)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _guarded(context, action.$3, action.$4),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(action.$2, size: 20, color: filled ? Colors.white : _solid),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  action.$1.tr,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: filled ? Colors.white : _text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The seller's floating "Create Offer", in the style of the buyer's floating "Add Requirement".
class SellerCreateOfferButton extends StatelessWidget {
  const SellerCreateOfferButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Above the floating bottom bar.
      padding: const EdgeInsets.only(bottom: 84),
      child: FloatingActionButton.extended(
        heroTag: 'seller_dashboard_create_offer_fab',
        onPressed: () => _guarded(context, 'offers', _createOffer),
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
        label: Text(
          'Create Offer'.tr,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white, fontSize: 13),
        ),
        backgroundColor: _solid,
        elevation: 4,
      ),
    );
  }
}

/// The "To do" board and the shipments / trips list: the same records as the web dashboard.
class DashboardTodayBoard extends StatefulWidget {
  const DashboardTodayBoard({super.key, required this.role, this.loader});

  final String role;
  final TodayLoader? loader;

  @override
  State<DashboardTodayBoard> createState() => _DashboardTodayBoardState();
}

class _DashboardTodayBoardState extends State<DashboardTodayBoard> {
  late final DashboardTodayController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<DashboardTodayController>(tag: widget.role)
        ? Get.find<DashboardTodayController>(tag: widget.role)
        : Get.put(DashboardTodayController(widget.role, loader: widget.loader), tag: widget.role);
    controller.load();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final data = controller.data.value;
      if (data == null) {
        if (!controller.failed.value) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator(color: _orange)),
          );
        }
        return _Card(
          title: 'To do'.tr,
          trailing: '',
          child: _Empty(message: 'Could not load the list.'.tr, action: 'Try again'.tr, onTap: controller.load),
        );
      }
      if (!data.enabled || data.tasks.isEmpty) return const SizedBox.shrink();

      final group = data.tasks.firstWhere(
        (item) => item.key == controller.selected.value,
        orElse: () => data.tasks.first,
      );
      final shipments = data.shipments;
      return Column(
        children: [
          _Card(
            title: 'To do'.tr,
            trailing: data.total > 0 ? '${data.total} ${'waiting'.tr}' : 'All done'.tr,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _index(data.tasks, group.key),
                const Divider(height: 1, color: _line),
                ..._list(context, group),
              ],
            ),
          ),
          if (shipments != null) ...[
            const SizedBox(height: 10),
            _Card(
              title: shipments.title.tr,
              trailing: '${shipments.count}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _list(context, shipments, shipments: true),
              ),
            ),
          ],
        ],
      );
    });
  }

  /// The counts, two to a line: tap one to see its records.
  Widget _index(List<TodayGroup> groups, String selected) {
    return Container(
      color: const Color(0xFFFFF8EE),
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final group in groups)
              SizedBox(
                width: (constraints.maxWidth - 6) / 2,
                child: Semantics(
                  button: true,
                  selected: group.key == selected,
                  child: Material(
                    key: Key('today-tab-${group.key}'),
                    color: group.key == selected ? Colors.white : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: group.key == selected ? _orange : Colors.transparent),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => controller.selected.value = group.key,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        child: Row(
                          children: [
                            Text(
                              '${group.count}',
                              style: GoogleFonts.poppins(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: group.count > 0 ? _solid : const Color(0xFFA8987A),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                group.title.tr,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  height: 1.2,
                                  fontWeight: FontWeight.w600,
                                  color: _text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _list(BuildContext context, TodayGroup group, {bool shipments = false}) {
    if (group.items.isEmpty) {
      return [
        _Empty(
          message: group.empty.tr,
          action: shipments ? null : 'Open list'.tr,
          onTap: () => _openGroup(context, group),
        ),
      ];
    }
    return [
      for (final row in group.items) ...[
        _Row(row: row, onOpen: () => _openRow(context, row)),
        const Divider(height: 1, color: Color(0xFFEADFCB)),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => _openGroup(context, group),
          child: Text(
            group.count > group.items.length ? '${'View all'.tr} ${group.count}' : 'View all'.tr,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: _darkOrange),
          ),
        ),
      ),
    ];
  }

  Future<void> _openRow(BuildContext context, TodayRow row) async {
    if (KycLock.guard(context, row.screen)) return;
    final seller = widget.role == 'seller';
    switch (row.screen) {
      case 'negotiation':
        final opened = await RealtimeNotificationService.openNegotiation(
          row.id('product_id'),
          row.id('interest_id'),
          widget.role,
        );
        if (!opened && context.mounted) {
          await Get.to(() => seller ? const SellerProductView() : const BuyerMyInterestsView());
        }
      case 'quotation':
        if (seller) {
          await Get.to(() => SellerNegotiationChatView(rfqId: row.code('rfq_id')));
        } else {
          await _openRequirement(row);
        }
      case 'requirement':
        if (seller) {
          await Get.to(() => SellerRfqDetailView(rfqId: row.code('rfq_id')));
        } else {
          await _openRequirement(row);
        }
      case 'contract':
        if (seller) {
          await Get.to(() => SellerContractDetailView(contractId: row.id('contract_id')));
        } else if (row.action == 'Mark received') {
          // The consignment page has the "Mark received" button; show just this contract.
          await Get.to(() => BuyerConsignmentView(initialSearch: row.code('contract_code')));
        } else {
          await Get.to(() => const ContractDetailScreen(), arguments: row.id('contract_id'));
        }
      case 'offer':
        await Get.to(() => EditOfferView(productId: row.id('product_id')));
      case 'challan':
        if (seller) {
          await Get.to(() => SellerChallanDetailsView(challanId: row.id('challan_id')));
        } else {
          await Get.to(() => BuyerDeliveryChallanDetailView(), arguments: row.id('challan_id'));
        }
      case 'bidding':
        await Get.to(() => const TransporterBiddingView(showBack: true));
      case 'my_bids':
        await Get.to(() => const TransporterBiddingView(myBidsOnly: true, initialStatus: 'active'));
      case 'vehicles':
        await Get.toNamed(AppRoutes.transporterVehicles);
      case 'drivers':
        await Get.toNamed(AppRoutes.transporterDrivers);
    }
    // The record may be done now.
    await controller.load();
  }

  Future<void> _openRequirement(TodayRow row) async {
    await Get.to(() => BuyerOfferDetailsView(offerId: row.id('rfq_pk'), preferBuyerRequirement: true));
  }

  Future<void> _openGroup(BuildContext context, TodayGroup group) async {
    if (KycLock.guard(context, group.screen)) return;
    final seller = widget.role == 'seller';
    switch (group.screen) {
      case 'offers':
        await Get.to(() => const SellerProductView());
      case 'requirements':
        if (seller) {
          await Get.to(() => const SellerRfqListView());
        } else {
          await Get.to(
            () => const BuyerRequestManagementView(mode: BuyerRequestMode.requirements, wrapInScaffold: true),
          );
        }
      case 'contracts':
        if (seller) {
          await Get.to(() => const SellerContractsView());
        } else {
          await Get.to(() => const ContractsScreen());
        }
      case 'my_interests':
        await Get.to(() => const BuyerMyInterestsView(openOnly: true));
      case 'challans':
        if (seller) {
          await Get.to(() => const SellerDeliveryChallanView());
        } else {
          await Get.to(() => const BuyerDeliveryChallanView());
        }
      case 'bidding':
        await Get.to(() => const TransporterBiddingView(showBack: true));
      case 'my_bids':
        await Get.to(
          () => TransporterBiddingView(myBidsOnly: true, initialStatus: group.key == 'counters' ? 'pending' : 'active'),
        );
      case 'vehicles':
        await Get.toNamed(AppRoutes.transporterVehicles);
    }
    await controller.load();
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.trailing, required this.child});

  final String title, trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: _text),
                  ),
                ),
                Text(
                  trailing,
                  style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w600, color: _muted),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _line),
          child,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.onOpen});

  final TodayRow row;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (row.tone) {
      'bad' => (const Color(0xFFFDE8E5), const Color(0xFF8F1D12)),
      'warn' => (const Color(0xFFFFF1D6), const Color(0xFF7A4A00)),
      'info' => (const Color(0xFFE6F0FB), const Color(0xFF174A7E)),
      _ => (const Color(0xFFF4ECDC), const Color(0xFF5C4A2C)),
    };
    final buttonStyle = OutlinedButton.styleFrom(
      foregroundColor: _darkOrange,
      backgroundColor: Colors.white,
      side: const BorderSide(color: _orange),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      minimumSize: const Size(80, 34),
      visualDensity: VisualDensity.compact,
      textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(row.title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: _text)),
          if (row.detail.isNotEmpty)
            Text(row.detail, style: GoogleFonts.inter(fontSize: 11.5, height: 1.35, color: _muted)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (row.note.isEmpty)
                const SizedBox.shrink()
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                  decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    row.note,
                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: foreground),
                  ),
                ),
              Wrap(
                spacing: 8,
                children: [
                  if (row.phone.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => launchUrl(Uri(scheme: 'tel', path: row.phone)),
                      style: buttonStyle,
                      icon: const Icon(Icons.call_rounded, size: 15),
                      label: Text(row.phone),
                    ),
                  OutlinedButton(onPressed: onOpen, style: buttonStyle, child: Text(row.action.tr)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.message, required this.action, required this.onTap});

  final String message;
  final String? action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 12, color: _muted)),
          if (action != null)
            TextButton(
              onPressed: onTap,
              child: Text(
                action!,
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: _darkOrange),
              ),
            ),
        ],
      ),
    );
  }
}
