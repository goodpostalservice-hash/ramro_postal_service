import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/features/orders/data/models/order_history_response.dart';

void main() {
  group('OrderHistoryResponse.fromResponse', () {
    test('normalizes an empty driver response to an empty order list', () {
      final response = OrderHistoryResponse.fromResponse(<dynamic>[]);

      expect(response.success, isTrue);
      expect(response.orders, isEmpty);
    });

    test('continues to parse the wrapped user response', () {
      final response = OrderHistoryResponse.fromResponse({
        'success': true,
        'orders': <dynamic>[],
      });

      expect(response.success, isTrue);
      expect(response.orders, isEmpty);
    });
  });
}
