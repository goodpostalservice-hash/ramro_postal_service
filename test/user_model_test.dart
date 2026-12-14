import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:ramro_postal_service/core/constants/app_strings.dart';
import 'package:ramro_postal_service/core/constants/const_keys.dart';
import 'package:ramro_postal_service/core/models/user_model.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';
import 'package:ramro_postal_service/splash.dart';

class MockPathProviderPlatform extends PathProviderPlatform {
  @override
  Future<String?> getApplicationDocumentsPath() async => '/tmp';

  @override
  Future<String?> getApplicationSupportPath() async => '/tmp';

  @override
  Future<String?> getTemporaryPath() async => '/tmp';

  @override
  Future<String?> getLibraryPath() async => '/tmp';

  @override
  Future<String?> getDownloadsPath() async => '/tmp';

  @override
  Future<List<String>?> getExternalStoragePaths({
    StorageDirectory? type,
  }) async => ['/tmp'];

  @override
  Future<String?> getExternalStoragePath() async => '/tmp';

  @override
  Future<String?> getApplicationCachePath() async => '/tmp';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Box<dynamic> applicationBox;

  setUpAll(() async {
    PathProviderPlatform.instance = MockPathProviderPlatform();
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(UserDataAdapter());
    }
    applicationBox = await Hive.openBox<dynamic>(
      SAppStrings.application,
      bytes: Uint8List(0),
    );
  });

  setUp(() => applicationBox.clear());

  tearDown(() => applicationBox.clear());

  tearDownAll(Hive.close);

  test(
    'selected role is normalized and survives profile replacement',
    () async {
      await SStorageUtil.saveUserRole(' Driver ');
      await SStorageUtil.saveUserData(
        userData: UserData(name: 'Dinesh Driver', phone: '9800000002'),
      );

      expect(SStorageUtil.getUserRole(), 'driver');
      expect(SStorageUtil.getData<String>(key: SConstKeys.userRole), 'driver');
      expect(SStorageUtil.getUserData()?.name, 'Dinesh Driver');

      await SStorageUtil.saveUserData(
        userData: UserData(name: 'Updated Driver', phone: '9800000002'),
      );

      expect(SStorageUtil.getUserRole(), 'driver');
      expect(SStorageUtil.getUserData()?.name, 'Updated Driver');
    },
  );

  test('invalid role cannot overwrite a valid selected role', () async {
    await SStorageUtil.saveUserRole('driver');

    await expectLater(
      SStorageUtil.saveUserRole('merchant'),
      throwsArgumentError,
    );

    expect(SStorageUtil.getUserRole(), 'driver');
  });

  test('legacy profile role migrates once to the dedicated key', () async {
    await SStorageUtil.saveUserData(
      userData: UserData(userType: ' Driver ', phone: '9800000002'),
    );

    expect(SStorageUtil.getData<String>(key: SConstKeys.userRole), isNull);
    expect(SStorageUtil.getUserRole(), 'driver');

    await SStorageUtil.migrateLegacyUserRole();
    await SStorageUtil.saveUserData(
      userData: UserData(name: 'Migrated Driver', phone: '9800000002'),
    );

    expect(SStorageUtil.getData<String>(key: SConstKeys.userRole), 'driver');
    expect(SStorageUtil.getUserRole(), 'driver');
  });

  test('dedicated role wins over conflicting legacy profile role', () async {
    await SStorageUtil.saveUserData(
      userData: UserData(userType: 'user', phone: '9800000001'),
    );
    await SStorageUtil.saveUserRole('driver');

    await SStorageUtil.migrateLegacyUserRole();

    expect(SStorageUtil.getUserRole(), 'driver');
  });

  test('stale login state does not bypass role selection', () {
    final splash = SplashScreenState();
    expect(
      splash.shouldGoToDashboard(
        isLoggedIn: true,
        accessToken: null,
        userRole: null,
      ),
      isFalse,
    );
  });

  test(
    'dashboard access is allowed only when login token and role are present',
    () {
      final splash = SplashScreenState();
      expect(
        splash.shouldGoToDashboard(
          isLoggedIn: true,
          accessToken: 'token',
          userRole: 'driver',
        ),
        isTrue,
      );
    },
  );

  test('an unknown role cannot restore a dashboard session', () {
    final splash = SplashScreenState();
    expect(
      splash.shouldGoToDashboard(
        isLoggedIn: true,
        accessToken: 'token',
        userRole: 'merchant',
      ),
      isFalse,
    );
  });
}
