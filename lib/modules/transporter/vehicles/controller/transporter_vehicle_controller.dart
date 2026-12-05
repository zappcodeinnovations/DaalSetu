import 'package:flutter/material.dart';
import '../../../../comman/api_url.dart';
import '../model/vehicle_model.dart';
import '../view/create_driver_sheet.dart';
import '../../drivers/model/driver_model.dart';
import '../../drivers/controller/transporter_driver_controller.dart';
import '../../../../network/api_client.dart';
import '../../../../utils/app_preferences.dart';
import 'package:get/get.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/background_refresh.dart';

/// Vehicles of the logged-in transporter (same actions as the web "Registered Vehicles" page).
class TransporterVehicleController extends GetxController {
  var vehicles = <VehicleModel>[].obs;
  var isLoading = false.obs;
  var selectedFilter = 'all'.obs;
  var searchQuery = ''.obs;

  /// Backend statuses: available / busy / maintenance / inactive.
  static const Map<String, String> statusLabels = {
    'available': 'Available',
    'busy': 'Busy',
    'maintenance': 'Maintenance',
    'inactive': 'Inactive',
  };

  List<VehicleModel> get filteredVehicles {
    final query = searchQuery.value.trim().toLowerCase();
    return vehicles.where((v) {
      if (selectedFilter.value != 'all' &&
          v.vehicleStatus.toLowerCase() != selectedFilter.value) {
        return false;
      }
      if (query.isEmpty) return true;
      return [
        v.vehicleNumber,
        v.vehicleBrandDisplay,
        v.modelName ?? '',
        v.assignedDriverName ?? '',
        v.vehicleType,
      ].any((field) => field.toLowerCase().contains(query));
    }).toList();
  }

  int getCount(String filter) => filter == 'all'
      ? vehicles.length
      : vehicles.where((v) => v.vehicleStatus.toLowerCase() == filter).length;

  @override
  void onInit() {
    super.onInit();
    fetchVehicles();
  }

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  void _snack(String title, String message, Color color) {
    AppSnackbar.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: color,
      colorText: Colors.white,
    );
  }

  List<dynamic> _listFrom(dynamic response) {
    if (response is List) return response;
    if (response is Map && response['results'] is List) {
      return response['results'];
    }
    if (response is Map && response['data'] is List) return response['data'];
    if (response is Map && response['body'] is List) return response['body'];
    return const [];
  }

  /// Match the web form's ownership behaviour.  It also keeps vehicle
  /// creation compatible with API deployments that still require an explicit
  /// transporter ID instead of deriving it from the auth token.
  Future<Map<String, dynamic>> _createPayload(Map<String, dynamic> data) async {
    final payload = Map<String, dynamic>.from(data);
    final selectedTransporter = payload['transporter_id']?.toString().trim();
    if (selectedTransporter?.isNotEmpty ?? false) return payload;

    final userId = (await AppPreferences.getUserId())?.trim() ?? '';
    if (int.tryParse(userId) != null) {
      payload['transporter_id'] = userId;
    }
    return payload;
  }

  /// Driver assignments change when vehicles change; keep the Drivers tab in sync.
  void _refreshDrivers() {
    if (Get.isRegistered<TransporterDriverController>()) {
      Get.find<TransporterDriverController>().fetchDrivers();
    }
  }

  Future<void> fetchVehicles() async {
    try {
      if (!BackgroundRefresh.active) isLoading(true);
      final response = await ApiClient.get(
        endpoint: ApiUrls.vehicles,
        requireAuth: true,
      );
      vehicles.value = _listFrom(
        response,
      ).whereType<Map<String, dynamic>>().map(VehicleModel.fromJson).toList();
    } catch (e) {
      _snack('Error', 'Failed to load vehicles: ${_message(e)}', Colors.red);
    } finally {
      isLoading(false);
    }
  }

  Future<VehicleModel?> fetchVehicleDetails(int id) async {
    try {
      final response = await ApiClient.get(
        endpoint: ApiUrls.vehicleDetails(id),
        requireAuth: true,
      );
      final data = response is Map && response['body'] is Map
          ? response['body']
          : response;
      if (data is Map<String, dynamic> && data['id'] != null) {
        return VehicleModel.fromJson(data);
      }
    } catch (e) {
      _snack(
        'Error',
        'Failed to load vehicle details: ${_message(e)}',
        Colors.red,
      );
    }
    return null;
  }

  /// Sends JSON, or multipart when an RC file is attached (PATCH multipart for edits).
  Future<bool> saveVehicle({
    int? id,
    required Map<String, dynamic> data,
    String? rcFilePath,
  }) async {
    try {
      final payload = id == null ? await _createPayload(data) : data;
      if (rcFilePath != null && rcFilePath.isNotEmpty) {
        await ApiClient.postMultipart(
          endpoint: id == null ? ApiUrls.vehicles : ApiUrls.vehicleDetails(id),
          method: id == null ? 'POST' : 'PATCH',
          fields: {
            for (final e in payload.entries)
              // An empty driver_profile_id unassigns the driver, so it is sent even without a value.
              if (e.value != null || e.key == 'driver_profile_id') e.key: '${e.value ?? ''}',
          },
          files: {'rc_upload': rcFilePath},
          requireAuth: true,
        );
      } else if (id == null) {
        await ApiClient.post(
          endpoint: ApiUrls.vehicles,
          body: payload,
          requireAuth: true,
        );
      } else {
        await ApiClient.patch(
          endpoint: ApiUrls.vehicleDetails(id),
          data: data,
          requireAuth: true,
        );
      }
      _snack(
        'Success',
        id == null
            ? 'Vehicle registered successfully'
            : 'Vehicle updated successfully',
        Colors.green,
      );
      await fetchVehicles();
      if (data.containsKey('driver_profile_id')) _refreshDrivers();
      return true;
    } catch (e) {
      _snack('Error', _message(e), Colors.red);
      return false;
    }
  }

  Future<bool> deleteVehicle(int id) async {
    try {
      await ApiClient.delete(
        endpoint: ApiUrls.vehicleDetails(id),
        requireAuth: true,
      );
      _snack('Success', 'Vehicle deleted successfully', Colors.green);
      await fetchVehicles();
      _refreshDrivers();
      return true;
    } catch (e) {
      _snack('Error', _message(e), Colors.red);
      return false;
    }
  }

  Future<void> changeStatus(VehicleModel vehicle, String status) async {
    try {
      await ApiClient.patch(
        endpoint: ApiUrls.vehicleDetails(vehicle.id),
        data: {'vehicle_status': status},
        requireAuth: true,
      );
      _snack(
        'Success',
        'Status changed to ${statusLabels[status] ?? status}',
        Colors.green,
      );
      await fetchVehicles();
    } catch (e) {
      _snack('Error', _message(e), Colors.red);
    }
  }

  /// Active drivers that are free or already on this vehicle (web "Assign Driver" list); a new vehicle
  /// (null) gets the free ones. [quiet]: no popup when the list cannot be loaded.
  Future<List<DriverModel>> fetchAssignableDrivers(VehicleModel? vehicle, {bool quiet = false}) async {
    try {
      final response = await ApiClient.get(
        endpoint: "${ApiUrls.drivers}?status=active",
        requireAuth: true,
        suppressErrorDialog: quiet,
      );
      return _listFrom(response)
          .whereType<Map<String, dynamic>>()
          .map(DriverModel.fromJson)
          .where(
            (d) =>
                d.status == 'active' &&
                (d.assignedVehicle == null ||
                    d.assignedVehicle!.id == vehicle?.id),
          )
          .toList();
    } catch (e) {
      if (!quiet) _snack('Error', 'Unable to load drivers: ${_message(e)}', Colors.red);
      return [];
    }
  }

  /// Create Driver inside Assign Driver (the web vehicle form has the same panel): saves an active driver for
  /// this transporter and returns it so it can be picked straight away. A failed save throws, so the panel
  /// can show the server's message under the right field.
  Future<DriverModel> createDriver({
    required String name,
    required String phone,
    required String license,
    String? expiry,
  }) async {
    final driver = await createDriverOnServer(
      transporterId: await AppPreferences.getUserId(),
      name: name,
      phone: phone,
      license: license,
      expiry: expiry,
    );
    _refreshDrivers();
    return driver;
  }

  /// Same as the web form: PATCH driver_profile_id (null unassigns).
  Future<void> assignDriver(VehicleModel vehicle, int? driverId) async {
    try {
      await ApiClient.patch(
        endpoint: ApiUrls.vehicleDetails(vehicle.id),
        data: {'driver_profile_id': driverId},
        requireAuth: true,
      );
      _snack(
        'Success',
        driverId == null ? 'Driver unassigned' : 'Driver assigned successfully',
        Colors.green,
      );
      await fetchVehicles();
      _refreshDrivers();
    } catch (e) {
      _snack('Error', _message(e), Colors.red);
    }
  }
}
