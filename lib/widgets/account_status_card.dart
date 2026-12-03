import 'package:daalsetu/modules/kyc/model/my_kyc_model.dart';
import 'package:daalsetu/modules/profile/controller/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'branch_join_gate.dart';
import 'kyc_status_gate.dart';

/// The account's one status message, shown inside the buyer / seller / transporter dashboards under the
/// header: KYC (incomplete / pending / rejected) first, then company registration, then branch / trading.
/// Nothing when there is nothing to do.
class AccountStatusCard extends StatelessWidget {
  const AccountStatusCard({super.key, this.padding = const EdgeInsets.only(bottom: 12)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MyKycModel?>(
      valueListenable: KycStatusGate.dashboardKyc,
      builder: (context, kyc, _) {
        if (kyc != null) {
          return Padding(
            padding: padding,
            child: KycMessageCard(kyc: kyc, onOpen: KycStatusGate.openKycFromCard, margin: EdgeInsets.zero),
          );
        }
        if (!Get.isRegistered<ProfileController>()) return const SizedBox.shrink();
        return Obx(() {
          final user = Get.find<ProfileController>().profile.value;
          if (user?.lockReason == 'company') {
            // Submitted: the company waits for Admin / Super Admin approval (or was rejected) - say so.
            final submitted = user!.companyStatus == 'pending' || user.companyStatus == 'rejected';
            return Padding(
              padding: padding,
              child: submitted && user.companyLockMessage.trim().isNotEmpty
                  ? CompanyMessageCard(
                      onOpen: KycStatusGate.openCompanyFromCard,
                      margin: EdgeInsets.zero,
                      message: user.companyLockMessage,
                      buttonLabel: 'View',
                    )
                  : CompanyMessageCard(onOpen: KycStatusGate.openCompanyFromCard, margin: EdgeInsets.zero),
            );
          }
          final message = BranchJoinGate.messageFor(user);
          if (user == null || message == null) return const SizedBox.shrink();
          return Padding(padding: padding, child: BranchMessageCard(user: user, message: message));
        });
      },
    );
  }
}
