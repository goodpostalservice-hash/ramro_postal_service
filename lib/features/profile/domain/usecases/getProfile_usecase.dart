import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/profile_response.dart';
import '../repositories/profile_repository.dart';

class GetprofileUseCase
    extends UseCase<DataSnapshot<ProfileResponse>, NoParams> {
  final ProfileRepository repository;

  GetprofileUseCase(this.repository);

  @override
  Future<Either<Failure, DataSnapshot<ProfileResponse>>> call(NoParams params) {
    return repository.getprofile();
  }
}
