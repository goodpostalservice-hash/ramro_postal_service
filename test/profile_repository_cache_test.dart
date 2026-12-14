import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/core/exceptions/api_exceptions.dart';
import 'package:ramro_postal_service/core/models/data_snapshot.dart';
import 'package:ramro_postal_service/core/storage/account_cache_scope.dart';
import 'package:ramro_postal_service/features/profile/data/datasources/profile_local_data_source.dart';
import 'package:ramro_postal_service/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:ramro_postal_service/features/profile/data/models/profile_response.dart';
import 'package:ramro_postal_service/features/profile/data/models/update_profile_request.dart';
import 'package:ramro_postal_service/features/profile/data/models/update_profile_response.dart';
import 'package:ramro_postal_service/features/profile/data/repositories/profile_repository_impl.dart';

void main() {
  late _FakeProfileRemoteDataSource remote;
  late _FakeProfileLocalDataSource local;
  late ProfileRepositoryImpl repository;

  setUp(() {
    remote = _FakeProfileRemoteDataSource();
    local = _FakeProfileLocalDataSource();
    repository = ProfileRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
    );
  });

  test('stores a successful remote profile response', () async {
    remote.profile = ProfileResponse(id: 4, firstName: 'Fresh');

    final result = await repository.getprofile();

    expect(result.isRight(), isTrue);
    final snapshot = result.getOrElse(
      () => throw StateError('Expected a profile snapshot'),
    );
    expect(snapshot.origin, DataOrigin.remote);
    expect(local.cached?.data.firstName, 'Fresh');
  });

  test('refreshes a recent profile cache from the server', () async {
    local.seed(
      ProfileResponse(id: 4, firstName: 'Recent'),
      fetchedAt: DateTime.now().subtract(const Duration(minutes: 14)),
    );
    remote.profile = ProfileResponse(id: 4, firstName: 'Remote');

    final result = await repository.getprofile();

    final snapshot = result.getOrElse(
      () => throw StateError('Expected refreshed profile data'),
    );
    expect(snapshot.data.firstName, 'Remote');
    expect(snapshot.origin, DataOrigin.remote);
    expect(snapshot.isStale, isFalse);
    expect(remote.getCalls, 1);
  });

  test('returns scoped cache when the network is unavailable', () async {
    final cachedAt = DateTime.now().subtract(const Duration(minutes: 16));
    local.seed(
      ProfileResponse(id: 4, firstName: 'Cached'),
      fetchedAt: cachedAt,
    );
    remote.getError = const NoInternetException('No internet connection');

    final result = await repository.getprofile();

    final snapshot = result.getOrElse(
      () => throw StateError('Expected cached profile data'),
    );
    expect(snapshot.data.firstName, 'Cached');
    expect(snapshot.fetchedAt, cachedAt);
    expect(snapshot.isStale, isTrue);
  });

  test('does not hide authentication errors with cached data', () async {
    local.seed(
      ProfileResponse(id: 4, firstName: 'Cached'),
      fetchedAt: DateTime.now().subtract(const Duration(minutes: 16)),
    );
    remote.getError = const UnauthorizedException('Session expired');

    final result = await repository.getprofile();

    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) => expect(failure, isA<UnauthorizedFailure>()),
      (_) => fail('Expected an authorization failure'),
    );
  });

  test('invalidates cached profile after a successful update', () async {
    local.seed(
      ProfileResponse(
        id: 4,
        firstName: 'Old',
        image: 'https://example.com/avatar.jpg',
        address: 'Old address',
      ),
    );
    remote.updateResponse = UpdateProfileResponse(
      success: true,
      data: ProfileUpdateData(firstName: 'Server name'),
    );

    final result = await repository.updateProfile(
      UpdateProfileRequest(firstName: 'Typed name', address: 'New address'),
    );

    expect(result.isRight(), isTrue);
    expect(local.cached, isNull);
  });

  test('does not report an unsuccessful update as success', () async {
    local.seed(ProfileResponse(id: 4, firstName: 'Existing'));
    remote.updateResponse = UpdateProfileResponse(
      success: false,
      message: 'Profile was not updated',
    );

    final result = await repository.updateProfile(
      UpdateProfileRequest(firstName: 'New value'),
    );

    expect(
      result.fold<Failure?>((failure) => failure, (_) => null),
      isA<ValidationFailure>(),
    );
    expect(local.cached?.data.firstName, 'Existing');
  });
}

class _FakeProfileRemoteDataSource implements ProfileRemoteDataSource {
  ProfileResponse profile = ProfileResponse();
  UpdateProfileResponse updateResponse = UpdateProfileResponse(success: true);
  Object? getError;
  Object? updateError;
  int getCalls = 0;

  @override
  Future<ProfileResponse> getprofile() async {
    getCalls++;
    if (getError case final error?) throw error;
    return profile;
  }

  @override
  Future<UpdateProfileResponse> updateProfile(
    UpdateProfileRequest request,
  ) async {
    if (updateError case final error?) throw error;
    return updateResponse;
  }
}

class _FakeProfileLocalDataSource implements ProfileLocalDataSource {
  DataSnapshot<ProfileResponse>? cached;

  void seed(ProfileResponse profile, {DateTime? fetchedAt}) {
    cached = DataSnapshot.cache(
      profile,
      fetchedAt: fetchedAt ?? DateTime.now().toUtc(),
    );
  }

  @override
  AccountCacheScope? captureAccountScope() => null;

  @override
  Future<void> cacheProfile(
    ProfileResponse profile, {
    required AccountCacheScope? scope,
  }) async => seed(profile);

  @override
  Future<void> clearCurrentUserCache({
    required AccountCacheScope? scope,
  }) async => cached = null;

  @override
  Future<DataSnapshot<ProfileResponse>?> getCachedProfile({
    required AccountCacheScope? scope,
  }) async => cached;
}
