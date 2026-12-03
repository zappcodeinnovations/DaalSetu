import 'package:get/get.dart';

/// Closes the dialog on top of the screen after a save.
///
/// `Get.back()` is not enough: while a message strip is on screen, GetX 4 closes that message instead and
/// stops there, so the dialog stayed open (a "Create" button kept spinning although the save had worked).
void closeTopDialog() {
  if (Get.isDialogOpen == true) Get.key.currentState?.pop();
}
