import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/constants/address_split.dart';

void main() {
  group('formatAddressForDisplay', () {
    test('keeps a coordinate-only fallback visible', () {
      expect(formatAddressForDisplay('27.7172, 85.3240'), '27.7172, 85.3240');
    });

    test('keeps a Google address intact', () {
      expect(
        formatAddressForDisplay('2020 N 57th St, Kansas City, KS 66104, USA'),
        '2020 N 57th St, Kansas City, KS 66104, USA',
      );
    });

    test('removes a valid coordinate suffix from a readable address', () {
      expect(
        formatAddressForDisplay('New Road, Kathmandu, 27.7172, 85.3240'),
        'New Road, Kathmandu',
      );
    });

    test('removes suffix when it matches the QR coordinates', () {
      expect(
        formatAddressForDisplay(
          'New Road, Kathmandu, 27.71721, 85.32401',
          expectedLatitude: 27.7172,
          expectedLongitude: 85.324,
        ),
        'New Road, Kathmandu',
      );
    });

    test('keeps numeric suffix when it does not match QR coordinates', () {
      expect(
        formatAddressForDisplay(
          'Building 12, Ward 34, 12, 34',
          expectedLatitude: 27.7172,
          expectedLongitude: 85.324,
        ),
        'Building 12, Ward 34, 12, 34',
      );
    });

    test('trusts a valid suffix when structured postal parts are present', () {
      expect(
        formatAddressForDisplay(
          'House 12, Street 4, 27.7172, 85.3240',
          expectedLatitude: 27.7,
          expectedLongitude: 85.3,
          hasStructuredPostalParts: true,
        ),
        'House 12, Street 4',
      );
    });

    test('keeps out-of-range numeric suffix intact', () {
      expect(
        formatAddressForDisplay('Example address, 123, 456'),
        'Example address, 123, 456',
      );
    });

    test('keeps one-part and empty addresses safe', () {
      expect(formatAddressForDisplay('Kathmandu'), 'Kathmandu');
      expect(formatAddressForDisplay('  '), '');
      expect(formatAddressForDisplay(null), '');
    });
  });
}
