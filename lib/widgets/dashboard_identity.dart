import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../modules/profile/controller/profile_controller.dart';

/// The signed-in user's approved branch from the profile; empty until it is loaded or approved.
/// Reads the profile reactively, so call it inside an Obx.
({String name, String code}) approvedBranch() {
  final profile = Get.isRegistered<ProfileController>()
      ? Get.find<ProfileController>().profile.value
      : null;
  if (profile == null || profile.branchStatus != 'approved') {
    return (name: '', code: '');
  }
  return (name: profile.branchName.trim(), code: profile.branchCode.trim());
}

/// "Pune • Code: PUN01"; empty when neither is known.
String branchLine(String name, String code) => [
  if (name.isNotEmpty) name,
  if (code.isNotEmpty) '${'Code'.tr}: $code',
].join(' • ');

/// "Hello, name" with the branch name and code, for the orange dashboard header.
class DashboardIdentity extends StatelessWidget {
  const DashboardIdentity({super.key, required this.name, required this.details});

  final String name;
  final String details;

  @override
  Widget build(BuildContext context) {
    // A fixed height: a long name or a large system font shrinks the text instead of overflowing the header.
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: SizedBox(
        height: 54,
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${'Hello'.tr}, $name 👋',
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              Text(
                details,
                style: GoogleFonts.inter(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.92)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
