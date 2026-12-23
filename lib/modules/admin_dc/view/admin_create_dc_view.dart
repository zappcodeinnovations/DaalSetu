import 'package:daalsetu/l10n/server_text.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconly/iconly.dart';
import '../../../theme/app_theme.dart';
import '../../contracts/model/contract_model.dart';
import '../../admin_guide/admin_task_guide.dart';
import '../controller/admin_create_dc_controller.dart';
import 'package:daalsetu/widgets/hero_header.dart';

class AdminCreateChallanView extends StatelessWidget {
  const AdminCreateChallanView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(AdminCreateDCController());
    return AdminTaskTourHost(
      task: AdminTask.createChallan,
      steps: AdminTaskGuide.contractChallanSteps,
      whenReady: () => AdminTaskGuide.loaded(controller.isLoadingContracts),
      nothingToWorkOn: () =>
          controller.contracts.isEmpty && controller.selectedContract.value == null,
      builder: (context, tour) => _buildPage(context, controller, tour),
    );
  }

  Widget _buildPage(BuildContext context, AdminCreateDCController controller, AdminTaskTour tour) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: HeroHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Get.back(),
        ),
        title: "Create Delivery Challan".tr,
        subtitle: "Generate official dispatch note from contract".tr,
        trailing: tour.helpButton(color: Colors.white),
      ),
      bottomNavigationBar: KeyedSubtree(
        key: tour.key('submit'),
        child: _buildBottomSubmitBar(context, controller, isDark),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= 650;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: RefreshIndicator(
                color: AppTheme.primaryGold,
                onRefresh: () => controller.fetchContracts(isRefresh: true),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Section 1: Contract Selection ────────────────────
                      _buildSectionTitle(context, "1. Select Confirmed Deal".tr, IconlyLight.document),
                      const SizedBox(height: 10),
                      KeyedSubtree(
                        key: tour.key('contract'),
                        child: _buildContractSelector(context, controller, isDark),
                      ),

                      const SizedBox(height: 24),

                      // ── Section 2: Commodity & Items Table ───────────────
                      _buildSectionTitle(context, "2. Items & Quantity (Auto-filled)".tr, Icons.inventory_2_outlined),
                      const SizedBox(height: 10),
                      KeyedSubtree(
                        key: tour.key('goods'),
                        child: _buildGoodsSection(context, controller, isDark, isTablet),
                      ),

                      const SizedBox(height: 24),

                      // ── Section 3: Logistics & Transport Details ─────────
                      _buildSectionTitle(context, "3. Transport & Driver Details (Auto-filled)".tr, Icons.local_shipping_outlined),
                      const SizedBox(height: 10),
                      KeyedSubtree(
                        key: tour.key('transport'),
                        child: _buildLogisticsSection(context, controller, isDark, isTablet),
                      ),

                      const SizedBox(height: 24),

                      // ── Section 4: Schedule & Route ──────────────────────
                      _buildSectionTitle(context, "4. Schedule & Route".tr, IconlyLight.calendar),
                      const SizedBox(height: 10),
                      _buildRouteSection(context, controller, isDark, isTablet),

                      const SizedBox(height: 24),

                      // ── Section 5: Remarks / Instructions ────────────────
                      _buildSectionTitle(context, "5. Remarks & Narration".tr, IconlyLight.chat),
                      const SizedBox(height: 10),
                      _buildRemarksSection(context, controller, isDark),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Section Header ───────────────────────────────────────────────────────
  Widget _buildSectionTitle(BuildContext context, String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.primaryGold),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
          ),
        ),
      ],
    );
  }

  // ── Contract Selector Card ───────────────────────────────────────────────
  Widget _buildContractSelector(
    BuildContext context,
    AdminCreateDCController controller,
    bool isDark,
  ) {
    final cardBg = isDark ? const Color(0xFF1E2638) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2);

    return Obx(() {
      final contract = controller.selectedContract.value;

      if (contract == null) {
        return InkWell(
          onTap: () => _openContractPickerSheet(context, controller, isDark),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor, width: 1.3),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(IconlyLight.paper, color: AppTheme.primaryGold, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Tap to Select Contract / Accepted Bid".tr,
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        controller.isLoadingContracts.value
                            ? "Loading confirmed contracts".tr
                            : "Auto-fills bags, packing, driver, vehicle & route".tr,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 16),
              ],
            ),
          ),
        );
      }

      // Selected Contract Summary Card
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryGold, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.check_circle, color: Color(0xFF059669), size: 18),
                    const SizedBox(width: 6),
                    Text(
                      "Contract #@id".trParams({'id': contract.contractId}),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    if (controller.isLoadingDetail.value) ...[
                      const SizedBox(width: 8),
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryGold),
                      ),
                    ],
                  ],
                ),
                TextButton(
                  onPressed: () => _openContractPickerSheet(context, controller, isDark),
                  child: Text("Change".tr, style: TextStyle(color: AppTheme.primaryGold)),
                ),
              ],
            ),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _infoRow("Commodity".tr, contract.productTitle, isDark),
            _infoRow("Seller".tr, contract.displaySellerId.isNotEmpty ? contract.displaySellerId : contract.sellerName, isDark),
            _infoRow("Buyer".tr, contract.displayBuyerId.isNotEmpty ? contract.displayBuyerId : contract.buyerName, isDark),
            _infoRow("Deal Quantity".tr, trUnits("${contract.dealQuantity} ${contract.quantityUnit}"), isDark),
            _infoRow("Deal Rate".tr, trUnits("₹${contract.dealAmount} / ${contract.amountUnit}"), isDark),
            if (controller.bagCountController.text.isNotEmpty)
              _infoRow("Total Bags".tr, '@count Bags'.trParams({'count': controller.bagCountController.text}), isDark),
            if (controller.transporterNameController.text.isNotEmpty)
              _infoRow("Transporter".tr, controller.transporterNameController.text, isDark),
            if (controller.truckNumberController.text.isNotEmpty)
              _infoRow("Truck No.".tr, controller.truckNumberController.text, isDark),
          ],
        ),
      );
    });
  }

  // ── Items & Goods Section (Matching Website Items Table) ─────────────────
  Widget _buildGoodsSection(
    BuildContext context,
    AdminCreateDCController controller,
    bool isDark,
    bool isTablet,
  ) {
    return _cardContainer(
      isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isTablet)
            Row(
              children: [
                Expanded(
                  child: _textField(
                    controller: controller.quantityController,
                    label: "Quantity to Dispatch *".tr,
                    hint: "e.g. 500.100",
                    icon: Icons.scale_outlined,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _textField(
                    controller: controller.bagCountController,
                    label: "Total Bags (Bori) *".tr,
                    hint: "e.g. 1667",
                    icon: Icons.inventory_2_outlined,
                    keyboardType: TextInputType.number,
                    isDark: isDark,
                  ),
                ),
              ],
            )
          else ...[
            _textField(
              controller: controller.quantityController,
              label: "Quantity to Dispatch *".tr,
              hint: "e.g. 500.100",
              icon: Icons.scale_outlined,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              isDark: isDark,
            ),
            const SizedBox(height: 14),
            _textField(
              controller: controller.bagCountController,
              label: "Total Bags (Bori) *".tr,
              hint: "e.g. 1667",
              icon: Icons.inventory_2_outlined,
              keyboardType: TextInputType.number,
              isDark: isDark,
            ),
          ],
          const SizedBox(height: 14),
          if (isTablet)
            Row(
              children: [
                Expanded(
                  child: _textField(
                    controller: controller.packingWeightController,
                    label: "Packing Weight (KG)".tr,
                    hint: "e.g. 30.000",
                    icon: Icons.fitness_center_outlined,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _textField(
                    controller: controller.rateController,
                    label: "Rate (₹)".tr,
                    hint: "e.g. 50.00",
                    icon: Icons.currency_rupee_outlined,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _textField(
                    controller: controller.amountController,
                    label: "Total Amount (₹)".tr,
                    hint: "e.g. 25005.00",
                    icon: Icons.calculate_outlined,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    isDark: isDark,
                  ),
                ),
              ],
            )
          else ...[
            _textField(
              controller: controller.packingWeightController,
              label: "Packing Weight (KG)".tr,
              hint: "e.g. 30.000",
              icon: Icons.fitness_center_outlined,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              isDark: isDark,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _textField(
                    controller: controller.rateController,
                    label: "Rate (₹)".tr,
                    hint: "e.g. 50.00",
                    icon: Icons.currency_rupee_outlined,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _textField(
                    controller: controller.amountController,
                    label: "Total Amount (₹)".tr,
                    hint: "e.g. 25005.00",
                    icon: Icons.calculate_outlined,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── Logistics & Vehicle Section (Matching Website Transport Details) ────
  Widget _buildLogisticsSection(
    BuildContext context,
    AdminCreateDCController controller,
    bool isDark,
    bool isTablet,
  ) {
    return _cardContainer(
      isDark,
      child: Column(
        children: [
          if (isTablet)
            Row(
              children: [
                Expanded(
                  child: _textField(
                    controller: controller.transporterNameController,
                    label: "Transporter Name".tr,
                    hint: 'e.g. @example'.trParams({'example': 'Transporter First'}),
                    icon: Icons.business_outlined,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _textField(
                    controller: controller.truckNumberController,
                    label: "Truck / Vehicle Number *".tr,
                    hint: 'e.g. @example'.trParams({'example': 'MH31AB1236'}),
                    icon: Icons.local_shipping_outlined,
                    isDark: isDark,
                  ),
                ),
              ],
            )
          else ...[
            _textField(
              controller: controller.transporterNameController,
              label: "Transporter Name".tr,
              hint: 'e.g. @example'.trParams({'example': 'Transporter First'}),
              icon: Icons.business_outlined,
              isDark: isDark,
            ),
            const SizedBox(height: 14),
            _textField(
              controller: controller.truckNumberController,
              label: "Truck / Vehicle Number *".tr,
              hint: 'e.g. @example'.trParams({'example': 'MH31AB1236'}),
              icon: Icons.local_shipping_outlined,
              isDark: isDark,
            ),
          ],
          const SizedBox(height: 14),
          if (isTablet)
            Row(
              children: [
                Expanded(
                  child: _textField(
                    controller: controller.driverNameController,
                    label: "Driver Name *".tr,
                    hint: 'e.g. @example'.trParams({'example': 'Jay Deep'}),
                    icon: IconlyLight.user,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _textField(
                    controller: controller.driverPhoneController,
                    label: "Driver Mobile Number".tr,
                    hint: "e.g. 3234568909",
                    icon: IconlyLight.call,
                    keyboardType: TextInputType.phone,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _textField(
                    controller: controller.driverLicenseController,
                    label: "Driver License Number".tr,
                    hint: 'e.g. @example'.trParams({'example': 'Q833874HD92'}),
                    icon: Icons.badge_outlined,
                    isDark: isDark,
                  ),
                ),
              ],
            )
          else ...[
            _textField(
              controller: controller.driverNameController,
              label: "Driver Name *".tr,
              hint: 'e.g. @example'.trParams({'example': 'Jay Deep'}),
              icon: IconlyLight.user,
              isDark: isDark,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _textField(
                    controller: controller.driverPhoneController,
                    label: "Driver Mobile Number".tr,
                    hint: "e.g. 3234568909",
                    icon: IconlyLight.call,
                    keyboardType: TextInputType.phone,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _textField(
                    controller: controller.driverLicenseController,
                    label: "Driver License".tr,
                    hint: 'e.g. @example'.trParams({'example': 'Q833874HD92'}),
                    icon: Icons.badge_outlined,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ── Schedule & Route Section ─────────────────────────────────────────────
  Widget _buildRouteSection(
    BuildContext context,
    AdminCreateDCController controller,
    bool isDark,
    bool isTablet,
  ) {
    return _cardContainer(
      isDark,
      child: Column(
        children: [
          // Date Picker Field
          InkWell(
            onTap: () => controller.pickDispatchDate(context),
            child: IgnorePointer(
              child: _textField(
                controller: controller.dispatchDateController,
                label: "Dispatch Date".tr,
                hint: "DD/MM/YYYY",
                icon: IconlyLight.calendar,
                isDark: isDark,
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (isTablet)
            Row(
              children: [
                Expanded(
                  child: _textField(
                    controller: controller.loadingFromController,
                    label: "Loading From (Origin)".tr,
                    hint: 'e.g. @example'.trParams({'example': 'Bhopal Mandi'}),
                    icon: Icons.location_on_outlined,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _textField(
                    controller: controller.loadingToController,
                    label: "Loading To (Destination)".tr,
                    hint: 'e.g. @example'.trParams({'example': 'Nagpur Warehouse'}),
                    icon: Icons.flag_outlined,
                    isDark: isDark,
                  ),
                ),
              ],
            )
          else ...[
            _textField(
              controller: controller.loadingFromController,
              label: "Loading From (Origin)".tr,
              hint: 'e.g. @example'.trParams({'example': 'Bhopal Mandi'}),
              icon: Icons.location_on_outlined,
              isDark: isDark,
            ),
            const SizedBox(height: 14),
            _textField(
              controller: controller.loadingToController,
              label: "Loading To (Destination)".tr,
              hint: 'e.g. @example'.trParams({'example': 'Nagpur Warehouse'}),
              icon: Icons.flag_outlined,
              isDark: isDark,
            ),
          ],
        ],
      ),
    );
  }

  // ── Remarks Section ──────────────────────────────────────────────────────
  Widget _buildRemarksSection(
    BuildContext context,
    AdminCreateDCController controller,
    bool isDark,
  ) {
    return _cardContainer(
      isDark,
      child: _textField(
        controller: controller.remarksController,
        label: "Selected Contract Details & Narration".tr,
        hint: "Contract, seller and buyer details".tr,
        icon: IconlyLight.chat,
        maxLines: 5,
        isDark: isDark,
      ),
    );
  }

  // ── Bottom Submit Bar ────────────────────────────────────────────────────
  Widget _buildBottomSubmitBar(
    BuildContext context,
    AdminCreateDCController controller,
    bool isDark,
  ) {
    final barBg = isDark ? const Color(0xFF1E2638) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: BoxDecoration(
        color: barBg,
        border: Border(top: BorderSide(color: borderColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Obx(() {
        final isSubmitting = controller.isSubmitting.value;
        return Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            gradient: isSubmitting
                ? null
                : const LinearGradient(
                    colors: [
                      Color(0xFFE65100),
                      Color(0xFFF57C00),
                      Color(0xFFFFA000),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            color: isSubmitting ? Colors.grey : null,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isSubmitting
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFFE65100).withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: isSubmitting ? null : controller.submitDeliveryChallan,
              child: Center(
                child: isSubmitting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              "Generate Delivery Challan".tr,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // ── Contract Picker BottomSheet ──────────────────────────────────────────
  void _openContractPickerSheet(
    BuildContext context,
    AdminCreateDCController controller,
    bool isDark,
  ) {
    // Automatically fetch latest contracts from backend when opening
    controller.fetchContracts();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E2638) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Select Confirmed Contract / Bid".tr,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  IconButton(
                    tooltip: "Refresh Contracts".tr,
                    icon: const Icon(Icons.refresh_rounded, color: AppTheme.primaryGold),
                    onPressed: () => controller.fetchContracts(isRefresh: true),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Search in contracts
              TextField(
                onChanged: controller.filterContracts,
                decoration: InputDecoration(
                  hintText: "Search contracts".tr,
                  prefixIcon: const Icon(IconlyLight.search, size: 18),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF161D2B) : const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Obx(() {
                  if (controller.isLoadingContracts.value) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppTheme.primaryGold),
                    );
                  }

                  if (controller.filteredContracts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(IconlyLight.document, size: 48, color: isDark ? Colors.white30 : Colors.grey[400]),
                          const SizedBox(height: 12),
                          Text("No contracts ready for a challan".tr),
                          const SizedBox(height: 6),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              "A challan can be created once a transporter's bid on the contract is accepted.".tr,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppTheme.primaryGold,
                    onRefresh: () => controller.fetchContracts(isRefresh: true),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: controller.filteredContracts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final c = controller.filteredContracts[index];
                        return _contractListTile(context, controller, c, isDark);
                      },
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _contractListTile(
    BuildContext context,
    AdminCreateDCController controller,
    ContractModel c,
    bool isDark,
  ) {
    final vehicleMissing = controller.vehicleMissingMessage(c.id);
    return InkWell(
      onTap: () {
        if (vehicleMissing != null) {
          // No challan without a vehicle: say whom to contact instead of selecting the contract.
          showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              key: const Key('vehicle-missing-dialog'),
              icon: const Icon(Icons.local_shipping_outlined, color: Color(0xFFD97706), size: 40),
              title: Text('Vehicle not assigned yet'.tr),
              content: Text(vehicleMissing, textAlign: TextAlign.center),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(onPressed: () => Navigator.pop(dialogContext), child: Text('OK'.tr)),
                ),
              ],
            ),
          );
          return;
        }
        controller.selectContract(c);
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF161D2B) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? const Color(0xFF2C394F) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "#${c.contractId}",
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppTheme.primaryGold,
                  ),
                ),
                Text(
                  trUnits("${c.dealQuantity} ${c.quantityUnit}"),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              c.productTitle,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              "${c.sellerName}  ➔  ${c.buyerName}",
              style: TextStyle(
                fontSize: 12,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            if (c.bagCount != null && c.bagCount! > 0) ...[
              const SizedBox(height: 4),
              // Wrap: the bags, the vehicle status and the truck number fit on a narrow phone.
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 4,
                children: [
                  Icon(Icons.inventory_2_outlined, size: 12, color: isDark ? Colors.white60 : Colors.black54),
                  const SizedBox(width: 4),
                  Text(
                    "@count Bags".trParams({'count': '${c.bagCount}'}),
                    style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                  ),
                  if (vehicleMissing != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Vehicle not assigned'.tr,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFB45309)),
                      ),
                    ),
                  ],
                  if (c.truckNumber != null && c.truckNumber!.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Icon(Icons.local_shipping_outlined, size: 12, color: isDark ? Colors.white60 : Colors.black54),
                    const SizedBox(width: 4),
                    Text(
                      c.truckNumber!,
                      style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Helper UI Components ─────────────────────────────────────────────────
  Widget _cardContainer(bool isDark, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2638) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF2C394F) : const Color(0xFFFFE0B2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool isDark,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFFC7CEDB) : const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF161D2B) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? const Color(0xFF2C394F) : const Color(0xFFE2E8F0),
            ),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLength: keyboardType == TextInputType.phone ? 10 : null,
            buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
            maxLines: maxLines,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white : Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                fontSize: 13,
                color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
              ),
              prefixIcon: Icon(icon, size: 20, color: AppTheme.primaryGold),
              // The outer Container is the only box: no theme fill or borders inside it.
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              counterText: '',
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
