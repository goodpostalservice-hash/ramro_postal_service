import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ramro_postal_service/core/models/user_model.dart';
import 'package:ramro_postal_service/features/profile/data/datasources/profile_local_data_source.dart';
import 'package:ramro_postal_service/features/profile/data/models/profile_cache_envelope.dart';
import 'package:ramro_postal_service/features/profile/data/models/profile_response.dart';

void main() {
  group('ProfileCacheEnvelope', () {
    test('round-trips profile data and cache metadata', () {
      final fetchedAt = DateTime.utc(2026, 7, 30, 10, 15);
      final original = ProfileCacheEnvelope(
        profile: ProfileResponse(
          id: 4,
          firstName: 'Ramro',
          phone: '9800000001',
          isOnline: true,
        ),
        fetchedAt: fetchedAt,
        userScope: 'phone:9800000001',
        role: 'user',
      );

      final restored = ProfileCacheEnvelope.tryFromJson(original.toJson());

      expect(restored, isNotNull);
      expect(
        restored!.schemaVersion,
        ProfileCacheEnvelope.currentSchemaVersion,
      );
      expect(restored.fetchedAt, fetchedAt);
      expect(restored.userScope, 'phone:9800000001');
      expect(restored.role, 'user');
      expect(restored.profile.id, 4);
      expect(restored.profile.firstName, 'Ramro');
      expect(restored.profile.isOnline, isTrue);
    });

    test('rejects records written with an unsupported schema', () {
      final json = ProfileCacheEnvelope(
        profile: ProfileResponse(id: 1),
        fetchedAt: DateTime.now(),
        userScope: 'phone:1',
        role: 'user',
      ).toJson()..['schema_version'] = 99;

      expect(ProfileCacheEnvelope.tryFromJson(json), isNull);
    });
  });

  test('profile parsing tolerates wrapped and mixed-type API fields', () {
    final profile = ProfileResponse.fromJson({
      'success': true,
      'data': {
        'user': {
          'id': '4',
          'image': {'url': 'https://example.com/avatar.jpg'},
          'address': {'full_address': 'Kathmandu, Nepal'},
          'isPhoneVerified': 1,
          'is_online': 'false',
          'current_latitude': 27.7,
        },
      },
    });

    expect(profile.id, 4);
    expect(profile.image, 'https://example.com/avatar.jpg');
    expect(profile.address, 'Kathmandu, Nepal');
    expect(profile.isPhoneVerified, isTrue);
    expect(profile.isOnline, isFalse);
    expect(profile.currentLatitude, '27.7');
  });

  group('ProfileLocalDataSource account isolation', () {
    late Directory tempDirectory;
    late Box<dynamic> box;
    UserData? currentUser;
    String? currentRole;

    setUp(() async {
      tempDirectory = await Directory.systemTemp.createTemp(
        'ramro_profile_cache_test_',
      );
      Hive.init(tempDirectory.path);
      box = await Hive.openBox<dynamic>(
        'profile_${DateTime.now().microsecondsSinceEpoch}',
      );
    });

    tearDown(() async {
      await box.close();
      await tempDirectory.delete(recursive: true);
    });

    test('does not share cached profiles between users or roles', () async {
      final dataSource = ProfileLocalDataSourceImpl(
        box: box,
        currentUserProvider: () => currentUser,
        currentRoleProvider: () => currentRole,
      );

      currentRole = 'user';
      currentUser = UserData(phone: '9800000001');
      final firstUserScope = dataSource.captureAccountScope();
      await dataSource.cacheProfile(
        ProfileResponse(firstName: 'First user'),
        scope: firstUserScope,
      );

      currentUser = UserData(phone: '9800000002');
      final secondUserScope = dataSource.captureAccountScope();
      expect(await dataSource.getCachedProfile(scope: secondUserScope), isNull);
      await dataSource.cacheProfile(
        ProfileResponse(firstName: 'Second user'),
        scope: secondUserScope,
      );

      currentRole = 'driver';
      currentUser = UserData(phone: '9800000001');
      expect(
        await dataSource.getCachedProfile(
          scope: dataSource.captureAccountScope(),
        ),
        isNull,
      );

      currentRole = 'user';
      currentUser = UserData(phone: '9800000001');
      expect(
        (await dataSource.getCachedProfile(
          scope: firstUserScope,
        ))?.data.firstName,
        'First user',
      );
    });

    test('does not create a shared cache when identity is missing', () async {
      final dataSource = ProfileLocalDataSourceImpl(
        box: box,
        currentUserProvider: () => currentUser,
        currentRoleProvider: () => currentRole,
      );
      currentRole = 'user';
      currentUser = UserData();
      final scope = dataSource.captureAccountScope();

      await dataSource.cacheProfile(
        ProfileResponse(firstName: 'Unknown'),
        scope: scope,
      );

      expect(await dataSource.getCachedProfile(scope: scope), isNull);
      expect(box.isEmpty, isTrue);
    });

    test('evicts profile data older than seven days', () async {
      final dataSource = ProfileLocalDataSourceImpl(
        box: box,
        currentUserProvider: () => currentUser,
        currentRoleProvider: () => currentRole,
      );
      currentRole = 'user';
      currentUser = UserData(phone: '9800000001');
      final scope = dataSource.captureAccountScope();
      await dataSource.cacheProfile(
        ProfileResponse(firstName: 'Old'),
        scope: scope,
      );

      final key = box.keys.single;
      final raw = Map<String, dynamic>.from(box.get(key) as Map);
      raw['fetched_at'] = DateTime.now()
          .subtract(const Duration(days: 8))
          .millisecondsSinceEpoch;
      await box.put(key, raw);

      expect(await dataSource.getCachedProfile(scope: scope), isNull);
      expect(box.isEmpty, isTrue);
    });

    test(
      'ignores an in-flight profile cache result after account switch',
      () async {
        final dataSource = ProfileLocalDataSourceImpl(
          box: box,
          currentUserProvider: () => currentUser,
          currentRoleProvider: () => currentRole,
        );
        currentRole = 'user';
        currentUser = UserData(phone: '9800000001');
        final firstScope = dataSource.captureAccountScope();

        currentUser = UserData(phone: '9800000002');
        final secondScope = dataSource.captureAccountScope();
        await dataSource.cacheProfile(
          ProfileResponse(firstName: 'Second user'),
          scope: secondScope,
        );

        await dataSource.cacheProfile(
          ProfileResponse(firstName: 'Late first-user response'),
          scope: firstScope,
        );
        await dataSource.clearCurrentUserCache(scope: firstScope);

        expect(
          (await dataSource.getCachedProfile(
            scope: secondScope,
          ))?.data.firstName,
          'Second user',
        );
        expect(box.length, 1);
      },
    );
  });
}
