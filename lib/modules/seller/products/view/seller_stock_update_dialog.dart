import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../services/seller_services.dart';
import '../../common/seller_ui.dart';

class SellerStockUpdateDialog {
  /// Increase / Decrease change the existing stock (another unit is converted, e.g. +12 TON on a QTL offer
  /// adds 120 QTL); Replace sets the entered quantity AND unit as the stock (12,000 TON -> 12,000 QTL),
  /// nothing is added. [currentStock] / [currentUnit] show what the offer has now.
  static void show(
    BuildContext context,
    int productId, {
    required VoidCallback onSuccess,
    String? currentStock,
    String? currentUnit,
  }) {
    final qtyCtrl = TextEditingController();
    String selectedMode = 'quantity'; // 'quantity' or 'bag_count'
    String selectedOp = 'add'; // 'add', 'subtract', 'set' (replace)
    const units = ['qtl', 'kg', 'ton'];
    final initialUnit = (currentUnit ?? '').trim().toLowerCase();
    String selectedUnit = units.contains(initialUnit) ? initialUnit : 'qtl';

    Future<void> submit() async {
      if (qtyCtrl.text.trim().isEmpty) {
        SellerUi.error("Please enter a valid stock value");
        return;
      }
      Get.back();
      try {
        Get.dialog(
          const Center(child: CircularProgressIndicator()),
          barrierDismissible: false,
        );
        final res = await SellerServices.updateOfferStock(
          productId,
          mode: selectedMode,
          operation: selectedOp,
          quantity: qtyCtrl.text.trim(),
          quantityUnit: selectedMode == 'quantity' ? selectedUnit : null,
        );
        if (Get.isDialogOpen ?? false) Get.back();
        if (res['success'] == true) {
          SellerUi.success(res['message'] ?? "Stock updated successfully");
          onSuccess();
        } else {
          SellerUi.error(res['message'] ?? "Failed to update stock");
        }
      } catch (e) {
        if (Get.isDialogOpen ?? false) Get.back();
        SellerUi.error(e);
      }
    }

    const fieldGap = SizedBox(height: 14);
    InputDecoration field(String label) => InputDecoration(
      labelText: label,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );

    // Own Dialog instead of Get.defaultDialog: even padding around the title,
    // full-width fields and two equal action buttons (QA spacing/alignment).
    Get.dialog(
      Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: StatefulBuilder(
          builder: (context, setState) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "Update Available Stock",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  if ((currentStock ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      "Current stock: $currentStock",
                      key: const Key('stock-current'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    key: const Key('stock-operation'),
                    initialValue: selectedOp,
                    isExpanded: true,
                    decoration: field("Operation"),
                    items: const [
                      DropdownMenuItem(
                        value: 'add',
                        child: Text("Increase Stock"),
                      ),
                      DropdownMenuItem(
                        value: 'subtract',
                        child: Text("Decrease Stock"),
                      ),
                      DropdownMenuItem(
                        value: 'set',
                        child: Text("Replace Quantity & Unit"),
                      ),
                    ],
                    onChanged: (val) => setState(() => selectedOp = val!),
                  ),
                  fieldGap,
                  DropdownButtonFormField<String>(
                    key: const Key('stock-measure'),
                    initialValue: selectedMode,
                    isExpanded: true,
                    decoration: field("Enter As"),
                    items: const [
                      DropdownMenuItem(
                        value: 'quantity',
                        child: Text("Quantity"),
                      ),
                      DropdownMenuItem(value: 'bag_count', child: Text("Bags")),
                    ],
                    onChanged: (val) => setState(() => selectedMode = val!),
                  ),
                  fieldGap,
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          key: const Key('stock-value'),
                          controller: qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          maxLength: 12,
                          buildCounter:
                              (
                                _, {
                                required currentLength,
                                required isFocused,
                                maxLength,
                              }) => null,
                          decoration: field(
                            selectedMode == 'bag_count' ? "Bags" : "Quantity",
                          ),
                        ),
                      ),
                      if (selectedMode == 'quantity') ...[
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            key: const Key('stock-unit'),
                            initialValue: selectedUnit,
                            isExpanded: true,
                            decoration: field("Unit"),
                            items: const [
                              DropdownMenuItem(
                                value: 'qtl',
                                child: Text("QTL"),
                              ),
                              DropdownMenuItem(value: 'kg', child: Text("KG")),
                              DropdownMenuItem(
                                value: 'ton',
                                child: Text("TON"),
                              ),
                            ],
                            onChanged: (val) =>
                                setState(() => selectedUnit = val!),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    selectedOp == 'set'
                        ? "The quantity and unit you enter replace the current stock (nothing is added)."
                        : selectedOp == 'add'
                        ? "Added to the current stock (another unit is converted)."
                        : "Taken from the current stock (another unit is converted).",
                    key: const Key('stock-hint'),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 22),
                  // Fixed 46px height for both, one-line labels: "UPDATE STOCK" wrapped
                  // to two lines and made that button taller than CANCEL.
                  SizedBox(
                    height: 46,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: submit,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              backgroundColor: Colors.amber.shade700,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const _OneLine("UPDATE STOCK"),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: Get.back,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              foregroundColor: Colors.amber.shade800,
                              side: BorderSide(color: Colors.amber.shade700),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const _OneLine("CANCEL"),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Button label kept on one line, shrinking to fit narrow screens.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
