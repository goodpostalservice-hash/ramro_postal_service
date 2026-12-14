import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../data/models/terms_data.dart';
import '../../../common/data/models/success_respone.dart';

abstract class SettingsRepository {
  Future<Either<Failure, DataSnapshot<TermsData>>> getTermsAndConditions();

  Future<Either<Failure, DataSnapshot<TermsData>>> getPrivacyPolicy();

  Future<Either<Failure, SuccessResponse>> deleteMyAccount();
}
