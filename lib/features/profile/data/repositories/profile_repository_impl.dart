import '../../../../core/error/failure_mapper.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/storage/read_through_cache.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_local_data_source.dart';
import '../datasources/profile_remote_data_source.dart';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../models/profile_response.dart';
import '../models/update_profile_request.dart';
import '../models/update_profile_response.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource remoteDataSource;
  final ProfileLocalDataSource localDataSource;

  const ProfileRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, DataSnapshot<ProfileResponse>>> getprofile() {
    final scope = localDataSource.captureAccountScope();
    return readThroughCache<ProfileResponse>(
      fetchRemote: remoteDataSource.getprofile,
      readCache: () => localDataSource.getCachedProfile(scope: scope),
      writeCache: (profile) =>
          localDataSource.cacheProfile(profile, scope: scope),
    );
  }

  @override
  Future<Either<Failure, UpdateProfileResponse>> updateProfile(
    UpdateProfileRequest request,
  ) async {
    final scope = localDataSource.captureAccountScope();
    try {
      final result = await remoteDataSource.updateProfile(request);
      if (result.success != true) {
        return Left(
          ValidationFailure(result.message ?? 'Unable to update profile.'),
        );
      }
      try {
        await localDataSource.clearCurrentUserCache(scope: scope);
      } catch (_) {
        // The successful remote update remains authoritative.
      }
      return Right(result);
    } catch (error) {
      return Left(FailureMapper.from(error));
    }
  }
}
