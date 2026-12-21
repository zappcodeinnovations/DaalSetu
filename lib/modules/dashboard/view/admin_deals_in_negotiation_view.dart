import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:daalsetu/l10n/server_text.dart';

import '../../../network/api_client.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/dashboard_filter.dart';
import '../../../widgets/app_shell.dart';
import '../../../widgets/hero_header.dart';
import '../../../widgets/page_auto_refresh.dart';
import '../../shared/view/offer_interest_negotiation_chat_view.dart';
import '../../../services/buyer_services.dart';
import '../../admin_catalog/view/negotiation_page.dart';
import '../../products/model/offer_interest_model.dart';

/// The offer interests behind the admin dashboard's "Deals in Negotiation" card: the server counts
/// the card and lists these rows from one query, with the same dashboard date filter.
class AdminDealsInNegotiationView extends StatefulWidget {
  const AdminDealsInNegotiationView({super.key});

  static const endpoint = '/api/admin/dashboard/deals-in-negotiation/';

  @override
  State<AdminDealsInNegotiationView> createState() => _AdminDealsInNegotiationViewState();
}

class _AdminDealsInNegotiationViewState extends State<AdminDealsInNegotiationView> {
  List<Map<String, dynamic>> _rows = const [];
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }
    try {
      final rows = <Map<String, dynamic>>[];
      for (var page = 1; page <= 50; page++) {
        final uri = Uri.parse(DashboardFilter.apply(AdminDealsInNegotiationView.endpoint));
        final response = await ApiClient.get(
          endpoint: uri.replace(queryParameters: {...uri.queryParameters, 'page': '$page'}).toString(),
          requireAuth: true,
          suppressErrorDialog: true,
        );
        final data = response is Map ? response : const {};
        rows.addAll((data['results'] as List? ?? const []).whereType<Map>().map(Map<String, dynamic>.from));
        final pagination = data['pagination'];
        if (pagination is! Map || pagination['has_next'] != true) break;
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _error = '';
      });
    } catch (error) {
      if (mounted && !silent) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _open(Map<String, dynamic> row) async {
    final productId = int.tryParse('${row['product_id']}');
    final interestId = int.tryParse('${row['id']}');
    if (productId == null || interestId == null) return;
    // The Admin's negotiation page, where the actions for the Seller and the Buyer are.
    Map<String, dynamic>? thread;
    try {
      final raw = (await BuyerServices.getOfferInterestThread(productId, interestId))['data'];
      if (raw is Map) thread = Map<String, dynamic>.from(raw);
    } catch (error) {
      debugPrint('Could not open the negotiation: $error');
    }
    if (!mounted) return;
    final title = '${row['product_title'] ?? ''}';
    if (thread == null) {
      await Get.to(() => OfferInterestNegotiationChatView(
            productId: productId,
            interestId: interestId,
            isBuyer: false,
            isAdmin: true,
            title: title,
          ));
    } else {
      final data = thread;
      await Get.to(() => NegotiationPage(
            offerId: '$productId',
            offerTitle: title,
            availableStock: data['seller_offer_quantity']?.toString(),
            sellerOfferAmount: data['seller_offer_amount']?.toString(),
            interest: OfferInterestModel.fromJson(data),
          ));
    }
    if (mounted) _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PageAutoRefresh(
      refreshOnOpen: false,
      onRefresh: () => _load(silent: true),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: HeroHeader(
          leading: const AppBarLeading(),
          title: _loading ? 'Deals in Negotiation'.tr : 'Deals in Negotiation (@count)'.trParams({'count': '${_rows.length}'}),
          trailing: IconButton(
            tooltip: 'Refresh'.tr,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _load,
          ),
        ),
        body: _body(theme),
      ),
    );
  }

  Widget _body(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.primaryGold));
    }
    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: Text('Try Again'.tr)),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.primaryGold,
      child: _rows.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 160),
                Center(child: Text('No deals in negotiation'.tr)),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) => _card(theme, _rows[index]),
            ),
    );
  }

  Widget _card(ThemeData theme, Map<String, dynamic> row) {
    final muted = theme.textTheme.bodySmall?.color;
    final sellerConfirmed = row['status'] == 'seller_confirmed';
    final badge = sellerConfirmed ? AppTheme.successGreen : AppTheme.secondaryOrange;
    String text(dynamic value) => value == null || '$value'.trim().isEmpty ? '-' : '$value';
    final price = text(row['offered_amount']) == '-'
        ? '-'
        : '₹${row['offered_amount']}/${'${row['amount_unit'] ?? ''}'.toUpperCase()}';
    final quantity = text(row['required_quantity']) == '-'
        ? '-'
        : '${row['required_quantity']} ${'${row['quantity_unit'] ?? ''}'.toUpperCase()}';
    final updated = DateTime.tryParse('${row['updated_at']}')?.toLocal();

    Widget fact(String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11.5, color: muted)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600),),
            ],
          ),
        );

    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _open(row),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor.withValues(alpha: .5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(text(row['product_title']),
                        style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700),),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badge.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(sellerConfirmed ? 'Seller Confirmed'.tr : 'Negotiating'.tr,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: badge)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [text(row['transaction_id']), if (text(row['category']) != '-') row['category']].join(' • '),
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 12),
              Row(children: [fact('Seller'.tr, text(row['seller_name'])), fact('Buyer'.tr, text(row['buyer_name']))]),
              const SizedBox(height: 10),
              Row(children: [fact('Offered Price'.tr, price), fact('Required Qty'.tr, quantity)]),
              if (updated != null) ...[
                const SizedBox(height: 10),
                Text('Updated @time'.trParams({'time': trMonths(DateFormat('dd MMM yyyy, hh:mm a').format(updated))}),
                    style: TextStyle(fontSize: 11.5, color: muted)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
