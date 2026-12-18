import 'package:daalsetu/modules/users/controller/user_controller.dart';
import 'package:daalsetu/modules/users/model/user_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// ClickUp 14yjutqh50y: User Management listed 6 users (Sub Admins too) where the web shows the
/// 3 trading users; Sub Admins / Salesmen have their own Salesman page.
class _NoFetchUserController extends UserController {
  @override
  Future<void> fetchUsers() async {}
}

UserModel _user(int id, String role) => UserModel(
      id: id,
      username: 'user$id',
      mobile: '98765432$id',
      role: role,
      isActive: true,
      kycStatus: 'approved',
      accountStatus: 'active',
      tags: [],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late UserController controller;

  setUp(() {
    Get.reset();
    controller = Get.put<UserController>(_NoFetchUserController());
    controller.users.assignAll([
      _user(1, 'buyer'),
      _user(2, 'seller'),
      _user(3, 'transporter'),
      _user(4, 'sub_admin'),
      _user(5, 'SUB_ADMIN'),
      _user(6, 'salesman'),
    ]);
  });

  tearDown(Get.reset);

  test('All lists only buyers, sellers and transporters', () {
    controller.setRole('all');
    expect(controller.filteredUsers.map((u) => u.id), [1, 2, 3]);
  });

  test('the summary counts leave out Sub Admins and Salesmen', () {
    expect(controller.totalCount, 3);
    expect(controller.activeCount, 3);
    expect(controller.kycApprovedCount, 3);
  });

  test('a search does not bring Sub Admins back', () {
    controller.setSearch('user4');
    expect(controller.filteredUsers, isEmpty);
  });
}
