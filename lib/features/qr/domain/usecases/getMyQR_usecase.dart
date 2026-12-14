import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/my_qr_response.dart';
import '../repositories/qr_repository.dart';

class GetmyqrUseCase
    extends UseCase<DataSnapshot<List<MyQRResponse>>, NoParams> {
  final QrRepository repository;

  GetmyqrUseCase(this.repository);

  @override
  Future<Either<Failure, DataSnapshot<List<MyQRResponse>>>> call(
    NoParams params,
  ) {
    return repository.getmyqr();
  }

  Future<Either<Failure, DataSnapshot<List<MyQRResponse>>>> refresh() {
    return repository.getmyqr(forceRefresh: true);
  }
}
