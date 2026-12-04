import '../../../../comman/api_url.dart';
import '../model/company_model.dart';
import '../../../../network/api_client.dart';
import 'package:get/get.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:daalsetu/widgets/kyc_status_gate.dart';
import 'package:daalsetu/utils/background_refresh.dart';
import 'package:daalsetu/widgets/company_filter_bar.dart';

class TransporterCompanyController extends GetxController {
  var companies = <CompanyModel>[].obs;
  var isLoading = false.obs;

  // Filters on the user's companies (all of them are loaded, so they filter on the phone).
  final companyFilter = 'all'.obs; // all / approved / pending / rejected
  final companySearch = ''.obs;

  int companyCount(String filter) =>
      filter == 'all' ? companies.length : companies.where((c) => c.approvalStatus == filter).length;

  List<CompanyModel> get filteredCompanies => companies
      .where((c) => companyFilter.value == 'all' || c.approvalStatus == companyFilter.value)
      .where((c) => CompanyFilterBar.matches(
            companySearch.value,
            [c.legalName, c.gstNumber, c.panNumber, c.city, c.state, c.companyType],
          ))
      .toList();

  void clearCompanyFilters() {
    companyFilter.value = 'all';
    companySearch.value = '';
  }

  @override
  void onInit() {
    super.onInit();
    fetchCompanies();
  }

  Future<void> fetchCompanies() async {
    try {
      if (!BackgroundRefresh.active) isLoading(true);
      final response = await ApiClient.get(
        endpoint: ApiUrls.company,
        requireAuth: true,
      );

      final List<dynamic> data;
      if (response is List) {
        data = response;
      } else if (response is Map && response['results'] is List) {
        data = response['results'] as List;
      } else if (response is Map && response['data'] is List) {
        data = response['data'] as List;
      } else {
        data = const [];
      }
      companies.value = data
          .whereType<Map>()
          .map((json) => CompanyModel.fromJson(Map<String, dynamic>.from(json)))
          .toList();
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        'Failed to load companies: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading(false);
    }
  }

  Future<CompanyModel?> fetchCompanyDetails(int id) async {
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.companyDetails(id),
        requireAuth: true,
      );

      if (response['id'] != null) {
        return CompanyModel.fromJson(response);
      }
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        'Failed to load company details: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
    return null;
  }

  Future<bool> createCompany(Map<String, dynamic> data) async {
    try {
      final response = await ApiClient.post(
        endpoint: ApiUrls.company,
        body: data,
        requireAuth: true,
      );

      if (response['id'] != null) {
        AppSnackbar.snackbar(
          'Success',
          'Company created successfully',
          snackPosition: SnackPosition.BOTTOM,
        );
        await fetchCompanies();
        // The company opens the next step (branch / trading): read the locks again, no restart needed.
        KycStatusGate.refreshAccount();
        return true;
      }
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        'Failed to create company: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
    return false;
  }

  Future<bool> updateCompany(int id, Map<String, dynamic> data) async {
    try {
      // Assuming patch method is available or using post with specific headers if not
      final response = await ApiClient.patch(
        endpoint: ApiUrls.companyDetails(id),
        data: data,
        requireAuth: true,
      );

      if (response['id'] != null) {
        AppSnackbar.snackbar(
          'Success',
          'Company updated successfully',
          snackPosition: SnackPosition.BOTTOM,
        );
        await fetchCompanies();
        // The company opens the next step (branch / trading): read the locks again, no restart needed.
        KycStatusGate.refreshAccount();
        return true;
      }
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        'Failed to update company: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
    return false;
  }

  Future<void> deleteCompany(int id) async {
    try {
      await ApiClient.delete(
        endpoint: ApiUrls.companyDetails(id),
        requireAuth: true,
      );

      AppSnackbar.snackbar(
        'Success',
        'Company deleted successfully',
        snackPosition: SnackPosition.BOTTOM,
      );
      await fetchCompanies();
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        'Failed to delete company: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> setPrimaryCompany(int id) async {
    try {
      await ApiClient.post(
        endpoint: ApiUrls.setPrimaryCompany(id),
        body: {},
        requireAuth: true,
      );

      AppSnackbar.snackbar(
        'Success',
        'Primary company updated',
        snackPosition: SnackPosition.BOTTOM,
      );
      await fetchCompanies();
    } catch (e) {
      AppSnackbar.snackbar(
        'Error',
        'Failed to set primary company: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
