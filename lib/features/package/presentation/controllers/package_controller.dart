import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';

import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/available_package.dart';
import '../../domain/usecases/get_pacakge_usecase.dart';

class PackageController extends GetxController {
  // USECASE_FIELDS_START
  final GetPacakgeUseCase getPacakgeUseCase;
  // USECASE_FIELDS_END

  PackageController({
    // USECASE_CONSTRUCTOR_START
    required this.getPacakgeUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isLoading = false.obs;
  List<AvailablePackageModel> availablePackages = <AvailablePackageModel>[].obs;
  final packageSnapshot = Rxn<DataSnapshot<List<AvailablePackageModel>>>();
  final packageError = RxnString();

  // API_METHODS_START
  // API_METHODS_END
  Future<void> getPackages() async {
    try {
      isLoading.value = true;
      packageError.value = null;

      final result = await getPacakgeUseCase(const NoParams());

      result.fold(
        (failure) {
          _recordLoadFailure(failure.message);
        },
        (response) {
          packageSnapshot.value = response;
          availablePackages.assignAll(response.data);
        },
      );
    } catch (e) {
      _recordLoadFailure(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  void _recordLoadFailure(String message) {
    packageError.value = message;
    final snapshot = packageSnapshot.value;
    if (snapshot != null) {
      packageSnapshot.value = snapshot.asStale();
      AppSnackbar.error(message, title: 'Error');
    } else {
      AppSnackbar.error(message, title: 'Error');
    }
  }

  @override
  onInit() {
    super.onInit();
    getPackages();
  }
}
