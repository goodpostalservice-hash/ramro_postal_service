import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/terms_data.dart';
import '../repositories/settings_repository.dart';

class GetPrivacyPolicyUseCase
    extends UseCase<DataSnapshot<TermsData>, NoParams> {
  final SettingsRepository repository;

  GetPrivacyPolicyUseCase(this.repository);

  @override
  Future<Either<Failure, DataSnapshot<TermsData>>> call(NoParams params) {
    return repository.getPrivacyPolicy();
  }
}
