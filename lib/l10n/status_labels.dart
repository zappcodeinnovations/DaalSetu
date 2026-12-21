import 'package:daalsetu/l10n/server_text.dart';
import 'package:get/get.dart';

/// Backend status codes (lowercase, `_` separated) and the English word shown
/// for each. The English word is the translation key.
const Map<String, String> kStatusLabels = {
  'pending': 'Pending',
  'approved': 'Approved',
  'rejected': 'Rejected',
  'active': 'Active',
  'inactive': 'Inactive',
  'suspended': 'Suspended',
  'draft': 'Draft',
  'issued': 'Issued',
  'dispatched': 'Dispatched',
  'in_transit': 'In Transit',
  'delivered': 'Delivered',
  'completed': 'Completed',
  'cancelled': 'Cancelled',
  'open': 'Open',
  'closed': 'Closed',
  'expired': 'Expired',
  'accepted': 'Accepted',
  'countered': 'Countered',
  'partial': 'Partial',
  'verified': 'Verified',
  'unverified': 'Unverified',
};

/// The status word in the current language. Use it only for display: keep the
/// raw code for comparisons, colours and API calls. Unknown codes come back
/// unchanged, so a new backend status still shows.
String trStatus(String? raw) {
  if (raw == null) return '';
  final code = raw.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
  final label = kStatusLabels[code];
  return label == null ? trServer(raw) : label.tr;
}
