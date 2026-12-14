import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/core/exceptions/api_exceptions.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';

import '../../../../core/network/api_client.dart';
import '../models/available_order_response.dart';
import '../models/order_history_response.dart';
import '../models/order_details_response.dart';
import '../models/update_order_request.dart';
import '../models/update_order_response.dart';
import '../models/accept_order_request.dart';
import '../models/accept_order_response.dart';

abstract class OrdersRemoteDataSource {
  Future<List<AvailableOrderResponse>> getAvailableOrders();
  Future<OrderHistoryResponse> getOrderHistory();
  Future<OrderDetailsResponse> getOrderDetails(int orderId);
  Future<UpdateOrderResponse> updateOrderStatus(UpdateOrderRequest request);
  Future<AcceptOrderResponse> acceptOrder(AcceptOrderRequest request);
}

class OrdersRemoteDataSourceImpl implements OrdersRemoteDataSource {
  final ApiClient apiClient;
  const OrdersRemoteDataSourceImpl({required this.apiClient});
  @override
  Future<List<AvailableOrderResponse>> getAvailableOrders() async {
    final response = await apiClient.get(
      ApiConstant.availableOrder,
      needToken: true,
    );

    return AvailableOrderResponse.listFromResponse(response.data);
  }

  @override
  Future<OrderHistoryResponse> getOrderHistory() async {
    final role = SStorageUtil.getUserRole();
    if (role != 'user' && role != 'driver') {
      throw const UnauthorizedException('User session is unavailable.');
    }
    final response = await apiClient.get(
      role == 'user'
          ? ApiConstant.orderHistory
          : ApiConstant.driverOrderHistory,
      needToken: true,
      checkConnectivity: true,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
      maxRetries: 1,
    );

    return OrderHistoryResponse.fromResponse(response.data);
  }

  @override
  Future<OrderDetailsResponse> getOrderDetails(int orderId) async {
    final response = await apiClient.get(
      ApiConstant.orderDetail(orderId),
      needToken: true,
      checkConnectivity: true,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
      maxRetries: 1,
    );

    return OrderDetailsResponse.fromJson(response.data);
  }

  @override
  Future<UpdateOrderResponse> updateOrderStatus(
    UpdateOrderRequest request,
  ) async {
    final response = await apiClient.post(
      ApiConstant.updateOrderStatus,
      data: request.toJson(),
      needToken: true,
    );

    return UpdateOrderResponse.fromJson(response.data);
  }

  @override
  Future<AcceptOrderResponse> acceptOrder(AcceptOrderRequest request) async {
    final response = await apiClient.post(
      ApiConstant.acceptOrder,
      data: request.toJson(),
      needToken: true,
    );

    return AcceptOrderResponse.fromJson(response.data);
  }
}
