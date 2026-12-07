/// "Accepted by Admin on behalf of Seller" for a negotiation history row an Admin wrote for a
/// party, else ''. Some responses carry the raw row, so the app words it itself, as the web does.
String adminOnBehalfTitle(Map<dynamic, dynamic> row) {
  final party = (row['on_behalf_of'] ?? '').toString().trim().toLowerCase();
  if (party.isEmpty || party == 'null') return '';
  final decision = (row['decision'] ?? '').toString().toLowerCase();
  final status = (row['to_status'] ?? '').toString().toLowerCase();
  final rejected = decision.startsWith('reject') || status == 'rejected' || status == 'cancelled';
  return '${rejected ? 'Rejected' : 'Accepted'} by Admin on behalf of '
      '${party[0].toUpperCase()}${party.substring(1)}';
}
