import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/modules/buyer/offers/view/buyer_offer_details_view.dart';
import 'package:daalsetu/modules/admin_catalog/view/assign_vehicle_dialog.dart';
import 'package:daalsetu/modules/admin_catalog/view/assign_driver_dialog.dart';
import 'package:daalsetu/modules/admin_catalog/view/offer_interests_dialog.dart';
import 'package:daalsetu/modules/admin_catalog/view/transport_bids_sheet.dart';
import 'package:daalsetu/modules/admin_catalog/view/admin_sub_admin_permissions_screen.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_detail_config.dart';
import 'package:daalsetu/modules/admin_catalog/config/admin_actions.dart';
import 'package:daalsetu/modules/admin_catalog/model/admin_record.dart';
import 'package:daalsetu/network/api_client.dart';
import '../view/tag_users_sheet.dart';

enum AdminRequestMethod { post, patch }

class AdminCustomAction {
  const AdminCustomAction({
    required this.title,
    required this.icon,
    required this.onPressed,
    this.isVisible,
  });

  final String title;
  final IconData icon;
  final Future<bool> Function(BuildContext context, Map<String, dynamic> record)
  onPressed;
  final bool Function(Map<String, dynamic> record)? isVisible;
}

class AdminFieldConfig {
  const AdminFieldConfig(
    this.key,
    this.label, {
    this.required = false,
    this.numeric = false,
    this.multiline = false,
    this.options = const [],
    this.defaultValue,
    this.hiddenValue,
    this.isDate = false,
    this.optionLabels = const {},
    this.optionsLoader,
    this.multiSelect = false,
    this.isFile = false,
    this.initialValue,
    this.createOnly = false,
    this.singleSelectAsList = false,
    this.sendAsBoolean = false,
    this.requiredOnEdit = true,
    this.derivedFrom,
    this.derivedKey,
    this.defaultLoader,
    this.readOnly = false,
    this.dependsOn,
    this.dependentOptionsLoader,
    this.sendEmptyAsNull = false,
    this.createLabel,
    this.createOption,
  });

  final String key;
  final bool readOnly;

  /// Choices that depend on another field's value (e.g. a transporter's own drivers). The loader gets that
  /// field's current value and the id of the record being edited (null for a new one); picking a new parent
  /// value clears this field and reloads its choices.
  final String? dependsOn;
  final Future<List<AdminOption>> Function(String parentValue, String? recordId)? dependentOptionsLoader;

  /// An empty choice is sent as null (so the server clears it) instead of being left out.
  final bool sendEmptyAsNull;

  /// A "Create ..." link under the picker that makes a new choice without leaving the form (e.g. a driver
  /// for the chosen transporter). It gets the value of the field this one depends on and returns the new
  /// choice, or null when cancelled; the choices then reload and the new one is picked.
  final String? createLabel;
  final Future<AdminOption?> Function(BuildContext context, String parentValue)? createOption;

  /// A read-only field filled from the option chosen in the field [derivedFrom] (its [AdminOption.extras]
  /// entry [derivedKey]); never sent to the server.
  final String? derivedFrom;
  final String? derivedKey;

  /// A default read from the server when a NEW record is started (e.g. the user's own branch code); it only
  /// fills the field if the user has not typed anything yet.
  final Future<String?> Function()? defaultLoader;

  /// False when the field may stay empty on edit (the server keeps its value),
  /// e.g. a branch's admin when only the status changes.
  final bool requiredOnEdit;
  final String label;
  final bool required;
  final bool numeric;
  final bool multiline;
  final bool isDate;
  final List<String> options;
  final String? defaultValue;
  final Object? hiddenValue;

  /// Readable labels for [options] (value -> label).
  final Map<String, String> optionLabels;

  /// Loads dropdown choices from the server instead of [options].
  final Future<List<AdminOption>> Function()? optionsLoader;

  /// Sends a list of ids (e.g. category_ids) instead of one value.
  final bool multiSelect;

  /// A picked image/file; the form is then sent as multipart/form-data.
  final bool isFile;

  /// Value to show when editing, for fields the record nests (e.g. transporter.id).
  final Object? Function(Map<String, dynamic> record)? initialValue;

  /// Shown and sent only when creating (e.g. password).
  final bool createOnly;

  /// Renders one dropdown but sends the selected id inside a one-item list.
  final bool singleSelectAsList;

  /// Converts the dropdown values `true` / `false` to JSON booleans.
  final bool sendAsBoolean;
}

class AdminModuleConfig {
  const AdminModuleConfig({
    required this.key,
    required this.title,
    required this.icon,
    required this.listEndpoint,
    required this.titleKeys,
    this.subtitleKeys = const [],
    this.searchParameter = 'search',
    this.filterParameter,
    this.filterOptions = const [],
    this.staticQuery = const {},
    this.detailEndpoint,
    this.createEndpoint,
    this.updateEndpoint,
    this.deleteEndpoint,
    this.updateMethod = AdminRequestMethod.patch,
    this.fields = const [],
    this.customActions = const [],
    this.detailSections = const [],
    this.clientFilter,
    this.idKey,
    this.deleteAsksPassword = false,
  });

  final String key;
  final String title;
  final IconData icon;
  final String listEndpoint;
  final List<String> titleKeys;
  final List<String> subtitleKeys;
  final String? searchParameter;
  final String? filterParameter;
  final List<String> filterOptions;
  final Map<String, String> staticQuery;
  final String Function(String id)? detailEndpoint;
  final String? createEndpoint;
  final String Function(String id)? updateEndpoint;
  final String Function(String id)? deleteEndpoint;
  final AdminRequestMethod updateMethod;
  final List<AdminFieldConfig> fields;
  final List<AdminCustomAction> customActions;
  final List<AdminDetailSection> detailSections;
  final bool Function(Map<String, dynamic> item)? clientFilter;

  /// Record field used in item URLs when it is not `id` (e.g. rfq_id).
  final String? idKey;

  /// Delete asks for the signed-in user's own account password (with Forgot password), sent as
  /// `{password}` in a POST to [deleteEndpoint] (Branch Master, same as the web).
  final bool deleteAsksPassword;

  String recordId(AdminRecord record) =>
      idKey == null ? record.id : (record[idKey!] ?? record.id).toString();

  bool get canCreate => createEndpoint != null && fields.isNotEmpty;
  bool get canEdit => updateEndpoint != null && fields.isNotEmpty;
  bool get canDelete => deleteEndpoint != null;
}

/// The driver a vehicle is assigned to (for the edit form).
Object? assignedDriverIdOf(Map<String, dynamic> record) => record['assigned_driver_profile_id'];

/// A record's tags ([{id, tag_name}]) for a tag multi-select.
Object? tagsOf(Map<String, dynamic> record) => record['tags'];

Object? transporterIdOf(Map<String, dynamic> record) =>
    record['transporter'] is Map
    ? (record['transporter'] as Map)['id']
    : record['transporter_id'];

Object? parentAdminIdOf(Map<String, dynamic> record) =>
    record['parent_admin'] is Map
    ? (record['parent_admin'] as Map)['id']
    : null;

Object? roleIdsOf(Map<String, dynamic> record) =>
    (record['roles'] is List ? record['roles'] as List : const [])
        .map((role) => role is Map ? role['id'] : role)
        .toList();

Object? assignedAdminIdOf(Map<String, dynamic> record) {
  final admins = record['assigned_admins'];
  if (admins is List && admins.isNotEmpty) {
    final first = admins.first;
    return first is Map ? first['id'] : first;
  }
  final ids = record['assigned_admin_ids'];
  return ids is List && ids.isNotEmpty ? ids.first : null;
}

bool _kycAwaitsReview(Map<String, dynamic> record) =>
    (record['kyc_status'] ?? record['status'] ?? '').toString().trim().toLowerCase() == 'pending';

class AdminModules {
  AdminModules._();

  // Same fields as the web "Add User" form; the backend needs email, mobile and password.
  static const userFields = [
    AdminFieldConfig('first_name', 'First name', required: true),
    AdminFieldConfig('last_name', 'Last name'),
    AdminFieldConfig('mobile', 'Mobile number', required: true, numeric: true),
    AdminFieldConfig('email', 'Email', required: true),
    AdminFieldConfig('password', 'Password', required: true, createOnly: true),
    AdminFieldConfig(
      'role',
      'Role',
      required: true,
      // Super Admin can also create admins; the backend rejects roles the caller may not create.
      // Same options and order as the web Create New User form.
      options: ['admin', 'sub_admin', 'buyer', 'seller', 'transporter', 'both_sellerandbuyer'],
      optionLabels: {
        'admin': 'Admin',
        'sub_admin': 'Sub Admin',
        'buyer': 'Buyer',
        'seller': 'Seller',
        'transporter': 'Transporter',
        'both_sellerandbuyer': 'Buyer & Seller',
      },
    ),
    AdminFieldConfig('branch_code', 'Branch code'),
    AdminFieldConfig(
      'assigned_category_ids',
      'Buyer categories (buyers only)',
      multiSelect: true,
      optionsLoader: loadCategoryOptions,
    ),
    AdminFieldConfig('pan_number', 'PAN number'),
    AdminFieldConfig('gst_number', 'GST number'),
    // User tags: a tagged seller's offers reach only buyers who share a tag (and the other way round).
    AdminFieldConfig(
      'tag_ids',
      'User tags',
      multiSelect: true,
      optionsLoader: loadUserTagOptions,
      initialValue: tagsOf,
    ),
    // Same as the web Edit User "Brand" (the brand name is stored on the user).
    AdminFieldConfig('brand', 'Brand', optionsLoader: loadBrandNameOptions),
  ];

  static const userDetailSections = [
    AdminDetailSection(
      title: 'Account Information',
      fields: [
        AdminDetailField('name|full_name|username', 'Name'),
        AdminDetailField(
          'mobile',
          'Mobile Number',
          type: AdminDetailFieldType.phone,
        ),
        AdminDetailField(
          'email',
          'Email Address',
          type: AdminDetailFieldType.email,
        ),
      ],
    ),
    AdminDetailSection(
      title: 'Profile Details',
      fields: [
        AdminDetailField('first_name', 'First Name'),
        AdminDetailField('last_name', 'Last Name'),
        AdminDetailField('company_name', 'Company Name'),
      ],
    ),
    AdminDetailSection(
      title: 'Application Status',
      fields: [
        AdminDetailField('role', 'Role'),
        AdminDetailField(
          'kyc_status',
          'KYC Status',
          type: AdminDetailFieldType.status,
        ),
        AdminDetailField(
          'is_active',
          'Active Status',
          type: AdminDetailFieldType.boolean,
        ),
      ],
    ),
    AdminDetailSection(
      title: 'Compliance',
      fields: [
        AdminDetailField('pan_number', 'PAN Number', copyable: true),
        AdminDetailField('gst_number', 'GST Number', copyable: true),
      ],
    ),
    AdminDetailSection(
      title: 'Metadata',
      fields: [
        AdminDetailField(
          'created_at',
          'Created At',
          type: AdminDetailFieldType.date,
        ),
        AdminDetailField(
          'updated_at',
          'Updated At',
          type: AdminDetailFieldType.date,
        ),
      ],
    ),
  ];

  /// Tag Master as two sections: Product Tags (offers / brands) and User Tags (buyers / sellers). The same
  /// /api/tags/ list, filtered by type; a new tag gets the section's type.
  static AdminModuleConfig _tagSection(String key, String title, String tagType) => AdminModuleConfig(
        key: key,
        title: title,
        icon: Icons.sell_outlined,
        listEndpoint: '/api/tags/',
        titleKeys: const ['tag_name', 'name'],
        subtitleKeys: tagType == 'user'
            ? const ['assigned_users_count', 'owner_label', 'branch_code', 'created_by_name', 'is_active', 'created_at']
            : const ['owner_label', 'branch_code', 'created_by_name', 'is_active', 'created_at'],
        staticQuery: {'tag_type': tagType},
        // User Tags: see who has the tag and assign / remove it (Admin and Super Admin).
        customActions: tagType == 'user'
            ? [
                AdminCustomAction(
                  title: 'Assigned Users',
                  icon: Icons.group_outlined,
                  onPressed: (context, record) => TagUsersSheet.show(context, record),
                ),
              ]
            : const [],
        createEndpoint: '/api/tags/',
        updateEndpoint: (id) => '/api/tags/$id/',
        deleteEndpoint: (id) => '/api/tags/$id/',
        fields: [
          const AdminFieldConfig('tag_name', 'Tag name', required: true),
          AdminFieldConfig('tag_type', 'Tag type', hiddenValue: tagType),
          const AdminFieldConfig(
            'is_active',
            'Active Status',
            options: ['true', 'false'],
            optionLabels: {'true': 'Active', 'false': 'Inactive'},
            defaultValue: 'true',
            sendAsBoolean: true,
          ),
        ],
        detailSections: const [
          AdminDetailSection(
            title: 'Tag Information',
            fields: [
              AdminDetailField('tag_name', 'Tag Name'),
              AdminDetailField('tag_type', 'Tag Type'),
              AdminDetailField('owner_label', 'Owner'),
              AdminDetailField('branch_code', 'Branch'),
              AdminDetailField('created_by_name', 'Created By'),
              AdminDetailField('is_active', 'Active Status', type: AdminDetailFieldType.boolean),
              AdminDetailField('assigned_users_count', 'Assigned Users'),
            ],
          ),
        ],
      );

  static final Map<String, AdminModuleConfig> all = {
    'product_tags': _tagSection('product_tags', 'Product Tags', 'product'),
    'user_tags': _tagSection('user_tags', 'User Tags', 'user'),
    'users': AdminModuleConfig(
      key: 'users',
      title: 'User Management',
      icon: Icons.people_alt_outlined,
      listEndpoint: '/api/users/',
      // Company name as the title (MoM 24), not the login mobile number.
      titleKeys: const ['company_display_name', 'name', 'username', 'mobile'],
      subtitleKeys: const ['role', 'mobile', 'email', 'kyc_status'],
      detailEndpoint: (id) => '/api/users/$id/',
      filterParameter: 'role',
      filterOptions: const ['admin', 'sub_admin', 'buyer', 'seller', 'transporter', 'both_sellerandbuyer'],
      createEndpoint: '/api/users/create/',
      updateEndpoint: (id) => '/api/users/$id/update/',
      deleteEndpoint: (id) => '/api/users/$id/delete/',
      fields: userFields,
      detailSections: userDetailSections,
      customActions: [userStatusAction()],
    ),
    // Web "Salesman" panel = sub admin users (role sub_admin), managed with the same rules as the web form.
    'salesman': AdminModuleConfig(
      key: 'salesman',
      title: 'Salesman',
      icon: Icons.support_agent_outlined,
      listEndpoint: '/api/admin/sub-admin-accounts/',
      titleKeys: const ['name', 'mobile'],
      subtitleKeys: const ['status', 'mobile', 'email', 'roles', 'company'],
      detailEndpoint: (id) => '/api/admin/sub-admin-accounts/$id/',
      filterParameter: 'status',
      filterOptions: const ['active', 'deactivated', 'suspended'],
      createEndpoint: '/api/admin/sub-admin-accounts/',
      updateEndpoint: (id) => '/api/admin/sub-admin-accounts/$id/',
      // DELETE on this API deactivates the account (reversible with Activate).
      deleteEndpoint: (id) => '/api/admin/sub-admin-accounts/$id/',
      fields: const [
        AdminFieldConfig('first_name', 'First name', required: true),
        AdminFieldConfig('last_name', 'Last name'),
        AdminFieldConfig('email', 'Email', required: true),
        AdminFieldConfig(
          'mobile',
          'Mobile number',
          required: true,
          numeric: true,
        ),
        AdminFieldConfig(
          'password',
          'Password',
          required: true,
          createOnly: true,
        ),
        AdminFieldConfig(
          'branch_ref_code',
          'Branch Ref Code',
          // Pre-filled with the creator's own branch code, like the web form.
          defaultLoader: loadOwnBranchCode,
          readOnly: true,
        ),
        AdminFieldConfig(
          'company_id',
          'Company',
          required: true,
          optionsLoader: loadSubAdminCompanyOptions,
        ),
        AdminFieldConfig(
          'parent_admin_id',
          'Under Admin (Super Admin only)',
          optionsLoader: loadParentAdminOptions,
          initialValue: parentAdminIdOf,
        ),
        AdminFieldConfig(
          'access_role_ids',
          'Roles',
          required: true,
          multiSelect: true,
          optionsLoader: loadSubAdminRoleOptions,
          initialValue: roleIdsOf,
        ),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Account',
          fields: [
            AdminDetailField('name', 'Name'),
            AdminDetailField(
              'mobile',
              'Mobile',
              type: AdminDetailFieldType.phone,
            ),
            AdminDetailField(
              'email',
              'Email',
              type: AdminDetailFieldType.email,
            ),
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField('suspension_reason', 'Suspension Reason'),
          ],
        ),
        const AdminDetailSection(
          title: 'Assignment',
          fields: [
            AdminDetailField('parent_admin', 'Under Admin'),
            AdminDetailField('company', 'Company'),
            AdminDetailField('branch', 'Branch'),
            AdminDetailField('roles', 'Roles'),
          ],
        ),
        const AdminDetailSection(
          title: 'Activity',
          fields: [
            AdminDetailField(
              'date_joined',
              'Joined',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'last_login',
              'Last Login',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      customActions: [
        AdminCustomAction(
          title: 'Permissions',
          icon: Icons.admin_panel_settings_outlined,
          onPressed: (context, record) async {
            final id = record['id'];
            if (id == null) return false;
            final changed = await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => AdminSubAdminPermissionsScreen(
                  subAdminId: id.toString(),
                  subAdminName: (record['name'] ?? record['username'] ?? '')
                      .toString(),
                ),
              ),
            );
            return changed == true;
          },
        ),
        adminPostAction(
          title: 'Suspend',
          icon: Icons.block_outlined,
          endpoint: (record) =>
              '/api/admin/sub-admin-accounts/${record['id']}/',
          action: 'suspend',
          confirmMessage:
              'The Sub Admin will not be able to log in until activated.',
          noteKey: 'reason',
          noteLabel: 'Reason',
          noteRequired: true,
          destructive: true,
          isVisible: (record) => recordStatus(record) == 'active',
        ),
        adminPostAction(
          title: 'Activate',
          icon: Icons.check_circle_outline,
          endpoint: (record) =>
              '/api/admin/sub-admin-accounts/${record['id']}/',
          action: 'activate',
          confirmMessage: 'Allow this Sub Admin to log in again?',
          isVisible: (record) => recordStatus(record) != 'active',
        ),
      ],
    ),
    'kyc': AdminModuleConfig(
      key: 'kyc',
      title: 'User KYCs',
      icon: Icons.verified_user_outlined,
      listEndpoint: '/api/kyc/list/',
      // Company name as the title (MoM 24), not the login mobile number.
      titleKeys: const ['company_name', 'name', 'username', 'mobile'],
      subtitleKeys: const ['role', 'kyc_status', 'mobile'],
      detailEndpoint: (id) => '/api/users/$id/',
      searchParameter: 'search',
      filterParameter: 'kyc_status',
      filterOptions: const ['pending', 'approved', 'rejected'],
      detailSections: [
        const AdminDetailSection(
          title: 'User Information',
          fields: [
            AdminDetailField('name|full_name|username|user.name|user.full_name|user.username', 'Name'),
            AdminDetailField('first_name|user.first_name', 'First Name'),
            AdminDetailField('last_name|user.last_name', 'Last Name'),
            AdminDetailField(
              'mobile|user.mobile',
              'Mobile Number',
              type: AdminDetailFieldType.phone,
            ),
            AdminDetailField(
              'email|user.email',
              'Email',
              type: AdminDetailFieldType.email,
            ),
            AdminDetailField('role|user.role', 'Role'),
            AdminDetailField(
              'account_status|is_active|status|user.account_status|user.is_active|user.status',
              'Account Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField(
              'date_joined|created_at|user.date_joined|user.created_at',
              'Date Joined',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'KYC Details',
          fields: [
            AdminDetailField(
              'kyc_status|status',
              'KYC Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField(
              'kyc_submitted_at|submitted_at|created_at',
              'Submitted At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'kyc_approved_at|approved_at|action_time',
              'Approved At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'kyc_rejected_at|rejected_at',
              'Rejected At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'kyc_rejection_reason|rejection_reason|reason',
              'Rejection Reason',
            ),
            AdminDetailField('remarks', 'Remarks'),
          ],
        ),
        const AdminDetailSection(
          title: 'Documents',
          fields: [
            AdminDetailField('pan_number', 'PAN Number', copyable: true),
            AdminDetailField(
              'pan_card_upload|pan_image|pan_card',
              'PAN Card',
              type: AdminDetailFieldType.image,
            ),
            AdminDetailField('gst_number', 'GST Number', copyable: true),
            AdminDetailField(
              'gst_certificate_upload|gst_image|gst_certificate',
              'GST Certificate',
              type: AdminDetailFieldType.image,
            ),
            AdminDetailField(
              'adhar_front_upload|adharcard_image|aadhar_card_upload|adhar_card',
              'Aadhar Front',
              type: AdminDetailFieldType.image,
            ),
            AdminDetailField(
              'adhar_back_upload|adharcard_back_image|aadhar_back_upload',
              'Aadhar Back',
              type: AdminDetailFieldType.image,
            ),
          ],
        ),
      ],
      // Same rules as the web KYC page.
      customActions: [
        adminPostAction(
          title: 'Approve',
          icon: Icons.verified_outlined,
          endpoint: (record) => '/api/kyc/${record['id']}/approve/',
          action: 'approve',
          confirmMessage: "Approve this user's KYC documents?",
          // Only a submitted (Pending) KYC can be reviewed, as on the web KYC Review page and the server.
          isVisible: _kycAwaitsReview,
        ),
        adminPostAction(
          title: 'Reject',
          icon: Icons.cancel_outlined,
          endpoint: (record) => '/api/kyc/${record['id']}/reject/',
          action: 'reject',
          confirmMessage: 'The user will see this reason and can submit again.',
          noteKey: 'rejection_reason',
          noteLabel: 'Rejection Reason',
          noteRequired: true,
          destructive: true,
          isVisible: _kycAwaitsReview,
        ),
      ],
    ),
    'branch_requests': AdminModuleConfig(
      key: 'branch_requests',
      title: 'Branch Requests',
      icon: Icons.how_to_reg_outlined,
      listEndpoint: '/api/admin/branch-requests/',
      titleKeys: const ['user'],
      subtitleKeys: const ['status', 'branch', 'request_note', 'created_at'],
      filterParameter: 'status',
      filterOptions: const ['pending', 'approved', 'rejected'],
      detailSections: [
        const AdminDetailSection(
          title: 'User',
          fields: [
            AdminDetailField('user.name', 'Name'),
            AdminDetailField(
              'user.mobile',
              'Mobile',
              type: AdminDetailFieldType.phone,
            ),
            AdminDetailField('user.role', 'Role'),
            AdminDetailField(
              'user.kyc_status',
              'KYC Status',
              type: AdminDetailFieldType.status,
            ),
          ],
        ),
        // The applicant's company (same as the web branch request list).
        const AdminDetailSection(
          title: 'Company',
          fields: [
            AdminDetailField('company.legal_name', 'Company'),
            AdminDetailField('company.gst_number', 'GST Number', copyable: true),
            AdminDetailField('company.country', 'Country'),
            AdminDetailField('company.state', 'State / Province'),
            AdminDetailField('company.city', 'City'),
            AdminDetailField('company.address', 'Complete Address'),
          ],
        ),
        const AdminDetailSection(
          title: 'Branch Request',
          fields: [
            AdminDetailField('branch.name', 'Branch'),
            AdminDetailField(
              'branch.branch_code',
              'Branch Code',
              copyable: true,
            ),
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField('request_note', 'Request Note'),
            AdminDetailField(
              'created_at',
              'Requested At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField('review_note', 'Review Note'),
            AdminDetailField(
              'reviewed_at',
              'Reviewed At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      customActions: [
        adminPostAction(
          title: 'Approve',
          icon: Icons.check_circle_outline,
          endpoint: (record) => '/api/admin/branch-requests/${record['id']}/',
          action: 'approve',
          confirmMessage: 'Approve this user for the requested branch?',
          noteKey: 'review_note',
          noteLabel: 'Review note',
          isVisible: (record) => recordStatus(record) == 'pending',
        ),
        adminPostAction(
          title: 'Reject',
          icon: Icons.cancel_outlined,
          endpoint: (record) => '/api/admin/branch-requests/${record['id']}/',
          action: 'reject',
          confirmMessage: 'Reject this branch request?',
          noteKey: 'review_note',
          noteLabel: 'Review note',
          destructive: true,
          isVisible: (record) => recordStatus(record) == 'pending',
        ),
      ],
    ),
    'branches': AdminModuleConfig(
      key: 'branches',
      title: 'Branch Master',
      icon: Icons.account_tree_outlined,
      listEndpoint: '/api/admin/branches/',
      titleKeys: const ['location_name', 'branch_code'],
      subtitleKeys: const ['branch_code', 'state', 'city', 'is_active'],
      filterParameter: 'status',
      filterOptions: const ['active', 'inactive'],
      createEndpoint: '/api/branch/create/',
      updateEndpoint: (id) => '/api/branch/update/$id/',
      deleteEndpoint: (id) => '/api/branch/delete/$id/',
      deleteAsksPassword: true,
      updateMethod: AdminRequestMethod.post,
      fields: [
        const AdminFieldConfig(
          'location_name',
          'Location name',
          required: true,
        ),
        // Typed by the super admin (the system no longer makes one up); users register with it.
        const AdminFieldConfig(
          'branch_code',
          'Branch code (e.g. NAG001)',
          required: true,
        ),
        const AdminFieldConfig('state', 'State', required: true),
        const AdminFieldConfig('city', 'City', required: true),
        const AdminFieldConfig('area', 'Area', required: true),
        const AdminFieldConfig(
          'is_active',
          'Status',
          options: ['true', 'false'],
          optionLabels: {'true': 'Active', 'false': 'Inactive'},
          defaultValue: 'true',
          sendAsBoolean: true,
        ),
        AdminFieldConfig(
          'assigned_admin_ids',
          'Assigned admin',
          required: true,
          requiredOnEdit: false,
          optionsLoader: loadAdminOptions,
          initialValue: assignedAdminIdOf,
          singleSelectAsList: true,
        ),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Branch',
          fields: [
            AdminDetailField('location_name', 'Location'),
            AdminDetailField('branch_code', 'Branch Code', copyable: true),
            AdminDetailField('state', 'State'),
            AdminDetailField('city', 'City'),
            AdminDetailField('area', 'Area'),
            AdminDetailField(
              'is_active',
              'Active',
              type: AdminDetailFieldType.boolean,
            ),
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Assignment',
          fields: [AdminDetailField('assigned_admins', 'Assigned Admin')],
        ),
      ],
      customActions: [
        adminPostAction(
          title: 'Toggle Status',
          icon: Icons.toggle_on_outlined,
          endpoint: (record) => '/api/branch/toggle/${record['id']}/',
          action: 'toggle',
          confirmMessage: 'Change this branch active status?',
        ),
      ],
    ),
    'consignments': AdminModuleConfig(
      key: 'consignments',
      title: 'Consignments',
      icon: Icons.local_shipping_outlined,
      listEndpoint: '/api/consignments/',
      titleKeys: const ['contract_id', 'product_title'],
      subtitleKeys: const [
        'status',
        'product_title',
        'deal_quantity',
        'loading_from',
        'loading_to',
      ],
      filterParameter: 'workflow_status',
      filterOptions: const ['pending', 'ready', 'dispatch', 'received'],
      detailEndpoint: (id) => '/api/consignments/$id/',
      detailSections: [
        const AdminDetailSection(
          title: 'Consignment',
          fields: [
            AdminDetailField('contract_id', 'Contract ID', copyable: true),
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField('product_title', 'Product'),
            AdminDetailField('deal_quantity', 'Quantity'),
            AdminDetailField('quantity_unit', 'Quantity Unit'),
            AdminDetailField('bag_count', 'Bags'),
            AdminDetailField('deal_amount', 'Rate'),
            AdminDetailField('amount_unit', 'Rate Unit'),
            AdminDetailField('trade_value', 'Trade Value'),
          ],
        ),
        const AdminDetailSection(
          title: 'Route & Delivery',
          fields: [
            AdminDetailField('loading_from', 'Loading From'),
            AdminDetailField('loading_to', 'Loading To'),
            AdminDetailField('assigned_transporter', 'Transporter'),
            AdminDetailField('ready_label', 'Ready for Loading'),
            AdminDetailField('received_label', 'Received'),
            AdminDetailField(
              'confirmed_at',
              'Confirmed At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Parties',
          fields: [
            AdminDetailField('display_seller_id', 'Seller'),
            AdminDetailField('display_buyer_id', 'Buyer'),
          ],
        ),
      ],
      customActions: [
        AdminCustomAction(
          title: 'View Bids',
          icon: Icons.gavel_outlined,
          onPressed: showTransportBidsSheet,
        ),
        adminPostAction(
          title: 'Ready for Loading',
          icon: Icons.inventory_2_outlined,
          endpoint: (record) => '/api/consignments/${record['id']}/',
          action: 'ready_for_loading',
          confirmMessage:
              'Make this consignment available for transporter bids?',
          isVisible: (record) => record['can_mark_ready'] == true,
        ),
        adminPostAction(
          title: 'Mark Received',
          icon: Icons.task_alt_outlined,
          endpoint: (record) => '/api/consignments/${record['id']}/',
          action: 'received',
          confirmMessage: 'Mark this dispatched consignment as received?',
          isVisible: (record) => record['can_mark_received'] == true,
        ),
      ],
    ),
    'billing_companies': AdminModuleConfig(
      key: 'billing_companies',
      title: 'Billing Companies',
      icon: Icons.account_balance_outlined,
      listEndpoint: '/api/admin/billing-companies/',
      titleKeys: const ['company_name', 'bill_prefix'],
      subtitleKeys: const [
        'bill_prefix',
        'billing_email',
        'billing_phone',
        'is_active',
      ],
      detailEndpoint: (id) => '/api/admin/billing-companies/$id/',
      createEndpoint: '/api/admin/billing-companies/',
      updateEndpoint: (id) => '/api/admin/billing-companies/$id/',
      deleteEndpoint: (id) => '/api/admin/billing-companies/$id/',
      fields: [
        AdminFieldConfig(
          'company_id',
          'Registered company',
          required: true,
          createOnly: true,
          optionsLoader: loadAvailableBillingCompanyOptions,
        ),
        const AdminFieldConfig('bill_prefix', 'Bill prefix', required: true),
        const AdminFieldConfig('billing_email', 'Billing email'),
        const AdminFieldConfig('billing_phone', 'Billing phone', numeric: true),
        const AdminFieldConfig('bank_name', 'Bank name'),
        const AdminFieldConfig('bank_branch', 'Bank branch'),
        const AdminFieldConfig('bank_account_name', 'Account holder name'),
        const AdminFieldConfig(
          'bank_account_number',
          'Account number',
          numeric: true,
        ),
        const AdminFieldConfig('bank_ifsc_code', 'IFSC code'),
        const AdminFieldConfig(
          'is_active',
          'Status',
          options: ['true', 'false'],
          optionLabels: {'true': 'Active', 'false': 'Inactive'},
          defaultValue: 'true',
          sendAsBoolean: true,
        ),
        const AdminFieldConfig('logo', 'Company logo', isFile: true),
        const AdminFieldConfig(
          'authorized_signature',
          'Authorized signature',
          isFile: true,
        ),
      ],
      detailSections: const [
        AdminDetailSection(
          title: 'Company',
          fields: [
            AdminDetailField('company_name', 'Company Name'),
            AdminDetailField('bill_prefix', 'Bill Prefix'),
            AdminDetailField(
              'is_active',
              'Active',
              type: AdminDetailFieldType.boolean,
            ),
            AdminDetailField('bill_count', 'Brokerage Bills'),
          ],
        ),
        AdminDetailSection(
          title: 'Contact',
          fields: [
            AdminDetailField(
              'billing_email',
              'Billing Email',
              type: AdminDetailFieldType.email,
            ),
            AdminDetailField(
              'billing_phone',
              'Billing Phone',
              type: AdminDetailFieldType.phone,
            ),
          ],
        ),
        AdminDetailSection(
          title: 'Bank Details',
          fields: [
            AdminDetailField('bank_name', 'Bank Name'),
            AdminDetailField('bank_branch', 'Bank Branch'),
            AdminDetailField('bank_account_name', 'Account Holder'),
            AdminDetailField(
              'bank_account_number',
              'Account Number',
              copyable: true,
            ),
            AdminDetailField('bank_ifsc_code', 'IFSC Code', copyable: true),
          ],
        ),
      ],
      customActions: [
        adminPostAction(
          title: 'Activate',
          icon: Icons.check_circle_outline,
          endpoint: (record) => '/api/admin/billing-companies/${record['id']}/',
          action: 'activate',
          confirmMessage: 'Activate this billing company?',
          isVisible: (record) => record['is_active'] != true,
        ),
        adminPostAction(
          title: 'Deactivate',
          icon: Icons.pause_circle_outline,
          endpoint: (record) => '/api/admin/billing-companies/${record['id']}/',
          action: 'deactivate',
          confirmMessage: 'Deactivate this billing company?',
          isVisible: (record) => record['is_active'] == true,
        ),
      ],
    ),
    'category_requests': AdminModuleConfig(
      key: 'category_requests',
      title: 'Category Requests',
      icon: Icons.pending_actions_outlined,
      // Buyer requests to deal in categories (web "Category Requests"), not the category master.
      listEndpoint: '/api/buyer-categories/',
      titleKeys: const ['buyer'],
      subtitleKeys: const [
        'status',
        'categories',
        'request_note',
        'requested_at',
      ],
      filterParameter: 'status',
      filterOptions: const ['pending', 'approved', 'rejected'],
      detailSections: [
        const AdminDetailSection(
          title: 'Request Details',
          fields: [
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField('categories', 'Requested Categories'),
            AdminDetailField('request_note', 'Buyer Note'),
            AdminDetailField(
              'requested_at',
              'Requested At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Buyer Details',
          fields: [
            AdminDetailField('buyer.name', 'Buyer Name'),
            AdminDetailField(
              'buyer.mobile',
              'Mobile Number',
              type: AdminDetailFieldType.phone,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Review',
          fields: [
            AdminDetailField('reviewed_by', 'Reviewed By'),
            AdminDetailField(
              'reviewed_at',
              'Reviewed At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField('admin_comment', 'Admin Comment'),
          ],
        ),
      ],
      customActions: [
        adminPostAction(
          title: 'Approve',
          icon: Icons.check_circle_outline,
          endpoint: (record) =>
              '/api/buyer-categories/requests/${record['id']}/',
          action: 'approve',
          // The web "Approve" asks for nothing but a confirmation, so the app does not ask for a comment either.
          confirmMessage:
              'The buyer will be able to deal in the requested categories.',
          isVisible: (record) => recordStatus(record) == 'pending',
        ),
        adminPostAction(
          title: 'Reject',
          icon: Icons.cancel_outlined,
          endpoint: (record) =>
              '/api/buyer-categories/requests/${record['id']}/',
          action: 'reject',
          confirmMessage: 'The buyer will be told the request was rejected.',
          noteKey: 'comment',
          noteLabel: 'Reason',
          destructive: true,
          isVisible: (record) => recordStatus(record) == 'pending',
        ),
      ],
    ),
    'sub_categories': AdminModuleConfig(
      key: 'sub_categories',
      title: 'Sub-Category Master',
      icon: Icons.account_tree_outlined,
      listEndpoint: '/api/categories/',
      titleKeys: const ['category_name'],
      // One status only: 'status' already says Active / Pending / Inactive.
      subtitleKeys: const ['parent_name', 'status'],
      detailEndpoint: (id) => '/api/categories/$id/',
      createEndpoint: '/api/categories/',
      updateEndpoint: (id) => '/api/categories/$id/',
      deleteEndpoint: (id) => '/api/categories/$id/',
      fields: const [
        AdminFieldConfig('category_name', 'Sub-category name', required: true),
        AdminFieldConfig(
          'parent',
          'Parent category',
          required: true,
          optionsLoader: loadParentCategoryOptions,
        ),
        AdminFieldConfig(
          'status',
          'Status',
          options: ['active', 'pending', 'inactive', 'rejected'],
          optionLabels: {
            'active': 'Active',
            'pending': 'Pending',
            'inactive': 'Inactive',
            'rejected': 'Rejected',
          },
          defaultValue: 'active',
        ),
        AdminFieldConfig(
          'mapped_brands',
          'Mapped Brands',
          multiSelect: true,
          optionsLoader: loadBrandOptions,
        ),
        AdminFieldConfig('image', 'Image', isFile: true),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Sub-category',
          fields: [
            AdminDetailField('category_name', 'Name'),
            AdminDetailField('parent_name', 'Parent Category'),
            AdminDetailField('full_path', 'Full Path'),
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField(
              'is_active',
              'Active',
              type: AdminDetailFieldType.boolean,
            ),
            AdminDetailField(
              'image_url|image|category_image|image_path',
              'Image',
              type: AdminDetailFieldType.image,
            ),
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      clientFilter: (item) => item['parent'] != null,
    ),
    'categories': AdminModuleConfig(
      key: 'categories',
      title: 'Category Master',
      icon: Icons.category_outlined,
      listEndpoint: '/api/categories/',
      titleKeys: const ['name', 'category_name'],
      subtitleKeys: const ['parent_name', 'level', 'is_active'],
      detailEndpoint: (id) => '/api/categories/$id/',
      createEndpoint: '/api/categories/',
      updateEndpoint: (id) => '/api/categories/$id/',
      deleteEndpoint: (id) => '/api/categories/$id/',
      fields: const [
        AdminFieldConfig('name', 'Category name', required: true),
        AdminFieldConfig('description', 'Description', multiline: true),
        AdminFieldConfig(
          'status',
          'Status',
          options: ['active', 'pending', 'inactive', 'rejected'],
          optionLabels: {
            'active': 'Active',
            'pending': 'Pending',
            'inactive': 'Inactive',
            'rejected': 'Rejected',
          },
          defaultValue: 'active',
        ),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Category Information',
          fields: [
            AdminDetailField('name', 'Name'),
            AdminDetailField('description', 'Description'),
            AdminDetailField('level', 'Level'),
            AdminDetailField('parent_name', 'Parent Category'),
            AdminDetailField(
              'is_active',
              'Active Status',
              type: AdminDetailFieldType.boolean,
            ),
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Media',
          fields: [
            AdminDetailField(
              'image_url|image|category_image|image_path',
              'Category Image',
              type: AdminDetailFieldType.image,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Metadata',
          fields: [
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'updated_at',
              'Updated At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
    ),
    'brands': AdminModuleConfig(
      key: 'brands',
      title: 'Brand Master',
      icon: Icons.branding_watermark_outlined,
      listEndpoint: '/api/brands/',
      titleKeys: const ['brand_name', 'name'],
      subtitleKeys: const ['status', 'created_by_name', 'created_at'],
      detailEndpoint: (id) => '/api/brands/$id/',
      filterParameter: 'status',
      filterOptions: const ['pending', 'active', 'inactive', 'rejected'],
      createEndpoint: '/api/brands/',
      updateEndpoint: (id) => '/api/brands/$id/',
      deleteEndpoint: (id) => '/api/brands/$id/',
      fields: const [
        AdminFieldConfig('brand_name', 'Brand name', required: true),
        AdminFieldConfig(
          'status',
          'Status',
          required: true,
          options: ['active', 'pending', 'inactive', 'rejected'],
          optionLabels: {
            'active': 'Active',
            'pending': 'Pending',
            'inactive': 'Inactive',
            'rejected': 'Rejected',
          },
          defaultValue: 'active',
        ),
        AdminFieldConfig(
          'category_ids',
          'Categories',
          multiSelect: true,
          optionsLoader: loadParentCategoryOptions,
        ),
        // Product tags: an offer in this brand gets them filled in.
        AdminFieldConfig(
          'tag_ids',
          'Product tags',
          multiSelect: true,
          optionsLoader: loadProductTagOptions,
          initialValue: tagsOf,
        ),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Brand Information',
          fields: [
            // Brands have no logo (upload is switched off): no empty "Brand Logo: Not Available" row.
            // AdminDetailField(
            //   'brand_image|logo|image|image_url|brand_logo|thumbnail',
            //   'Brand Logo',
            //   type: AdminDetailFieldType.image,
            // ),
            AdminDetailField('brand_name', 'Brand Name'),
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField('product_count|products_count|products', 'Products'),
            AdminDetailField('created_by_name', 'Created By'),
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      customActions: [
        AdminCustomAction(
          title: 'Approve',
          icon: Icons.check_circle_outline,
          isVisible: (record) => recordStatus(record) == 'pending',
          onPressed: (context, record) => adminConfirmAndRun(
            context,
            title: 'Approve Brand',
            message:
                'Make "@name" active so sellers can use it.'.trParams({'name': '${record['brand_name']}'}),
            confirmText: 'Approve',
            request: (_) => ApiClient.patch(
              endpoint: '/api/brands/${record['id']}/',
              data: const {'status': 'active'},
              requireAuth: true,
            ),
          ),
        ),
      ],
    ),
    'tags': AdminModuleConfig(
      key: 'tags',
      title: 'Tag Master',
      icon: Icons.sell_outlined,
      listEndpoint: '/api/tags/',
      titleKeys: const ['tag_name', 'name'],
      subtitleKeys: const ['tag_type', 'is_active', 'created_at'],
      // Product tags (offers / brands) or User tags (given to buyers and sellers).
      filterParameter: 'tag_type',
      filterOptions: const ['product', 'user'],
      createEndpoint: '/api/tags/',
      updateEndpoint: (id) => '/api/tags/$id/',
      deleteEndpoint: (id) => '/api/tags/$id/',
      fields: const [
        AdminFieldConfig('tag_name', 'Tag name', required: true),
        AdminFieldConfig(
          'tag_type',
          'Tag type',
          required: true,
          options: ['product', 'user'],
          optionLabels: {
            'product': 'Product Tag (offers / brands)',
            'user': 'User Tag (buyers and sellers)',
          },
          defaultValue: 'product',
        ),
        AdminFieldConfig(
          'is_active',
          'Active Status',
          options: ['true', 'false'],
          optionLabels: {'true': 'Active', 'false': 'Inactive'},
          defaultValue: 'true',
          sendAsBoolean: true,
        ),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Tag Information',
          fields: [
            AdminDetailField('tag_name', 'Tag Name'),
            AdminDetailField('tag_type', 'Tag Type'),
            AdminDetailField(
              'is_active',
              'Active Status',
              type: AdminDetailFieldType.boolean,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Usage Metrics',
          fields: [
            AdminDetailField('assigned_users_count', 'Assigned Users Count'),
          ],
        ),
        const AdminDetailSection(
          title: 'Metadata',
          fields: [
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
    ),
    'drivers': AdminModuleConfig(
      key: 'drivers',
      title: 'Registered Drivers',
      icon: Icons.person_pin_circle_outlined,
      listEndpoint: '/api/drivers/',
      titleKeys: const ['name', 'driver_name', 'mobile'],
      subtitleKeys: const [
        'phone_number',
        'license_number',
        'experience',
        'assigned_vehicle.vehicle_number',
        'assignment_status_display',
        'status_display',
      ],
      detailEndpoint: (id) => '/api/drivers/$id/',
      filterParameter: 'status',
      filterOptions: const ['active', 'inactive'],
      createEndpoint: '/api/drivers/',
      updateEndpoint: (id) => '/api/drivers/$id/',
      deleteEndpoint: (id) => '/api/drivers/$id/',
      fields: const [
        AdminFieldConfig(
          'transporter_id',
          'Transporter',
          required: true,
          optionsLoader: loadTransporterOptions,
          initialValue: transporterIdOf,
        ),
        AdminFieldConfig('driver_name', 'Driver name', required: true),
        AdminFieldConfig(
          'phone_number',
          'Phone number',
          required: true,
          numeric: true,
        ),
        AdminFieldConfig('email', 'Email'),
        AdminFieldConfig('license_number', 'License number', required: true),
        AdminFieldConfig('license_expiry', 'License expiry', isDate: true),
        AdminFieldConfig('experience', 'Experience', numeric: true),
        AdminFieldConfig('address', 'Address', multiline: true),
        AdminFieldConfig(
          'status',
          'Status',
          options: ['active', 'inactive'],
          optionLabels: {'active': 'Active', 'inactive': 'Inactive'},
          defaultValue: 'active',
        ),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Driver Information',
          fields: [
            AdminDetailField('driver_name', 'Driver Name'),
            AdminDetailField(
              'phone_number',
              'Phone Number',
              type: AdminDetailFieldType.phone,
            ),
            AdminDetailField(
              'email',
              'Email Address',
              type: AdminDetailFieldType.email,
            ),
            AdminDetailField('experience', 'Experience (Years)'),
            AdminDetailField('address', 'Address'),
            AdminDetailField(
              'status_display',
              'Status',
              type: AdminDetailFieldType.status,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'License Information',
          fields: [
            AdminDetailField(
              'license_number',
              'License Number',
              copyable: true,
            ),
            AdminDetailField(
              'license_expiry',
              'License Expiry',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'license_upload_url',
              'License Document',
              type: AdminDetailFieldType.image,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Transporter Information',
          fields: [
            AdminDetailField('transporter.username', 'Transporter Name'),
            AdminDetailField(
              'transporter.mobile',
              'Transporter Mobile',
              type: AdminDetailFieldType.phone,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Assignment Information',
          fields: [
            AdminDetailField(
              'assignment_status_display',
              'Assignment Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField(
              'assigned_vehicle.vehicle_number',
              'Assigned Vehicle Number',
            ),
            AdminDetailField(
              'assigned_vehicle.vehicle_type',
              'Assigned Vehicle Type',
            ),
            AdminDetailField(
              'assigned_vehicle.vehicle_status_display',
              'Vehicle Status',
              type: AdminDetailFieldType.status,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Metadata',
          fields: [
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'updated_at',
              'Updated At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      customActions: [
        AdminCustomAction(
          title: 'Assign',
          icon: Icons.local_shipping_outlined,
          isVisible: (record) => true,
          onPressed: (context, record) async {
            final result = await showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => AssignVehicleDialog(
                driverId: record['id'].toString(),
                driverName: (record['driver_name'] ?? record['name'] ?? 'Driver').toString(),
                assignedVehicleNumber: record['assigned_vehicle'] is Map
                    ? (record['assigned_vehicle'] as Map)['vehicle_number']?.toString()
                    : null,
                transporterId: transporterIdOf(record)?.toString(),
              ),
            );
            return result == true;
          },
        ),
      ],
    ),
    'vehicles': AdminModuleConfig(
      key: 'vehicles',
      title: 'Registered Vehicles',
      icon: Icons.local_shipping_outlined,
      listEndpoint: '/api/vehicles/',
      titleKeys: const ['vehicle_number', 'registration_number', 'name'],
      subtitleKeys: const [
        'vehicle_status_display',
        'vehicle_type',
        'load_capacity_tons',
        'driver_name',
        'transporter',
      ],
      detailEndpoint: (id) => '/api/vehicles/$id/',
      filterParameter: 'vehicle_status',
      filterOptions: const ['available', 'busy', 'maintenance', 'inactive'],
      createEndpoint: '/api/vehicles/',
      updateEndpoint: (id) => '/api/vehicles/$id/',
      deleteEndpoint: (id) => '/api/vehicles/$id/',
      // Same fields and choices as the web "Register Vehicle" form; dropdown values are the backend choices.
      fields: const [
        AdminFieldConfig(
          'transporter_id',
          'Transporter',
          required: true,
          optionsLoader: loadTransporterOptions,
          initialValue: transporterIdOf,
        ),
        AdminFieldConfig(
          'vehicle_number',
          'Vehicle number (e.g. MH31AB1234)',
          required: true,
        ),
        AdminFieldConfig(
          'vehicle_type',
          'Vehicle type (e.g. Truck)',
          required: true,
        ),
        AdminFieldConfig(
          'vehicle_brand',
          'Brand',
          required: true,
          options: [
            'tata',
            'mahindra',
            'ashok_leyland',
            'eicher',
            'bharatbenz',
            'isuzu',
            'other',
          ],
          optionLabels: {
            'tata': 'Tata',
            'mahindra': 'Mahindra',
            'ashok_leyland': 'Ashok Leyland',
            'eicher': 'Eicher',
            'bharatbenz': 'BharatBenz',
            'isuzu': 'Isuzu',
            'other': 'Other',
          },
        ),
        AdminFieldConfig(
          'vehicle_brand_other',
          'Brand name (when Brand is Other)',
        ),
        AdminFieldConfig('model_name', 'Model name'),
        AdminFieldConfig(
          'manufacturing_year',
          'Manufacturing year',
          required: true,
          numeric: true,
        ),
        AdminFieldConfig(
          'fuel_type',
          'Fuel type',
          required: true,
          options: ['diesel', 'petrol', 'cng', 'electric'],
          optionLabels: {
            'diesel': 'Diesel',
            'petrol': 'Petrol',
            'cng': 'CNG',
            'electric': 'Electric',
          },
        ),
        AdminFieldConfig(
          'load_capacity_tons',
          'Capacity (tons)',
          required: true,
        ),
        AdminFieldConfig(
          'body_type',
          'Body type',
          required: true,
          options: [
            'open_body',
            'closed_body',
            'container',
            'flatbed',
            'refrigerated',
            'tanker',
            'other',
          ],
          optionLabels: {
            'open_body': 'Open Body',
            'closed_body': 'Closed Body',
            'container': 'Container',
            'flatbed': 'Flatbed',
            'refrigerated': 'Refrigerated',
            'tanker': 'Tanker',
            'other': 'Other',
          },
        ),
        AdminFieldConfig(
          'body_type_other',
          'Body type name (when Body type is Other)',
        ),
        AdminFieldConfig(
          'number_of_axles',
          'Number of axles',
          required: true,
          options: ['1', '2', '3', '4', '5', '6'],
        ),
        AdminFieldConfig('length_ft', 'Length (ft)'),
        AdminFieldConfig('width_ft', 'Width (ft)'),
        AdminFieldConfig('height_ft', 'Height (ft)'),
        AdminFieldConfig('rc_number', 'RC number'),
        AdminFieldConfig('rc_upload', 'RC document', isFile: true),
        AdminFieldConfig('insurance_number', 'Insurance number'),
        AdminFieldConfig(
          'insurance_expiry_date',
          'Insurance expiry',
          isDate: true,
        ),
        AdminFieldConfig(
          'permit_type',
          'Permit type',
          options: ['national_permit', 'state_permit', 'other'],
          optionLabels: {
            'national_permit': 'National Permit',
            'state_permit': 'State Permit',
            'other': 'Other',
          },
        ),
        AdminFieldConfig(
          'permit_type_other',
          'Permit name (when Permit type is Other)',
        ),
        AdminFieldConfig('permit_expiry_date', 'Permit expiry', isDate: true),
        // The web form sends the Driver profile id (driver_profile_id); assigned_driver_id is a user id and
        // gave "Invalid pk" errors. Only the chosen transporter's active, unassigned drivers are offered.
        AdminFieldConfig(
          'driver_profile_id',
          'Assign driver (optional)',
          dependsOn: 'transporter_id',
          dependentOptionsLoader: loadTransporterDriverOptions,
          initialValue: assignedDriverIdOf,
          sendEmptyAsNull: true,
          // The web form has "Create Driver" beside Assign Driver: a new driver for the chosen transporter.
          createLabel: 'Create Driver',
          createOption: createDriverForTransporter,
        ),
        AdminFieldConfig(
          'driver_phone_number',
          'Driver phone number',
          derivedFrom: 'driver_profile_id',
          derivedKey: 'phone',
        ),
        AdminFieldConfig(
          'driver_license_number',
          'Driver license number',
          derivedFrom: 'driver_profile_id',
          derivedKey: 'license',
        ),
        AdminFieldConfig(
          'vehicle_status',
          'Status',
          options: ['available', 'busy', 'maintenance', 'inactive'],
          optionLabels: {
            'available': 'Available',
            'busy': 'Busy',
            'maintenance': 'Maintenance',
            'inactive': 'Inactive',
          },
          defaultValue: 'available',
        ),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Vehicle Information',
          fields: [
            AdminDetailField(
              'vehicle_number',
              'Vehicle Number',
              copyable: true,
            ),
            AdminDetailField('vehicle_type', 'Vehicle Type'),
            AdminDetailField('vehicle_brand_display', 'Vehicle Brand'),
            AdminDetailField('model_name', 'Model Name'),
            AdminDetailField('manufacturing_year', 'Manufacturing Year'),
            AdminDetailField('fuel_type', 'Fuel Type'),
            AdminDetailField('load_capacity_tons', 'Load Capacity (Tons)'),
            AdminDetailField('body_type_display', 'Body Type'),
            AdminDetailField('number_of_axles', 'Number of Axles'),
          ],
        ),
        const AdminDetailSection(
          title: 'Registration & Compliance',
          fields: [
            AdminDetailField('rc_number', 'RC Number', copyable: true),
            AdminDetailField(
              'rc_upload_url',
              'RC Document',
              type: AdminDetailFieldType.image,
            ),
            AdminDetailField('insurance_number', 'Insurance Number'),
            AdminDetailField(
              'insurance_expiry_date',
              'Insurance Expiry',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField('permit_type_display', 'Permit Type'),
            AdminDetailField(
              'permit_expiry_date',
              'Permit Expiry',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Transporter Information',
          fields: [
            AdminDetailField('transporter.username', 'Transporter Name'),
            AdminDetailField(
              'transporter.mobile',
              'Transporter Mobile',
              type: AdminDetailFieldType.phone,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Assignment Information',
          fields: [
            AdminDetailField(
              'vehicle_status_display',
              'Vehicle Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField('driver_name', 'Assigned Driver Name'),
            AdminDetailField(
              'driver_phone_number',
              'Assigned Driver Phone',
              type: AdminDetailFieldType.phone,
            ),
            AdminDetailField('driver_license_number', 'Driver License'),
          ],
        ),
        const AdminDetailSection(
          title: 'Metadata',
          fields: [
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'updated_at',
              'Updated At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      customActions: [
        AdminCustomAction(
          title: 'Assign Driver',
          icon: Icons.person_add_alt_1_outlined,
          onPressed: (context, record) async {
            final vehicleId = record['id'];
            if (vehicleId == null) return false;
            final changed = await showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => AssignDriverDialog(
                vehicleId: vehicleId.toString(),
                vehicleNumber: (record['vehicle_number'] ?? 'Vehicle')
                    .toString(),
                transporterId: transporterIdOf(record)?.toString(),
                assignedDriverName:
                    (record['driver_name'] ?? record['assigned_driver_name'])
                        ?.toString(),
              ),
            );
            return changed == true;
          },
        ),
      ],
    ),
    'offers': AdminModuleConfig(
      key: 'offers',
      // The sellers' products: "My Products" is only the seller's own name for them.
      title: 'Seller Products',
      icon: Icons.local_offer_outlined,
      listEndpoint: '/api/offers/list/',
      titleKeys: const ['title', 'offer_item', 'product_title'],
      subtitleKeys: const ['status', 'amount', 'seller_name', 'category_name'],
      detailEndpoint: (id) => '/api/offers/$id/',
      filterParameter: 'status',
      filterOptions: const [
        'available',
        'interested',
        'buyer_confirmed',
        'seller_confirmed',
        'deal_confirmed',
        'out_of_stock',
      ],
      deleteEndpoint: (id) => '/api/offers/$id/delete/',
      detailSections: [
        const AdminDetailSection(
          title: 'Offer Information',
          fields: [
            AdminDetailField('title', 'Category'),
            AdminDetailField('amount', 'Amount'),
            AdminDetailField('quantity', 'Quantity'),
            AdminDetailField('unit', 'Unit'),
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Product Details',
          fields: [
            AdminDetailField('product.title', 'Product Name'),
            AdminDetailField('product.category_name', 'Category'),
            AdminDetailField('product.brand_name', 'Brand'),
            AdminDetailField('product.description', 'Description'),
          ],
        ),
        const AdminDetailSection(
          title: 'Seller Information',
          fields: [
            AdminDetailField('seller.username', 'Seller Name'),
            AdminDetailField(
              'seller.mobile',
              'Seller Mobile',
              type: AdminDetailFieldType.phone,
            ),
            AdminDetailField('seller_name', 'Seller Name (Fallback)'),
          ],
        ),
        const AdminDetailSection(
          title: 'Buyer Information',
          fields: [
            AdminDetailField('buyer.username', 'Buyer Name'),
            AdminDetailField(
              'buyer.mobile',
              'Buyer Mobile',
              type: AdminDetailFieldType.phone,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Metadata',
          fields: [
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'updated_at',
              'Updated At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      customActions: [
        AdminCustomAction(
          title: 'View Interests',
          icon: Icons.people_alt_outlined,
          onPressed: (context, record) async {
            final result = await showModalBottomSheet<bool>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => OfferInterestsDialog(
                offerId: record['id'].toString(),
                offerTitle:
                    (record['title'] ?? record['product_title'] ?? 'Offer')
                        .toString(),
              ),
            );
            return result == true; // refresh list if true
          },
        ),
      ],
    ),
    'buyer_requirements': AdminModuleConfig(
      key: 'buyer_requirements',
      title: 'Buyer Requirements',
      icon: Icons.request_quote_outlined,
      listEndpoint: '/api/buyer-requirements/',
      idKey: 'rfq_id',
      titleKeys: const ['title', 'rfq_id'],
      subtitleKeys: const [
        'status',
        'buyer_name',
        'required_quantity',
        'required_bag_count',
        'target_price',
        'expiry_datetime',
      ],
      detailEndpoint: (id) => '/api/buyer-requirements/$id/',
      filterParameter: 'status',
      filterOptions: const [
        'open',
        'negotiation_in_progress',
        'fulfilled',
        'closed',
        'expired',
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Requirement',
          fields: [
            AdminDetailField('rfq_id', 'RFQ ID', copyable: true),
            AdminDetailField('title', 'Title'),
            AdminDetailField('category', 'Category'),
            AdminDetailField('brand', 'Brand'),
            AdminDetailField('required_quantity', 'Quantity'),
            AdminDetailField('quantity_unit', 'Quantity Unit'),
            AdminDetailField('required_bag_count', 'Bags'),
            AdminDetailField('target_price', 'Target Price'),
            AdminDetailField('price_unit', 'Price Unit'),
            AdminDetailField('delivery_terms', 'Delivery Terms'),
            AdminDetailField('description', 'Description'),
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
            AdminDetailField(
              'expiry_datetime',
              'Expires',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Buyer & Branches',
          fields: [
            AdminDetailField('buyer_name', 'Buyer'),
            AdminDetailField('buyer_remark', 'Buyer Remark'),
            AdminDetailField('target_branches', 'Target Branches'),
          ],
        ),
        const AdminDetailSection(
          title: 'Quotations',
          fields: [
            AdminDetailField('quotation_count', 'Quotations Received'),
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      customActions: [
        AdminCustomAction(
          title: 'Chat / Details',
          icon: Icons.chat_bubble_outline,
          onPressed: (context, record) async {
            final offerId = int.tryParse((record['id'] ?? '').toString()) ??
                int.tryParse(RegExp(r'\d+$').firstMatch((record['rfq_id'] ?? '').toString())?.group(0) ?? '') ??
                0;
            if (offerId > 0) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BuyerOfferDetailsView(
                    offerId: offerId,
                    preferBuyerRequirement: true,
                  ),
                ),
              );
            }
            return false;
          },
        ),
        adminPostAction(
          title: 'Close',
          icon: Icons.lock_outline,
          endpoint: (record) => '/api/buyer-requirements/${record['rfq_id']}/',
          action: 'close',
          confirmMessage: 'Sellers will no longer be able to send quotations.',
          destructive: true,
          isVisible: (record) => const [
            'open',
            'negotiation_in_progress',
          ].contains(recordStatus(record)),
        ),
      ],
    ),
    'buyer_offers': AdminModuleConfig(
      key: 'buyer_offers',
      title: 'Deal Approvals',
      icon: Icons.handshake_outlined,
      // The Deal Approvals tab of Buyer Requirements (the web Buyer Offers page was merged there):
      // deals a buyer accepted on a requirement, waiting for the admin or approved.
      listEndpoint: '/api/buyer-offers/',
      staticQuery: const {'tab': 'approvals'},
      titleKeys: const ['title', 'transaction_id'],
      subtitleKeys: const [
        'status',
        'buyer_name',
        'seller_name',
        'requested_amount',
        'requested_quantity',
      ],
      detailEndpoint: (id) => '/api/buyer-offers/$id/',
      filterParameter: 'status',
      filterOptions: const [
        'buyer_confirmed',
        'deal_confirmed',
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Offer',
          fields: [
            AdminDetailField(
              'transaction_id',
              'Transaction ID',
              copyable: true,
            ),
            AdminDetailField('title', 'Title'),
            AdminDetailField('category', 'Category'),
            AdminDetailField('brand', 'Brand'),
            AdminDetailField('requested_quantity', 'Requested Quantity'),
            AdminDetailField('quantity_unit', 'Quantity Unit'),
            AdminDetailField('requested_amount', 'Requested Price'),
            AdminDetailField('amount_unit', 'Price Unit'),
            AdminDetailField('latest_offered_amount', 'Latest Offered Price'),
            AdminDetailField('latest_offered_quantity', 'Latest Offered Quantity'),
            AdminDetailField('latest_offered_bag_count', 'Bags'),
            AdminDetailField('packing_weight_kg', 'Packing (KG per Bag)'),
            AdminDetailField('delivery_from', 'Delivery From', type: AdminDetailFieldType.date),
            AdminDetailField('delivery_to', 'Delivery To', type: AdminDetailFieldType.date),
            AdminDetailField(
              'status',
              'Status',
              type: AdminDetailFieldType.status,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Parties',
          fields: [
            AdminDetailField('buyer_name', 'Buyer'),
            AdminDetailField('seller_name', 'Seller'),
            AdminDetailField('seller_branch_name', 'Seller Branch'),
            AdminDetailField('target_branches_list', 'Target Branches'),
            AdminDetailField('buyer_remark', 'Buyer Remark'),
            AdminDetailField('seller_remark', 'Seller Remark'),
          ],
        ),
        const AdminDetailSection(
          title: 'Confirmation',
          fields: [
            AdminDetailField('confirmed_by_admin_name', 'Confirmed By'),
            AdminDetailField('confirmed_branch_name', 'Confirmed Branch'),
            AdminDetailField(
              'deal_confirmed_at',
              'Confirmed At',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField('superadmin_remark', 'Admin Remark'),
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      customActions: [
        AdminCustomAction(
          title: 'Approve Deal',
          icon: Icons.verified_outlined,
          isVisible: (record) => recordStatus(record) == 'buyer_confirmed',
          onPressed: confirmBuyerOffer,
        ),
      ],
    ),
    'policy_sections': AdminModuleConfig(
      key: 'policy_sections',
      title: 'Policy Pages',
      icon: Icons.policy_outlined,
      listEndpoint: '/api/admin/policy-sections/',
      titleKeys: const ['title', 'page_label', 'page'],
      subtitleKeys: const ['page_label', 'is_active', 'updated_at'],
      detailEndpoint: (id) => '/api/admin/policy-sections/$id/',
      filterParameter: 'page',
      filterOptions: const [
        'privacy_policy',
        'terms_conditions',
        'disclaimer',
        'refund_policy',
      ],
      createEndpoint: '/api/admin/policy-sections/',
      updateEndpoint: (id) => '/api/admin/policy-sections/$id/',
      deleteEndpoint: (id) => '/api/admin/policy-sections/$id/',
      fields: const [
        AdminFieldConfig(
          'page',
          'Policy page',
          required: true,
          options: [
            'privacy_policy',
            'terms_conditions',
            'disclaimer',
            'refund_policy',
          ],
          optionLabels: {
            'privacy_policy': 'Privacy Policy',
            'terms_conditions': 'Terms & Conditions',
            'disclaimer': 'Disclaimer',
            'refund_policy': 'Refund Policy',
          },
        ),
        AdminFieldConfig('title', 'Title', required: true),
        AdminFieldConfig('content', 'Content', required: true, multiline: true),
        AdminFieldConfig(
          'is_active',
          'Status',
          options: ['true', 'false'],
          optionLabels: {'true': 'Active', 'false': 'Inactive'},
          defaultValue: 'true',
          sendAsBoolean: true,
        ),
      ],
      detailSections: const [
        AdminDetailSection(
          title: 'Policy',
          fields: [
            AdminDetailField('page_label', 'Page'),
            AdminDetailField('title', 'Title'),
            AdminDetailField(
              'is_active',
              'Status',
              type: AdminDetailFieldType.boolean,
            ),
          ],
        ),
        AdminDetailSection(
          title: 'Content',
          fields: [AdminDetailField('content', 'Content')],
        ),
        AdminDetailSection(
          title: 'Activity',
          fields: [
            AdminDetailField(
              'created_at',
              'Created',
              type: AdminDetailFieldType.date,
            ),
            AdminDetailField(
              'updated_at',
              'Updated',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
      customActions: [
        adminPostAction(
          title: 'Toggle Status',
          icon: Icons.toggle_on_outlined,
          endpoint: (record) => '/api/admin/policy-sections/${record['id']}/',
          action: 'toggle',
          confirmMessage: 'Change the published status of this policy section?',
        ),
      ],
    ),
    'offer_images': AdminModuleConfig(
      key: 'offer_images',
      title: 'Offer Images',
      icon: Icons.image_outlined,
      listEndpoint: '/api/product-images/',
      titleKeys: const ['product_title', 'title', 'id'],
      subtitleKeys: const ['product', 'is_primary', 'created_at'],
      createEndpoint: '/api/product-images/',
      deleteEndpoint: (id) => '/api/product-images/$id/',
      fields: const [
        AdminFieldConfig(
          'product_id',
          'Offer',
          required: true,
          optionsLoader: loadOfferOptions,
        ),
        AdminFieldConfig('image', 'Image', required: true, isFile: true),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Media Details',
          fields: [
            AdminDetailField('product_title', 'Offer'),
            AdminDetailField(
              'is_primary',
              'Primary Image',
              type: AdminDetailFieldType.boolean,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Preview',
          fields: [
            AdminDetailField(
              'image_url|image|file|image_path',
              'Image',
              type: AdminDetailFieldType.image,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Metadata',
          fields: [
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
    ),
    'offer_videos': AdminModuleConfig(
      key: 'offer_videos',
      title: 'Offer Videos',
      icon: Icons.video_library_outlined,
      listEndpoint: '/api/product-videos/',
      titleKeys: const ['product_title', 'title', 'id'],
      subtitleKeys: const ['product', 'created_at'],
      createEndpoint: '/api/product-videos/',
      deleteEndpoint: (id) => '/api/product-videos/$id/',
      fields: const [
        AdminFieldConfig(
          'product_id',
          'Offer',
          required: true,
          optionsLoader: loadOfferOptions,
        ),
        AdminFieldConfig('video', 'Video', required: true, isFile: true),
      ],
      detailSections: [
        const AdminDetailSection(
          title: 'Media Details',
          fields: [
            AdminDetailField('product_title', 'Offer'),
          ],
        ),
        const AdminDetailSection(
          title: 'Preview',
          fields: [
            AdminDetailField(
              'video_url|video|file|download_url',
              'Video',
              type: AdminDetailFieldType.video,
            ),
          ],
        ),
        const AdminDetailSection(
          title: 'Metadata',
          fields: [
            AdminDetailField(
              'created_at',
              'Created At',
              type: AdminDetailFieldType.date,
            ),
          ],
        ),
      ],
    ),
  };

  static AdminModuleConfig byKey(String key) => all[key]!;
}
