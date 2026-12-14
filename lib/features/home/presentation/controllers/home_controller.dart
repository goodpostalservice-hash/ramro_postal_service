import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ramro_postal_service/core/constants/address_split.dart';

import '../../../common/data/models/location_name_request.dart';
import '../../../common/presentation/controllers/common_controller.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../dashboard/presentation/widgets/address_dialog.dart';
import '../../domain/usecases/get_map_data_usecase.dart';
import '../pages/home_map_screen.dart';
import 'house_marker_controller.dart';
import 'route_marker_factory.dart';
import 'route_service.dart';

class HomeController extends GetxController {
  HomeController({
    required this.getMapDataUseCase,
    this.isShowSearchOnMap,
    HouseMarkerController? houseMarkerController,
    RouteService? routeService,
  }) : _routeService = routeService ?? RouteService() {
    _houseMarkerController =
        houseMarkerController ??
        HouseMarkerController(
          getMapDataUseCase: getMapDataUseCase,
          currentZoom: currentZoom,
          onMarkerTap: _handleHouseMarkerTap,
        );
  }

  final GetMapDataUseCase getMapDataUseCase;

  final RxDouble currentZoom = 17.0.obs;

  final Rx<LatLng> myCurrentLocation = Rx<LatLng>(
    HomeMapScreen.currentLocationAtStart ??
        const LatLng(27.7172, 85.3240), // Default fallback
  );

  final RxString myCurrentLocationName = ''.obs;
  bool? isShowSearchOnMap;
  final RxString myDestinationName = ''.obs;
  final RxBool isMyLocationButtonVisible = true.obs;

  final Rx<LatLng> destinationCoordinates = const LatLng(
    27.675859,
    85.351339,
  ).obs;

  final RxSet<Polyline> polylines = <Polyline>{}.obs;

  final RxSet<Marker> locationMarker = <Marker>{}.obs;

  final RxString selectedHouseTitle = ''.obs;
  final RxString selectedHouseSubtitle = ''.obs;

  final RouteService _routeService;
  late final HouseMarkerController _houseMarkerController;

  Set<Marker> get houseMarkers => _houseMarkerController.markers;

  String? get houseNumberIssue => _houseMarkerController.loadIssue.value;

  Future<void> retryHouseNumbers() =>
      _houseMarkerController.fetchHouseNumbersOptimized(force: true);

  void updateHouseMapLayout(Rect usableRect, List<Rect> obstacles) {
    _houseMarkerController.updateMapLayout(
      usableRect: usableRect,
      obstacles: obstacles,
    );
    _houseMarkerController.setPriorityLocations(
      locationMarker.map((marker) => marker.position),
    );
  }

  void onCameraMoveStarted() => _houseMarkerController.onCameraMoveStarted();

  void detachMap(GoogleMapController? controller) {
    if (controller != null && mapController == controller) {
      _houseMarkerController.dispose();
      _routeService.mapController = null;
    }
  }

  GoogleMapController? get mapController =>
      _houseMarkerController.mapController;
  set mapController(GoogleMapController? controller) {
    _houseMarkerController.mapController = controller;
    _routeService.mapController = controller;
  }

  @override
  void onClose() {
    _houseMarkerController.dispose();
    super.onClose();
  }

  Future<void> onMapCreated(GoogleMapController controller) async {
    mapController = controller;
    await _houseMarkerController.onMapCreated(controller);
    await refreshCurrentLocation(recenter: true);
  }

  void onCameraMove(CameraPosition position) {
    _houseMarkerController.onCameraMove(position);
  }

  void onCameraIdle() {
    _houseMarkerController.onCameraIdle();
  }

  Future<void> prepareSearchMap({
    required GoogleMapController controller,
    required LatLng target,
    int? addressId,
  }) {
    mapController = controller;
    return _houseMarkerController.prepareSearchMap(
      controller: controller,
      target: target,
      addressId: addressId,
    );
  }

  Future<void> onLongPressMap(
    LatLng latLng,
    String? fullAddress,
    String? addressSubtitle,
    BuildContext context,
  ) async {
    final initialAddress = fullAddress?.trim() ?? '';

    // Coordinates are available immediately. Address lookup and current GPS
    // refresh must not delay opening the destination dialog.
    setDestination(
      coordinates: latLng,
      name: initialAddress,
      subtitle: addressSubtitle ?? '',
    );
    unawaited(_refreshCurrentLocationName());

    await showAddressDetailsDialog(
      context,
      destinationLocation: latLng,
      onPlaceOrder: () {},
      address: initialAddress.isEmpty ? null : initialAddress,
      addressSubtitle: addressSubtitle,
      mapPreview: Image.asset(
        'assets/images/default_map_preview.png',
        fit: BoxFit.cover,
      ),
      onGetDirection: () async {
        final navigator = Navigator.of(context);
        try {
          Get.find<DashboardController>().showBottomNav.value = false;
        } catch (_) {
          debugPrint('DashboardController not found in dependency tree');
        }

        // Show both endpoints immediately. Route fetching can take time or
        // fail independently when the Directions API/network is unavailable.
        await _routeService.setEndpointMarkers(
          origin: myCurrentLocation.value,
          destination: latLng,
          locationMarkers: locationMarker,
        );
        locationMarker.refresh();
        drawRoute(myCurrentLocation.value, latLng);
        if (navigator.mounted) navigator.pop();
      },
      onClose: () {
        polylines.clear();
        locationMarker.clear();
        Navigator.pop(context);
      },
    );
  }

  Future<void> _refreshCurrentLocationName() async {
    try {
      final hasLocation = await getFreshLocation();
      if (!hasLocation) return;

      await _updateCurrentLocationNameFromRamro();
    } catch (error) {
      debugPrint('Error refreshing current location/name: $error');
    }
  }

  Future<void> _updateCurrentLocationNameFromRamro() async {
    if (!Get.isRegistered<CommonController>()) return;

    await Get.find<CommonController>().getCurrentLocationName(
      LocationNameRequest(
        latitude: myCurrentLocation.value.latitude.toString(),
        longitude: myCurrentLocation.value.longitude.toString(),
      ),
    );
  }

  Future<void> drawRoute(LatLng origin, LatLng destination) {
    return _routeService.drawRoute(
      origin: origin,
      destination: destination,
      polylines: polylines,
      locationMarkers: locationMarker,
    );
  }

  /// Updates every destination field together so labels and navigation
  /// coordinates cannot refer to different places.
  void setDestination({
    required LatLng coordinates,
    required String name,
    String? title,
    String subtitle = '',
  }) {
    destinationCoordinates.value = coordinates;
    myDestinationName.value = name.trim();
    selectedHouseTitle.value = (title ?? name).trim();
    selectedHouseSubtitle.value = subtitle.trim();
  }

  void setSearchedLocationMarker({
    required LatLng coordinates,
    required String title,
  }) {
    locationMarker
      ..removeWhere(
        (marker) => marker.markerId == const MarkerId('searched_location'),
      )
      ..add(
        Marker(
          markerId: const MarkerId('searched_location'),
          position: coordinates,
          icon: RouteMarkerFactory.searchedLocationIcon,
          anchor: const Offset(.5, 1),
          zIndexInt: 3,
          infoWindow: title.trim().isEmpty
              ? InfoWindow.noText
              : InfoWindow(title: title.trim()),
        ),
      );
    locationMarker.refresh();
  }

  void clearDestination() {
    myDestinationName.value = '';
    selectedHouseTitle.value = '';
    selectedHouseSubtitle.value = '';
    polylines.clear();
    locationMarker.clear();
  }

  Future<void> fetchHouseNumbersOptimized() {
    return _houseMarkerController.fetchHouseNumbersOptimized();
  }

  Future<bool> getFreshLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

    myCurrentLocation.value = LatLng(position.latitude, position.longitude);
    return true;
  }

  /// Refreshes the shared current-location value and optionally moves the map.
  ///
  /// This is intentionally called after map creation as well as on app resume.
  /// The splash lookup can time out on a cold GPS start, while this second lookup
  /// is able to update the already-visible map as soon as a fix is available.
  Future<bool> refreshCurrentLocation({bool recenter = false}) async {
    try {
      final previousLocation = myCurrentLocation.value;
      final hasLocation = await getFreshLocation();
      if (!hasLocation) return false;
      unawaited(_updateCurrentLocationNameFromRamro());

      if (recenter && mapController != null) {
        final distanceInMeters = Geolocator.distanceBetween(
          previousLocation.latitude,
          previousLocation.longitude,
          myCurrentLocation.value.latitude,
          myCurrentLocation.value.longitude,
        );

        // Avoid a visible camera bounce when splash already supplied the same
        // location, but always replace a stale/fallback camera position.
        if (distanceInMeters >= 5) {
          await mapController!.animateCamera(
            CameraUpdate.newLatLngZoom(myCurrentLocation.value, 19),
          );
        }
      }
      return true;
    } catch (error) {
      debugPrint('Unable to refresh current location: $error');
      return false;
    }
  }

  Future<void> recenterMap() async {
    final hasLocation = await refreshCurrentLocation();
    if (!hasLocation) return;
    await mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(myCurrentLocation.value, 19),
    );
  }

  Future<void> _handleHouseMarkerTap(
    LatLng location,
    String? fullAddress,
    String label,
    String? zone,
    String? subZone,
    String markerId, // Added ID parameter
  ) async {
    // 1. Update the map highlight using the unique ID
    _houseMarkerController.updateHighlight(markerId);

    // 2. Branch logic based on screen type
    if (isShowSearchOnMap == true) {
      // --- SEARCH MAP SCREEN BEHAVIOR ---
      selectedHouseTitle.value = fullAddress?.isNotEmpty == true
          ? splitCoordinateString(fullAddress!)
          : label;

      final zoneStr = zone?.trim() ?? '';
      final subZoneStr = subZone?.trim() ?? '';
      String subtitle = '';

      if (zoneStr.isNotEmpty && subZoneStr.isNotEmpty) {
        subtitle = '$zoneStr, $subZoneStr';
      }

      if (subtitle.isEmpty) {
        subtitle = selectedHouseSubtitle.value;
      }

      selectedHouseSubtitle.value = subtitle;
    } else {
      // --- HOME MAP SCREEN BEHAVIOR ---
      final zoneStr = zone?.trim() ?? '';
      final subZoneStr = subZone?.trim() ?? '';
      String subtitle = '';

      if (zoneStr.isNotEmpty && subZoneStr.isNotEmpty) {
        subtitle = '$zoneStr, $subZoneStr';
      }

      if (subtitle.isEmpty) {
        subtitle = selectedHouseSubtitle.value;
      }

      selectedHouseSubtitle.value = subtitle;
      final context = Get.context;
      if (context == null) return;
      await onLongPressMap(
        location,
        fullAddress,
        selectedHouseSubtitle.value,
        context,
      );
    }
  }
}
