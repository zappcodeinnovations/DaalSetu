import 'package:flutter/foundation.dart';
import '../../../services/dashboard_service.dart';
import 'package:get/get.dart';
import '../model/dashboard_model.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/services/realtime_socket.dart';

class DashboardController extends GetxController with RealtimeRefresh {
  final isLoading = false.obs;
  final isError = false.obs;
  final errorMessage = ''.obs;
  final dashboardData = Rxn<DashboardModel>();
  final isPaymentsExpanded = false.obs;
  final isKpiExpanded = false.obs;
  final selectedGtvPeriod = '7D'.obs;
  final isUpdatingTrend = false.obs;

  @override
  void onInit() {
    fetchDashboard();
    super.onInit();
    // Live updates: reload quietly when the server says this data changed.
    refreshOnRealtime({RealtimeSocket.dashboardUpdated, RealtimeSocket.notificationCreated}, () => fetchDashboard(silent: true));
  }

  void toggleKpi() {
    isKpiExpanded.value = !isKpiExpanded.value;
  }

  void togglePayments() {
    isPaymentsExpanded.value = !isPaymentsExpanded.value;
  }

  Future<void> updateGtvPeriod(String period) async {
    selectedGtvPeriod.value = period;
    // Every range already came with the dashboard; no refetch needed.
    final ranges = dashboardData.value?.charts.gtvDealsRanges ?? const {};
    if (ranges.keys.any(period.toUpperCase().startsWith)) return;
    isUpdatingTrend.value = true;
    try {
      final data = await DashboardService.fetchDashboard(period: period);
      dashboardData.value = data;
    } catch (e) {
      if (kDebugMode) {
        debugPrint("Period filter error: $e");
      }
    } finally {
      isUpdatingTrend.value = false;
    }
  }

  Future<void> fetchDashboard({bool silent = false}) async {
    try {
      // A live update reloads quietly: no spinner, the KPI panel stays as the user left it.
      if (!silent) {
        isLoading.value = true;
        isKpiExpanded.value = false;
      }
      isError.value = false;
      errorMessage.value = '';

      if (kDebugMode) {
        debugPrint("🚀 Fetching Dashboard Data...");
      }

      final data = await DashboardService.fetchDashboard(
        period: selectedGtvPeriod.value,
      );

      dashboardData.value = data;

      /// 🔥 PRINT PARSED MODEL DATA
      if (kDebugMode) {
        debugPrint("✅ Dashboard Model Parsed Successfully");
        debugPrint("Active Contracts: ${data.kpis.activeContracts}");
        debugPrint("GTV MTD: ${data.kpis.gtvMtd}");
        debugPrint("Pipeline Stages: ${data.charts.pipelineByStage.labels}");
        debugPrint("Commodity Mix: ${data.charts.commodityMix.labels}");
      }
    } catch (e, stackTrace) {
      if (silent && dashboardData.value != null) return;
      isError.value = true;
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      if (kDebugMode) {
        debugPrint("❌ Dashboard Error: $e");
        debugPrint("StackTrace: $stackTrace");
      }

      AppSnackbar.snackbar("Error", "Failed to load dashboard");
    } finally {
      isLoading.value = false;
    }
  }
}
