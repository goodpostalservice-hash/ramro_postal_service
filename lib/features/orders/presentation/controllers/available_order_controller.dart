import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/accept_order_request.dart';
import '../../data/models/available_order_response.dart';
import '../../domain/usecases/accept_order_usecase.dart';
import '../../domain/usecases/get_available_orders_usecase.dart';

class AvailableOrderController extends GetxController {
  // USECASE_FIELDS_START
  final GetAvailableOrdersUseCase getAvailableOrdersUseCase;
  final AcceptOrderUseCase acceptOrderUseCase;
  // USECASE_FIELDS_END

  AvailableOrderController({
    // USECASE_CONSTRUCTOR_START
    required this.getAvailableOrdersUseCase,
    required this.acceptOrderUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isLoading = false.obs;
  final orders = <AvailableOrderResponse>[].obs;
  final errorMessage = RxnString();
  final acceptingOrderIds = <int>{}.obs;

  bool isAccepting(int orderId) => acceptingOrderIds.contains(orderId);

  // API_METHODS_START
  // API_METHODS_END
  Future<void> getAvailableOrders() async {
    try {
      isLoading.value = true;
      errorMessage.value = null;

      final result = await getAvailableOrdersUseCase(const NoParams());

      result.fold(
        (failure) {
          errorMessage.value = failure.message;
        },
        (response) {
          orders.assignAll(response);
        },
      );
    } catch (error) {
      errorMessage.value = error.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> acceptOrder(int orderId) async {
    if (isAccepting(orderId)) return false;

    try {
      acceptingOrderIds.add(orderId);
      final result = await acceptOrderUseCase(
        AcceptOrderRequest(orderId: orderId),
      );

      return result.fold(
        (failure) {
          AppSnackbar.error(failure.message);
          return false;
        },
        (response) {
          if (!response.success) {
            AppSnackbar.error(response.message);
            return false;
          }

          orders.removeWhere((order) => order.id == orderId);
          AppSnackbar.success(response.message, title: 'Order Accepted');
          return true;
        },
      );
    } catch (error) {
      AppSnackbar.error('Unable to accept order');
      return false;
    } finally {
      acceptingOrderIds.remove(orderId);
    }
  }

  @override
  void onInit() {
    super.onInit();
    getAvailableOrders();
  }
}
