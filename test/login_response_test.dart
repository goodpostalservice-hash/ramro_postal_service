import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/models/api_response_metadata.dart';
import 'package:ramro_postal_service/features/auth/data/models/login_response.dart';

void main() {
  test('preserves error code and all field validation errors', () {
    final response = LoginResponse.fromJson({
      'success': false,
      'message': 'The request is invalid.',
      'error_code': 'VALIDATION_ERROR',
      'is_verified': false,
      'verification': {'phone': false, 'kyc': false},
      'errors': {
        'phone': ['The phone field is required.'],
        'email': ['The email is invalid.', 'The email is already registered.'],
      },
    });

    expect(response.success, isFalse);
    expect(response.errorCode, 'VALIDATION_ERROR');
    expect(response.errors, {
      'phone': ['The phone field is required.'],
      'email': ['The email is invalid.', 'The email is already registered.'],
    });
    expect(response.toJson()['error_code'], 'VALIDATION_ERROR');
    expect(response.toJson()['errors'], response.errors);
  });

  test('normalizes list errors and safely rejects array-shaped auth data', () {
    final response = LoginResponse.fromJson({
      'success': false,
      'is_verifies': false,
      'verification': <dynamic>[],
      'data': <dynamic>[],
      'errors': ['Authentication failed.', 'Please retry.'],
    });

    expect(response.isVerified, isFalse);
    expect(response.verification, isNull);
    expect(response.data, isNull);
    expect(response.errorCode, unknownApiErrorCode);
    expect(response.failureErrorCode, unknownApiErrorCode);
    expect(response.errors, {
      apiGeneralErrorKey: ['Authentication failed.', 'Please retry.'],
    });
  });
}
