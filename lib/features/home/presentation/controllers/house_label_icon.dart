import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class HouseLabelIcon {
  const HouseLabelIcon(this.bitmap, this.size);
  final BitmapDescriptor bitmap;
  final Size size;
}

class HouseLabelIconFactory {
  static const double _labelFontSize = 12.0;
  static const double _labelPadding = 3.0;
  static const double _haloStrokeWidth = 3.5;
  static const Color _labelColor = Color(0xFF56717D);
  static const Color _selectedLabelColor = Color(0xFF2E7D32);
  static const _textStyle = TextStyle(
    fontSize: _labelFontSize,
    fontWeight: FontWeight.w400,
    height: 1.0,
    letterSpacing: 0.0,
  );

  static Size measure(String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: _textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    try {
      return Size(
        (painter.width + _labelPadding * 2).ceilToDouble(),
        (painter.height + _labelPadding * 2).ceilToDouble(),
      );
    } finally {
      painter.dispose();
    }
  }

  static Future<HouseLabelIcon> create(
    String number,
    bool isHighlighted,
    double pixelRatio,
  ) async {
    const textStyle = _textStyle;
    final haloPainter = TextPainter(
      text: TextSpan(
        text: number,
        style: textStyle.copyWith(
          foreground: Paint()
            ..color = Colors.white.withValues(alpha: 0.96)
            ..style = PaintingStyle.stroke
            ..strokeWidth = _haloStrokeWidth
            ..strokeJoin = StrokeJoin.round,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final painter = TextPainter(
      text: TextSpan(
        text: number,
        style: textStyle.copyWith(
          color: isHighlighted ? _selectedLabelColor : _labelColor,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    ui.Picture? picture;
    ui.Image? image;
    try {
      final width = (painter.width + _labelPadding * 2).ceilToDouble();
      final height = (painter.height + _labelPadding * 2).ceilToDouble();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(pixelRatio);
      const offset = Offset(_labelPadding, _labelPadding);

      // Outline the glyphs themselves; leave the surrounding map transparent.
      haloPainter.paint(canvas, offset);
      painter.paint(canvas, offset);

      picture = recorder.endRecording();
      image = await picture.toImage(
        (width * pixelRatio).ceil(),
        (height * pixelRatio).ceil(),
      );
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw StateError('Could not encode house label');

      return HouseLabelIcon(
        BitmapDescriptor.bytes(
          byteData.buffer.asUint8List(),
          imagePixelRatio: pixelRatio,
          width: width,
          height: height,
        ),
        Size(width, height),
      );
    } finally {
      image?.dispose();
      picture?.dispose();
      haloPainter.dispose();
      painter.dispose();
    }
  }
}
