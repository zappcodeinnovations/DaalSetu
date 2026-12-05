import 'package:daalsetu/modules/admin_catalog/config/admin_module_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('User KYCs: Approve and Reject are offered only for a submitted (Pending) KYC, like the web review page', () {
    final actions = AdminModules.byKey('kyc').customActions;
    expect(actions.map((a) => a.title), containsAll(['Approve', 'Reject']));
    for (final status in ['pending', 'approved', 'rejected', 'resubmission_required', 'incomplete']) {
      for (final action in actions) {
        final visible = action.isVisible?.call({'id': 1, 'kyc_status': status}) ?? true;
        expect(visible, status == 'pending', reason: '${action.title} for $status');
      }
    }
  });
}
