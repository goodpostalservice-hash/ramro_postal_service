import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/user_wallet.dart';
import '../../domain/usecases/get_wallet_usecase.dart';

class WalletController extends GetxController {
  // USECASE_FIELDS_START

  final GetWalletUseCase getWalletUseCase;
  // USECASE_FIELDS_END

  WalletController({
    // USECASE_CONSTRUCTOR_START
    required this.getWalletUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isLoading = false.obs;
  final walletSnapshot = Rxn<DataSnapshot<UserWallet>>();
  final errorMessage = RxnString();

  UserWallet? get walletResult => walletSnapshot.value?.data;

  @override
  void onReady() {
    super.onReady();

    getWallet();
  }

  // API_METHODS_START
  // API_METHODS_END
  Future<void> getWallet() async {
    try {
      isLoading.value = true;
      errorMessage.value = null;

      final result = await getWalletUseCase(const NoParams());

      result.fold(
        (failure) {
          _recordLoadFailure(failure.message);
        },
        (snapshot) {
          walletSnapshot.value = snapshot;
        },
      );
    } catch (e) {
      _recordLoadFailure(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  void _recordLoadFailure(String message) {
    errorMessage.value = message;
    final snapshot = walletSnapshot.value;
    if (snapshot != null) {
      walletSnapshot.value = snapshot.asStale();
      AppSnackbar.error(message, title: 'Error');

    }
  }
}
