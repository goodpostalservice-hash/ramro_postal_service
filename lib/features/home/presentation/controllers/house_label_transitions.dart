import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Retains marker identity and reverses fades from the currently drawn opacity.
/// Data admission and zoom opacity are independent, so late results also fade.
class HouseLabelTransitions {
  static const fadeDuration = Duration(milliseconds: 200);
  final Map<MarkerId, _LabelState> _states = {};
  double _zoomOpacity = 0;

  Set<MarkerId> get desiredIds => {
    for (final entry in _states.entries)
      if (entry.value.wanted) entry.key,
  };

  static double opacityForZoom(double zoom) =>
      ((zoom - 19.2) / 0.8).clamp(0.0, 1.0);

  void reconcile(Iterable<Marker> markers) {
    for (final state in _states.values) {
      state.wanted = false;
    }
    for (final marker in markers) {
      final state = _states.putIfAbsent(
        marker.markerId,
        () => _LabelState(marker),
      );
      state.marker = marker;
      state.wanted = true;
    }
  }

  bool needsFrame(double zoom) =>
      (_zoomOpacity - opacityForZoom(zoom)).abs() > 0.001 ||
      _states.values.any((s) => s.opacity != (s.wanted ? 1.0 : 0.0));

  Set<Marker> advance(Duration elapsed, double zoom) {
    final step = elapsed.inMicroseconds / fadeDuration.inMicroseconds;
    _zoomOpacity = _approach(_zoomOpacity, opacityForZoom(zoom), step);
    final output = <Marker>{};
    for (final state in _states.values) {
      state.opacity = _approach(state.opacity, state.wanted ? 1 : 0, step);
      final alpha = state.opacity * _zoomOpacity;
      if (alpha > 0.001) {
        output.add(state.marker.copyWith(alphaParam: alpha));
      }
    }
    _states.removeWhere((_, s) => !s.wanted && s.opacity == 0);
    return output;
  }

  void clear() {
    _states.clear();
    _zoomOpacity = 0;
  }

  double _approach(double current, double target, double step) {
    if (current < target) return (current + step).clamp(current, target);
    return (current - step).clamp(target, current);
  }
}

class _LabelState {
  _LabelState(this.marker);
  Marker marker;
  double opacity = 0;
  bool wanted = true;
}
