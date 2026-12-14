import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/exceptions/api_exceptions.dart';
import 'package:ramro_postal_service/core/network/network_status_service.dart';

void main() {
  test('request outcomes drive network status', () {
    final service = NetworkStatusService();

    service.onRequestSucceeded(const Duration(milliseconds: 300));
    expect(service.status.value, AppNetworkStatus.online);

    service.onRequestSucceeded(const Duration(seconds: 5));
    expect(service.status.value, AppNetworkStatus.degraded);

    service.onRequestFailed(const TimeoutApiException('slow'));
    expect(service.status.value, AppNetworkStatus.degraded);

    service.onRequestFailed(const NoInternetException('offline'));
    expect(service.status.value, AppNetworkStatus.offline);

    service.onRequestFailed(const RequestCancelledException('cancelled'));
    expect(service.status.value, AppNetworkStatus.offline);

    service.onRequestFailed(const ValidationException('invalid input'));
    expect(service.status.value, AppNetworkStatus.online);
  });
}
