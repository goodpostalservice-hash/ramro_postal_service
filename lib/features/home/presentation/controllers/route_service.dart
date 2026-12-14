import 'package:flutter/material.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';

import '../../../../core/services/get_polylines.dart';
import 'route_marker_factory.dart';

class RouteService {
  RouteService({String? apiKey})
    : _helper = RoutePolylineHelper(apiKey: apiKey ?? AppConstant.googleMapAPI);

  final RoutePolylineHelper _helper;
  GoogleMapController? mapController;

  Future<void> setEndpointMarkers({
    required LatLng origin,
    required LatLng destination,
    required Set<Marker> locationMarkers,
  }) async {
    final icons = await Future.wait([
      RouteMarkerFactory.originIcon,
      RouteMarkerFactory.destinationIcon,
    ]);

    locationMarkers
      ..clear()
      ..add(
        Marker(
          markerId: const MarkerId('start'),
          position: origin,
          icon: icons[0],
          anchor: const Offset(.5, .5),
          zIndexInt: 2,
        ),
      )
      ..add(
        Marker(
          markerId: const MarkerId('end'),
          position: destination,
          icon: icons[1],
          anchor: const Offset(.5, .5),
          zIndexInt: 2,
        ),
      );
  }

  Future<void> drawRoute({
    required LatLng origin,
    required LatLng destination,
    required RxSet<Polyline> polylines,
    required Set<Marker> locationMarkers,
  }) async {
    try {
      final result = await _helper.buildRoute(
        id: 'route-1',
        origin: origin,
        destination: destination,
        travelMode: TravelMode.driving,
        segmentColors: [appTheme.orangeBase, Colors.blue],
        borderWidth: 10,
        coreWidth: 6,
      );

      polylines
        ..clear()
        ..addAll(result.polylines);

      await setEndpointMarkers(
        origin: origin,
        destination: destination,
        locationMarkers: locationMarkers,
      );

      // await _helper.fitToBounds(mapController, result.bounds, padding: 25);
      final context = Get.context;
      if (context == null || !context.mounted) return;
      final size = MediaQuery.sizeOf(context);

      _helper.fitRouteVertically(
        controller: mapController,
        bounds: result.bounds,
        screenSize: size,
        topInsetFraction: 0.25, // Top widget takes 25%
        bottomInsetFraction: 0.25, // Bottom widget takes 25%
      );
    } catch (error) {
      debugPrint('Failed to draw route: $error');
    }
  }
}
