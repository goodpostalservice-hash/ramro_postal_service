import 'package:get/get.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/earning_response.dart';
import '../../data/models/today_earning_response.dart';
import '../../domain/usecases/get_today_earning_usecase.dart';
import '../../domain/usecases/get_earning_usecase.dart';

class EarningController extends GetxController {
  // USECASE_FIELDS_START

  final GetTodayEarningUseCase getTodayEarningUseCase;
  final GetEarningUseCase getEarningUseCase;
  // USECASE_FIELDS_END

  EarningController({
    // USECASE_CONSTRUCTOR_START
    required this.getTodayEarningUseCase,
    required this.getEarningUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isLoading = false.obs;
  final todayEarningSnapshot = Rxn<DataSnapshot<TodayEarningResponse>>();
  final totalEarningSnapshot = Rxn<DataSnapshot<EarningResponse>>();
  final errorMessage = RxnString();
  final todayError = RxnString();
  final totalError = RxnString();

  TodayEarningResponse get todayEarningResult =>
      todayEarningSnapshot.value?.data ?? const TodayEarningResponse();
  EarningResponse get totalEarningResult =>
      totalEarningSnapshot.value?.data ?? const EarningResponse();
  double get todayEarnings => todayEarningResult.todayEarnings ?? 0.0;
  double get totalEarnings => totalEarningResult.earnings ?? 0.0;
  bool get hasEarningsData =>
      todayEarningSnapshot.value != null || totalEarningSnapshot.value != null;

  @override
  void onReady() {
    super.onReady();
    loadEarnings();
  }

  // API_METHODS_START
  // API_METHODS_END
  Future<void> loadEarnings() async {
    try {
      isLoading.value = true;
      errorMessage.value = null;
      todayError.value = null;
      totalError.value = null;

      // Start both independent requests together while maintaining one page
      // loading lifecycle.
      final todayFuture = getTodayEarningUseCase(const NoParams());
      final totalFuture = getEarningUseCase(const NoParams());
      final todayResult = await todayFuture;
      final totalResult = await totalFuture;

      todayResult.fold(
        (failure) {
          todayError.value = failure.message;
        },
        (snapshot) {
          todayEarningSnapshot.value = snapshot;
        },
      );
      totalResult.fold(
        (failure) {
          totalError.value = failure.message;
        },
        (snapshot) {
          totalEarningSnapshot.value = snapshot;
        },
      );
      errorMessage.value = todayError.value ?? totalError.value;
    } catch (error) {
      errorMessage.value = error.toString();
    } finally {
      isLoading.value = false;
    }
  }
}
