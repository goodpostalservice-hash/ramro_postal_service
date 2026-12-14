import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ramro_postal_service/features/home/presentation/controllers/house_label_transitions.dart';

void main() {
  const marker = Marker(
    markerId: MarkerId('house'),
    position: LatLng(27.7, 85.3),
  );
  test('new data fades even when the camera is already fully zoomed in', () {
    final layer = HouseLabelTransitions();
    layer.advance(const Duration(milliseconds: 200), 20);
    layer.reconcile([marker]);
    final initial = layer.advance(const Duration(milliseconds: 33), 20).single;
    expect(initial.alpha, greaterThan(0));
    expect(initial.alpha, lessThan(.2));
    expect(
      layer.advance(const Duration(milliseconds: 200), 20).single.alpha,
      1,
    );
  });

  test('zoom-out is gradual and reversing zoom does not restart opacity', () {
    final layer = HouseLabelTransitions()..reconcile([marker]);
    layer.advance(const Duration(milliseconds: 200), 20);
    final fading = layer.advance(const Duration(milliseconds: 66), 18).single;
    expect(fading.alpha, closeTo(.67, .001));
    final reversed = layer.advance(const Duration(milliseconds: 33), 20).single;
    expect(reversed.alpha, greaterThan(fading.alpha));
    expect(reversed.alpha, lessThan(1));
    expect(layer.advance(const Duration(milliseconds: 300), 18), isEmpty);
    expect(layer.needsFrame(18), isFalse);
  });

  test('empty data fades out and re-adding the same ID retains progress', () {
    final layer = HouseLabelTransitions()..reconcile([marker]);
    layer.advance(const Duration(milliseconds: 200), 20);
    layer.reconcile([]);
    final fading = layer.advance(const Duration(milliseconds: 66), 20).single;
    layer.reconcile([marker]);
    final reversed = layer.advance(const Duration(milliseconds: 33), 20).single;
    expect(reversed.alpha, greaterThan(fading.alpha));
    layer.reconcile([]);
    expect(layer.advance(const Duration(milliseconds: 300), 20), isEmpty);
    expect(layer.desiredIds, isEmpty);
  });

  test('fractional zoom follows a continuous reveal interval', () {
    expect(HouseLabelTransitions.opacityForZoom(19.2), closeTo(0, .00001));
    expect(HouseLabelTransitions.opacityForZoom(19.6), closeTo(.5, .00001));
    expect(HouseLabelTransitions.opacityForZoom(20), closeTo(1, .00001));
  });
}
