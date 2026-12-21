import 'package:get/get.dart';

/// The KYC payload of /api/kyc/me/ (and the `kyc` part of the admin details): status, registration
/// details, the current submission with its documents, the admin's remarks, the popup and the history.
class KycDocument {
  KycDocument({
    required this.field,
    required this.label,
    required this.required,
    required this.uploaded,
    required this.url,
    required this.isPdf,
  });

  final String field;
  final String label;
  final bool required;
  final bool uploaded;
  final String url;
  final bool isPdf;

  factory KycDocument.fromJson(Map<String, dynamic> json) => KycDocument(
        field: '${json['field'] ?? ''}',
        label: '${json['label'] ?? ''}',
        required: json['required'] == true,
        uploaded: json['uploaded'] == true,
        url: '${json['url'] ?? ''}',
        isPdf: json['is_pdf'] == true,
      );
}

class KycSubmission {
  KycSubmission({
    required this.id,
    required this.version,
    required this.status,
    required this.statusLabel,
    required this.panNumber,
    required this.panNumberMasked,
    required this.documents,
    required this.adminRemarks,
    required this.correctionLabels,
    this.submittedAt,
    this.reviewedAt,
    this.reviewedBy = '',
  });

  final int id;
  final int version;
  final String status;
  final String statusLabel;
  final String panNumber;
  final String panNumberMasked;
  final List<KycDocument> documents;
  final String adminRemarks;
  final List<String> correctionLabels;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final String reviewedBy;

  KycDocument? document(String field) {
    for (final doc in documents) {
      if (doc.field == field) return doc;
    }
    return null;
  }

  factory KycSubmission.fromJson(Map<String, dynamic> json) => KycSubmission(
        id: (json['id'] as num?)?.toInt() ?? 0,
        version: (json['version'] as num?)?.toInt() ?? 1,
        status: '${json['status'] ?? ''}',
        statusLabel: '${json['status_label'] ?? ''}',
        panNumber: '${json['pan_number'] ?? ''}',
        panNumberMasked: '${json['pan_number_masked'] ?? ''}',
        documents: [
          for (final item in (json['documents'] as List? ?? const []))
            if (item is Map) KycDocument.fromJson(Map<String, dynamic>.from(item)),
        ],
        adminRemarks: '${json['admin_remarks'] ?? ''}',
        correctionLabels: [for (final item in (json['correction_labels'] as List? ?? const [])) '$item'],
        submittedAt: DateTime.tryParse('${json['submitted_at'] ?? ''}')?.toLocal(),
        reviewedAt: DateTime.tryParse('${json['reviewed_at'] ?? ''}')?.toLocal(),
        reviewedBy: '${json['reviewed_by'] ?? ''}',
      );
}

class KycPopup {
  KycPopup({
    required this.type,
    required this.title,
    required this.badge,
    required this.tone,
    required this.message,
    required this.button,
    required this.target,
    required this.remarks,
  });

  final String type;
  final String title;
  final String badge;
  final String tone;
  final String message;
  final String button;

  /// 'kyc', 'company' or 'dashboard'.
  final String target;
  final String remarks;

  factory KycPopup.fromJson(Map<String, dynamic> json) => KycPopup(
        type: '${json['type'] ?? ''}',
        title: '${json['title'] ?? ''}',
        badge: '${json['badge'] ?? ''}',
        tone: '${json['tone'] ?? ''}',
        message: '${json['message'] ?? ''}',
        button: '${json['button'] ?? 'OK'}',
        target: '${json['target'] ?? ''}',
        remarks: '${json['remarks'] ?? ''}',
      );
}

class KycHistoryEntry {
  KycHistoryEntry({
    required this.actionLabel,
    required this.toStatusLabel,
    required this.remarks,
    required this.actor,
    required this.correctionLabels,
    this.version,
    this.createdAt,
  });

  final String actionLabel;
  final String toStatusLabel;
  final String remarks;
  final String actor;
  final List<String> correctionLabels;
  final int? version;
  final DateTime? createdAt;

  factory KycHistoryEntry.fromJson(Map<String, dynamic> json) => KycHistoryEntry(
        actionLabel: '${json['action_label'] ?? ''}',
        toStatusLabel: '${json['to_status_label'] ?? ''}',
        remarks: '${json['remarks'] ?? ''}',
        actor: '${json['actor'] ?? ''}',
        correctionLabels: [for (final item in (json['correction_labels'] as List? ?? const [])) '$item'],
        version: (json['version'] as num?)?.toInt(),
        createdAt: DateTime.tryParse('${json['created_at'] ?? ''}')?.toLocal(),
      );
}

class MyKycModel {
  MyKycModel({
    required this.status,
    required this.statusLabel,
    required this.isSubject,
    required this.canSubmit,
    required this.companyUnlocked,
    this.companyRegistered = false,
    required this.companyLockMessage,
    required this.adminRemarks,
    required this.correctionFields,
    required this.correctionLabels,
    required this.registration,
    required this.history,
    required this.previousSubmissions,
    required this.correctionChoices,
    this.submission,
    this.popup,
    this.profilePanNumber = '',
  });

  /// The PAN saved on the profile: the form starts from it until one is submitted.
  final String profilePanNumber;

  final String status;
  final String statusLabel;
  final bool isSubject;
  final bool canSubmit;
  final bool companyUnlocked;

  /// A company is already registered: the "KYC approved, register your company" note is not shown any more.
  final bool companyRegistered;
  final String companyLockMessage;
  final String adminRemarks;
  final List<String> correctionFields;
  final List<String> correctionLabels;
  final Map<String, dynamic> registration;
  final KycSubmission? submission;
  final KycPopup? popup;
  final List<KycHistoryEntry> history;
  final List<KycSubmission> previousSubmissions;

  /// {field: label} an admin can ask to correct.
  final Map<String, String> correctionChoices;

  static const documentFields = ['pan_document', 'aadhaar_document', 'gst_document'];
  static const documentLabels = {
    'pan_document': 'PAN Card Image',
    'aadhaar_document': 'Aadhaar Card Image',
    'gst_document': 'GST Certificate Image',
  };

  static final RegExp panPattern = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');

  static String? panError(String value) {
    final pan = value.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (pan.isEmpty) return 'PAN number is required.'.tr;
    if (!panPattern.hasMatch(pan)) return 'Enter a valid PAN number (e.g. ABCDE1234F).'.tr;
    return null;
  }

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';

  String get registrationText => '${registration['full_name'] ?? ''}';

  factory MyKycModel.fromJson(Map<String, dynamic> json) {
    final submission = json['submission'];
    final popup = json['popup'];
    final registration = json['registration'];
    return MyKycModel(
      status: '${json['status'] ?? 'incomplete'}',
      statusLabel: '${json['status_label'] ?? 'Incomplete'}',
      isSubject: json['is_subject'] != false,
      canSubmit: json['can_submit'] == true,
      companyUnlocked: json['company_unlocked'] == true,
      companyRegistered: json['company_registered'] == true,
      companyLockMessage: '${json['company_lock_message'] ?? ''}',
      adminRemarks: '${json['admin_remarks'] ?? ''}',
      correctionFields: [for (final item in (json['correction_fields'] as List? ?? const [])) '$item'],
      correctionLabels: [for (final item in (json['correction_labels'] as List? ?? const [])) '$item'],
      registration: registration is Map ? Map<String, dynamic>.from(registration) : const {},
      submission: submission is Map ? KycSubmission.fromJson(Map<String, dynamic>.from(submission)) : null,
      popup: popup is Map ? KycPopup.fromJson(Map<String, dynamic>.from(popup)) : null,
      profilePanNumber: '${json['profile_pan_number'] ?? ''}',
      history: [
        for (final item in (json['history'] as List? ?? const []))
          if (item is Map) KycHistoryEntry.fromJson(Map<String, dynamic>.from(item)),
      ],
      previousSubmissions: [
        for (final item in (json['previous_submissions'] as List? ?? const []))
          if (item is Map) KycSubmission.fromJson(Map<String, dynamic>.from(item)),
      ],
      correctionChoices: {
        for (final item in (json['correction_choices'] as List? ?? const []))
          if (item is Map) '${item['field']}': '${item['label']}',
      },
    );
  }
}
