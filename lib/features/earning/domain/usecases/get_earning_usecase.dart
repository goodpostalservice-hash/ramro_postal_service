import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/earning_response.dart';
import '../repositories/earning_repository.dart';

class GetEarningUseCase
    extends UseCase<DataSnapshot<EarningResponse>, NoParams> {
  final EarningRepository repository;

  GetEarningUseCase(this.repository);

  @override
  Future<Either<Failure, DataSnapshot<EarningResponse>>> call(NoParams params) {
    return repository.getEarning();
  }
}
