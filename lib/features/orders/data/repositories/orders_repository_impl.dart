import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/failure_mapper.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../domain/repositories/orders_repository.dart';
import '../datasources/orders_remote_data_source.dart';
import '../models/accept_order_request.dart';
import '../models/accept_order_response.dart';
import '../models/available_order_response.dart';
import '../models/order_details_response.dart';
import '../models/order_history_response.dart';
import '../models/update_order_request.dart';
import '../models/update_order_response.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  final OrdersRemoteDataSource remoteDataSource;
  final DateTime Function() _clock;

  OrdersRepositoryImpl({
    required this.remoteDataSource,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  @override
  Future<Either<Failure, List<AvailableOrderResponse>>>
  getAvailableOrders() async {
    try {
      final result = await remoteDataSource.getAvailableOrders();
      return Right(result);
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }

  @override
  Future<Either<Failure, DataSnapshot<OrderHistoryResponse>>> getOrderHistory({
    bool forceRefresh = false,
  }) async {
    try {
      final result = await remoteDataSource.getOrderHistory();
      return Right(DataSnapshot.remote(result, fetchedAt: _clock()));
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }

  @override
  Future<Either<Failure, DataSnapshot<OrderDetailsResponse>>> getOrderDetails(
    int orderId,
  ) async {
    try {
      final result = await remoteDataSource.getOrderDetails(orderId);
      return Right(DataSnapshot.remote(result, fetchedAt: _clock()));
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }

  @override
  Future<Either<Failure, UpdateOrderResponse>> updateOrderStatus(
    UpdateOrderRequest request,
  ) async {
    try {
      final result = await remoteDataSource.updateOrderStatus(request);
      return Right(result);
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }

  @override
  Future<Either<Failure, AcceptOrderResponse>> acceptOrder(
    AcceptOrderRequest request,
  ) async {
    try {
      final result = await remoteDataSource.acceptOrder(request);
      return Right(result);
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }
}
