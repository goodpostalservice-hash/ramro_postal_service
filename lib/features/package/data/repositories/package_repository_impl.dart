import 'package:dartz/dartz.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/core/error/failure_mapper.dart';

import '../../../../core/models/data_snapshot.dart';
import '../../domain/repositories/package_repository.dart';
import '../datasources/package_remote_data_source.dart';
import '../models/available_package.dart';

class PackageRepositoryImpl implements PackageRepository {
  final PackageRemoteDataSource remoteDataSource;

  const PackageRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, DataSnapshot<List<AvailablePackageModel>>>>
  getPacakge() async {
    try {
      return Right(DataSnapshot.remote(await remoteDataSource.getPacakge()));
    } catch (e) {
      return Left(FailureMapper.from(e));
    }
  }
}
