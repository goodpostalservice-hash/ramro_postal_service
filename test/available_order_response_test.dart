import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/features/orders/data/models/available_order_response.dart';

void main() {
  group('AvailableOrderResponse.listFromResponse', () {
    test('normalizes an empty list response', () {
      expect(AvailableOrderResponse.listFromResponse(<dynamic>[]), isEmpty);
    });

    test('normalizes an empty wrapped orders response', () {
      expect(
        AvailableOrderResponse.listFromResponse({
          'success': true,
          'orders': <dynamic>[],
        }),
        isEmpty,
      );
    });

    test('normalizes an empty wrapped data response', () {
      expect(
        AvailableOrderResponse.listFromResponse({
          'success': true,
          'data': <dynamic>[],
        }),
        isEmpty,
      );
    });
  });
}
