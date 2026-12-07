import 'package:daalsetu/modules/kyc/model/my_kyc_model.dart';
import 'package:flutter/material.dart';

/// What an Admin can ask a user to correct (the server's list).
const Map<String, String> kycCorrectionChoices = {'pan_number': 'PAN Number', ...MyKycModel.documentLabels};

typedef KycResubmission = ({String remarks, List<String> fields});

/// The "Request Resubmission" form, opened from the KYC card and from the KYC details.
/// Returns null when it is cancelled.
Future<KycResubmission?> askKycResubmission(BuildContext context, Map<String, String> choices) async {
  final selected = <String>{};
  var remarks = '';
  String? error;
  return showDialog<KycResubmission>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        key: const Key('kyc-resubmission-dialog'),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        title: const Text('Request Resubmission'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('What needs correction?', style: TextStyle(fontWeight: FontWeight.w600)),
                for (final entry in choices.entries)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: selected.contains(entry.key),
                    title: Text(entry.value),
                    onChanged: (on) =>
                        setDialogState(() => on == true ? selected.add(entry.key) : selected.remove(entry.key)),
                  ),
                const SizedBox(height: 8),
                TextField(
                  maxLines: 3,
                  onChanged: (value) => remarks = value,
                  decoration: InputDecoration(
                    labelText: 'Remarks for the user *',
                    alignLabelWithHint: true,
                    errorText: error,
                    errorMaxLines: 2,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          // One row: the primary action first, Cancel second (the app-wide dialog order).
          Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () {
                    if (selected.isEmpty) {
                      setDialogState(() => error = 'Choose what needs correction.');
                    } else if (remarks.trim().isEmpty) {
                      setDialogState(() => error = 'Enter the remarks for the user.');
                    } else {
                      Navigator.pop(dialogContext, (remarks: remarks.trim(), fields: selected.toList()));
                    }
                  },
                  child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Request Resubmission', maxLines: 1)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Cancel', maxLines: 1)),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
