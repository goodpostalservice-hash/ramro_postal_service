import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

import '../exceptions/api_exceptions.dart';
import 'network_health_observer.dart';

enum AppNetworkStatus { connecting, online, degraded, offline }

class NetworkStatusService extends GetxService
    implements NetworkHealthObserver {
  NetworkStatusService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  static const _slowRequestThreshold = Duration(seconds: 4);

  final Connectivity _connectivity;
  final status = AppNetworkStatus.connecting.obs;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Future<void> initialize() async {
    try {
      _applyInterfaces(await _connectivity.checkConnectivity());
    } catch (_) {
      status.value = AppNetworkStatus.connecting;
    }
    _subscription = _connectivity.onConnectivityChanged.listen(
      _applyInterfaces,
    );
  }

  void _applyInterfaces(List<ConnectivityResult> interfaces) {
    final hasInterface = interfaces.any(
      (result) => result != ConnectivityResult.none,
    );
    if (!hasInterface) {
      status.value = AppNetworkStatus.offline;
    } else if (status.value == AppNetworkStatus.offline) {
      // An interface is available, but only a real request can prove internet
      // reachability (for example, captive Wi-Fi may still fail).
      status.value = AppNetworkStatus.connecting;
    }
  }

  @override
  void onRequestSucceeded(Duration elapsed) {
    status.value = elapsed >= _slowRequestThreshold
        ? AppNetworkStatus.degraded
        : AppNetworkStatus.online;
  }

  @override
  void onRequestFailed(Object error) {
    if (error is RequestCancelledException) {
      return;
    } else if (error is NoInternetException) {
      status.value = AppNetworkStatus.offline;
    } else if (error is TimeoutApiException) {
      status.value = AppNetworkStatus.degraded;
    } else if (error is ApiException) {
      // An HTTP/API response proves reachability even when the request itself
      // was rejected by authentication, validation, or the server.
      status.value = AppNetworkStatus.online;
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
