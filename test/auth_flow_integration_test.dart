import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ramro_postal_service/core/constants/app_strings.dart';
import 'package:ramro_postal_service/core/constants/const_keys.dart';
import 'package:ramro_postal_service/core/models/user_model.dart';
import 'package:ramro_postal_service/core/network/api_client.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';
import 'package:ramro_postal_service/core/storage/token_provider.dart';
import 'package:ramro_postal_service/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ramro_postal_service/features/auth/data/models/login_request.dart';
import 'package:ramro_postal_service/features/auth/data/models/otp_check_request.dart';
import 'package:ramro_postal_service/features/auth/data/models/register_request.dart';
import 'package:ramro_postal_service/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/check_otp_usecase.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/login_usecase.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/register_usecase.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/resend_otp_usecase.dart';
import 'package:ramro_postal_service/features/auth/presentation/controllers/auth_controller.dart';
import 'package:ramro_postal_service/features/auth/presentation/pages/otp.dart';
import 'package:ramro_postal_service/routes/app_routes.dart';

const _baseUrl = 'https://auth.example.test/api';
const _startRoute = '/auth-test';
const _userPhone = '9800000001';
const _driverPhone = '9800000002';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Box<dynamic> applicationBox;

  setUpAll(() async {
    dotenv.loadFromString(envString: 'BASE_URL=$_baseUrl');
    Hive.init(null);
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(UserDataAdapter());
    }
    applicationBox = await Hive.openBox<dynamic>(
      SAppStrings.application,
      bytes: Uint8List(0),
    );
  });

  setUp(() async {
    Get.testMode = true;
    OTPScreen.phone = '';
    await applicationBox.clear();
  });

  tearDown(() async {
    Get.reset();
    await applicationBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
  });

  testWidgets(
    'verified user logs in, persists a session, reaches dashboard, and logs out',
    (tester) async {
      final adapter = _QueueHttpClientAdapter([
        _jsonResponse(
          _verifiedLoginResponse(
            token: 'user-access-token',
            phone: _userPhone,
            role: 'user',
            firstName: 'Uma',
            lastName: 'User',
          ),
        ),
        _jsonResponse({'success': true, 'message': 'Logged out successfully.'}),
      ]);
      final harness = _buildController(adapter);
      final controller = harness.controller;
      await _pumpAuthShell(tester);
      await SStorageUtil.saveUserRole('user');

      final request = LoginRequest(
        phone: _userPhone,
        countryCode: '977',
        currentLatitude: '27.223',
        currentLongitude: '89.66',
        ipAddress: '192.0.2.10',
        macAddress: 'user-device-id',
      );
      final loginFuture = controller.login(request);
      await _pumpUntil(tester, () => adapter.requests.length == 1);
      await loginFuture;
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.uri, Uri.parse('$_baseUrl/login'));
      expect(adapter.requests.single.body, {
        'phone': _userPhone,
        'country_code': '977',
        'current_latitude': '27.223',
        'current_longitude': '89.66',
        'ip_address': '192.0.2.10',
        'mac_address': 'user-device-id',
      });
      expect(adapter.requests.single.authorization, isNull);
      expect(find.text('dashboard'), findsOneWidget);
      expect(harness.tokenProvider.token, 'user-access-token');
      expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isTrue);
      expect(SStorageUtil.getUserData()?.name, 'Uma User');
      expect(SStorageUtil.getUserData()?.phone, _userPhone);
      expect(SStorageUtil.getUserRole(), 'user');
      expect(controller.isLoading.value, isFalse);

      const accountCacheKey = 'saved_addresses_v1_user_$_userPhone';
      const publicCacheKey = 'package_cache_v1';
      await applicationBox.put(accountCacheKey, <dynamic>[]);
      await applicationBox.put(publicCacheKey, {'packages': <dynamic>[]});

      final logoutFuture = controller.logout();
      await _pumpUntil(tester, () => adapter.requests.length == 2);
      await logoutFuture;
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(2));
      final logout = adapter.requests.last;
      expect(logout.method, 'GET');
      expect(logout.uri, Uri.parse('$_baseUrl/logout'));
      expect(logout.body, isNull);
      expect(logout.authorization, 'Bearer user-access-token');
      expect(find.text('select role'), findsOneWidget);
      expect(harness.tokenProvider.token, isNull);
      expect(SStorageUtil.getUserData(), isNull);
      expect(SStorageUtil.getUserRole(), isNull);
      expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isFalse);
      expect(applicationBox.containsKey(accountCacheKey), isFalse);
      expect(applicationBox.containsKey(publicCacheKey), isTrue);
      expect(controller.isLoggingOut.value, isFalse);
      expect(adapter.remainingResponses, 0);
    },
  );

  testWidgets(
    'new user completes OTP and registration before reaching the dashboard',
    (tester) async {
      final adapter = _QueueHttpClientAdapter([
        _jsonResponse({
          'success': true,
          'message': 'OTP verification required.',
          'is_verified': false,
          'verification': {'phone': false, 'kyc': false},
        }),
        _jsonResponse(
          _otpResponse(
            token: 'pre-registration-token',
            phone: '9811111111',
            role: 'user',
            firstName: 'Naya',
            lastName: 'User',
            kycVerified: false,
          ),
        ),
        _jsonResponse(
          _registrationResponse(
            token: 'registered-user-token',
            phone: '9811111111',
            firstName: 'Naya',
            lastName: 'User',
          ),
        ),
      ]);
      final harness = _buildController(adapter);
      final controller = harness.controller;
      await _pumpAuthShell(tester);
      await SStorageUtil.saveUserRole('user');

      final loginFuture = controller.login(
        LoginRequest(
          phone: '9811111111',
          countryCode: '977',
          currentLatitude: '27.223',
          currentLongitude: '89.66',
          ipAddress: '192.0.2.11',
          macAddress: 'new-user-device-id',
        ),
      );
      await _pumpUntil(tester, () => adapter.requests.length == 1);
      await loginFuture;
      await tester.pumpAndSettle();

      expect(adapter.requests[0].uri, Uri.parse('$_baseUrl/login'));
      expect(find.text('otp'), findsOneWidget);
      expect(OTPScreen.phone, '9811111111');
      expect(harness.tokenProvider.token, isNull);

      final otpFuture = controller.checkOtp(
        OtpCheckRequest(otp: '654321', phone: '9811111111'),
      );
      await _pumpUntil(tester, () => adapter.requests.length == 2);
      await otpFuture;
      await tester.pumpAndSettle();

      expect(adapter.requests[1].uri, Uri.parse('$_baseUrl/check-otp'));
      expect(adapter.requests[1].body, {
        'otp': '654321',
        'phone': '9811111111',
      });
      expect(find.text('register'), findsOneWidget);
      expect(harness.tokenProvider.token, isNull);
      expect(controller.isVerifying.value, isFalse);

      const registration = RegisterRequest(
        firstName: 'Naya',
        lastName: 'User',
        email: 'naya@example.test',
        countryCode: '977',
        phone: '9811111111',
      );
      final registrationFuture = controller.register(registration);
      expect(controller.isRegistering.value, isTrue);
      await _pumpUntil(tester, () => adapter.requests.length == 3);
      await registrationFuture;
      await tester.pumpAndSettle();

      expect(adapter.requests[2].uri, Uri.parse('$_baseUrl/register'));
      expect(adapter.requests[2].body, {
        'first_name': 'Naya',
        'last_name': 'User',
        'email': 'naya@example.test',
        'country_code': '977',
        'phone': '9811111111',
      });
      expect(find.text('dashboard'), findsOneWidget);
      expect(harness.tokenProvider.token, 'registered-user-token');
      expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isTrue);
      expect(SStorageUtil.getUserData()?.name, 'Naya User');
      expect(SStorageUtil.getUserRole(), 'user');
      expect(controller.isRegistering.value, isFalse);
      expect(adapter.remainingResponses, 0);
    },
  );

  testWidgets(
    'verified driver login preserves the selected role when user_type is absent',
    (tester) async {
      final adapter = _QueueHttpClientAdapter([
        _jsonResponse(
          _verifiedLoginResponse(
            token: 'driver-login-token',
            phone: _driverPhone,
            role: 'driver',
            firstName: 'Dinesh',
            lastName: 'Driver',
            includeRole: false,
          ),
        ),
      ]);
      final harness = _buildController(adapter);
      final controller = harness.controller;
      await _pumpAuthShell(tester);
      await SStorageUtil.saveUserRole('driver');

      final loginFuture = controller.login(
        LoginRequest(
          phone: _driverPhone,
          countryCode: '977',
          currentLatitude: '27.223',
          currentLongitude: '89.66',
          ipAddress: '192.0.2.21',
          macAddress: 'verified-driver-device-id',
        ),
      );
      await _pumpUntil(tester, () => adapter.requests.length == 1);
      await loginFuture;
      await tester.pumpAndSettle();

      expect(adapter.requests.single.uri, Uri.parse('$_baseUrl/driver/login'));
      expect(find.text('dashboard'), findsOneWidget);
      expect(harness.tokenProvider.token, 'driver-login-token');
      expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isTrue);
      expect(SStorageUtil.getUserData()?.phone, _driverPhone);
      expect(SStorageUtil.getUserRole(), 'driver');
      expect(controller.isLoading.value, isFalse);
      expect(adapter.remainingResponses, 0);
    },
  );

  testWidgets(
    'verified driver login preserves the selected role when user_type is empty',
    (tester) async {
      final adapter = _QueueHttpClientAdapter([
        _jsonResponse(
          _verifiedLoginResponse(
            token: 'driver-empty-role-token',
            phone: _driverPhone,
            role: 'driver',
            firstName: 'Dinesh',
            lastName: 'Driver',
            roleValue: '',
          ),
        ),
      ]);
      final harness = _buildController(adapter);
      final controller = harness.controller;
      await _pumpAuthShell(tester);
      await SStorageUtil.saveUserRole('driver');

      final loginFuture = controller.login(
        LoginRequest(
          phone: _driverPhone,
          countryCode: '977',
          currentLatitude: '27.223',
          currentLongitude: '89.66',
          ipAddress: '192.0.2.22',
          macAddress: 'empty-role-driver-device-id',
        ),
      );
      await _pumpUntil(tester, () => adapter.requests.length == 1);
      await loginFuture;
      await tester.pumpAndSettle();

      expect(adapter.requests.single.uri, Uri.parse('$_baseUrl/driver/login'));
      expect(find.text('dashboard'), findsOneWidget);
      expect(harness.tokenProvider.token, 'driver-empty-role-token');
      expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isTrue);
      expect(SStorageUtil.getUserData()?.phone, _driverPhone);
      expect(SStorageUtil.getUserRole(), 'driver');
      expect(controller.isLoading.value, isFalse);
      expect(adapter.remainingResponses, 0);
    },
  );

  testWidgets('driver login rejects an explicit conflicting response role', (
    tester,
  ) async {
    final adapter = _QueueHttpClientAdapter([
      _jsonResponse(
        _verifiedLoginResponse(
          token: 'must-not-be-saved',
          phone: _driverPhone,
          role: 'driver',
          firstName: 'Dinesh',
          lastName: 'Driver',
          roleValue: 'user',
        ),
      ),
    ]);
    final harness = _buildController(adapter);
    final controller = harness.controller;
    await _pumpAuthShell(tester);
    await SStorageUtil.saveUserRole('driver');

    final loginFuture = controller.login(
      LoginRequest(
        phone: _driverPhone,
        countryCode: '977',
        currentLatitude: '27.223',
        currentLongitude: '89.66',
        ipAddress: '192.0.2.23',
        macAddress: 'conflicting-role-driver-device-id',
      ),
    );
    await _pumpUntil(tester, () => adapter.requests.length == 1);
    await loginFuture;
    await tester.pump();

    expect(adapter.requests.single.uri, Uri.parse('$_baseUrl/driver/login'));
    expect(find.text('auth start'), findsOneWidget);
    expect(harness.tokenProvider.token, isNull);
    expect(SStorageUtil.getUserRole(), 'driver');
    expect(SStorageUtil.getUserData(), isNull);
    expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isNot(true));
    expect(controller.isLoading.value, isFalse);
  });

  testWidgets('login fails closed when no role was selected', (tester) async {
    final adapter = _QueueHttpClientAdapter([]);
    final harness = _buildController(adapter);
    final controller = harness.controller;
    await _pumpAuthShell(tester);

    final loginFuture = controller.login(
      LoginRequest(
        phone: _driverPhone,
        countryCode: '977',
        currentLatitude: '27.223',
        currentLongitude: '89.66',
        ipAddress: '192.0.2.24',
        macAddress: 'missing-role-device-id',
      ),
    );
    await tester.pump();
    await loginFuture;

    expect(adapter.requests, isEmpty);
    expect(find.text('auth start'), findsOneWidget);
    expect(harness.tokenProvider.token, isNull);
    expect(SStorageUtil.getUserData(), isNull);
    expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isNot(true));
    expect(controller.isLoading.value, isFalse);
  });

  testWidgets('phone verification takes priority over KYC state', (
    tester,
  ) async {
    final adapter = _QueueHttpClientAdapter([
      _jsonResponse({
        'success': true,
        'message': 'An OTP has been sent to your phone for verification.',
        'is_verified': false,
        'verification': {'phone': false, 'kyc': true},
        'data': <dynamic>[],
      }),
    ]);
    final harness = _buildController(adapter);
    final controller = harness.controller;
    await _pumpAuthShell(tester);
    await SStorageUtil.saveUserRole('driver');

    final loginFuture = controller.login(
      LoginRequest(
        phone: _driverPhone,
        countryCode: '977',
        currentLatitude: '27.223',
        currentLongitude: '89.66',
        ipAddress: '192.0.2.25',
        macAddress: 'otp-challenge-device-id',
      ),
    );
    await _pumpUntil(tester, () => adapter.requests.length == 1);
    await loginFuture;
    await tester.pumpAndSettle();

    expect(find.text('otp'), findsOneWidget);
    expect(find.text('register'), findsNothing);
    expect(OTPScreen.phone, _driverPhone);
    expect(harness.tokenProvider.token, isNull);
    expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isNot(true));
    expect(controller.isLoading.value, isFalse);
    expect(adapter.remainingResponses, 0);
  });

  testWidgets('success false never opens OTP even when phone is unverified', (
    tester,
  ) async {
    final adapter = _QueueHttpClientAdapter([
      _jsonResponse({
        'success': false,
        'message': 'This device cannot be verified.',
        'error_code': 'DEVICE_NOT_REGISTERED',
        'is_verified': false,
        'verification': {'phone': false, 'kyc': true},
      }),
    ]);
    final harness = _buildController(adapter);
    final controller = harness.controller;
    await _pumpAuthShell(tester);
    await SStorageUtil.saveUserRole('driver');

    final loginFuture = controller.login(
      LoginRequest(
        phone: _driverPhone,
        countryCode: '977',
        currentLatitude: '27.223',
        currentLongitude: '89.66',
        ipAddress: '192.0.2.26',
        macAddress: 'rejected-device-id',
      ),
    );
    await _pumpUntil(tester, () => adapter.requests.length == 1);
    await loginFuture;
    await tester.pump();

    expect(adapter.requests, hasLength(1));
    expect(find.text('auth start'), findsOneWidget);
    expect(find.text('otp'), findsNothing);
    expect(find.text('register'), findsNothing);
    expect(find.text('dashboard'), findsNothing);
    expect(OTPScreen.phone, isEmpty);
    expect(controller.errorCode.value, 'DEVICE_NOT_REGISTERED');
    expect(controller.errors, isEmpty);
    expect(harness.tokenProvider.token, isNull);
    expect(SStorageUtil.getUserData(), isNull);
    expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isNot(true));
  });

  testWidgets(
    'validation failure exposes every field error without navigation',
    (tester) async {
      final adapter = _QueueHttpClientAdapter([
        _jsonResponse({
          'success': false,
          'message': 'Validation failed.',
          'error_code': 'VALIDATION_ERROR',
          'errors': {
            'phone': ['The phone field is required.'],
            'country_code': ['The country code is invalid.'],
          },
        }, statusCode: 422),
      ]);
      final harness = _buildController(adapter);
      final controller = harness.controller;
      await _pumpAuthShell(tester);
      await SStorageUtil.saveUserRole('user');

      final loginFuture = controller.login(
        LoginRequest(
          phone: '',
          countryCode: '',
          currentLatitude: '27.223',
          currentLongitude: '89.66',
          ipAddress: '192.0.2.29',
          macAddress: 'validation-device-id',
        ),
      );
      await _pumpUntil(tester, () => adapter.requests.length == 1);
      await loginFuture;
      await tester.pump();

      expect(find.text('auth start'), findsOneWidget);
      expect(find.text('otp'), findsNothing);
      expect(find.text('register'), findsNothing);
      expect(find.text('dashboard'), findsNothing);
      expect(controller.errorCode.value, 'VALIDATION_ERROR');
      expect(controller.errors, {
        'phone': ['The phone field is required.'],
        'country_code': ['The country code is invalid.'],
      });
      expect(harness.tokenProvider.token, isNull);
      expect(
        SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn),
        isNot(true),
      );
    },
  );

  testWidgets(
    'phone verified user opens registration KYC with phone argument',
    (tester) async {
      const phone = '9812345678';
      final adapter = _QueueHttpClientAdapter([
        _jsonResponse({
          'success': true,
          'message': 'Complete account verification.',
          'is_verified': false,
          'verification': {'phone': true, 'kyc': false},
        }),
      ]);
      final harness = _buildController(adapter);
      final controller = harness.controller;
      await _pumpAuthShell(tester);
      await SStorageUtil.saveUserRole('user');

      final loginFuture = controller.login(
        LoginRequest(
          phone: phone,
          countryCode: '977',
          currentLatitude: '27.223',
          currentLongitude: '89.66',
          ipAddress: '192.0.2.27',
          macAddress: 'kyc-device-id',
        ),
      );
      await _pumpUntil(tester, () => adapter.requests.length == 1);
      await loginFuture;
      await tester.pumpAndSettle();

      expect(find.text('register'), findsOneWidget);
      expect(find.text('otp'), findsNothing);
      expect(find.text('dashboard'), findsNothing);
      expect(Get.arguments, phone);
      expect(harness.tokenProvider.token, isNull);
      expect(
        SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn),
        isNot(true),
      );
    },
  );

  testWidgets('inconsistent completed verification fails closed', (
    tester,
  ) async {
    final adapter = _QueueHttpClientAdapter([
      _jsonResponse({
        'success': true,
        'message': 'Inconsistent verification response.',
        'is_verified': false,
        'verification': {'phone': true, 'kyc': true},
        'data': {
          'token': 'must-not-be-saved',
          'user': _authenticatedUser(
            phone: _driverPhone,
            role: 'driver',
            firstName: 'Dinesh',
            lastName: 'Driver',
          ),
        },
      }),
    ]);
    final harness = _buildController(adapter);
    final controller = harness.controller;
    await _pumpAuthShell(tester);
    await SStorageUtil.saveUserRole('driver');

    final loginFuture = controller.login(
      LoginRequest(
        phone: _driverPhone,
        countryCode: '977',
        currentLatitude: '27.223',
        currentLongitude: '89.66',
        ipAddress: '192.0.2.28',
        macAddress: 'inconsistent-device-id',
      ),
    );
    await _pumpUntil(tester, () => adapter.requests.length == 1);
    await loginFuture;
    await tester.pump();

    expect(find.text('auth start'), findsOneWidget);
    expect(find.text('otp'), findsNothing);
    expect(find.text('register'), findsNothing);
    expect(find.text('dashboard'), findsNothing);
    expect(controller.errorCode.value, 'INVALID_VERIFICATION_STATE');
    expect(harness.tokenProvider.token, isNull);
    expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isNot(true));
  });

  testWidgets(
    'driver on a new device verifies OTP, persists a session, and logs out',
    (tester) async {
      final adapter = _QueueHttpClientAdapter([
        _jsonResponse({
          'success': true,
          'message': 'An OTP has been sent for device verification.',
          'is_verified': false,
          'verification': {'phone': false, 'kyc': true},
        }),
        _jsonResponse(
          _otpResponse(
            token: 'driver-access-token',
            phone: _driverPhone,
            role: 'driver',
            firstName: 'Dinesh',
            lastName: 'Driver',
            includeRole: false,
          ),
        ),
        _jsonResponse({'success': true, 'message': 'Logged out successfully.'}),
      ]);
      final harness = _buildController(adapter);
      final controller = harness.controller;
      await _pumpAuthShell(tester);
      await SStorageUtil.saveUserRole('driver');

      final request = LoginRequest(
        phone: _driverPhone,
        countryCode: '977',
        currentLatitude: '27.223',
        currentLongitude: '89.66',
        ipAddress: '192.0.2.20',
        macAddress: 'driver-device-id',
      );
      final loginFuture = controller.login(request);
      await _pumpUntil(tester, () => adapter.requests.length == 1);
      await loginFuture;
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(1));
      final login = adapter.requests.single;
      expect(login.method, 'POST');
      expect(login.uri, Uri.parse('$_baseUrl/driver/login'));
      expect(login.body, {
        'phone': _driverPhone,
        'country_code': '977',
        'current_latitude': '27.223',
        'current_longitude': '89.66',
        'ip_address': '192.0.2.20',
        'mac_address': 'driver-device-id',
      });
      expect(login.authorization, isNull);
      expect(OTPScreen.phone, _driverPhone);
      expect(find.text('otp'), findsOneWidget);
      expect(harness.tokenProvider.token, isNull);
      expect(controller.isLoading.value, isFalse);

      final verificationFuture = controller.checkOtp(
        OtpCheckRequest(otp: '123456', phone: _driverPhone),
      );
      await _pumpUntil(tester, () => adapter.requests.length == 2);
      await verificationFuture;
      await _pumpUntil(
        tester,
        () => SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn) == true,
      );
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(2));
      final otp = adapter.requests[1];
      expect(otp.method, 'POST');
      expect(otp.uri, Uri.parse('$_baseUrl/driver/check-otp'));
      expect(otp.body, {'otp': '123456', 'phone': _driverPhone});
      expect(otp.authorization, isNull);
      expect(find.text('dashboard'), findsOneWidget);
      expect(harness.tokenProvider.token, 'driver-access-token');
      expect(SStorageUtil.getUserData()?.name, 'Dinesh Driver');
      expect(SStorageUtil.getUserData()?.phone, _driverPhone);
      expect(SStorageUtil.getUserRole(), 'driver');
      expect(controller.isVerifying.value, isFalse);

      const accountCacheKey = 'order_history_v1_driver_$_driverPhone';
      await applicationBox.put(accountCacheKey, <dynamic>[]);

      final logoutFuture = controller.logout();
      await _pumpUntil(tester, () => adapter.requests.length == 3);
      await logoutFuture;
      await tester.pumpAndSettle();

      expect(adapter.requests, hasLength(3));
      final logout = adapter.requests.last;
      expect(logout.method, 'GET');
      expect(logout.uri, Uri.parse('$_baseUrl/driver/logout'));
      expect(logout.authorization, 'Bearer driver-access-token');
      expect(find.text('select role'), findsOneWidget);
      expect(harness.tokenProvider.token, isNull);
      expect(SStorageUtil.getUserData(), isNull);
      expect(SStorageUtil.getUserRole(), isNull);
      expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isFalse);
      expect(applicationBox.containsKey(accountCacheKey), isFalse);
      expect(controller.isLoggingOut.value, isFalse);
      expect(adapter.remainingResponses, 0);
    },
  );

  testWidgets('an unknown driver is rejected without opening registration', (
    tester,
  ) async {
    final adapter = _QueueHttpClientAdapter([
      _jsonResponse({
        'success': false,
        'message': 'Driver account was not found.',
      }, statusCode: 404),
    ]);
    final harness = _buildController(adapter);
    final controller = harness.controller;
    await _pumpAuthShell(tester);
    await SStorageUtil.saveUserRole('driver');

    final request = LoginRequest(
      phone: '9899999999',
      countryCode: '977',
      currentLatitude: '27.223',
      currentLongitude: '89.66',
      ipAddress: '192.0.2.30',
      macAddress: 'unknown-driver-device-id',
    );
    final loginFuture = controller.login(request);
    await _pumpUntil(tester, () => adapter.requests.length == 1);
    await loginFuture;
    await tester.pump();

    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.uri, Uri.parse('$_baseUrl/driver/login'));
    expect(adapter.requests.single.body, {
      'phone': '9899999999',
      'country_code': '977',
      'current_latitude': '27.223',
      'current_longitude': '89.66',
      'ip_address': '192.0.2.30',
      'mac_address': 'unknown-driver-device-id',
    });
    expect(adapter.requests.single.authorization, isNull);
    expect(find.text('auth start'), findsOneWidget);
    expect(find.text('otp'), findsNothing);
    expect(find.text('register'), findsNothing);
    expect(harness.tokenProvider.token, isNull);
    expect(SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn), isNot(true));
    expect(SStorageUtil.getUserRole(), 'driver');
    expect(controller.errorCode.value, 'NOT_FOUND');
    expect(controller.isLoading.value, isFalse);
    expect(adapter.remainingResponses, 0);
  });

  testWidgets(
    'a driver with incomplete KYC is never sent to user registration',
    (tester) async {
      final adapter = _QueueHttpClientAdapter([
        _jsonResponse({
          'success': true,
          'message': 'Driver account requires merchant approval.',
          'is_verified': false,
          'verification': {'phone': true, 'kyc': false},
        }),
      ]);
      final harness = _buildController(adapter);
      final controller = harness.controller;
      await _pumpAuthShell(tester);
      await SStorageUtil.saveUserRole('driver');

      final loginFuture = controller.login(
        LoginRequest(
          phone: '9822222222',
          countryCode: '977',
          currentLatitude: '27.223',
          currentLongitude: '89.66',
          ipAddress: '192.0.2.31',
          macAddress: 'incomplete-driver-device-id',
        ),
      );
      await _pumpUntil(tester, () => adapter.requests.length == 1);
      await loginFuture;
      await tester.pump();

      expect(adapter.requests.single.uri, Uri.parse('$_baseUrl/driver/login'));
      expect(find.text('auth start'), findsOneWidget);
      expect(find.text('register'), findsNothing);
      expect(harness.tokenProvider.token, isNull);
      expect(
        SStorageUtil.getData<bool>(key: SConstKeys.isLoggedIn),
        isNot(true),
      );
      expect(SStorageUtil.getUserRole(), 'driver');
      expect(controller.isLoading.value, isFalse);
      expect(adapter.remainingResponses, 0);
    },
  );
}

_AuthHarness _buildController(_QueueHttpClientAdapter adapter) {
  final tokenProvider = _MutableTokenProvider();
  final dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      responseType: ResponseType.json,
      contentType: Headers.jsonContentType,
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  dio.httpClientAdapter = adapter;

  final apiClient = ApiClient(tokenProvider: tokenProvider, dio: dio);
  final remoteDataSource = AuthRemoteDataSourceImpl(apiClient: apiClient);
  final repository = AuthRepositoryImpl(remoteDataSource: remoteDataSource);
  final controller = AuthController(
    loginUseCase: LoginUseCase(repository),
    registerUseCase: RegisterUseCase(repository),
    checkOtpUseCase: CheckOtpUseCase(repository),
    resendOtpUseCase: ResendOtpUseCase(repository),
    logoutUseCase: LogoutUseCase(repository),
    saveAccessToken: (token) async => tokenProvider.token = token,
    clearSecureTokens: () async => tokenProvider.token = null,
  );
  Get.put<AuthController>(controller);
  return _AuthHarness(controller: controller, tokenProvider: tokenProvider);
}

class _AuthHarness {
  const _AuthHarness({required this.controller, required this.tokenProvider});

  final AuthController controller;
  final _MutableTokenProvider tokenProvider;
}

class _MutableTokenProvider implements TokenProvider {
  String? token;

  @override
  Future<String?> getToken() async => token;
}

Future<void> _pumpAuthShell(WidgetTester tester) async {
  await tester.pumpWidget(
    GetMaterialApp(
      initialRoute: _startRoute,
      getPages: [
        GetPage(
          name: _startRoute,
          page: () => const Scaffold(body: Text('auth start')),
        ),
        GetPage(
          name: AppRoutes.otp,
          page: () => const Scaffold(body: Text('otp')),
        ),
        GetPage(
          name: AppRoutes.register,
          page: () => const Scaffold(body: Text('register')),
        ),
        GetPage(
          name: AppRoutes.dashboard,
          page: () => const Scaffold(body: Text('dashboard')),
        ),
        GetPage(
          name: AppRoutes.selectRole,
          page: () => const Scaffold(body: Text('select role')),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() condition) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    if (condition()) return;
    await tester.pump(const Duration(milliseconds: 20));
  }
  fail('Timed out waiting for the authentication flow to settle.');
}

Map<String, dynamic> _verifiedLoginResponse({
  required String token,
  required String phone,
  required String role,
  required String firstName,
  required String lastName,
  bool includeRole = true,
  String? roleValue,
}) {
  return {
    'success': true,
    'message': 'Login successful.',
    'is_verified': true,
    'verification': {'phone': true, 'kyc': true},
    'data': {
      'token': token,
      'user': _authenticatedUser(
        phone: phone,
        role: role,
        firstName: firstName,
        lastName: lastName,
        includeRole: includeRole,
        roleValue: roleValue,
      ),
    },
  };
}

Map<String, dynamic> _otpResponse({
  required String token,
  required String phone,
  required String role,
  required String firstName,
  required String lastName,
  bool kycVerified = true,
  bool includeRole = true,
  String? roleValue,
}) {
  final user = _authenticatedUser(
    phone: phone,
    role: role,
    firstName: firstName,
    lastName: lastName,
    kycVerified: kycVerified,
    includeRole: includeRole,
    roleValue: roleValue,
  );
  user['image'] = '/uploads/user/profile.jpg';

  return {
    'success': true,
    'message': 'OTP verified successfully.',
    'data': {'token': token, 'user': user},
  };
}

Map<String, dynamic> _registrationResponse({
  required String token,
  required String phone,
  required String firstName,
  required String lastName,
}) {
  final user = _authenticatedUser(
    phone: phone,
    role: 'user',
    firstName: firstName,
    lastName: lastName,
  );
  user.addAll({
    'image': null,
    'email_verified_at': null,
    'isPhoneVerified': true,
    'is_online': true,
  });

  return {
    'success': true,
    'message': 'Registration completed.',
    'data': {'token': token, 'user': user},
  };
}

Map<String, dynamic> _authenticatedUser({
  required String phone,
  required String role,
  required String firstName,
  required String lastName,
  bool kycVerified = true,
  bool includeRole = true,
  String? roleValue,
}) {
  return {
    'id': role == 'user' ? 1 : 2,
    'iskyc_verified': kycVerified,
    'first_name': firstName,
    'last_name': lastName,
    'email': '${firstName.toLowerCase()}@example.test',
    'country_code': '977',
    'phone': phone,
    if (includeRole) 'user_type': roleValue ?? role,
  };
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _QueueHttpClientAdapter implements HttpClientAdapter {
  _QueueHttpClientAdapter(this._responses);

  final List<FutureOr<ResponseBody>> _responses;
  final List<_CapturedRequest> requests = [];
  var _responseIndex = 0;

  int get remainingResponses => _responses.length - _responseIndex;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (_responseIndex >= _responses.length) {
      throw StateError('Unexpected request: ${options.method} ${options.uri}');
    }
    requests.add(_CapturedRequest.from(options));
    return _responses[_responseIndex++];
  }

  @override
  void close({bool force = false}) {}
}

class _CapturedRequest {
  const _CapturedRequest({
    required this.method,
    required this.uri,
    required this.body,
    required this.headers,
  });

  factory _CapturedRequest.from(RequestOptions options) {
    final rawBody = options.data;
    return _CapturedRequest(
      method: options.method,
      uri: options.uri,
      body: rawBody is Map ? Map<String, dynamic>.from(rawBody) : rawBody,
      headers: Map<String, dynamic>.from(options.headers),
    );
  }

  final String method;
  final Uri uri;
  final dynamic body;
  final Map<String, dynamic> headers;

  String? get authorization {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == HttpHeaders.authorizationHeader) {
        return entry.value?.toString();
      }
    }
    return null;
  }
}
