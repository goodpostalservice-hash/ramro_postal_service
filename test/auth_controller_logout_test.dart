import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/features/auth/data/models/logout_response.dart';
import 'package:ramro_postal_service/features/auth/domain/repositories/auth_repository.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/check_otp_usecase.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/login_usecase.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/logout_usecase.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/register_usecase.dart';
import 'package:ramro_postal_service/features/auth/domain/usecases/resend_otp_usecase.dart';
import 'package:ramro_postal_service/features/auth/presentation/controllers/auth_controller.dart';
import 'package:ramro_postal_service/routes/app_routes.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  testWidgets('logout attempts every local cleanup when cache cleanup fails', (
    tester,
  ) async {
    final repository = _LogoutOnlyAuthRepository();
    final calls = <String>[];
    final controller = AuthController(
      loginUseCase: LoginUseCase(repository),
      registerUseCase: RegisterUseCase(repository),
      checkOtpUseCase: CheckOtpUseCase(repository),
      resendOtpUseCase: ResendOtpUseCase(repository),
      logoutUseCase: LogoutUseCase(repository),
      clearAccountCaches: () async {
        calls.add('cache');
        throw StateError('cache unavailable');
      },
      clearSecureTokens: () async => calls.add('token'),
      clearUserData: () async => calls.add('user'),
      clearUserRole: () async => calls.add('role'),
      markLoggedOut: () async => calls.add('login-flag'),
    );
    addTearDown(controller.onClose);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/test',
        getPages: [
          GetPage(name: '/test', page: () => const SizedBox()),
          GetPage(
            name: AppRoutes.selectRole,
            page: () => const Scaffold(body: Text('Select role')),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await controller.logout();
    await tester.pumpAndSettle();

    expect(calls, ['cache', 'token', 'user', 'role', 'login-flag']);
    expect(controller.isLoggingOut.value, isFalse);
    expect(find.text('Select role'), findsOneWidget);
  });
}

class _LogoutOnlyAuthRepository implements AuthRepository {
  @override
  Future<Either<Failure, LogOutResponse>> logout() async {
    return Right(
      LogOutResponse(success: true, message: 'Logged out successfully.'),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
