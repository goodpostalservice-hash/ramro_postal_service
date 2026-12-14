import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../data/models/order_history_response.dart';
import '../repositories/orders_repository.dart';

class GetOrderHistoryUseCase {
  final OrdersRepository repository;

  GetOrderHistoryUseCase(this.repository);

  Future<Either<Failure, DataSnapshot<OrderHistoryResponse>>> call({
    bool forceRefresh = false,
  }) {
    return repository.getOrderHistory(forceRefresh: forceRefresh);
  }
}
