import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../data/models/terms_data.dart';
import '../../data/models/privacy_data.dart';
import '../../../common/data/models/success_respone.dart';

abstract class SettingsRepository {
  Future<Either<Failure, TermsData>> getTermsAndConditions();

  Future<Either<Failure, PrivacyData>> getPrivacyPolicy();

  Future<Either<Failure, SuccessResponse>> deleteMyAccount();
}
