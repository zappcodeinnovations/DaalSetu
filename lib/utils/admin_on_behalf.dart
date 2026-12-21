import 'package:get/get.dart';

const _counterActions = {'negotiation_message', 'offer_revised'};

/// "Seller" / "Buyer" for a row an Admin wrote for that party, else ''.
String _actedFor(Map<dynamic, dynamic> row) {
  final party = (row['on_behalf_of'] ?? '').toString().trim().toLowerCase();
  if (party.isEmpty || party == 'null') return '';
  return '${party[0].toUpperCase()}${party.substring(1)}';
}

/// "Admin on behalf of Buyer" for a counter offer an Admin sent for a party, else ''.
String adminCounterLabel(Map<dynamic, dynamic> row) {
  final party = _actedFor(row);
  if (party.isEmpty || !_counterActions.contains(row['action'])) return '';
  return 'Admin on behalf of @party'.trParams({'party': party.tr});
}

/// "Accepted by Admin on behalf of Seller" for an answer an Admin gave for a party, else ''.
/// Some responses carry the raw row, so the app words it itself, as the web does.
String adminOnBehalfTitle(Map<dynamic, dynamic> row) {
  final party = _actedFor(row);
  if (party.isEmpty || _counterActions.contains(row['action'])) return '';
  final decision = (row['decision'] ?? '').toString().toLowerCase();
  final status = (row['to_status'] ?? '').toString().toLowerCase();
  final rejected = decision.startsWith('reject') || status == 'rejected' || status == 'cancelled';
  return (rejected ? 'Rejected by Admin on behalf of @party' : 'Accepted by Admin on behalf of @party').trParams({'party': party.tr});
}
