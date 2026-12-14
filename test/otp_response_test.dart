import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/features/auth/data/models/otp_response.dart';

void main() {
  test('parses boolean KYC verification from a successful OTP response', () {
    final response = OtpResponse.fromJson({
      'success': true,
      'message': 'Otp has been verified successfully',
      'is_verified': true,
      'verification': {'phone': true, 'kyc': true},
      'data': {
        'token': 'token',
        'user': {
          'id': 1,
          'iskyc_verified': true,
          'first_name': 'Rajesh',
          'last_name': 'Giri',
          'image': '/uploads/user/profile.jpg',
          'email': 'rajesh@gmail.com',
          'email_verified_at': null,
          'phone': '9840453228',
          'user_type': 'user',
        },
      },
    });

    expect(response.success, isTrue);
    expect(response.data?.user?.iskycVerified, isTrue);
    expect(response.data?.user?.image, '/uploads/user/profile.jpg');
    expect(response.data?.token, 'token');
  });
}
