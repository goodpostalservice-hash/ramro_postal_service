import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/features/orders/data/models/order_details_response.dart';

import '../../../../core/error/failure_mapper.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../data/models/order_history_response.dart';
import '../../data/models/update_order_request.dart';
import '../../domain/usecases/accept_order_usecase.dart';
import '../../domain/usecases/get_order_details_usecase.dart';
import '../../domain/usecases/update_order_status_usecase.dart';

class OrdersController extends GetxController {
  // USECASE_FIELDS_START

  final GetOrderDetailsUseCase getOrderDetailsUseCase;
  final UpdateOrderStatusUseCase updateOrderStatusUseCase;
  final AcceptOrderUseCase acceptOrderUseCase;
  // USECASE_FIELDS_END

  OrdersController({
    // USECASE_CONSTRUCTOR_START
    required this.getOrderDetailsUseCase,
    required this.updateOrderStatusUseCase,
    required this.acceptOrderUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isLoading = false.obs;
  final isUpdatingStatus = false.obs;
  final orderDetailsResult = OrderDetailsResponse().obs;
  final orderDetailsSnapshot = Rxn<DataSnapshot<OrderDetailsResponse>>();
  final orderDetailsError = RxnString();
  final modelValue = OrderHistoryResponse().obs;
  List<Orders> get orders => modelValue.value.orders ?? [];
  int? _activeOrderId;
  int _detailsRequestGeneration = 0;

  bool get hasCurrentOrderDetails {
    final value = orderDetailsSnapshot.value;
    return value != null &&
        !value.isStale &&
        !value.isFromCache &&
        !isLoading.value;
  }

  // API_METHODS_START
  // API_METHODS_END

  Future<void> getOrderDetails(int orderId) async {
    final requestGeneration = ++_detailsRequestGeneration;
    if (_activeOrderId != orderId) {
      _activeOrderId = orderId;
      orderDetailsSnapshot.value = null;
      orderDetailsResult.value = OrderDetailsResponse();
    }

    try {
      isLoading.value = true;
      orderDetailsError.value = null;

      final result = await getOrderDetailsUseCase(orderId);

      result.fold(
        (failure) {
          if (requestGeneration != _detailsRequestGeneration) return;
          orderDetailsError.value = failure.message;
          _markCurrentDetailsStale();
        },
        (snapshot) {
          if (requestGeneration != _detailsRequestGeneration) return;
          orderDetailsSnapshot.value = snapshot;
          orderDetailsResult.value = snapshot.data;
        },
      );
    } catch (e) {
      if (requestGeneration != _detailsRequestGeneration) return;
      final failure = FailureMapper.from(e);
      orderDetailsError.value = failure.message;
      _markCurrentDetailsStale();
    } finally {
      if (requestGeneration == _detailsRequestGeneration) {
        isLoading.value = false;
      }
    }
  }

  Future<bool> updateOrderStatus(UpdateOrderRequest request) async {
    if (!hasCurrentOrderDetails || request.orderId != _activeOrderId) {
      AppSnackbar.info( 'Refresh the order before changing its delivery status.',title: 'Refresh required');
      return false;
    }

    try {
      isUpdatingStatus.value = true;

      final result = await updateOrderStatusUseCase(request);
      return result.fold(
        (failure) {
          AppSnackbar.error(failure.message, title: 'Error');
          return false;
        },
        (response) {
          if (!response.success) {
            AppSnackbar.error(response.message, title: 'Update failed');
            return false;
          }
          final order = orderDetailsResult.value.order;
          if (order != null) {
            order.status = request.status;
            orderDetailsResult.refresh();
            orderDetailsSnapshot.value = DataSnapshot.remote(
              orderDetailsResult.value,
            );
          }
          AppSnackbar.success(response.message, title: 'Status updated');
          return true;
        },
      );
    } catch (e) {
      AppSnackbar.error(e.toString(), title: 'Error');
      return false;
    } finally {
      isUpdatingStatus.value = false;
    }
  }

  void _markCurrentDetailsStale() {
    final current = orderDetailsSnapshot.value;
    if (current == null) return;

    final stale = current.asStale();
    orderDetailsSnapshot.value = stale;
    orderDetailsResult.value = stale.data;
  }
}
