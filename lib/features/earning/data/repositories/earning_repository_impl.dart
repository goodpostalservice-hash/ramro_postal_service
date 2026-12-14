import '../../domain/repositories/earning_repository.dart';
import '../datasources/earning_remote_data_source.dart';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/failure_mapper.dart';
import '../../../../core/models/data_snapshot.dart';
import '../models/today_earning_response.dart';
import '../models/earning_response.dart';

class EarningRepositoryImpl implements EarningRepository {
  final EarningRemoteDataSource remoteDataSource;
  const EarningRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, DataSnapshot<TodayEarningResponse>>>
  getTodayEarning() async {
    try {
      return Right(
        DataSnapshot.remote(await remoteDataSource.getTodayEarning()),
      );
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }

  @override
  Future<Either<Failure, DataSnapshot<EarningResponse>>> getEarning() async {
    try {
      return Right(DataSnapshot.remote(await remoteDataSource.getEarning()));
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }
}
