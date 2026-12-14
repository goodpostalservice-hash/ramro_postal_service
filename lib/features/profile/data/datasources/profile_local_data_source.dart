import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/const_keys.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/storage/account_cache_scope.dart';
import '../../../../core/storage/storage_util.dart';
import '../models/profile_cache_envelope.dart';
import '../models/profile_response.dart';

abstract interface class ProfileLocalDataSource {
  AccountCacheScope? captureAccountScope();

  Future<DataSnapshot<ProfileResponse>?> getCachedProfile({
    required AccountCacheScope? scope,
  });

  Future<void> cacheProfile(
    ProfileResponse profile, {
    required AccountCacheScope? scope,
  });

  Future<void> clearCurrentUserCache({required AccountCacheScope? scope});
}

typedef CurrentProfileUserProvider = UserData? Function();
typedef CurrentProfileRoleProvider = String? Function();

class ProfileLocalDataSourceImpl implements ProfileLocalDataSource {
  static const _maxStale = Duration(days: 7);

  final Box<dynamic> _box;
  final CurrentProfileUserProvider _currentUserProvider;
  final CurrentProfileRoleProvider _currentRoleProvider;

  ProfileLocalDataSourceImpl({
    Box<dynamic>? box,
    CurrentProfileUserProvider? currentUserProvider,
    CurrentProfileRoleProvider? currentRoleProvider,
  }) : _box = box ?? Hive.box<dynamic>(SAppStrings.application),
       _currentUserProvider = currentUserProvider ?? SStorageUtil.getUserData,
       _currentRoleProvider = currentRoleProvider ?? SStorageUtil.getUserRole;

  @override
  AccountCacheScope? captureAccountScope() {
    return AccountCacheScope.fromUser(
      _currentUserProvider(),
      role: _currentRoleProvider(),
    );
  }

  @override
  Future<DataSnapshot<ProfileResponse>?> getCachedProfile({
    required AccountCacheScope? scope,
  }) async {
    final profileScope = _validatedProfileScope(scope);
    if (profileScope == null) return null;

    final envelope = ProfileCacheEnvelope.tryFromJson(
      _box.get(profileScope.key),
    );
    if (envelope == null) return null;

    if (envelope.userScope != profileScope.userScope ||
        envelope.role != profileScope.role) {
      return null;
    }
    final age = DateTime.now().toUtc().difference(envelope.fetchedAt.toUtc());
    if (age.isNegative || age > _maxStale) {
      await _box.delete(profileScope.key);
      return null;
    }

    return DataSnapshot.cache(envelope.profile, fetchedAt: envelope.fetchedAt);
  }

  @override
  Future<void> cacheProfile(
    ProfileResponse profile, {
    required AccountCacheScope? scope,
  }) async {
    final profileScope = _validatedProfileScope(scope);
    if (profileScope == null) return;

    final envelope = ProfileCacheEnvelope(
      profile: profile,
      fetchedAt: DateTime.now().toUtc(),
      userScope: profileScope.userScope,
      role: profileScope.role,
    );
    await _box.put(profileScope.key, envelope.toJson());
  }

  @override
  Future<void> clearCurrentUserCache({
    required AccountCacheScope? scope,
  }) async {
    final profileScope = _validatedProfileScope(scope);
    if (profileScope != null) await _box.delete(profileScope.key);
  }

  _ProfileCacheScope? _validatedProfileScope(AccountCacheScope? scope) {
    final current = captureAccountScope();
    if (scope == null || scope != current) return null;

    final encodedScope = Uri.encodeComponent(
      '${scope.role}|${scope.profileIdentity}',
    );
    return _ProfileCacheScope(
      key: '${SConstKeys.profileCachePrefix}$encodedScope',
      userScope: scope.profileIdentity,
      role: scope.role,
    );
  }
}

class _ProfileCacheScope {
  final String key;
  final String userScope;
  final String role;

  const _ProfileCacheScope({
    required this.key,
    required this.userScope,
    required this.role,
  });
}
