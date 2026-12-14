import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';

import '../../../../core/error/failure_mapper.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../data/models/order_history_response.dart';
import '../../domain/usecases/get_order_history_usecase.dart';

class OrderHistoryController extends GetxController {
  // USECASE_FIELDS_START
  final GetOrderHistoryUseCase getOrderHistoryUseCase;
  // USECASE_FIELDS_END

  OrderHistoryController({
    // USECASE_CONSTRUCTOR_START
    required this.getOrderHistoryUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isLoading = false.obs;
  final errorMessage = RxnString();
  final snapshot = Rxn<DataSnapshot<OrderHistoryResponse>>();
  final modelValue = OrderHistoryResponse().obs;
  List<Orders> get orders => modelValue.value.orders ?? [];
  int _requestGeneration = 0;

  // API_METHODS_START
  // API_METHODS_END
  Future<void> getOrderHistory({bool forceRefresh = false}) async {
    final requestGeneration = ++_requestGeneration;
    try {
      isLoading.value = true;
      errorMessage.value = null;

      final result = await getOrderHistoryUseCase(forceRefresh: forceRefresh);

      result.fold(
        (failure) {
          if (requestGeneration != _requestGeneration) return;
          errorMessage.value = failure.message;
          final current = snapshot.value;
          if (current == null) {
            AppSnackbar.error(failure.message, title: 'Error');
          } else {
            final stale = current.asStale();
            snapshot.value = stale;
            modelValue.value = stale.data;
          }
        },
        (resultSnapshot) {
          if (requestGeneration != _requestGeneration) return;
          snapshot.value = resultSnapshot;
          modelValue.value = resultSnapshot.data;
        },
      );
    } catch (e) {
      if (requestGeneration != _requestGeneration) return;
      final failure = FailureMapper.from(e);
      errorMessage.value = failure.message;
      final current = snapshot.value;
      if (current == null) {
        AppSnackbar.error(failure.message, title: 'Error');
      } else {
        final stale = current.asStale();
        snapshot.value = stale;
        modelValue.value = stale.data;
      }
    } finally {
      if (requestGeneration == _requestGeneration) {
        isLoading.value = false;
      }
    }
  }

  @override
  void onInit() {
    super.onInit();
    getOrderHistory();
  }
}
