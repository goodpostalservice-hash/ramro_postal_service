import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/features/profile/data/models/update_profile_response.dart';

void main() {
  group('UpdateProfileResponse.fromSuccessfulPayload', () {
    test('accepts an empty successful upload response', () {
      for (final payload in <dynamic>[null, '', 'null', <String, dynamic>{}]) {
        final response = UpdateProfileResponse.fromSuccessfulPayload(payload);

        expect(response.success, isTrue);
        expect(response.message, 'Profile updated successfully.');
      }
    });

    test('parses a normal response with null data', () {
      final response = UpdateProfileResponse.fromSuccessfulPayload({
        'success': true,
        'message': 'Updated',
        'data': null,
      });

      expect(response.success, isTrue);
      expect(response.message, 'Updated');
      expect(response.data, isNull);
    });

    test('does not convert an explicit backend failure into success', () {
      final response = UpdateProfileResponse.fromSuccessfulPayload({
        'success': false,
        'message': 'Image was rejected',
      });

      expect(response.success, isFalse);
      expect(response.message, 'Image was rejected');
    });

    test('rejects a non-map non-empty payload', () {
      expect(
        () => UpdateProfileResponse.fromSuccessfulPayload(<dynamic>[]),
        throwsFormatException,
      );
    });
  });
}
