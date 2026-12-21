import 'package:daalsetu/l10n/server_text.dart';
import 'package:daalsetu/utils/email_input.dart';
import 'package:flutter/services.dart';
import 'package:iconly/iconly.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../controller/add_user_controller.dart';
import 'package:daalsetu/widgets/hero_header.dart';
import '../controller/user_controller.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/input_validators.dart';
import 'package:daalsetu/widgets/back_navigation.dart';
import 'user_form_parts.dart';

/// Add User: the same fields and rules as the web User Management "Create New User" form.
class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => AddUserScreenState();
}

class AddUserScreenState extends State<AddUserScreen> {
  late final AddUserController controller;

  final mobileController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final branchController = TextEditingController();
  final panController = TextEditingController();
  final gstController = TextEditingController();

  // Shown until the server's list (the roles this admin may create) has loaded; same order as the web.
  final fallbackRoles = const ["admin", "sub_admin", "buyer", "seller", "transporter", "both_sellerandbuyer"];

  final selectedRole = "buyer".obs;
  final obscurePassword = true.obs;

  final panImage = Rx<File?>(null);
  final gstImage = Rx<File?>(null);
  final shopActImage = Rx<File?>(null);
  final aadhaarImage = Rx<File?>(null);

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<AddUserController>()
        ? Get.find<AddUserController>()
        : Get.put(AddUserController());
    resetForm();
    // A branch admin creates users in its own branch (read-only, as on the web).
    ever(controller.options, (_) => _applyOptions());
    _applyOptions();
  }

  /// Once the server's choices are in: the admin's own branch, and a role this admin may create.
  void _applyOptions() {
    final options = controller.options.value;
    if (options.activeBranchCode.isNotEmpty) branchController.text = options.activeBranchCode;
    if (options.createRoles.isNotEmpty && !options.createRoles.any((role) => role.value == selectedRole.value)) {
      selectedRole.value = options.createRoles.first.value;
    }
  }

  @override
  void dispose() {
    mobileController.dispose();
    emailController.dispose();
    passwordController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    branchController.dispose();
    panController.dispose();
    gstController.dispose();
    super.dispose();
  }

  /// Wipes all form fields clean so fresh empty placeholders are ready for the next entry.
  void resetForm() {
    mobileController.clear();
    emailController.clear();
    passwordController.clear();
    firstNameController.clear();
    lastNameController.clear();
    branchController.clear();
    panController.clear();
    gstController.clear();

    selectedRole.value = "buyer";
    obscurePassword.value = true;

    panImage.value = null;
    gstImage.value = null;
    shopActImage.value = null;
    aadhaarImage.value = null;

    controller.reset();
    _applyOptions();
  }

  bool get _isBuyerRole => selectedRole.value == 'buyer' || selectedRole.value == 'both_sellerandbuyer';

  String? _validate() {
    final firstName = firstNameController.text.trim();
    final mobile = mobileController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    if (firstName.isEmpty) return 'Please enter first name'.tr;
    final nameError = InputValidators.personName(firstName, label: 'First name'.tr) ??
        InputValidators.personName(lastNameController.text, label: 'Last name'.tr);
    if (nameError != null) return nameError;
    if (email.isEmpty) return 'Please enter email'.tr;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) return 'Please enter a valid email'.tr;
    if (mobile.isEmpty) return 'Please enter mobile number'.tr;
    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile)) return 'Please enter a valid 10-digit numeric mobile number'.tr;
    if (password.isEmpty) return 'Please enter password'.tr;
    if (password.length < 4) return 'Password must be at least 4 characters long'.tr;
    if (selectedRole.value == 'sub_admin' && controller.selectedAccessRoleIds.isEmpty) {
      return 'Select at least one custom role for Sub Admin.'.tr;
    }
    return null;
  }

  void _submit() {
    final error = _validate();
    if (error != null) {
      AppSnackbar.showError(message: error);
      return;
    }
    controller.createUser(
      mobile: mobileController.text.trim(),
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
      firstName: firstNameController.text.trim(),
      lastName: lastNameController.text.trim(),
      role: selectedRole.value,
      branchCode: branchController.text.trim(),
      panNumber: panController.text.trim(),
      gstNumber: gstController.text.trim(),
      documents: {
        'pan_image': panImage.value,
        'gst_image': gstImage.value,
        'shopact_image': shopActImage.value,
        'adharcard_image': aadhaarImage.value,
      },
      onSuccess: resetForm,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => goBackOrHome(context),
        ),
        title: "Add User".tr,
        subtitle: "Register platform member & assign permissions".tr,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          children: [
            _headerCard(context),
            const SizedBox(height: 24),
            _formCard(context),
            const SizedBox(height: 24),
            Obx(() => controller.isLoading.value
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : Container(
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE65100), Color(0xFFF57C00), Color(0xFFFFA000)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE65100).withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      key: const Key('add-user-submit'),
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        "Create User".tr,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _headerCard(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE65100), Color(0xFFF57C00)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(IconlyLight.add_user, size: 24, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Create Platform User".tr,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 3),
                Text(
                  "Enter contact, credentials & identity details".tr,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Obx(() {
        final options = controller.options.value;
        final roles = options.createRoles.isNotEmpty
            ? options.createRoles
            : [for (final role in fallbackRoles) UserFormOption(role, UserController.roleLabel(role))];
        final branchLocked = options.activeBranchCode.isNotEmpty;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. Personal Information ──
            UserFormSection("Personal Information".tr),
            _textField("First Name *".tr, firstNameController),
            _textField("Last Name (Optional)".tr, lastNameController),
            _textField(
              "Email *".tr,
              emailController,
              keyboardType: TextInputType.emailAddress,
              inputFormatters: [lowerCaseEmailFormatter],
            ),
            _textField(
              "Mobile (10 Digits) *".tr,
              mobileController,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
            ),
            // The username is always the mobile number (the server sets it).
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: mobileController,
              builder: (context, value, _) => ReadOnlyUserField(
                label: 'Username'.tr,
                value: value.text.trim().isEmpty ? 'Auto from Mobile Number'.tr : value.text.trim(),
              ),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey('add-user-role-${roles.length}'),
              isExpanded: true,
              initialValue: roles.any((role) => role.value == selectedRole.value) ? selectedRole.value : null,
              items: [for (final role in roles) DropdownMenuItem(value: role.value, child: Text(trServer(role.label)))],
              onChanged: (value) => selectedRole.value = value ?? roles.first.value,
              decoration: InputDecoration(
                labelText: 'Role *'.tr,
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 14),
            _textField(
              "Branch Code(s)".tr,
              branchController,
              readOnly: branchLocked,
              inputFormatters: [UpperCaseTextFormatter()],
            ),
            if (selectedRole.value == 'sub_admin')
              UserChoiceChips(
                title: 'Custom Roles *'.tr,
                options: options.accessRoles,
                selected: controller.selectedAccessRoleIds,
                emptyText: 'Create roles from Settings > Roles first.'.tr,
                keyPrefix: 'add-user-access-role',
              ),
            if (_isBuyerRole)
              UserChoiceChips(
                title: 'Assigned Categories (Buyer)'.tr,
                options: options.categories,
                selected: controller.selectedCategoryIds,
                emptyText: 'No categories yet.'.tr,
                keyPrefix: 'add-user-category',
              ),
            UserChoiceChips(
              title: 'Tags (Optional, max @count)'.trParams({'count': '${options.maxTags}'}),
              options: options.tags,
              selected: controller.selectedTagIds,
              max: options.maxTags,
              emptyText: 'No User Tags yet.'.tr,
              keyPrefix: 'add-user-tag',
            ),

            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // ── 2. Authentication ──
            UserFormSection("Authentication".tr),
            _textField(
              "Password *".tr,
              passwordController,
              obscureText: obscurePassword.value,
              suffixIcon: IconButton(
                icon: Icon(
                  obscurePassword.value ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => obscurePassword.value = !obscurePassword.value,
              ),
            ),

            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // ── 3. Business Information ──
            UserFormSection("Business Information".tr),
            _textField("PAN Number (Optional)".tr, panController, inputFormatters: [UpperCaseTextFormatter()]),
            _textField("GST Number (Optional)".tr, gstController, inputFormatters: [UpperCaseTextFormatter()]),
            const SizedBox(height: 6),
            UserDocumentPicker(label: "PAN Image".tr, image: panImage),
            UserDocumentPicker(label: "GST Image".tr, image: gstImage),
            UserDocumentPicker(label: "Shop Act Image".tr, image: shopActImage),
            UserDocumentPicker(label: "Aadhaar Card Image".tr, image: aadhaarImage),
          ],
        );
      }),
    );
  }

  Widget _textField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    bool obscureText = false,
    bool readOnly = false,
    Widget? suffixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        obscureText: obscureText,
        readOnly: readOnly,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          suffixIcon: suffixIcon,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

/// Picks a document photo from the gallery (keeps the form's own look).
class UserDocumentPicker extends StatelessWidget {
  const UserDocumentPicker({super.key, required this.label, required this.image, this.currentUrl = ''});

  final String label;
  final Rx<File?> image;

  /// The document already on file (Edit User): shown until a new one is picked.
  final String currentUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () async {
              final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
              if (picked != null) image.value = File(picked.path);
            },
            child: Obx(() => Container(
                  height: 110,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    border: Border.all(color: theme.dividerColor),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: image.value != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(image.value!, fit: BoxFit.cover),
                        )
                      : Center(
                          child: Text(
                            currentUrl.isNotEmpty ? 'On file. Tap to replace'.tr : 'Tap to select image'.tr,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                )),
          ),
        ],
      ),
    );
  }
}
