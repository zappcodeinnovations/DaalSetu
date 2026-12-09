import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:daalsetu/widgets/dialog_action_pair.dart';
import '../../../../services/seller_services.dart';
import '../../../../network/api_client.dart';
import '../model/seller_brand_model.dart';
import '../model/seller_tag_model.dart';
import '../../common/seller_ui.dart';
import '../../../../utils/app_snackbar.dart';
import 'package:daalsetu/utils/background_refresh.dart';

class SellerMasterController extends GetxController {
  var isLoading = false.obs;
  var brandsList = <SellerBrandModel>[].obs;
  var categoryTreeList = <dynamic>[].obs;
  var tagsList = <SellerTagModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchAllMasters();
  }

  Future<void> fetchAllMasters() async {
    if (!BackgroundRefresh.active) isLoading.value = true;
    var failed = false;
    final results =
        await Future.wait<Object>([
          SellerServices.getBrandsList(),
          SellerServices.getCategoryTree(),
          SellerServices.getTagsList(),
        ]).catchError((Object error) {
          failed = true;
          AppSnackbar.snackbar(
            "Could not load master data",
            ApiClient.userFriendlyErrorMessage(error.toString()),
            snackPosition: SnackPosition.BOTTOM,
          );
          return <Object>[<dynamic>[], <dynamic>[], <dynamic>[]];
        });
    // A background reload that failed keeps the lists on screen.
    if (failed && BackgroundRefresh.active) return;
    final brandsData = results[0] as List;
    final treeData = results[1] as List;
    final tagsData = results[2] as List;
    brandsList.assignAll(
      brandsData.whereType<Map>().map(
        (e) => SellerBrandModel.fromJson(Map<String, dynamic>.from(e)),
      ),
    );
    categoryTreeList.assignAll(treeData);
    // Newest first, so a tag just created is on top.
    tagsList.assignAll(
      tagsData
          .whereType<Map>()
          .map((e) => SellerTagModel.fromJson(Map<String, dynamic>.from(e)))
          .toList()
        ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0)),
    );
    isLoading.value = false;
  }

  Future<void> createBrand(
    String name, {
    String? description,
    String? status,
    List<int> categoryIds = const [],
  }) async {
    try {
      Get.dialog(
        const Center(child: CircularProgressIndicator()),
        barrierDismissible: false,
      );
      final res = await SellerServices.createBrand(
        name,
        description: description,
        status: status,
        categoryIds: categoryIds,
      );
      if (Get.isDialogOpen ?? false) Get.back();

      AppSnackbar.snackbar(
        "Success",
        res['message'] ?? "Brand created successfully",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
      fetchAllMasters();
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      AppSnackbar.snackbar(
        "Error",
        ApiClient.userFriendlyErrorMessage(e.toString()),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> editBrand(SellerBrandModel brand) async {
    if (brand.id == null) return;
    final controller = TextEditingController(text: brand.name ?? '');
    final name = await Get.dialog<String>(
      AlertDialog(
        title: const Text(
          "Edit Brand",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: "Brand name",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Get.back(), child: const Text("Cancel")),
            primary: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: SellerUi.primary),
              onPressed: () => Get.back(result: controller.text.trim()),
              child: const Text("Save", style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || name == brand.name) return;
    final result = await SellerUi.run(
      () => SellerServices.updateBrand(brand.id!, name),
    );
    if (result != null) fetchAllMasters();
  }

  Future<void> deleteBrand(SellerBrandModel brand) async {
    if (brand.id == null) return;
    final ok = await SellerUi.confirm(
      "Delete Brand",
      "Delete brand \"${brand.name}\"?",
      confirmText: "Delete",
      color: Colors.red,
    );
    if (!ok) return;
    final result = await SellerUi.run(
      () => SellerServices.deleteBrand(brand.id!),
    );
    if (result != null) fetchAllMasters();
  }

  Future<void> editTag(SellerTagModel tag) async {
    if (tag.id == null) return;
    final controller = TextEditingController(text: tag.name ?? '');
    final name = await Get.dialog<String>(
      AlertDialog(
        title: const Text(
          "Edit Tag",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: "Tag name",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          DialogActionPair(
            cancel: OutlinedButton(onPressed: () => Get.back(), child: const Text("Cancel")),
            primary: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: SellerUi.primary),
              onPressed: () => Get.back(result: controller.text.trim()),
              child: const Text("Save", style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || name == tag.name) return;
    final result = await SellerUi.run(
      () => SellerServices.updateTag(tag.id!, name),
    );
    if (result != null) fetchAllMasters();
  }

  /// Tags assigned to users are refused by the server (no force delete from the app).
  Future<void> deleteTag(SellerTagModel tag) async {
    if (tag.id == null) return;
    final ok = await SellerUi.confirm(
      "Delete Tag",
      "Delete tag \"${tag.name}\"?",
      confirmText: "Delete",
      color: Colors.red,
    );
    if (!ok) return;
    final result = await SellerUi.run(() => SellerServices.deleteTag(tag.id!));
    if (result != null) fetchAllMasters();
  }

  Future<void> createTag(String name) async {
    try {
      Get.dialog(
        const Center(child: CircularProgressIndicator()),
        barrierDismissible: false,
      );
      final res = await SellerServices.createTag(name);
      if (Get.isDialogOpen ?? false) Get.back();

      AppSnackbar.snackbar(
        "Success",
        res['message'] ?? "Tag created successfully",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
      fetchAllMasters();
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      final message = ApiClient.userFriendlyErrorMessage(e.toString());
      if (message.toLowerCase().contains('already exists')) {
        AppSnackbar.showNotice('This quality tag already exists.');
        return;
      }
      AppSnackbar.snackbar(
        "Error",
        message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }
}
