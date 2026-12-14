import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_remote_data_source.dart';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/failure_mapper.dart';
import '../../../../core/models/data_snapshot.dart';
import '../models/terms_data.dart';
import '../../../common/data/models/success_respone.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsRemoteDataSource remoteDataSource;

  const SettingsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, DataSnapshot<TermsData>>> getTermsAndConditions() =>
      _fetch(remoteDataSource.getTermsAndConditions);

  @override
  Future<Either<Failure, DataSnapshot<TermsData>>> getPrivacyPolicy() =>
      _fetch(remoteDataSource.getPrivacyPolicy);

  Future<Either<Failure, DataSnapshot<TermsData>>> _fetch(
    Future<TermsData> Function() request,
  ) async {
    try {
      return Right(DataSnapshot.remote(await request()));
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }

  @override
  Future<Either<Failure, SuccessResponse>> deleteMyAccount() async {
    try {
      final result = await remoteDataSource.deleteMyAccount();
      return Right(result);
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }
}
