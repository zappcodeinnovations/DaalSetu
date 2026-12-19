import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../model/branch_report_model.dart';
import '../service/admin_reports_service.dart';
import '../service/report_export_service.dart';
import '../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/background_refresh.dart';

class AdminReportsController extends GetxController {
  final isLoading = false.obs;
  final isExporting = false.obs;

  final reports = <BranchReportModel>[].obs;
  final filteredReports = <BranchReportModel>[].obs;

  // Filters
  final selectedBranch = 'All'.obs;
  final selectedDateRange = 'Month (MTD)'.obs;
  final searchQuery = ''.obs;
  final searchController = TextEditingController();
  final searchFocusNode = FocusNode();

  @override
  void onInit() {
    super.onInit();
    fetchReports();
  }

  @override
  void onClose() {
    searchFocusNode.dispose();
    searchController.dispose();
    super.onClose();
  }

  // ── Reactive KPI Metrics ─────────────────────────────────────────────────
  int get totalBranchesCount => filteredReports.length;

  int get totalContractsCount =>
      filteredReports.fold(0, (sum, r) => sum + r.contractsCount);

  double get totalGtvValue =>
      filteredReports.fold(0.0, (sum, r) => sum + r.gtvMtd);

  String get totalGtvFormatted {
    final gtv = totalGtvValue;
    if (gtv >= 10000000) {
      return "₹${(gtv / 10000000).toStringAsFixed(2)} Cr";
    } else if (gtv >= 100000) {
      return "₹${(gtv / 100000).toStringAsFixed(2)} L";
    } else {
      final formatter = NumberFormat('#,##,###');
      return "₹${formatter.format(gtv)}";
    }
  }

  /// Average over branches that have delivered challans; null when none have.
  int? get avgOtdPercent {
    final values = filteredReports.map((r) => r.otdPercent).whereType<int>().toList();
    if (values.isEmpty) return null;
    return (values.reduce((a, b) => a + b) / values.length).round();
  }

  List<String> get availableBranches {
    final set = reports.map((r) => r.branchName).toSet();
    return ['All', ...set];
  }

  /// The server call; a test replaces it.
  @protected
  Future<List<BranchReportModel>> loadReports(String period) =>
      AdminReportsService.getBranchReports(period: period);

  /// The period being loaded now, and a number for the newest load: opening the screen, pulling down
  /// and the refresh button no longer send the same request together, and an older answer that comes
  /// late is dropped (ClickUp 14yjutqjcrr: the error popup came twice).
  String? _loadingPeriod;
  int _loadSeq = 0;

  // ── Fetch Branch Reports ─────────────────────────────────────────────────
  Future<void> fetchReports({bool isRefresh = false, String? period}) async {
    final activeRange = period ?? selectedDateRange.value;
    if (_loadingPeriod == activeRange) return;
    _loadingPeriod = activeRange;
    final seq = ++_loadSeq;
    final hadReports = reports.isNotEmpty;
    try {
      if (!BackgroundRefresh.active) isLoading.value = true;
      debugPrint("📊 [AdminReportsController] Fetching reports for $activeRange... (isRefresh: $isRefresh)");

      final list = await loadReports(activeRange);
      if (seq != _loadSeq) return;
      reports.assignAll(list);
      applyFilters();

      debugPrint("✅ [AdminReportsController] Loaded ${reports.length} branch reports for $activeRange.");
    } catch (e) {
      debugPrint("❌ [AdminReportsController] Error loading reports: $e");
      // An older load, or a refresh while reports are on screen: keep them, no popup.
      if (seq != _loadSeq || hadReports) return;
      AppSnackbar.snackbar(
        "Notice",
        "Could not refresh branch reports. Please try again.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1E293B),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
    } finally {
      if (seq == _loadSeq) {
        _loadingPeriod = null;
        isLoading.value = false;
      }
    }
  }

  // ── Filter Management ────────────────────────────────────────────────────
  void setBranchFilter(String branch) {
    selectedBranch.value = branch;
    applyFilters();
  }

  void setDateRange(String range) {
    selectedDateRange.value = range;
    applyFilters();
    fetchReports(period: range);
  }

  void onSearchChanged(String query) {
    searchQuery.value = query.trim().toLowerCase();
    applyFilters();
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
    searchFocusNode.unfocus();
    applyFilters();
  }

  void applyFilters() {
    final branch = selectedBranch.value;
    final query = searchQuery.value;
    final range = selectedDateRange.value;

    final base = reports.where((r) {
      // Branch Match
      bool matchBranch = true;
      if (branch != 'All') {
        matchBranch = r.branchName.toLowerCase() == branch.toLowerCase();
      }

      // Search Match
      bool matchQuery = true;
      if (query.isNotEmpty) {
        final bName = r.branchName.toLowerCase();
        final aName = r.adminName.toLowerCase();
        matchQuery = bName.contains(query) || aName.contains(query);
      }

      return matchBranch && matchQuery;
    }).toList();

    filteredReports.assignAll(base.map((r) => r.copyWithTimeframe(range)).toList());
  }

  // ── Export Actions ───────────────────────────────────────────────────────
  Future<void> exportCsv() async {
    if (filteredReports.isEmpty) {
      AppSnackbar.snackbar(
        "Export Notice",
        "No data available to export.",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF1E293B),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
      return;
    }

    try {
      isExporting.value = true;
      final label = "${selectedBranch.value} (${selectedDateRange.value})";
      final filePath = await ReportExportService.exportToExcel(
        reports: filteredReports,
        filterLabel: label,
      );

      if (filePath != null) {
        AppSnackbar.snackbar(
          "Success",
          "Report exported and ready to share!",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF059669),
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
        );
      }
    } catch (e) {
      AppSnackbar.snackbar(
        "Export Error",
        "Failed to generate export file: @error", params: {'error': '$e'},
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFDC2626),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
    } finally {
      isExporting.value = false;
    }
  }

  Future<void> exportSummaryText() async {
    if (filteredReports.isEmpty) return;

    try {
      isExporting.value = true;
      final label = "${selectedBranch.value} (${selectedDateRange.value})";
      await ReportExportService.shareTextSummary(
        reports: filteredReports,
        filterLabel: label,
      );
    } finally {
      isExporting.value = false;
    }
  }
}
