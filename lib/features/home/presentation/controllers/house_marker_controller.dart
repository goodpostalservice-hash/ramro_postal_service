import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../data/datasources/house_area_store.dart';
import '../../data/models/map_data_request.dart';
import '../../data/models/map_data_response.dart';
import '../../domain/usecases/get_map_data_usecase.dart';
import 'house_label_icon.dart';
import 'house_label_transitions.dart';
import 'house_map_viewport.dart';

typedef HouseMarkerTap =
    Future<void> Function(
      LatLng location,
      String? fullAddress,
      String label,
      String? zone,
      String? subZone,
      String markerId,
    );
typedef HouseIconBuilder =
    Future<HouseLabelIcon> Function(
      String label,
      bool highlighted,
      double pixelRatio,
    );

class HouseMarkerController {
  HouseMarkerController({
    required this.getMapDataUseCase,
    required this.currentZoom,
    this.onMarkerTap,
    HouseAreaStore? areaStore,
    HouseIconBuilder? iconBuilder,
  }) : _areaStore = areaStore ?? HiveHouseAreaStore(),
       _iconBuilder = iconBuilder ?? HouseLabelIconFactory.create;

 
  static const fetchThreshold = 18.0;
  static const showThreshold = 20.0;
  static const _detailZoom = 20.0;
  static const _prepareZoom = 18.8;
  static const _cacheAge = Duration(minutes: 30);
  static const _debounce = Duration(milliseconds: 250);
  static const _maxLabels = 160;
  static const _maxCandidates = 480;
  static const _maxCachedHouses = 20000;
  static const _maxCachedIcons = 600;

  final GetMapDataUseCase getMapDataUseCase;
  final RxDouble currentZoom;
  final HouseMarkerTap? onMarkerTap;
  final HouseAreaStore _areaStore;
  final HouseIconBuilder _iconBuilder;
  GoogleMapController? mapController;
  HouseMapViewport? _viewport;
  final highlightedMarkerId = Rx<String?>(null);
  final loadIssue = Rx<String?>(null);
  final RxSet<Marker> _markers = <Marker>{}.obs;
  Set<Marker> get markers => _markers;
  final _transitions = HouseLabelTransitions();
  final _areas = <String, _HouseArea>{};
  final _icons = <String, HouseLabelIcon>{};
  final _labelSizes = <String, Size>{};
  final _pendingIcons = <String, Future<HouseLabelIcon>>{};
  List<AddressData> _houses = [];
  Timer? _idleTimer;
  Timer? _layoutTimer;
  Ticker? _fadeTicker;
  Duration _lastFrame = Duration.zero;
  bool _alive = false;
  bool _fetching = false;
  bool _fetchAgain = false;
  bool _forceFetch = false;
  bool _layingOut = false;
  bool _layoutAgain = false;
  int _session = 0;
  int _revision = 0;
  int _dataRevision = 0;
  int _selectionRevision = 0;
  int? _searchedAddressId;
  Rect? _usableMapRect;
  List<Rect> _obstacles = const [];
  List<LatLng> _priorityLocations = const [];

  double get _pixelRatio {
    final views = ui.PlatformDispatcher.instance.views;
    return views.isEmpty ? 1 : views.first.devicePixelRatio;
  }

  Future<void> onMapCreated(GoogleMapController controller) async {
    mapController = controller;
    final zoom = await controller.getZoomLevel();
    if (mapController != controller) return;
    unawaited(
      attachViewport(
        GoogleHouseMapViewport(controller, _pixelRatio),
        zoom: zoom,
      ),
    );
  }

  Future<void> attachViewport(
    HouseMapViewport viewport, {
    required double zoom,
  }) async {
    _session++;
    _revision++;
    _alive = true;
    _viewport = viewport;
    currentZoom.value = zoom;
    _transitions.clear();
    _markers.clear();
    _wakeFade();
    await fetchHouseNumbersOptimized();
  }

  void updateMapLayout({
    required Rect usableRect,
    List<Rect> obstacles = const [],
  }) {
    if (_usableMapRect == usableRect && listEquals(_obstacles, obstacles)) {
      return;
    }
    _usableMapRect = usableRect;
    _obstacles = List.of(obstacles);
    _revision++;
    _scheduleLayout();
  }

  void setPriorityLocations(Iterable<LatLng> positions) {
    final next = positions.toList();
    if (listEquals(_priorityLocations, next)) return;
    _priorityLocations = next;
    _revision++;
    _scheduleLayout();
  }

  void updateHighlight(String markerId) {
    if (highlightedMarkerId.value == markerId) return;
    highlightedMarkerId.value = markerId;
    _searchedAddressId = null;
    _selectionRevision++;
    _scheduleLayout(immediate: true);
  }

  void onCameraMoveStarted() {
    _idleTimer?.cancel();
    _revision++;
  }

  void onCameraMove(CameraPosition position) {
    _idleTimer?.cancel();
    _revision++;
    currentZoom.value = position.zoom;
    _wakeFade();
    // No I/O or PNG generation on the camera callback. Layout work is coalesced.
    _scheduleLayout();
  }

  void onCameraIdle() {
    if (!_alive) return;
    _scheduleLayout(immediate: true);
    _idleTimer?.cancel();
    if (currentZoom.value >= fetchThreshold) {
      _idleTimer = Timer(
        _debounce,
        () => unawaited(fetchHouseNumbersOptimized()),
      );
    }
  }

  Future<void> prepareSearchMap({
    required GoogleMapController controller,
    required LatLng target,
    int? addressId,
  }) async {
    mapController = controller;
    _searchedAddressId = addressId;
    highlightedMarkerId.value = addressId == null ? null : 'h_$addressId';
    _selectionRevision++;
    // Keep the independent search pin at the supplied coordinates. Never
    // relabel or select a neighbouring house by proximity.
    await controller.moveCamera(CameraUpdate.newLatLngZoom(target, 20));
    if (mapController != controller) return;
    await attachViewport(
      GoogleHouseMapViewport(controller, _pixelRatio),
      zoom: 20,
    );
  }

  Future<void> clearAllCaches() async {
    _session++;
    _dataRevision++;
    _areas.clear();
    _icons.clear();
    _labelSizes.clear();
    _pendingIcons.clear();
    _houses = [];
    _transitions.reconcile(const []);
    _wakeFade();
    await _areaStore.clear();
  }

  void dispose() {
    _alive = false;
    _session++;
    _revision++;
    _idleTimer?.cancel();
    _layoutTimer?.cancel();
    _fadeTicker?.dispose();
    _fadeTicker = null;
    _transitions.clear();
    _markers.clear();
    _areas.clear();
    _icons.clear();
    _labelSizes.clear();
    _pendingIcons.clear();
    _houses = [];
    _viewport = null;
    mapController = null;
  }

  void _wakeFade() {
    if (!_alive || (_fadeTicker?.isActive ?? false)) return;
    _lastFrame = Duration.zero;
    _fadeTicker ??= Ticker(_onFadeFrame);
    _fadeTicker!.start();
  }

  void _onFadeFrame(Duration elapsed) {
    final delta = elapsed - _lastFrame;
    // Coalesce platform-channel updates to 30 Hz, driven by display frames.
    if (delta.inMilliseconds < 33) return;
    _lastFrame = elapsed;
    // Returning from the background must not skip the whole transition.
    final step = Duration(microseconds: math.min(delta.inMicroseconds, 66000));
    final markers = _transitions.advance(step, currentZoom.value);
    if (!setEquals(_markers, markers)) _markers.assignAll(markers);
    if (!_transitions.needsFrame(currentZoom.value)) _fadeTicker?.stop();
  }

  Future<void> fetchHouseNumbersOptimized({bool force = false}) async {
    _forceFetch = _forceFetch || force;
    if (!_alive || currentZoom.value < fetchThreshold) return;
    if (_fetching) {
      _fetchAgain = true;
      return;
    }
    _fetching = true;
    try {
      do {
        _fetchAgain = false;
        await _fetchArea();
      } while (_fetchAgain && _alive && currentZoom.value >= fetchThreshold);
    } catch (error) {
      if (_alive) loadIssue.value = 'House numbers could not be refreshed.';
      debugPrint('House area load failed: $error');
    } finally {
      _fetching = false;
    }
  }

  Future<void> _fetchArea() async {
    final viewport = _viewport;
    if (viewport == null) return;
    final session = _session;
    final revision = _revision;
    final force = _forceFetch;
    _forceFetch = false;
    final bounds = await viewport.visibleBounds();
    if (!_isCurrent(session, revision)) return;
    var area = force ? null : _cachedArea(bounds);
    if (area == null) {
      final requestArea = _HouseArea.forBounds(bounds);
      final stored = force ? null : _areaStore.read(requestArea.key);
      if (stored != null &&
          DateTime.now().difference(stored.savedAt) < _cacheAge &&
          !stored.savedAt.isAfter(DateTime.now())) {
        area = requestArea.withData(stored.houses, stored.savedAt);
        _cacheArea(area);
        loadIssue.value = null;
      } else {
        final result = await getMapDataUseCase(
          MapDataRequest(
            zoomLevel: _detailZoom,
            latitude: requestArea.center.latitude,
            longitude: requestArea.center.longitude,
            radius: requestArea.radiusKm.toStringAsFixed(3),
          ),
        );
        if (!_alive || session != _session) return;
        final response = result.fold<MapDataResponse?>(
          (_) => null,
          (data) => data,
        );
        if (response == null ||
            response.success == false ||
            response.data == null) {
          if (_isCurrent(session, revision)) {
            loadIssue.value = 'House numbers could not be refreshed.';
          }
          return;
        }
        final unique = <int, AddressData>{};
        for (final house in response.data!) {
          if (house.hasValidMapIdentity) unique[house.id!] = house;
        }
        area = requestArea.withData(unique.values.toList(), DateTime.now());
        // Never describe a known partial response as complete cached coverage.
        final partial =
            response.hasMore == true ||
            (response.count != null && response.count! > response.data!.length);
        if (_isCurrent(session, revision)) {
          loadIssue.value = partial
              ? 'Some house numbers are not available yet.'
              : null;
        }
        if (!partial) {
          _cacheArea(area);
          unawaited(
            _areaStore.write(
              area.key,
              StoredHouseArea(area.houses, area.savedAt),
            ),
          );
        }
      }
    } else {
      loadIssue.value = null;
    }
    if (!_isCurrent(session, revision)) return;
    _houses = area.houses;
    _dataRevision++;
    if (_searchedAddressId != null &&
        _houses.any((h) => h.id == _searchedAddressId)) {
      highlightedMarkerId.value = 'h_$_searchedAddressId';
    }
    await _layout();
  }

  bool _isCurrent(int session, int revision) =>
      _alive && _session == session && _revision == revision;

  _HouseArea? _cachedArea(LatLngBounds bounds) {
    final now = DateTime.now();
    _areas.removeWhere(
      (_, a) =>
          now.difference(a.savedAt) >= _cacheAge || a.savedAt.isAfter(now),
    );
    for (final entry in _areas.entries.toList().reversed) {
      if (entry.value.covers(bounds)) {
        _areas.remove(entry.key);
        _areas[entry.key] = entry.value;
        return entry.value;
      }
    }
    return null;
  }

  void _cacheArea(_HouseArea area) {
    if (area.houses.length > _maxCachedHouses) return;
    _areas.remove(area.key);
    _areas[area.key] = area;
    while (_areas.length > 30 ||
        _areas.values.fold<int>(0, (n, a) => n + a.houses.length) >
            _maxCachedHouses) {
      _areas.remove(_areas.keys.first);
    }
  }

  void _scheduleLayout({bool immediate = false}) {
    if (!_alive) return;
    if (immediate) _layoutTimer?.cancel();
    if (!immediate && (_layoutTimer?.isActive ?? false)) return;
    _layoutTimer = Timer(
      Duration(milliseconds: immediate ? 0 : 120),
      () => unawaited(_layout()),
    );
  }

  Future<void> _layout() async {
    if (!_alive || currentZoom.value < _prepareZoom) return;
    if (_layingOut) {
      _layoutAgain = true;
      return;
    }
    _layingOut = true;
    _layoutAgain = false;
    try {
      await _layoutSnapshot();
    } catch (error) {
      debugPrint('House label layout failed: $error');
    } finally {
      _layingOut = false;
      if (_layoutAgain && _alive) _scheduleLayout();
    }
  }

  Future<void> _layoutSnapshot() async {
    final viewport = _viewport;
    if (viewport == null) return;
    final session = _session;
    final revision = _revision;
    final dataRevision = _dataRevision;
    final selectionRevision = _selectionRevision;
    bool valid() =>
        _isCurrent(session, revision) &&
        _dataRevision == dataRevision &&
        _selectionRevision == selectionRevision;
    final bounds = await viewport.visibleBounds();
    if (!valid()) return;
    final cached = _cachedArea(bounds);
    final houses = cached?.houses ?? _houses;
    final wanted = _transitions.desiredIds;
    final selected = highlightedMarkerId.value;
    final candidates = houses
        .where((h) => h.hasValidMapIdentity && bounds.contains(_position(h)))
        .toList();
    // Stable IDs and retained labels take precedence over proximity, avoiding
    // label alternation as the map centre moves a few pixels.
    final centerLat =
        (bounds.southwest.latitude + bounds.northeast.latitude) / 2;
    final centerLng =
        (bounds.southwest.longitude + bounds.northeast.longitude) / 2;
    double distanceSquared(AddressData h) =>
        math.pow(double.parse(h.latitude!) - centerLat, 2).toDouble() +
        math
            .pow(
              (double.parse(h.longitude!) - centerLng) *
                  math.cos(centerLat * math.pi / 180),
              2,
            )
            .toDouble();
    candidates.sort((a, b) {
      int rank(AddressData h) => 'h_${h.id}' == selected
          ? 0
          : wanted.contains(MarkerId('h_${h.id}'))
          ? 1
          : 2;
      final rankDiff = rank(a).compareTo(rank(b));
      if (rankDiff != 0) return rankDiff;
      if (rank(a) == 2) {
        final distanceDiff = distanceSquared(a).compareTo(distanceSquared(b));
        if (distanceDiff != 0) return distanceDiff;
      }
      return a.id!.compareTo(b.id!);
    });
    final grid = HouseLabelCollisionGrid();
    for (final rect in _obstacles) {
      grid.reserve(rect, obstacle: true);
    }
    for (final location in _priorityLocations) {
      final point = await viewport.project(location);
      if (!valid()) return;
      grid.reserve(
        Rect.fromLTWH(point.dx - 18, point.dy - 42, 36, 48),
        obstacle: true,
      );
    }
    final next = <Marker>[];
    // Cap expensive native projection/raster work, not the address cache.
    final limited = candidates.take(_maxCandidates).toList();
    for (
      var offset = 0;
      offset < limited.length && next.length < _maxLabels;
      offset += 8
    ) {
      if (!valid()) return;
      final batch = limited.skip(offset).take(8).toList();
      final prepared = await Future.wait(
        batch.map((house) async {
          final position = _position(house);
          final point = await viewport.project(position);
          if (!valid()) return null;
          return (house: house, position: position, point: point);
        }),
      );
      if (!valid()) return;
      for (final item in prepared) {
        if (item == null || next.length >= _maxLabels) continue;
        final size = _labelSizes.putIfAbsent(
          item.house.mapLabel,
          () => HouseLabelIconFactory.measure(item.house.mapLabel),
        );
        while (_labelSizes.length > _maxCachedIcons) {
          _labelSizes.remove(_labelSizes.keys.first);
        }
        final rect = Rect.fromCenter(
          center: item.point,
          width: size.width + 4,
          height: size.height + 4,
        );
        final usable = _usableMapRect;
        if (usable != null &&
            !(usable.contains(rect.topLeft) &&
                usable.contains(rect.bottomRight))) {
          continue;
        }
        if (!grid.reserve(rect)) continue;
        final house = item.house;
        HouseLabelIcon icon;
        try {
          // Rasterize only candidates that survived collision/viewport filtering.
          icon = await _icon(
            house.mapLabel,
            'h_${house.id}' == selected,
            session,
          );
        } catch (error) {
          debugPrint('House label icon failed: $error');
          continue;
        }
        if (!valid()) return;
        next.add(
          Marker(
            markerId: MarkerId('h_${house.id}'),
            position: item.position,
            icon: icon.bitmap,
            anchor: const Offset(.5, .5),
            alpha: 0,
            zIndexInt: 'h_${house.id}' == selected ? 2 : 0,
            consumeTapEvents: true,
            onTap: onMarkerTap == null
                ? null
                : () => unawaited(
                    onMarkerTap!(
                      item.position,
                      house.fullAddressDetail,
                      house.mapLabel,
                      house.zone,
                      house.subZone,
                      'h_${house.id}',
                    ),
                  ),
          ),
        );
      }
    }
    if (!valid()) return;
    _transitions.reconcile(next); // Empty snapshots fade old labels out too.
    _wakeFade();
  }

  Future<HouseLabelIcon> _icon(String label, bool selected, int session) async {
    final ratio = _pixelRatio;
    final key = '${selected ? 1 : 0}_${ratio}_$label';
    final cached = _icons.remove(key);
    if (cached != null) {
      _icons[key] = cached;
      return cached;
    }
    final pending = _pendingIcons.putIfAbsent(
      key,
      () => _iconBuilder(label, selected, ratio),
    );
    try {
      final icon = await pending;
      if (_alive && _session == session) {
        _icons[key] = icon;
        while (_icons.length > _maxCachedIcons) {
          _icons.remove(_icons.keys.first);
        }
      }
      return icon;
    } finally {
      if (identical(_pendingIcons[key], pending)) _pendingIcons.remove(key);
    }
  }

  LatLng _position(AddressData h) =>
      LatLng(double.parse(h.latitude!), double.parse(h.longitude!));
}

class _HouseArea {
  const _HouseArea(this.center, this.radiusKm, this.houses, this.savedAt);
  final LatLng center;
  final double radiusKm;
  final List<AddressData> houses;
  final DateTime savedAt;
  String get key =>
      'area_v3_detail20_${center.latitude.toStringAsFixed(3)}_${center.longitude.toStringAsFixed(3)}_${radiusKm.toStringAsFixed(3)}';

  factory _HouseArea.forBounds(LatLngBounds bounds) {
    final center = LatLng(
      (((bounds.southwest.latitude + bounds.northeast.latitude) / 2) * 1000)
              .round() /
          1000,
      (((bounds.southwest.longitude + bounds.northeast.longitude) / 2) * 1000)
              .round() /
          1000,
    );
    final distance = _corners(
      bounds,
    ).map((p) => _distance(center, p)).reduce(math.max);
    // Rounded-up, buffered coverage: neighbouring views reuse one area.
    final radius = (distance * 1.4 / 0.05).ceil() * 0.05;
    return _HouseArea(center, math.max(.05, radius), const [], DateTime.now());
  }
  _HouseArea withData(List<AddressData> houses, DateTime savedAt) =>
      _HouseArea(center, radiusKm, houses, savedAt);
  bool covers(LatLngBounds bounds) =>
      _corners(bounds).every((p) => _distance(center, p) <= radiusKm);
  static List<LatLng> _corners(LatLngBounds b) => [
    b.southwest,
    b.northeast,
    LatLng(b.southwest.latitude, b.northeast.longitude),
    LatLng(b.northeast.latitude, b.southwest.longitude),
  ];
  static double _distance(LatLng a, LatLng b) =>
      Geolocator.distanceBetween(
        a.latitude,
        a.longitude,
        b.latitude,
        b.longitude,
      ) /
      1000;
}
