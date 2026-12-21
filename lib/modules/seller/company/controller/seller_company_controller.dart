import 'package:daalsetu/utils/company_location.dart';
import '../model/seller_company_model.dart';
import '../../../../services/seller_services.dart';
import '../../common/seller_ui.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/utils/tax_id_formatters.dart';
import '../../../../routes/app_routes.dart';
import '../../../../utils/app_snackbar.dart';
import '../../../../network/api_client.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/utils/background_refresh.dart';
import 'package:daalsetu/widgets/company_filter_bar.dart';

class SellerCompanyController extends GetxController {
  /// The server's texts (services/company_approval.py), shown after a submission.
  static const String submittedMessage =
      'Your company submission is pending approval. Please wait until the Admin/Super Admin approves your company.';
  static const String resubmittedMessage =
      'Your corrected company is sent for approval again. Please wait for Admin/Super Admin approval.';
  static const List<String> approvalFilters = ['all', 'pending', 'approved', 'rejected'];
  static const Map<String, String> approvalFilterLabels = {
    'all': 'All',
    'pending': 'Pending',
    'approved': 'Approved',
    'rejected': 'Rejected',
  };

  var isLoading = true.obs;

  /// A company being sent: a second tap would create it again ("PAN already exists").
  var isSubmitting = false.obs;
  var companies = <SellerCompanyModel>[].obs;

  // Filters on the user's own companies (all of them are loaded, so they filter on the phone).
  final companyFilter = 'all'.obs; // one of approvalFilters
  final companySearch = ''.obs;

  int companyCount(String filter) =>
      filter == 'all' ? companies.length : companies.where((c) => c.approvalStatus == filter).length;

  List<SellerCompanyModel> get filteredCompanies => companies
      .where((c) => companyFilter.value == 'all' || c.approvalStatus == companyFilter.value)
      .where((c) => CompanyFilterBar.matches(
            companySearch.value,
            [c.legalName, c.gstNumber, c.panNumber, c.city, c.state, c.companyType],
          ))
      .toList();

  bool get companyFiltersOn => companyFilter.value != 'all' || companySearch.value.trim().isNotEmpty;

  void clearCompanyFilters() {
    companyFilter.value = 'all';
    companySearch.value = '';
  }

  // Company approvals: an Admin / Super Admin reviews submitted companies here, in Registered Company (as on
  // the web page). Approve / Reject (reason required) only for a Pending company.
  final isReviewer = false.obs;
  final showApprovals = true.obs; // the admin's tab: Approvals / My Companies
  final approvalFilter = 'pending'.obs;
  final approvalSearch = ''.obs;
  final approvals = <Map<String, dynamic>>[].obs;
  final approvalCounts = <String, int>{}.obs;
  final approvalsLoading = false.obs;
  final approvalsError = ''.obs;
  final approvalPage = 1.obs;
  final approvalTotalPages = 1.obs;
  final decidingId = RxnInt();

  var isEditing = false.obs;
  int? currentCompanyId;
  final errors = <String, String>{}.obs;

  void clearError(String field) => errors.remove(field);

  // Form Controllers
  final legalNameController = TextEditingController();
  final companyTypeController = TextEditingController();
  final yearController = TextEditingController();
  final employeesController = TextEditingController();
  final landmarkController = TextEditingController();
  final panController = TextEditingController();
  final gstController = TextEditingController();
  final address1Controller = TextEditingController();
  final address2Controller = TextEditingController();
  final cityController = TextEditingController();
  final stateController = TextEditingController();
  final pincodeController = TextEditingController();
  final countryController = TextEditingController(text: "India");

  @override
  void onInit() {
    super.onInit();
    // Opened from the dashboard's Active companies card: show that status first (otherwise Pending).
    final args = Get.arguments;
    final status = args is Map ? args['approval_status'] : null;
    if (approvalFilters.contains(status)) approvalFilter.value = status as String;
    fetchCompanies();
    _loadReviewerRole();
  }

  Future<void> _loadReviewerRole() async {
    try {
      final role = (await AppPreferences.getRole() ?? '').trim().toLowerCase();
      isReviewer.value = const {'admin', 'super_admin'}.contains(role);
    } catch (_) {
      isReviewer.value = false;
    }
    if (isReviewer.value) fetchApprovals();
  }

  /// Network calls for the approvals (separate so tests can answer them).
  Future<Map<String, dynamic>> loadApprovals({required String status, required String search, required int page}) =>
      SellerServices.getCompanyApprovals(status: status, search: search, page: page);

  Future<Map<String, dynamic>> sendDecision(int id, String action, String reason) =>
      SellerServices.decideCompany(id, action, reason: reason);

  Future<void> fetchApprovals({int page = 1}) async {
    if (!BackgroundRefresh.active) approvalsLoading(true);
    approvalsError('');
    try {
      final data = await loadApprovals(status: approvalFilter.value, search: approvalSearch.value, page: page);
      final rows = (data['results'] as List? ?? const [])
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
      approvals.assignAll(rows);
      final counts = data['counts'] is Map ? Map<String, dynamic>.from(data['counts'] as Map) : <String, dynamic>{};
      approvalCounts.assignAll({
        for (final key in approvalFilters) key: int.tryParse('${counts[key] ?? 0}') ?? 0,
      });
      approvalPage.value = int.tryParse('${data['page'] ?? page}') ?? page;
      approvalTotalPages.value = int.tryParse('${data['total_pages'] ?? 1}') ?? 1;
    } catch (e) {
      if (BackgroundRefresh.active) return;
      approvals.clear();
      approvalsError(ApiClient.userFriendlyErrorMessage(e.toString()));
    } finally {
      approvalsLoading(false);
    }
  }

  void setApprovalFilter(String filter) {
    if (!approvalFilters.contains(filter) || approvalFilter.value == filter) return;
    approvalFilter.value = filter;
    fetchApprovals();
  }

  void searchApprovals(String text) {
    approvalSearch.value = text.trim();
    fetchApprovals();
  }

  /// Approve / reject a Pending company. A reason is required to reject (the user sees it). Returns the
  /// server's message on success, or throws with the reason it was refused.
  Future<String> decideCompany(int id, String action, {String reason = ''}) async {
    if (action == 'reject' && reason.trim().isEmpty) {
      throw const ApiRequestException('Please enter the reason for rejecting this company; the user sees it.');
    }
    decidingId.value = id;
    try {
      final result = await sendDecision(id, action, reason.trim());
      if (result['success'] == false) {
        throw ApiRequestException('${result['message'] ?? 'Unable to save the decision.'}');
      }
      await fetchApprovals(page: approvalPage.value);
      return '${result['message'] ?? (action == 'approve' ? 'Company approved.' : 'Company rejected.')}';
    } finally {
      decidingId.value = null;
    }
  }

  Future<void> fetchCompanies() async {
    try {
      if (!BackgroundRefresh.active) isLoading(true);
      final data = await SellerServices.getCompanies();
      companies.assignAll(data);
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading(false);
    }
  }

  void populateFields(SellerCompanyModel company) {
    isEditing.value = true;
    currentCompanyId = company.id;
    legalNameController.text = company.legalName;
    companyTypeController.text = company.companyType;
    yearController.text = company.yearOfEstablishment.toString();
    employeesController.text = company.numberOfEmployees?.toString() ?? '';
    landmarkController.text = company.landmark;
    panController.text = company.panNumber;
    gstController.text = company.gstNumber;
    address1Controller.text = company.addressLine1;
    address2Controller.text = company.addressLine2;
    cityController.text = company.city;
    stateController.text = company.state;
    pincodeController.text = company.pincode;
    countryController.text = company.country;
  }

  Future<void> saveCompany() async {
    if (isSubmitting.value || !_validateFields()) return;

    isSubmitting(true);
    try {
      if (isEditing.value) {
        await updateCompany();
      } else {
        await createCompany();
      }
    } finally {
      isSubmitting(false);
    }
  }

  bool validateFields() => _validateFields();

  void _applyServerFieldErrors(Map<String, String> fieldErrors) {
    const aliases = <String, String>{
      'pan': 'pan_number',
      'gst': 'gst_number',
      'year': 'year_of_establishment',
      'address': 'address_line_1',
    };
    for (final entry in fieldErrors.entries) {
      errors[aliases[entry.key] ?? entry.key] = entry.value;
    }
  }

  bool _validateFields() {
    errors.clear();

    final legalName = legalNameController.text.trim();
    if (legalName.isEmpty) {
      errors['legal_name'] = "Please enter Legal Name.".tr;
    } else if (legalName.length < 2) {
      errors['legal_name'] = "Company name must be at least 2 characters.".tr;
    }

    final yearText = yearController.text.trim();
    final year = int.tryParse(yearText);
    final currentYear = DateTime.now().year;
    if (yearText.isEmpty) {
      errors['year_of_establishment'] =
          "Please enter Year of Establishment.".tr;
    } else if (year == null || year < 1800 || year > currentYear) {
      errors['year_of_establishment'] =
          'Year must be between 1800 and @currentYear.'.trParams({'currentYear': '$currentYear'});
    }

    // PAN / GST are Indian tax ids: PAN required in India, GST optional (checked when given).
    final india = CompanyLocation.isIndia(countryController.text);
    final pan = panController.text.trim().toUpperCase();
    panController.text = pan;
    final gst = gstController.text.trim().toUpperCase();
    gstController.text = gst;
    if (india) {
      final panError = TaxIdValidator.pan(pan, required: true);
      if (panError != null) {
        errors['pan_number'] = panError;
      }
      final gstError = TaxIdValidator.gst(gst, required: false);
      if (gstError != null) {
        errors['gst_number'] = gstError;
      } else if (gst.isNotEmpty) {
        final gstPanError = TaxIdValidator.gstMatchesPan(pan, gst);
        if (gstPanError != null) {
          errors['gst_number'] = gstPanError;
        }
      }
    }

    if (address1Controller.text.trim().isEmpty) {
      errors['address_line_1'] = "Please enter Address Line 1.".tr;
    }

    final pincodeError = CompanyLocation.postalCodeError(countryController.text, pincodeController.text);
    if (pincodeError != null) {
      errors['pincode'] = pincodeError;
    }

    if (cityController.text.trim().isEmpty) {
      errors['city'] = "Please select City.".tr;
    }

    if (stateController.text.trim().isEmpty) {
      errors['state'] = "Please select State.".tr;
    }

    if (countryController.text.trim().isEmpty) {
      errors['country'] = "Please enter Country.".tr;
    }

    if (errors.isNotEmpty) {
      if (!Get.testMode && Get.context != null) {
        AppSnackbar.showError(
          title: "Validation Error",
          message: errors.values.first,
        );
      }
      return false;
    }

    return true;
  }

  Future<void> createCompany() async {
    try {
      isLoading(true);
      final Map<String, dynamic> body = _buildRequestBody();

      final newCompany = await SellerServices.createCompany(body);

      await fetchCompanyDetails(newCompany.id);

      Get.until((route) =>
          route.settings.name == AppRoutes.sellerCompany ||
          route.settings.name == AppRoutes.mainNav ||
          route.isFirst);
      // A user's company waits for Admin / Super Admin approval.
      AppSnackbar.showSuccess(
        message: newCompany.isPending ? submittedMessage : "Company created successfully",
      );
      fetchCompanies();
      // The company opens the next step (branch / trading): read the locks again, no restart needed.
      KycStatusGate.refreshAccount();
    } catch (e) {
      if (e is ApiRequestException && e.fieldErrors != null) {
        _applyServerFieldErrors(e.fieldErrors!);
      }
      AppSnackbar.showError(
        message: ApiClient.userFriendlyErrorMessage(e.toString()),
      );
    } finally {
      isLoading(false);
    }
  }

  Future<void> updateCompany() async {
    if (currentCompanyId == null) return;
    try {
      isLoading(true);
      final Map<String, dynamic> body = _buildRequestBody();
      final wasRejected = companies.any((c) => c.id == currentCompanyId && c.isRejected);

      final updated = await SellerServices.updateCompany(currentCompanyId!, body);

      Get.until((route) =>
          route.settings.name == AppRoutes.sellerCompany ||
          route.settings.name == AppRoutes.mainNav ||
          route.isFirst);
      // A corrected Rejected company goes back for approval.
      AppSnackbar.showSuccess(
        message: wasRejected && updated.isPending ? resubmittedMessage : "Company updated successfully",
      );
      KycStatusGate.refreshAccount();
      fetchCompanies();
    } catch (e) {
      if (e is ApiRequestException && e.fieldErrors != null) {
        _applyServerFieldErrors(e.fieldErrors!);
      }
      AppSnackbar.showError(
        message: ApiClient.userFriendlyErrorMessage(e.toString()),
      );
    } finally {
      isLoading(false);
    }
  }

  /// Offers and challans keep working; they just lose their company link (server sets it to null).
  Future<void> deleteCompany(SellerCompanyModel company) async {
    final ok = await SellerUi.confirm(
      "Delete Company".tr,
      'Delete "@legalName"?@value'.trParams({'legalName': company.legalName, 'value': company.isPrimary ? ' Another company will become primary.'.tr : ''}),
      confirmText: "Delete".tr,
      color: Colors.red,
    );
    if (!ok) return;
    final result = await SellerUi.run(
      () => SellerServices.deleteCompany(company.id),
      successMessage: "Company deleted",
    );
    if (result != null) fetchCompanies();
  }

  Future<void> setPrimaryCompany(int id) async {
    try {
      isLoading(true);
      await SellerServices.setPrimaryCompany(id);
      AppSnackbar.snackbar("Success", "Company set as primary");
      fetchCompanies();
    } catch (e) {
      AppSnackbar.snackbar("Error", e.toString());
    } finally {
      isLoading(false);
    }
  }

  Map<String, dynamic> _buildRequestBody() {
    return {
      "legal_name": legalNameController.text.trim(),
      "company_type": companyTypeController.text.trim(),
      "year_of_establishment": int.tryParse(yearController.text.trim()) ?? 0,
      // A company outside India has no PAN / GST (the server drops them too).
      "pan_number": CompanyLocation.isIndia(countryController.text) ? panController.text.trim().toUpperCase() : "",
      "gst_number": CompanyLocation.isIndia(countryController.text) ? gstController.text.trim().toUpperCase() : "",
      "address_line_1": address1Controller.text.trim(),
      "address_line_2": address2Controller.text.trim(),
      "landmark": landmarkController.text.trim(),
      // Optional: left out when empty so an old value is not wiped by a blank.
      if (int.tryParse(employeesController.text.trim()) != null)
        "number_of_employees": int.parse(employeesController.text.trim()),
      "city": cityController.text.trim(),
      "state": stateController.text.trim(),
      "pincode": pincodeController.text.trim(),
      "country": countryController.text.trim(),
    };
  }

  Future<void> fetchCompanyDetails(int id) async {
    try {
      final details = await SellerServices.getCompanyById(id);
      debugPrint("Company Details: ${details.legalName}");
    } catch (e) {
      debugPrint("Error fetching details: $e");
    }
  }

  void clearForm() {
    isEditing.value = false;
    currentCompanyId = null;
    errors.clear();
    legalNameController.clear();
    companyTypeController.clear();
    yearController.clear();
    employeesController.clear();
    landmarkController.clear();
    panController.clear();
    gstController.clear();
    address1Controller.clear();
    address2Controller.clear();
    cityController.clear();
    stateController.clear();
    pincodeController.clear();
    countryController.text = "India";
  }

  @override
  void onClose() {
    legalNameController.dispose();
    companyTypeController.dispose();
    yearController.dispose();
    employeesController.dispose();
    landmarkController.dispose();
    panController.dispose();
    gstController.dispose();
    address1Controller.dispose();
    address2Controller.dispose();
    cityController.dispose();
    stateController.dispose();
    pincodeController.dispose();
    countryController.dispose();
    super.onClose();
  }
}
