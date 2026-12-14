import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/order_details_response.dart';
import '../repositories/orders_repository.dart';

class GetOrderDetailsUseCase
    extends UseCase<DataSnapshot<OrderDetailsResponse>, int> {
  final OrdersRepository repository;

  GetOrderDetailsUseCase(this.repository);

  @override
  Future<Either<Failure, DataSnapshot<OrderDetailsResponse>>> call(
    int orderId,
  ) {
    return repository.getOrderDetails(orderId);
  }
}
