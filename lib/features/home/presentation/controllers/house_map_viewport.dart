import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// The native projection handles bearing, tilt, and map padding.
abstract class HouseMapViewport {
  Future<LatLngBounds> visibleBounds();
  Future<Offset> project(LatLng position);
}

class GoogleHouseMapViewport implements HouseMapViewport {
  GoogleHouseMapViewport(this.controller, this.pixelRatio);
  final GoogleMapController controller;
  final double pixelRatio;

  @override
  Future<LatLngBounds> visibleBounds() => controller.getVisibleRegion();

  @override
  Future<Offset> project(LatLng position) async {
    final point = await controller.getScreenCoordinate(position);
    // Android returns physical pixels; iOS and web return logical points.
    final scale = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? pixelRatio
        : 1.0;
    return Offset(point.x / scale, point.y / scale);
  }
}

/// A screen-space grid avoids comparing every label with every other label.
class HouseLabelCollisionGrid {
  static const _cellSize = 40.0;
  final Map<(int, int), List<Rect>> _cells = {};

  bool reserve(Rect rect, {bool obstacle = false}) {
    final keys = [
      for (
        var x = (rect.left / _cellSize).floor();
        x <= (rect.right / _cellSize).floor();
        x++
      )
        for (
          var y = (rect.top / _cellSize).floor();
          y <= (rect.bottom / _cellSize).floor();
          y++
        )
          (x, y),
    ];
    if (!obstacle) {
      for (final key in keys) {
        if (_cells[key]?.any(rect.overlaps) ?? false) return false;
      }
    }
    for (final key in keys) {
      (_cells[key] ??= []).add(rect);
    }
    return true;
  }
}
