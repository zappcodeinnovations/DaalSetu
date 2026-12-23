import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../theme/glass_widgets.dart';
import '../../../../utils/money_format.dart';
import '../../../../widgets/chart_tooltips.dart';
import '../model/seller_dashboard_model.dart';

/// The web seller dashboard's other analytics cards: Earnings & Deals Trend, Top Categories (Value)
/// and Transport Status.

Widget _cardTitle(BuildContext context, String title) => Text(
      title.tr,
      style: GoogleFonts.poppins(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).textTheme.bodyLarge?.color,
      ),
    );

Widget _noData(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Text(
          'No data for this period'.tr,
          style: GoogleFonts.inter(fontSize: 11, color: Theme.of(context).textTheme.bodyMedium?.color),
        ),
      ),
    );

class SellerTrendCard extends StatefulWidget {
  final Map<String, SellerTrendRange> trend;
  const SellerTrendCard({super.key, required this.trend});

  static const ranges = ['7D', '1M', '3M', '1Y'];

  @override
  State<SellerTrendCard> createState() => _SellerTrendCardState();
}

class _SellerTrendCardState extends State<SellerTrendCard> {
  String _range = '7D';

  @override
  Widget build(BuildContext context) {
    final data = widget.trend[_range];
    final hasData = data != null &&
        (data.earningsLakhs.any((v) => v > 0) || data.deals.any((v) => v > 0));
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(context, 'Earnings & Deals Trend'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final range in SellerTrendCard.ranges)
                ChoiceChip(
                  key: Key('seller-trend-$range'),
                  label: Text(range),
                  selected: _range == range,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _range = range),
                ),
            ],
          ),
          if (!hasData)
            _noData(context)
          else ...[
            const SizedBox(height: 10),
            _bars(context, 'Earnings (₹ Lakhs)'.tr, data.labels, data.earningsLakhs,
                Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            _bars(context, 'Deals Closed'.tr, data.labels, data.deals,
                Theme.of(context).colorScheme.secondary),
          ],
        ],
      ),
    );
  }

  Widget _bars(BuildContext context, String title, List<String> labels, List<double> values, Color color) {
    final count = labels.length < values.length ? labels.length : values.length;
    var maxY = 0.0;
    for (var i = 0; i < count; i++) {
      if (values[i] > maxY) maxY = values[i];
    }
    if (maxY == 0) maxY = 1;
    final small = GoogleFonts.inter(fontSize: 8, color: Theme.of(context).textTheme.bodyMedium?.color);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        SizedBox(
          height: 110,
          child: BarChart(
            BarChartData(
              barTouchData: cleanNumberBarTouch(),
              maxY: maxY * 1.2,
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 14,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= count || values[i] == 0) return const SizedBox.shrink();
                      return Text(chartValueLabel(values[i]), style: small);
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 16,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= count) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(labels[i], style: small),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < count; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: values[i],
                        width: 8,
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Named values as labelled bars, each filled in proportion to the largest.
class SellerBarListCard extends StatelessWidget {
  final String title;
  final List<({String label, double value, String text})> rows;
  const SellerBarListCard({super.key, required this.title, required this.rows});

  factory SellerBarListCard.brands(List<SellerBrandGtv> brands) => SellerBarListCard(
        title: 'Top Categories (Value)',
        rows: [for (final b in brands) (label: b.name, value: b.gtv, text: formatInr(b.gtv))],
      );

  factory SellerBarListCard.transport(Map<String, int> status) => SellerBarListCard(
        title: 'Transport Status',
        rows: [for (final e in status.entries) (label: e.key, value: e.value.toDouble(), text: '${e.value}')],
      );

  @override
  Widget build(BuildContext context) {
    var max = 0.0;
    for (final row in rows) {
      if (row.value > max) max = row.value;
    }
    final theme = Theme.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(context, title),
          if (max == 0)
            _noData(context)
          else
            for (final row in rows) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: Text(row.label.tr, style: GoogleFonts.inter(fontSize: 11))),
                  Text(row.text, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: row.value / max,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
                color: theme.colorScheme.primary,
                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
              ),
            ],
        ],
      ),
    );
  }
}
