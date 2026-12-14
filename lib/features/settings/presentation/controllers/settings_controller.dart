import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/const_keys.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';
import 'package:ramro_postal_service/routes/app_routes.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/widgets/app_snackbar.dart';
import 'package:ramro_postal_service/features/settings/data/models/terms_data.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/get_terms_and_conditions_usecase.dart';
import '../../domain/usecases/get_privacy_policy_usecase.dart';
import '../../domain/usecases/delete_my_account_usecase.dart';

class SettingsController extends GetxController {
  // USECASE_FIELDS_START

  final GetTermsAndConditionsUseCase getTermsAndConditionsUseCase;
  final GetPrivacyPolicyUseCase getPrivacyPolicyUseCase;
  final DeleteMyAccountUseCase deleteMyAccountUseCase;
  // USECASE_FIELDS_END

  SettingsController({
    // USECASE_CONSTRUCTOR_START
    required this.getTermsAndConditionsUseCase,
    required this.getPrivacyPolicyUseCase,
    required this.deleteMyAccountUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isGettingTermsAndConditions = false.obs;
  final isGettingPrivacyPolicy = false.obs;
  final isDeletingAccount = false.obs;
  final termsAndConditionsData = Rxn<TermsData>();
  final privacyPolicyData = Rxn<TermsData>();
  final termsSnapshot = Rxn<DataSnapshot<TermsData>>();
  final privacySnapshot = Rxn<DataSnapshot<TermsData>>();
  final termsError = RxnString();
  final privacyError = RxnString();

  // API_METHODS_START
  // API_METHODS_END

  @override
  onInit() {
    super.onInit();
    getTermsAndConditions();
    getPrivacyPolicy();
  }

  Future<void> getTermsAndConditions() async {
    try {
      isGettingTermsAndConditions.value = true;
      termsError.value = null;

      final result = await getTermsAndConditionsUseCase(const NoParams());

      result.fold(
        (failure) {
          _recordTermsFailure(failure.message);
        },
        (response) {
          termsSnapshot.value = response;
          termsAndConditionsData.value = response.data;
        },
      );
    } catch (e) {
      _recordTermsFailure(e.toString());
    } finally {
      isGettingTermsAndConditions.value = false;
    }
  }

  Future<void> getPrivacyPolicy() async {
    try {
      isGettingPrivacyPolicy.value = true;
      privacyError.value = null;

      final result = await getPrivacyPolicyUseCase(const NoParams());

      result.fold(
        (failure) {
          _recordPrivacyFailure(failure.message);
        },
        (response) {
          privacySnapshot.value = response;
          privacyPolicyData.value = response.data;
        },
      );
    } catch (e) {
      _recordPrivacyFailure(e.toString());
    } finally {
      isGettingPrivacyPolicy.value = false;
    }
  }

  Future<void> deleteMyAccount() async {
    try {
      isDeletingAccount.value = true;

      final result = await deleteMyAccountUseCase(const NoParams());

      await result.fold(
        (failure) async {
          Get.back(); // Close the dialog if deletion failed
          Get.snackbar('Error', failure.message);
        },
        (response) async {
          if (response.success == true) {
            await SStorageUtil.clearCurrentUserCaches();
            await Get.find<SecureStorageService>().deleteAllTokens();
            await SStorageUtil.deleteUserData();
            await SStorageUtil.deleteUserRole();
            await SStorageUtil.saveData(
              key: SConstKeys.isLoggedIn,
              value: false,
            );

            Get.snackbar('Success', response.message);
            Get.offAllNamed(AppRoutes.selectRole);
          } else {
            Get.back(); // Close the dialog if deletion failed
            Get.snackbar('Error', response.message);
          }
        },
      );
    } catch (e) {
      Get.snackbar('Error', e.toString());
    } finally {
      isDeletingAccount.value = false;
    }
  }

  void _recordTermsFailure(String message) {
    termsError.value = message;
    final snapshot = termsSnapshot.value;
    if (snapshot != null) {
      termsSnapshot.value = snapshot.asStale();
      AppSnackbar.error(message, title: 'Error');
    }
  }

  void _recordPrivacyFailure(String message) {
    privacyError.value = message;
    final snapshot = privacySnapshot.value;
    if (snapshot != null) {
      privacySnapshot.value = snapshot.asStale();
      AppSnackbar.error(message, title: 'Error');
    }
  }
}
