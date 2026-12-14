import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/const_keys.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/core/models/api_response_metadata.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';
import 'package:ramro_postal_service/features/auth/presentation/pages/otp.dart';
import 'package:ramro_postal_service/routes/app_routes.dart';

import '../../../../core/models/user_model.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../data/models/login_request.dart';
import '../../data/models/otp_check_request.dart';
import '../../data/models/register_request.dart';
import '../../data/models/resend_otp_request.dart';
import '../../domain/usecases/check_otp_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/resend_otp_usecase.dart';

typedef LogoutCleanup = Future<void> Function();
typedef AccessTokenSaver = Future<void> Function(String token);

class AuthController extends GetxController {
  // USECASE_FIELDS_START

  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final CheckOtpUseCase checkOtpUseCase;
  final ResendOtpUseCase resendOtpUseCase;
  final LogoutUseCase logoutUseCase;
  final LogoutCleanup _clearAccountCaches;
  final LogoutCleanup _clearSecureTokens;
  final LogoutCleanup _clearUserData;
  final LogoutCleanup _clearUserRole;
  final LogoutCleanup _markLoggedOut;
  final AccessTokenSaver _saveAccessToken;
  // USECASE_FIELDS_END

  AuthController({
    // USECASE_CONSTRUCTOR_START
    required this.loginUseCase,
    required this.registerUseCase,
    required this.checkOtpUseCase,
    required this.resendOtpUseCase,
    required this.logoutUseCase,
    LogoutCleanup? clearAccountCaches,
    LogoutCleanup? clearSecureTokens,
    LogoutCleanup? clearUserData,
    LogoutCleanup? clearUserRole,
    LogoutCleanup? markLoggedOut,
    AccessTokenSaver? saveAccessToken,
    // USECASE_CONSTRUCTOR_END
  }) : _clearAccountCaches =
           clearAccountCaches ?? SStorageUtil.clearCurrentUserCaches,
       _clearSecureTokens =
           clearSecureTokens ??
           (() => Get.find<SecureStorageService>().deleteAllTokens()),
       _clearUserData = clearUserData ?? SStorageUtil.deleteUserData,
       _clearUserRole = clearUserRole ?? SStorageUtil.deleteUserRole,
       _markLoggedOut =
           markLoggedOut ??
           (() =>
               SStorageUtil.saveData(key: SConstKeys.isLoggedIn, value: false)),
       _saveAccessToken =
           saveAccessToken ??
           ((token) => Get.find<SecureStorageService>().saveAccessToken(token));

  final isLoading = false.obs;
  final isVerifying = false.obs;
  final isResending = false.obs;
  final isRegistering = false.obs;
  final isLoggingOut = false.obs;
  final TextEditingController phoneController = TextEditingController();
  final errorCode = RxnString();
  final errors = <String, List<String>>{}.obs;

  // API_METHODS_START
  // API_METHODS_END

  void _showSnack(String message, {required bool isError}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isError) {
        AppSnackbar.error(message);
      } else {
        AppSnackbar.success(message);
      }
    });
  }

  void _clearErrorDetails() {
    errorCode.value = null;
    errors.clear();
  }

  void _setErrorDetails({
    required String? code,
    required Map<String, List<String>> validationErrors,
  }) {
    final normalizedCode = code?.trim();
    errorCode.value = normalizedCode?.isNotEmpty == true
        ? normalizedCode
        : unknownApiErrorCode;
    errors.assignAll(validationErrors);
  }

  void _handleFailure(Failure failure) {
    _setErrorDetails(code: failure.errorCode, validationErrors: failure.errors);
    _showSnack(failure.message, isError: true);
  }

  void _handleResponseFailure(
    ApiResponseMetadata response, {
    required String fallbackMessage,
  }) {
    final responseMessage = response.message?.trim();
    _setErrorDetails(
      code: response.failureErrorCode,
      validationErrors: response.errors,
    );
    _showSnack(
      responseMessage?.isNotEmpty == true
          ? responseMessage!
          : response.firstValidationMessage ?? fallbackMessage,
      isError: true,
    );
  }

  void _handleInvalidAuthState(String message) {
    _setErrorDetails(
      code: 'INVALID_VERIFICATION_STATE',
      validationErrors: const {},
    );
    _showSnack(message, isError: true);
  }

  String? _normalizeRole(String? value) {
    final role = value?.trim().toLowerCase();
    return role == 'user' || role == 'driver' ? role : null;
  }

  String? get _selectedRole => _normalizeRole(SStorageUtil.getUserRole());

  Future<bool> _saveAuthenticatedSession({
    required String? token,
    required String? firstName,
    required String? lastName,
    required String? email,
    required String? phone,
    required String? userType,
    String? fallbackPhone,
  }) async {
    final accessToken = token?.trim() ?? '';
    final selectedRole = _selectedRole;
    final responseUserType = _normalizeRole(userType);

    if (accessToken.isEmpty || selectedRole == null) {
      _showSnack(
        'The login response is missing required session information.',
        isError: true,
      );
      return false;
    }
    if (userType?.trim().isNotEmpty == true && responseUserType == null) {
      _showSnack('The server returned an invalid account role.', isError: true);
      return false;
    }
    if (responseUserType != null && responseUserType != selectedRole) {
      _showSnack(
        'The returned account does not match the selected role.',
        isError: true,
      );
      return false;
    }

    final name = [
      firstName?.trim(),
      lastName?.trim(),
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    final normalizedEmail = email?.trim();
    final normalizedPhone = phone?.trim();

    await SStorageUtil.saveUserRole(selectedRole);
    await _saveAccessToken(accessToken);
    await SStorageUtil.saveUserData(
      userData: UserData(
        name: name.isEmpty ? null : name,
        email: normalizedEmail?.isNotEmpty == true ? normalizedEmail : null,
        phone: normalizedPhone?.isNotEmpty == true
            ? normalizedPhone
            : fallbackPhone,
      ),
    );
    await SStorageUtil.saveData(key: SConstKeys.isLoggedIn, value: true);
    return true;
  }

  Future<void> login(LoginRequest request) async {
    try {
      isLoading.value = true;
      _clearErrorDetails();

      final result = await loginUseCase(request);

      await result.fold<Future<void>>(
        (failure) async {
          _handleFailure(failure);
        },
        (response) async {
          if (response.success != true) {
            _handleResponseFailure(
              response,
              fallbackMessage: 'Unable to log in.',
            );
            return;
          }

          if (response.isVerified == true) {
            final data = response.data;
            final user = data?.user;
            final sessionSaved = await _saveAuthenticatedSession(
              token: data?.token,
              firstName: user?.firstName,
              lastName: user?.lastName,
              email: user?.email,
              phone: user?.phone,
              fallbackPhone: request.phone,
              userType: user?.userType,
            );
            if (!sessionSaved) return;
            Get.offAllNamed(AppRoutes.dashboard);
            return;
          }

          if (response.isVerified == false) {
            final phoneVerified = response.verification?.phone;
            final kycVerified = response.verification?.kyc;

            if (phoneVerified == false) {
              // A successful phone challenge means the login endpoint has sent
              // the OTP. The resend endpoint is reserved for an explicit retry.
              OTPScreen.phone = request.phone;
              Get.toNamed(AppRoutes.otp);
              return;
            }

            if (phoneVerified == true && kycVerified == false) {
              if (_selectedRole == 'user') {
                Get.toNamed(AppRoutes.register, arguments: request.phone);
              } else {
                _showSnack(
                  response.message ??
                      'This Driver account must be completed by a merchant.',
                  isError: true,
                );
              }
              return;
            }

            _handleInvalidAuthState(
              response.message ??
                  'The server returned an inconsistent verification state.',
            );
            return;
          }

          _handleInvalidAuthState(
            response.message ?? 'Invalid login response.',
          );
        },
      );
    } catch (e) {
      _setErrorDetails(code: unknownApiErrorCode, validationErrors: const {});
      _showSnack(e.toString(), isError: true);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> register(RegisterRequest request) async {
    try {
      isRegistering.value = true;
      _clearErrorDetails();

      if (_selectedRole != 'user') {
        _showSnack(
          'Driver accounts must be created by a merchant.',
          isError: true,
        );
        return;
      }

      final result = await registerUseCase(request);

      await result.fold<Future<void>>(
        (failure) async {
          _handleFailure(failure);
        },
        (response) async {
          if (response.success != true) {
            _handleResponseFailure(
              response,
              fallbackMessage: 'Unable to complete registration.',
            );
            return;
          }
          final data = response.data;
          final user = data?.user;
          final sessionSaved = await _saveAuthenticatedSession(
            token: data?.token,
            firstName: user?.firstName,
            lastName: user?.lastName,
            email: user?.email?.toString(),
            phone: user?.phone,
            fallbackPhone: request.phone,
            userType: user?.userType,
          );
          if (!sessionSaved) return;
          Get.offAllNamed(AppRoutes.dashboard);
        },
      );
    } catch (e) {
      _setErrorDetails(code: unknownApiErrorCode, validationErrors: const {});
      _showSnack(e.toString(), isError: true);
    } finally {
      isRegistering.value = false;
    }
  }

  Future<void> checkOtp(OtpCheckRequest request) async {
    try {
      isVerifying.value = true;
      _clearErrorDetails();

      final result = await checkOtpUseCase(request);

      await result.fold<Future<void>>(
        (failure) async {
          _handleFailure(failure);
        },
        (response) async {
          if (response.success != true) {
            _handleResponseFailure(
              response,
              fallbackMessage: 'Failed to verify OTP',
            );
            return;
          }

          final data = response.data;
          final user = data?.user;
          if (data == null || user == null || user.iskycVerified != true) {
            if (_selectedRole == 'user') {
              Get.offAllNamed(AppRoutes.register, arguments: request.phone);
            } else {
              _showSnack(
                'This Driver account must be completed by a merchant.',
                isError: true,
              );
            }
            return;
          }

          final sessionSaved = await _saveAuthenticatedSession(
            token: data.token,
            firstName: user.firstName,
            lastName: user.lastName,
            email: user.email,
            phone: user.phone,
            fallbackPhone: request.phone,
            userType: user.userType,
          );
          if (!sessionSaved) return;
          _showSnack(
            response.message ?? "OTP verified successfully",
            isError: false,
          );
          Get.offAllNamed(AppRoutes.dashboard);
        },
      );
    } catch (e) {
      _setErrorDetails(code: unknownApiErrorCode, validationErrors: const {});
      _showSnack(e.toString(), isError: true);
    } finally {
      isVerifying.value = false;
    }
  }

  Future<void> resendOtp(ResendOtpRequest request) async {
    try {
      isResending.value = true;
      _clearErrorDetails();

      final result = await resendOtpUseCase(request);

      result.fold(
        (failure) {
          _handleFailure(failure);
        },
        (response) {
          if (response.success != true) {
            _handleResponseFailure(
              response,
              fallbackMessage: 'Unable to resend OTP.',
            );
            return;
          }
          Get.back(); // Navigate back to the previous screen
          _showSnack(
            response.message ?? 'Request completed successfully',
            isError: false,
          );
        },
      );
    } catch (e) {
      _setErrorDetails(code: unknownApiErrorCode, validationErrors: const {});
      _showSnack(e.toString(), isError: true);
    } finally {
      isResending.value = false;
    }
  }

  @override
  void onClose() {
    super.onClose();
    phoneController.dispose();
  }

  Future<bool> _clearLocalSession() async {
    var succeeded = true;
    for (final cleanup in <LogoutCleanup>[
      _clearAccountCaches,
      _clearSecureTokens,
      _clearUserData,
      _clearUserRole,
      _markLoggedOut,
    ]) {
      try {
        await cleanup();
      } catch (error) {
        succeeded = false;
        debugPrint('Logout cleanup failed: $error');
      }
    }
    return succeeded;
  }

  Future<void> logout() async {
    try {
      isLoggingOut.value = true;

      String? remoteWarning;
      try {
        final result = await logoutUseCase(
          const NoParams(),
        ).timeout(const Duration(seconds: 5));
        remoteWarning = result.fold<String?>(
          (failure) => failure.message,
          (response) => response.success == true ? null : response.message,
        );
      } catch (_) {
        remoteWarning = 'Remote logout timed out.';
      }

      // Logging out locally must not depend on internet or backend health.
      // The remote call above is best effort; local credentials are always
      // removed so the previous account cannot remain accessible.
      final localCleanupSucceeded = await _clearLocalSession();

      Get.offAllNamed(AppRoutes.selectRole);
      _showSnack(
        !localCleanupSucceeded
            ? 'Logged out, but some local data could not be cleared.'
            : remoteWarning == null
            ? 'Logged out successfully.'
            : 'Logged out on this device. The server session could not be closed.',
        isError: !localCleanupSucceeded,
      );
    } catch (e) {
      _showSnack(
        'Unable to clear the local session. Please retry.',
        isError: true,
      );
    } finally {
      isLoggingOut.value = false;
    }
  }
}
