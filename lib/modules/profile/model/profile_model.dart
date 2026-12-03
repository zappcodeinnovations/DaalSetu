class ProfileModel {
  final int id;
  final String username;
  final String mobile;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final String panNumber;
  final String gstNumber;

  /// The user's company location (head office / registered company): pre-fills Loading To and the offer's
  /// loading location.
  final String companyLocation;
  final String? profileImage;
  final String gender;
  final String dob;
  final String panImage;
  final String gstImage;
  final String aadhaarImage;
  final String kycStatus;
  final bool hasPendingKycRequest;
  final String accountStatus;
  final bool isActive;

  /// Server permission data (same as the web): trading needs KYC approval, then an approved branch.
  final bool canPerformActions;
  final String actionBlockMessage;

  /// KYC approved but no branch yet (or the last request was rejected): ask for a branch code.
  final bool needsBranchCode;

  /// none / pending / rejected / approved, the requested branch, and the admin's rejection remark.
  final String branchStatus;
  final String branchCode;
  final String branchName;
  final String branchReviewNote;

  /// Why trading is still closed after KYC approval (null once the branch is approved).
  final String? branchMessage;

  /// KYC not approved: only Dashboard and My KYC stay open; business sections are locked.
  final bool kycLocked;

  /// Server `lock_reason`: 'kyc', 'company' (KYC approved, no company yet: only company registration
  /// opens) or null.
  final String? lockReason;

  /// Company approval: 'approved', 'pending' (the first company waits for Admin / Super Admin approval),
  /// 'rejected' or 'none', and what the company lock says (empty when nothing is locked by the company).
  final String companyStatus;
  final String companyLockMessage;

  ProfileModel({
    required this.id,
    required this.username,
    required this.mobile,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.panNumber,
    required this.gstNumber,
    this.companyLocation = '',
    required this.profileImage,
    required this.gender,
    required this.dob,
    required this.panImage,
    required this.gstImage,
    required this.aadhaarImage,
    required this.kycStatus,
    this.hasPendingKycRequest = false,
    required this.accountStatus,
    required this.isActive,
    this.canPerformActions = true,
    this.actionBlockMessage = '',
    this.needsBranchCode = false,
    this.branchStatus = 'none',
    this.branchCode = '',
    this.branchName = '',
    this.branchReviewNote = '',
    this.branchMessage,
    this.kycLocked = false,
    this.lockReason,
    this.companyStatus = 'none',
    this.companyLockMessage = '',
  });

  ProfileModel copyWith({
    int? id,
    String? username,
    String? mobile,
    String? email,
    String? firstName,
    String? lastName,
    String? role,
    String? panNumber,
    String? gstNumber,
    String? companyLocation,
    String? profileImage,
    String? gender,
    String? dob,
    String? panImage,
    String? gstImage,
    String? aadhaarImage,
    String? kycStatus,
    bool? hasPendingKycRequest,
    String? accountStatus,
    bool? isActive,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      username: username ?? this.username,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      panNumber: panNumber ?? this.panNumber,
      gstNumber: gstNumber ?? this.gstNumber,
      companyLocation: companyLocation ?? this.companyLocation,
      profileImage: profileImage ?? this.profileImage,
      gender: gender ?? this.gender,
      dob: dob ?? this.dob,
      panImage: panImage ?? this.panImage,
      gstImage: gstImage ?? this.gstImage,
      aadhaarImage: aadhaarImage ?? this.aadhaarImage,
      kycStatus: kycStatus ?? this.kycStatus,
      hasPendingKycRequest: hasPendingKycRequest ?? this.hasPendingKycRequest,
      accountStatus: accountStatus ?? this.accountStatus,
      isActive: isActive ?? this.isActive,
      canPerformActions: canPerformActions,
      actionBlockMessage: actionBlockMessage,
      needsBranchCode: needsBranchCode,
      branchStatus: branchStatus,
      branchCode: branchCode,
      branchName: branchName,
      branchReviewNote: branchReviewNote,
      branchMessage: branchMessage,
      kycLocked: kycLocked,
      lockReason: lockReason,
      companyStatus: companyStatus,
      companyLockMessage: companyLockMessage,
    );
  }

  bool get isKycApproved =>
      const ['approved', 'verified'].contains(kycStatus.trim().toLowerCase());

  bool get isKycAwaitingApproval =>
      !isKycApproved &&
      (kycStatus.trim().toLowerCase() == 'pending' || hasPendingKycRequest);

  bool get canRequestKycApproval =>
      kycStatus.trim().toLowerCase() == 'rejected' && !hasPendingKycRequest;

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = json;
    if (data.containsKey('body') && data['body'] is Map<String, dynamic>) {
      data = data['body'] as Map<String, dynamic>;
    }
    if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
      data = data['data'] as Map<String, dynamic>;
    }

    final idVal = data["id"];
    final int parsedId = idVal is int
        ? idVal
        : (idVal != null ? int.tryParse(idVal.toString()) ?? 0 : 0);

    String extractDoc(List<String> keys) {
      for (final key in keys) {
        final val = data[key];
        if (val != null &&
            val.toString().trim().isNotEmpty &&
            val.toString() != 'null') {
          return val.toString().trim();
        }
      }
      for (final parent in ['documents', 'kyc_documents', 'kyc', 'company']) {
        if (data[parent] is Map) {
          final sub = data[parent] as Map;
          for (final key in keys) {
            final val = sub[key];
            if (val != null &&
                val.toString().trim().isNotEmpty &&
                val.toString() != 'null') {
              return val.toString().trim();
            }
          }
        }
      }
      return "";
    }

    final branch = data['branch_membership'] is Map
        ? Map<String, dynamic>.from(data['branch_membership'] as Map)
        : const <String, dynamic>{};

    final rawDob = data["dob"] ?? data["date_of_birth"];
    final String parsedDob = (rawDob == null || rawDob.toString() == 'null')
        ? ""
        : rawDob.toString().trim();

    final rawEmail = data["email"] ?? data["user_email"];
    final String parsedEmail =
        (rawEmail == null || rawEmail.toString() == 'null')
        ? ""
        : rawEmail.toString().trim();

    final rawMobile =
        data["mobile"] ??
        data["phone"] ??
        data["phone_number"] ??
        data["username"];
    final String parsedMobile =
        (rawMobile == null || rawMobile.toString() == 'null')
        ? ""
        : rawMobile.toString().trim();

    return ProfileModel(
      id: parsedId,
      username: data["username"]?.toString() ?? "",
      mobile: parsedMobile,
      email: parsedEmail,
      firstName: data["first_name"]?.toString() ?? "",
      lastName: data["last_name"]?.toString() ?? "",
      role: data["role"]?.toString() ?? "",
      panNumber: data["pan_number"]?.toString() ?? "",
      gstNumber: data["gst_number"]?.toString() ?? "",
      companyLocation: data['company_location']?.toString() ?? '',
      profileImage: data["profile_image"]?.toString(),
      gender: data["gender"]?.toString() ?? "",
      dob: parsedDob,
      panImage: extractDoc([
        "pan_card_upload",
        "pan_image",
        "pan_card",
        "pan_document",
        "pan_card_image",
        "pan_file",
        "pan_url",
      ]),
      gstImage: extractDoc([
        "gst_certificate_upload",
        "gst_image",
        "gst_certificate",
        "gst_document",
        "gst_certificate_image",
        "gst_file",
        "gst_url",
      ]),
      aadhaarImage: extractDoc([
        "adhar_front_upload",
        "adharcard_image",
        "aadhaar_image",
        "aadhaar_front_image",
        "aadhaar_card",
        "aadhar_image",
        "aadhaar_document",
        "aadhaar_file",
        "aadhaar_url",
      ]),
      kycStatus: data["kyc_status"] ?? "",
      hasPendingKycRequest: data['has_pending_kyc_request'] == true,
      accountStatus: data["account_status"] ?? "",
      isActive: data["is_active"] ?? false,
      canPerformActions: data['can_perform_actions'] != false,
      actionBlockMessage: (data['action_block_message'] ?? '').toString(),
      needsBranchCode: data['needs_branch_code'] == true,
      branchStatus: (branch['status'] ?? 'none').toString(),
      branchCode: (branch['branch_code'] ?? '').toString(),
      branchName: (branch['branch_name'] ?? '').toString(),
      branchReviewNote: (branch['review_note'] ?? '').toString(),
      kycLocked: data['kyc_locked'] == true,
      lockReason: (data['lock_reason'] ?? '').toString().trim().isEmpty ? null : data['lock_reason'].toString(),
      companyStatus: (data['company_status'] ?? 'none').toString(),
      companyLockMessage: (data['company_lock_message'] ?? '').toString(),
      branchMessage: (data['branch_message'] ?? '').toString().trim().isEmpty
          ? null
          : data['branch_message'].toString(),
    );
  }
}
