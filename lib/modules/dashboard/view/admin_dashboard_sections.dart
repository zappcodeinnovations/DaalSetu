import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../l10n/server_text.dart';
import '../../../routes/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/money_format.dart';
import '../../admin_catalog/view/admin_module_list_screen.dart';
import '../model/dashboard_model.dart';

/// The admin dashboard's own colours, on the app's brand: wheat lines, deep orange for action, gold accent.
class DashPalette {
  const DashPalette._({
    required this.ink,
    required this.muted,
    required this.line,
    required this.paper,
    required this.wash,
    required this.accent,
  });

  final Color ink;
  final Color muted;
  final Color line;
  final Color paper;
  final Color wash;
  final Color accent;

  static const gold = AppTheme.primaryGold;
  static const good = Color(0xFF1F6B2A);
  static const bad = Color(0xFFA3290F);
  static const seller = Color(0xFFB45309);
  static const buyer = Color(0xFF1D4ED8);

  static DashPalette of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark
        ? const DashPalette._(
            ink: Colors.white,
            muted: AppTheme.textSecondary,
            line: AppTheme.borderColor,
            paper: AppTheme.cardColor,
            wash: AppTheme.bgSecondary,
            accent: Color(0xFFFF8A3D),
          )
        : const DashPalette._(
            ink: Color(0xFF3B2A12),
            muted: Color(0xFF7A6746),
            line: Color(0xFFE8DCC4),
            paper: Colors.white,
            wash: Color(0xFFFFF8EE),
            accent: Color(0xFFD14700),
          );
  }
}

const _tabular = [FontFeature.tabularFigures()];

TextStyle dashTitle(BuildContext context) =>
    GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: DashPalette.of(context).ink);

/// One block of the dashboard: a titled panel with an optional action on the right.
class DashPanel extends StatelessWidget {
  const DashPanel({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(16, 6, 16, 16),
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 6, 0),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  Expanded(child: Text(title, style: dashTitle(context),)),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// A text action in a panel header ("View all").
class DashLink extends StatelessWidget {
  const DashLink(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          foregroundColor: DashPalette.of(context).accent,
          textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      );
}

/// A segmented control inside a panel: the active segment is filled.
class DashSegments extends StatelessWidget {
  const DashSegments({super.key, required this.labels, required this.selected, required this.onChanged});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.wash,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0 && i != selected && i - 1 != selected)
              Container(width: 1, height: 18, color: p.line),
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: Material(
                  color: i == selected ? p.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => onChanged(i),
                    child: SizedBox(
                      height: 38,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              labels[i].tr,
                              maxLines: 1,
                              softWrap: false,
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: i == selected ? Colors.white : p.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// An empty panel body: what is missing, in one line.
class DashEmpty extends StatelessWidget {
  const DashEmpty(this.message, {super.key, this.icon = Icons.inbox_outlined});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: p.muted),
          const SizedBox(width: 8),
          Flexible(child: Text(message, style: GoogleFonts.inter(fontSize: 13, color: p.muted))),
        ],
      ),
    );
  }
}

/// Who is signed in, with their branch, and the shortcuts an admin uses most.
class AdminGreeting extends StatelessWidget {
  const AdminGreeting({
    super.key,
    required this.name,
    required this.roleLabel,
    required this.branchCode,
    required this.location,
    required this.quickActions,
    this.branchName = '',
    this.isSuperAdmin = false,
  });

  final bool isSuperAdmin;
  final String name;
  final String roleLabel;
  final String branchName;
  final String branchCode;
  final String location;
  final List<QuickAction> quickActions;

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    Widget fact(String label, String value) => Text.rich(
          TextSpan(children: [
            TextSpan(text: '$label  ', style: GoogleFonts.inter(fontSize: 12, color: p.muted)),
            TextSpan(
              text: value,
              style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.ink),
            ),
          ]),
        );
    // The intro box, like the buyer / seller / transporter dashboards: Hello and the name, role, branch.
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            color: p.paper,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: dark ? p.line : const Color(0xFFFFE0B2), width: 1.2),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: dark ? .2 : .04), blurRadius: 8, offset: const Offset(0, 3)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'Hello, '.tr, style: TextStyle(color: p.ink)),
                  TextSpan(text: name, style: const TextStyle(color: Color(0xFFE65100))),
                ]),
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: DashPalette.gold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: DashPalette.gold.withValues(alpha: 0.6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified_user_outlined, size: 14, color: p.ink),
                        const SizedBox(width: 5),
                        Text(roleLabel,
                            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: p.ink)),
                      ],
                    ),
                  ),
                  // A Super Admin is in no branch: no branch code or location.
                  if (!isSuperAdmin) ...[
                    fact('Branch'.tr, branchName.isEmpty ? 'N/A'.tr : branchName),
                    fact('Branch code'.tr, branchCode.isEmpty ? 'N/A'.tr : branchCode),
                    fact('Location'.tr, location.isEmpty ? 'N/A'.tr : location),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (quickActions.isNotEmpty) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: quickActions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final action = quickActions[index];
                final primary = index == 0;
                final style = primary
                    ? FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        textStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                      )
                    : OutlinedButton.styleFrom(
                        foregroundColor: p.ink,
                        backgroundColor: p.paper,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        side: BorderSide(color: DashPalette.gold.withValues(alpha: 0.8)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        textStyle: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                      );
                final icon = Icon(action.icon, size: 18);
                return primary
                    ? FilledButton.icon(onPressed: action.onTap, style: style, icon: icon, label: Text(action.label))
                    : OutlinedButton.icon(onPressed: action.onTap, style: style, icon: icon, label: Text(action.label));
              },
            ),
          ),
        ],
      ],
    );
  }
}

class QuickAction {
  const QuickAction(this.label, this.icon, this.onTap);

  final String label;
  final IconData icon;
  final VoidCallback onTap;
}

/// What is waiting for this admin: each list they may open, with its pending count.
class ApprovalsPanel extends StatelessWidget {
  const ApprovalsPanel({super.key, required this.items, required this.onOpened});

  final List<ApprovalItem> items;

  /// Called after the admin comes back from a list (the counts are reloaded).
  final VoidCallback onOpened;

  /// The queue's name in the chosen language, found by its fixed key; a queue the app does not know keeps the server's label.
  static String _label(ApprovalItem item) => switch (item.key) {
        'kyc' => 'KYC approvals'.tr,
        'companies' => 'Company approvals'.tr,
        'category_requests' => 'Buyer category requests'.tr,
        'categories' => 'Category approvals'.tr,
        'brands' => 'Brand approvals'.tr,
        'branch_requests' => 'Branch requests'.tr,
        _ => item.label.tr,
      };

  static IconData _icon(String key) => switch (key) {
        'kyc' => Icons.verified_user_outlined,
        'companies' => Icons.apartment_rounded,
        'category_requests' => Icons.playlist_add_check_rounded,
        'categories' => Icons.category_outlined,
        'brands' => Icons.sell_outlined,
        'branch_requests' => Icons.store_mall_directory_outlined,
        _ => Icons.pending_actions_outlined,
      };

  Future<void> _open(String key) async {
    Future<dynamic>? opened;
    switch (key) {
      case 'kyc':
        opened = Get.toNamed(AppRoutes.adminModule('kyc'), arguments: {'kyc_status': 'pending'});
      case 'companies':
        opened = Get.toNamed(AppRoutes.sellerCompany);
      case 'categories':
        opened = Get.toNamed(AppRoutes.adminModule('categories'), arguments: {'category_status': 'pending'});
      case 'category_requests':
      case 'brands':
      case 'branch_requests':
        opened = Get.to(
          () => AdminModuleListScreen(moduleKey: key, initialFilter: 'pending'),
          routeName: AppRoutes.adminModule(key),
        );
    }
    await opened;
    onOpened();
  }

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    final waiting = items.fold<int>(0, (sum, item) => sum + item.count);
    return DashPanel(
      title: 'Waiting for approval'.tr,
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      trailing: waiting == 0
          ? null
          : Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Text(
                '@count pending'.trParams({'count': '$waiting'}),
                style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.accent),
              ),
            ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 52, endIndent: 8, color: p.line),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _open(items[i].key),
                child: SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      Icon(_icon(items[i].key), size: 20, color: p.muted),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          _label(items[i]),
                          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: p.ink),
                        ),
                      ),
                      _CountPill(items[i].count),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right_rounded, size: 20, color: p.muted),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    final active = count > 0;
    return Container(
      constraints: const BoxConstraints(minWidth: 32),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: active ? p.accent : p.wash,
        borderRadius: BorderRadius.circular(999),
        border: active ? null : Border.all(color: p.line),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: active ? Colors.white : p.muted,
          fontFeatures: _tabular,
        ),
      ),
    );
  }
}

/// Platform totals as one ledger: eight figures, two to a row, each opening its list.
class PlatformOverviewPanel extends StatelessWidget {
  const PlatformOverviewPanel({super.key, required this.overview, required this.onOpen});

  final OverviewModel overview;
  final void Function(String key) onOpen;

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    final o = overview;
    final cells = <(String, String, String)>[
      ('users', 'Registered users'.tr, '${o.registeredUsers}'),
      ('companies', 'Active companies'.tr, '${o.activeCompanies}'),
      ('kyc', 'Pending KYC'.tr, '${o.pendingKyc}'),
      ('transactions', 'Transactions'.tr, '${o.totalTransactions}'),
      ('buyers', 'Buyers'.tr, '${o.totalBuyers}'),
      ('sellers', 'Sellers'.tr, '${o.totalSellers}'),
      ('transporters', 'Transporters'.tr, '${o.totalTransporters}'),
      ('revenue', 'Platform revenue'.tr, formatInr(o.platformRevenue)),
    ];
    return DashPanel(
      title: 'Platform overview'.tr,
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 4),
      child: LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 640 ? 4 : 2;
        final rows = (cells.length / columns).ceil();
        return Column(
          children: [
            for (var r = 0; r < rows; r++)
              Container(
                decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line))),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var c = 0; c < columns; c++) ...[
                        if (c > 0) VerticalDivider(width: 1, thickness: 1, color: p.line),
                        Expanded(
                          child: r * columns + c < cells.length
                              ? _OverviewCell(
                                  label: cells[r * columns + c].$2,
                                  value: cells[r * columns + c].$3,
                                  highlight: cells[r * columns + c].$1 == 'kyc' && o.pendingKyc > 0,
                                  onTap: () => onOpen(cells[r * columns + c].$1),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _OverviewCell extends StatelessWidget {
  const _OverviewCell({required this.label, required this.value, required this.onTap, this.highlight = false});

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: p.muted)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: highlight ? p.accent : p.ink,
                    fontFeatures: _tabular,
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

/// Six months of growth: registrations (buyers against sellers), companies, contracts and brokerage billed.
class GrowthPanel extends StatefulWidget {
  const GrowthPanel({super.key, required this.growth});

  final GrowthModel growth;

  @override
  State<GrowthPanel> createState() => _GrowthPanelState();
}

class _GrowthPanelState extends State<GrowthPanel> {
  int _tab = 0;

  static const _tabs = ['Registrations', 'Companies', 'Contracts', 'Revenue'];

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    final g = widget.growth;
    final List<num> primary = switch (_tab) {
      0 => g.newUsers,
      1 => g.newCompanies,
      2 => g.transactions,
      _ => g.revenue,
    };
    final total = primary.fold<num>(0, (sum, v) => sum + v);
    final empty = g.labels.isEmpty || total == 0;
    final totalText = _tab == 3 ? formatInr(total) : '$total';
    final caption = switch (_tab) {
      0 => 'new users'.tr,
      1 => 'new companies'.tr,
      2 => 'contracts'.tr,
      _ => 'brokerage billed'.tr,
    };

    return DashPanel(
      title: 'Growth, last 6 months'.tr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashSegments(labels: _tabs, selected: _tab, onChanged: (i) => setState(() => _tab = i)),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(totalText,
                  style: GoogleFonts.poppins(
                      fontSize: 20, fontWeight: FontWeight.w700, color: p.ink, fontFeatures: _tabular)),
              const SizedBox(width: 8),
              Expanded(child: Text(caption, style: GoogleFonts.inter(fontSize: 12.5, color: p.muted))),
            ],
          ),
          if (_tab == 0 && !empty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 16, runSpacing: 4, children: [
              _Legend(color: DashPalette.buyer, label: 'Buyers @count'.trParams({'count': '${g.newBuyers.fold<int>(0, (s, v) => s + v)}'})),
              _Legend(color: DashPalette.seller, label: 'Sellers @count'.trParams({'count': '${g.newSellers.fold<int>(0, (s, v) => s + v)}'})),
            ]),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 190,
            child: empty
                ? DashEmpty('Nothing recorded in the last six months'.tr, icon: Icons.show_chart_rounded)
                : _tab == 0
                    ? _lines(context, g)
                    : _bars(context, g.labels, primary.map((v) => v.toDouble()).toList(), money: _tab == 3),
          ),
        ],
      ),
    );
  }

  FlTitlesData _titles(BuildContext context, List<String> labels, double step, {bool money = false}) {
    final p = DashPalette.of(context);
    final style = GoogleFonts.inter(fontSize: 10.5, color: p.muted);
    return FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: money ? 52 : 32,
          interval: step,
          getTitlesWidget: (value, meta) => Text(
            money ? compactInr(value) : value.toInt().toString(),
            style: style,
          ),
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 24,
          interval: 1,
          getTitlesWidget: (value, meta) {
            final i = value.toInt();
            if (i < 0 || i >= labels.length || value != i.toDouble()) return const SizedBox.shrink();
            return Padding(padding: const EdgeInsets.only(top: 6), child: Text(trMonths(labels[i]), style: style));
          },
        ),
      ),
    );
  }

  ({double top, double step}) _axis(double peak, {bool whole = true}) {
    if (peak <= 0) return (top: 1, step: 1);
    final raw = peak / 4;
    final magnitude = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final f = raw / magnitude;
    var step = (f <= 1 ? 1 : f <= 2 ? 2 : f <= 5 ? 5 : 10) * magnitude;
    if (whole && step < 1) step = 1;
    return (top: (peak / step - 1e-9).ceil() * step, step: step);
  }

  Widget _bars(BuildContext context, List<String> labels, List<double> values, {bool money = false}) {
    final p = DashPalette.of(context);
    final axis = _axis(values.fold<double>(0, math.max), whole: !money);
    return BarChart(
      BarChartData(
        maxY: axis.top,
        minY: 0,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: axis.step,
          getDrawingHorizontalLine: (_) => FlLine(color: p.line, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: _titles(context, labels, axis.step, money: money),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, _, rod, __) => BarTooltipItem(
              money ? formatInr(rod.toY) : rod.toY.toInt().toString(),
              const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < values.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: values[i],
                width: 18,
                color: i == values.length - 1 ? p.accent : p.accent.withValues(alpha: 0.45),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
              ),
            ]),
        ],
      ),
    );
  }

  Widget _lines(BuildContext context, GrowthModel g) {
    final p = DashPalette.of(context);
    final peak = [...g.newBuyers, ...g.newSellers].fold<int>(0, math.max).toDouble();
    final axis = _axis(peak);
    LineChartBarData series(List<int> values, Color color) => LineChartBarData(
          spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i].toDouble())],
          color: color,
          barWidth: 2.5,
          isCurved: false,
          dotData: FlDotData(
            getDotPainter: (spot, _, __, ___) =>
                FlDotCirclePainter(radius: 3, color: color, strokeWidth: 1.5, strokeColor: p.paper),
          ),
        );
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: axis.top,
        minX: 0,
        maxX: math.max(0, g.labels.length - 1).toDouble(),
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: axis.step,
          getDrawingHorizontalLine: (_) => FlLine(color: p.line, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: _titles(context, g.labels, axis.step),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${s.barIndex == 0 ? 'Buyers'.tr : 'Sellers'.tr} ${s.y.toInt()}',
                  const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
            ],
          ),
        ),
        lineBarsData: [series(g.newBuyers, DashPalette.buyer), series(g.newSellers, DashPalette.seller)],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 12, fontWeight: FontWeight.w600, color: DashPalette.of(context).ink,
                  fontFeatures: _tabular)),
        ],
      );
}

/// Platform activity (trades) and admin actions (approvals, tags) in one panel with two tabs.
class ActivityPanel extends StatefulWidget {
  const ActivityPanel({super.key, required this.activities, required this.adminActions});

  final List<ActivityModel> activities;
  final List<AdminActionModel> adminActions;

  @override
  State<ActivityPanel> createState() => _ActivityPanelState();
}

class _ActivityPanelState extends State<ActivityPanel> {
  int _tab = 0;

  static String _clean(String text) => text
      .replaceAll(RegExp(r'\.{2,}\s*•'), ' •')
      .replaceAll(RegExp(r'\.{2,}$'), '')
      .replaceAll('  ', ' ')
      .trim();

  static String _when(DateTime? at) {
    if (at == null) return '';
    final d = at;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.hour)}:${two(d.minute)} ${two(d.day)}/${two(d.month)}';
  }

  @override
  Widget build(BuildContext context) {
    final rows = _tab == 0
        ? [
            for (final a in widget.activities.take(6))
              (title: a.title.trim().tr, detail: trActivityDetail(_clean(a.description)), time: a.time),
          ]
        : [
            for (final a in widget.adminActions)
              (
                title: a.action.trim().tr,
                detail: [a.object, if (a.actor.isNotEmpty) 'by @name'.trParams({'name': a.actor})].where((s) => s.isNotEmpty).join(', '),
                time: _when(a.at),
              ),
          ];
    return DashPanel(
      title: 'Activity'.tr,
      child: Column(
        children: [
          DashSegments(
            labels: const ['Platform', 'Admin actions'],
            selected: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            DashEmpty(_tab == 0 ? 'No platform activity yet'.tr : 'No admin actions recorded yet'.tr,
                icon: Icons.history_rounded)
          else
            for (var i = 0; i < rows.length; i++) _ActivityRow(
              title: rows[i].title,
              detail: rows[i].detail,
              time: rows[i].time,
              last: i == rows.length - 1,
            ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.title, required this.detail, required this.time, required this.last});

  final String title;
  final String detail;
  final String time;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                const SizedBox(height: 16),
                Container(width: 9, height: 9, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle)),
                if (!last) Expanded(child: Container(width: 1.5, color: p.line)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title,
                            style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.ink)),
                      ),
                      if (time.isNotEmpty)
                        Text(time,
                            style: GoogleFonts.inter(fontSize: 11.5, color: p.muted, fontFeatures: _tabular)),
                    ],
                  ),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(detail,
                        style: GoogleFonts.inter(fontSize: 12.5, height: 1.4, color: p.muted)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Branch performance as a table: search, sort and show more.
class BranchPerformancePanel extends StatefulWidget {
  const BranchPerformancePanel({super.key, required this.branches, required this.onViewAll});

  final List<BranchPerformanceModel> branches;
  final VoidCallback onViewAll;

  @override
  State<BranchPerformancePanel> createState() => _BranchPerformancePanelState();
}

class _BranchPerformancePanelState extends State<BranchPerformancePanel> {
  static const _pageSize = 5;
  String _query = '';
  String _sort = 'gtv';
  int _shown = _pageSize;

  static Color statusColor(String status) {
    final s = status.toUpperCase();
    if (s.contains('CRITICAL')) return DashPalette.bad;
    if (s.contains('WATCHLIST')) return const Color(0xFFB45309);
    return DashPalette.good;
  }

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    final q = _query.trim().toLowerCase();
    final rows = widget.branches
        .where((b) => q.isEmpty || b.name.toLowerCase().contains(q) || b.admin.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => switch (_sort) {
            'name' => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            'contracts' => b.contracts.compareTo(a.contracts),
            _ => b.gtvMtd.compareTo(a.gtvMtd),
          });
    final visible = rows.take(_shown).toList();

    return DashPanel(
      title: 'Branch performance'.tr,
      trailing: DashLink('View all'.tr, onTap: widget.onViewAll),
      child: widget.branches.isEmpty
          ? DashEmpty('No branch figures yet'.tr, icon: Icons.storefront_outlined)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: TextField(
                          onChanged: (v) => setState(() {
                            _query = v;
                            _shown = _pageSize;
                          }),
                          style: GoogleFonts.inter(fontSize: 13.5, color: p.ink),
                          decoration: InputDecoration(
                            hintText: 'Search branch or admin'.tr,
                            hintStyle: GoogleFonts.inter(fontSize: 13, color: p.muted),
                            prefixIcon: Icon(Icons.search_rounded, size: 20, color: p.muted),
                            filled: true,
                            fillColor: p.wash,
                            contentPadding: EdgeInsets.zero,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.line)),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.line)),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: const BorderSide(color: AppTheme.secondaryOrange, width: 1.5)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: 'Sort branches'.tr,
                      initialValue: _sort,
                      onSelected: (v) => setState(() => _sort = v),
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'gtv', child: Text('Highest GTV'.tr)),
                        PopupMenuItem(value: 'contracts', child: Text('Most contracts'.tr)),
                        PopupMenuItem(value: 'name', child: Text('Name A to Z'.tr)),
                      ],
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: p.paper,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.line),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.swap_vert_rounded, size: 18, color: p.ink),
                          const SizedBox(width: 4),
                          Text('Sort'.tr, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: p.ink)),
                        ]),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (visible.isEmpty)
                  DashEmpty('No branch matches "@query"'.trParams({'query': _query}), icon: Icons.search_off_rounded)
                else
                  for (final b in visible)
                    Container(
                      decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line))),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(b.name,
                                    style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: p.ink)),
                                const SizedBox(height: 2),
                                Text(
                                  'Admin @admin, @contracts contracts, @sellers sellers, @buyers buyers'.trParams({
                                    'admin': b.admin.isEmpty ? '-' : b.admin,
                                    'contracts': '${b.contracts}',
                                    'sellers': '${b.sellers}',
                                    'buyers': '${b.buyers}',
                                  }),
                                  style: GoogleFonts.inter(fontSize: 12, color: p.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(formatInr(b.gtvMtd),
                                  style: GoogleFonts.inter(
                                      fontSize: 13.5, fontWeight: FontWeight.w700, color: p.ink,
                                      fontFeatures: _tabular)),
                              const SizedBox(height: 4),
                              StatusBadge(b.status, color: statusColor(b.status)),
                            ],
                          ),
                        ],
                      ),
                    ),
                if (rows.length > visible.length)
                  Center(
                    child: DashLink('Show @count more'.trParams({'count': '${math.min(_pageSize, rows.length - visible.length)}'}),
                        onTap: () => setState(() => _shown += _pageSize)),
                  ),
              ],
            ),
    );
  }
}

/// A status as a small pill (sentence case).
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.text, {super.key, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final label = text.trim().isEmpty
        ? '-'
        : text.trim().replaceAll('_', ' ').toLowerCase().replaceFirstMapped(RegExp(r'^\w'), (m) => m[0]!.toUpperCase());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(label.tr, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

/// The latest contracts: parties, commodity, quantity and payment status.
class RecentContractsPanel extends StatelessWidget {
  const RecentContractsPanel({super.key, required this.contracts, required this.onViewAll});

  final List<ContractModel> contracts;
  final VoidCallback onViewAll;

  static Color _paymentColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('overdue') || s.contains('fail')) return DashPalette.bad;
    if (s.contains('pending') || s.contains('partial')) return const Color(0xFFB45309);
    return DashPalette.good;
  }

  @override
  Widget build(BuildContext context) {
    final p = DashPalette.of(context);
    return DashPanel(
      title: 'Recent contracts'.tr,
      trailing: DashLink('View all'.tr, onTap: onViewAll),
      child: contracts.isEmpty
          ? DashEmpty('No contracts yet'.tr, icon: Icons.description_outlined)
          : Column(
              children: [
                for (final c in contracts.take(5))
                  Container(
                    decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line))),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('@seller to @buyer'.trParams({'seller': c.seller, 'buyer': c.buyer}),
                                  style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: p.ink)),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  if (c.commodity.trim().isNotEmpty) c.commodity,
                                  if (c.bagCount.trim().isNotEmpty) '@count bags'.trParams({'count': c.bagCount}),
                                  if (c.packingWeightKg.trim().isNotEmpty) '@weight kg'.trParams({'weight': c.packingWeightKg}),
                                  if (c.quantity.trim().isNotEmpty) trUnits(c.quantity),
                                ].join(', '),
                                style: GoogleFonts.inter(fontSize: 12, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        StatusBadge(c.paymentStatus, color: _paymentColor(c.paymentStatus)),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
