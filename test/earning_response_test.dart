import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/features/earning/data/models/earning_response.dart';
import 'package:ramro_postal_service/features/earning/data/models/today_earning_response.dart';

void main() {
  group('earning response parsing', () {
    test('parses decoded numeric values', () {
      final today = TodayEarningResponse.fromJson({
        'success': true,
        'today_earnings': 125,
      });
      final total = EarningResponse.fromJson({
        'success': true,
        'earnings': 850.75,
      });

      expect(today.todayEarnings, 125.0);
      expect(total.earnings, 850.75);
    });

    test('parses numeric strings without runtime casts', () {
      final today = TodayEarningResponse.fromJson({
        'success': true,
        'today_earnings': '125.50',
      });
      final total = EarningResponse.fromJson({
        'success': true,
        'earnings': '850.75',
      });

      expect(today.todayEarnings, 125.5);
      expect(total.earnings, 850.75);
    });
  });
}
