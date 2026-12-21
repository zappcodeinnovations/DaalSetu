import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/theme/app_theme.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';

/// Whom the Admin's proposal may be sent as: '' (as the Admin, both parties answer), 'seller', 'buyer'.
List<String> sendAsOptions(Map<String, dynamic> thread) => [
      if (thread['can_send_admin_proposal'] == true) '',
      if (thread['can_admin_counter_for_seller'] == true) 'seller',
      if (thread['can_admin_counter_for_buyer'] == true) 'buyer',
    ];

/// The answers an Admin may give for the Buyer, and for either party on a pending Admin proposal.
/// The Seller's own Accept / Reject stays with the page's action buttons.
class OnBehalfActions extends StatelessWidget {
  final Map<String, dynamic> thread;
  final void Function(String party, bool accept, bool adminProposal) onAnswer;

  const OnBehalfActions({super.key, required this.thread, required this.onAnswer});

  @override
  Widget build(BuildContext context) {
    final pendingProposal = thread['pending_admin_proposal'] == true;
    final blocks = <Widget>[
      if (thread['can_admin_accept_for_buyer'] == true || thread['can_admin_reject_for_buyer'] == true)
        _block(
          'Buyer Action (on behalf)'.tr,
          'buyer',
          accept: thread['can_admin_accept_for_buyer'] == true,
          reject: thread['can_admin_reject_for_buyer'] == true,
          adminProposal: false,
        ),
      for (final party in const ['seller', 'buyer'])
        if (pendingProposal && thread['can_admin_answer_proposal_for_$party'] == true)
          _block(
            'Admin Proposal: answer for @who'.trParams({'who': (party == 'seller' ? 'Seller' : 'Buyer').tr}),
            party,
            accept: true,
            reject: true,
            adminProposal: true,
          ),
    ];
    if (blocks.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: blocks);
  }

  Widget _block(
    String title,
    String party, {
    required bool accept,
    required bool reject,
    required bool adminProposal,
  }) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 10),
          Row(
            children: [
              if (accept)
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.successGreen, shape: shape),
                    onPressed: () => onAnswer(party, true, adminProposal),
                    child: Text('Accept'.tr, style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              if (accept && reject) const SizedBox(width: 12),
              if (reject)
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.errorRed,
                      side: const BorderSide(color: AppTheme.errorRed, width: 1.5),
                      shape: shape,
                    ),
                    onPressed: () => onAnswer(party, false, adminProposal),
                    child: Text('Reject'.tr, style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Confirms an answer given for a party. Returns the reason typed ('' for none), or null when cancelled.
Future<String?> askOnBehalfReason(
  BuildContext context, {
  required String party,
  required bool accept,
}) {
  final controller = TextEditingController();
  final who = party == 'seller' ? 'Seller' : 'Buyer';
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text((accept ? 'Accept on behalf of @who' : 'Reject on behalf of @who').trParams({'who': who.tr})),
      content: TextField(
        controller: controller,
        maxLength: 500,
        maxLines: 2,
        minLines: 1,
        decoration: InputDecoration(labelText: 'Reason (optional)'.tr, counterText: ''),
      ),
      actions: [
        DialogActionPair(
          cancel: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel'.tr)),
          primary: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: accept ? AppTheme.successGreen : AppTheme.errorRed,
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(accept ? 'Accept'.tr : 'Reject'.tr),
          ),
        ),
      ],
    ),
  );
}
