import 'package:flutter/material.dart' show DateTimeRange, DateUtils, immutable;

import 'app_date.dart';
import 'dashboard_filter.dart';

/// What the Delivery Challans lists are filtered by. Empty values mean "no filter".
@immutable
class ChallanFilter {
  const ChallanFilter({
    this.search = '',
    this.status = '',
    this.company = '',
    this.period = '',
    this.range,
  });

  final String search;
  final String status;
  final String company;

  /// '' (any date), 'today', 'this_week', 'this_month' or 'custom' with [range].
  final String period;
  final DateTimeRange? range;

  static const statuses = <String, String>{
    '': 'All Statuses',
    'draft': 'Draft',
    'dispatched': 'Dispatched',
    'delivered': 'Delivered',
    'cancelled': 'Cancelled',
  };

  ChallanFilter copyWith({String? search, String? status, String? company}) => ChallanFilter(
    search: search ?? this.search,
    status: status ?? this.status,
    company: company ?? this.company,
    period: period,
    range: range,
  );

  ChallanFilter withPeriod(String period, [DateTimeRange? range]) =>
      ChallanFilter(search: search, status: status, company: company, period: period, range: range);

  /// First and last day of the picked period; (null, null) for any date.
  (DateTime?, DateTime?) get days => period == 'custom'
      ? (range?.start, range?.end)
      : DashboardFilterValue(period: period).toRange();

  bool get isActive => this != const ChallanFilter();

  /// Query parameters for the buyer / seller challan APIs.
  Map<String, String> get query {
    final (from, to) = days;
    return {
      if (search.isNotEmpty) 'search': search,
      if (status.isNotEmpty) 'status': status,
      if (company.isNotEmpty) 'company': company,
      if (from != null) 'date_from': AppDate.apiDate(from),
      if (to != null) 'date_to': AppDate.apiDate(to),
    };
  }

  /// For a list filtered on the phone: is a challan created at [created] inside the picked days?
  bool matchesDate(String? created) {
    final (from, to) = days;
    if (from == null && to == null) return true;
    final parsed = DateTime.tryParse(created ?? '')?.toLocal();
    if (parsed == null) return false;
    final day = DateUtils.dateOnly(parsed);
    return (from == null || !day.isBefore(DateUtils.dateOnly(from))) &&
        (to == null || !day.isAfter(DateUtils.dateOnly(to)));
  }

  @override
  bool operator ==(Object other) =>
      other is ChallanFilter &&
      other.search == search &&
      other.status == status &&
      other.company == company &&
      other.period == period &&
      other.range == range;

  @override
  int get hashCode => Object.hash(search, status, company, period, range);
}
