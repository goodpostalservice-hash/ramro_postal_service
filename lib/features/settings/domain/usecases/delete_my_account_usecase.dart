import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../common/data/models/success_respone.dart';
import '../repositories/settings_repository.dart';

class DeleteMyAccountUseCase extends UseCase<SuccessResponse, NoParams> {
  final SettingsRepository repository;

  DeleteMyAccountUseCase(this.repository);

  @override
  Future<Either<Failure, SuccessResponse>> call(NoParams params) {
    return repository.deleteMyAccount();
  }
}
