import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/design_system/design_system.dart';

class RouteMarkerFactory {
  RouteMarkerFactory._();

  static Future<BitmapDescriptor>? _originIcon;
  static Future<BitmapDescriptor>? _destinationIcon;

  static Future<BitmapDescriptor> get originIcon => _originIcon ??=
      _createLetterMarker(letter: 'A', color: AppSemanticColors.light.success);

  static Future<BitmapDescriptor> get destinationIcon => _destinationIcon ??=
      _createLetterMarker(letter: 'B', color: AppSemanticColors.light.danger);

  static final BitmapDescriptor searchedLocationIcon = AssetMapBitmap(
    AppAssets.appIcon,
    height: 40,
    bitmapScaling: MapBitmapScaling.auto,
  );

  static Future<BitmapDescriptor> _createLetterMarker({
    required String letter,
    required Color color,
  }) async {
    const canvasSize = 56.0;
    const circleSize = 40.0;
    const center = Offset(canvasSize / 2, canvasSize / 2);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawCircle(
      center.translate(0, AppSpacing.xs),
      circleSize / 2,
      Paint()
        ..color = Colors.black.withValues(alpha: .18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, AppSpacing.xs),
    );
    canvas.drawCircle(center, circleSize / 2, Paint()..color = color);
    canvas.drawCircle(
      center,
      circleSize / 2 - AppSpacing.xs,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppSpacing.xxs,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: letter,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2,
      ),
    );

    final image = await recorder.endRecording().toImage(
      canvasSize.toInt(),
      canvasSize.toInt(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();

    if (byteData == null) return BitmapDescriptor.defaultMarker;
    return BitmapDescriptor.bytes(byteData.buffer.asUint8List());
  }
}
