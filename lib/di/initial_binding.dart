import 'package:get/get.dart';
import '../features/auth/presentation/pages/select_role/controllers/select_role_controller.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SelectRoleController>(
      () => SelectRoleController(),
      fenix: true,
    );
  }
}
