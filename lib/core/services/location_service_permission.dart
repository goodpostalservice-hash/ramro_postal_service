import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';

class LocationPermissionService extends GetxService {
  bool _serviceEnabled = false;

  bool get isServiceEnabled => _serviceEnabled;

  /// Request permission and return true if granted.
  Future<bool> requestPermission(BuildContext? context) async {
    // Check service first
    final serviceOk = await Geolocator.isLocationServiceEnabled();
    _serviceEnabled = serviceOk;
    if (!serviceOk) {
      if (context?.mounted == true) _showServiceDisabledDialog(context!);
      return false;
    }

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }

    if (perm == LocationPermission.deniedForever) {
      if (context?.mounted == true) _showSettingsDialog(context!);
      return false;
    }
    final isGranted =
        perm == LocationPermission.whileInUse ||
        perm == LocationPermission.always;
    if (!isGranted && context?.mounted == true) {
      _showPermissionDeniedDialog(context!);
    }
    return isGranted;
  }

  /// Open app settings reliably.
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  void _showPermissionDeniedDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Location permission required'),
        content: const Text('Navigation needs location access.'),
        actions: [
          TextButton(
            onPressed: () => requestPermission(context),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  void _showServiceDisabledDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Location is disabled'),
        content: const Text('Please enable location services.'),
        actions: [
          TextButton(
            onPressed: () => openAppSettings(),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Permission permanently denied'),
        content: const Text('Grant location permission in Settings.'),
        actions: [
          TextButton(
            onPressed: () => openAppSettings(),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }
}
