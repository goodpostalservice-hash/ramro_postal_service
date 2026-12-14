import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/features/home/data/datasources/house_area_store.dart';
import 'package:ramro_postal_service/features/home/data/models/map_data_request.dart';
import 'package:ramro_postal_service/features/home/data/models/map_data_response.dart';
import 'package:ramro_postal_service/features/home/domain/repositories/home_repository.dart';
import 'package:ramro_postal_service/features/home/domain/usecases/get_map_data_usecase.dart';
import 'package:ramro_postal_service/features/home/presentation/controllers/house_label_icon.dart';
import 'package:ramro_postal_service/features/home/presentation/controllers/house_map_viewport.dart';
import 'package:ramro_postal_service/features/home/presentation/controllers/house_marker_controller.dart';

void main() {
  late _Repository repo;
  late _Store store;
  late _Viewport viewport;
  late HouseMarkerController controller;
  var iconCalls = 0;

  setUp(() {
    repo = _Repository();
    store = _Store();
    viewport = _Viewport();
    iconCalls = 0;
    controller = HouseMarkerController(
      getMapDataUseCase: GetMapDataUseCase(repo),
      currentZoom: 20.0.obs,
      areaStore: store,
      iconBuilder: (_, _, _) async {
        iconCalls++;
        return const HouseLabelIcon(
          BitmapDescriptor.defaultMarker,
          Size(24, 18),
        );
      },
    );
  });
  tearDown(() => controller.dispose());

  Future<void> frames(WidgetTester tester, [int count = 10]) async {
    await tester.pump();
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
  }

  testWidgets(
    'renders more than the old cap and reuses data/icons across zooms',
    (tester) async {
      repo.response = MapDataResponse(
        success: true,
        count: 60,
        data: List.generate(60, house),
      );
      await controller.attachViewport(viewport, zoom: 20);
      expect(controller.markers, isEmpty);
      await frames(tester);
      expect(controller.markers.length, 60);
      expect(repo.requests.single.zoomLevel, 20);
      expect(store.entries.values.single.houses.length, 60);
      final previousIconCalls = iconCalls;
      controller.onCameraMove(
        const CameraPosition(target: LatLng(27.7, 85.3), zoom: 21),
      );
      controller.onCameraIdle();
      await frames(tester, 15);
      expect(repo.requests.length, 1);
      expect(iconCalls, previousIconCalls);
      expect(controller.markers.length, 60);
    },
  );

  testWidgets('zoom-out does not clear immediately and fades to empty', (
    tester,
  ) async {
    await controller.attachViewport(viewport, zoom: 20);
    await frames(tester);
    expect(controller.markers.single.alpha, 1);
    controller.onCameraMove(
      const CameraPosition(target: LatLng(27.7, 85.3), zoom: 18),
    );
    expect(controller.markers.single.alpha, 1);
    await frames(tester, 2);
    expect(controller.markers.single.alpha, inExclusiveRange(0, 1));
    await frames(tester);
    expect(controller.markers, isEmpty);
  });

  testWidgets(
    'empty refresh removes old labels; failure preserves valid labels',
    (tester) async {
      await controller.attachViewport(viewport, zoom: 20);
      await frames(tester);
      repo.fail = true;
      await controller.fetchHouseNumbersOptimized(force: true);
      await frames(tester);
      expect(controller.markers, hasLength(1));
      expect(controller.loadIssue.value, isNotNull);
      repo.fail = false;
      repo.response = MapDataResponse(success: true, count: 0, data: []);
      await controller.fetchHouseNumbersOptimized(force: true);
      expect(controller.markers, hasLength(1));
      await frames(tester);
      expect(controller.markers, isEmpty);
      expect(controller.loadIssue.value, isNull);
    },
  );

  testWidgets(
    'a late response from a different viewport cannot replace the current view',
    (tester) async {
      final pending = Completer<Either<Failure, MapDataResponse>>();
      repo.pending = pending;
      final initial = controller.attachViewport(viewport, zoom: 20);
      await tester.pump();
      viewport.bounds = LatLngBounds(
        southwest: const LatLng(28, 86),
        northeast: const LatLng(28.001, 86.001),
      );
      controller.onCameraMove(
        const CameraPosition(target: LatLng(28, 86), zoom: 20),
      );
      repo.pending = null;
      repo.response = MapDataResponse(success: true, data: []);
      pending.complete(Right(MapDataResponse(success: true, data: [house(1)])));
      await initial;
      await controller.fetchHouseNumbersOptimized();
      await frames(tester);
      expect(controller.markers, isEmpty);
    },
  );

  testWidgets('icons completing after zoom-out cannot resurrect labels', (
    tester,
  ) async {
    controller.dispose();
    final pendingIcon = Completer<HouseLabelIcon>();
    controller = HouseMarkerController(
      getMapDataUseCase: GetMapDataUseCase(repo),
      currentZoom: 20.0.obs,
      areaStore: store,
      iconBuilder: (_, _, _) => pendingIcon.future,
    );
    final initial = controller.attachViewport(viewport, zoom: 20);
    await tester.pump();
    controller.onCameraMove(
      const CameraPosition(target: LatLng(27.7, 85.3), zoom: 18),
    );
    pendingIcon.complete(
      const HouseLabelIcon(BitmapDescriptor.defaultMarker, Size(24, 18)),
    );
    await initial;
    await frames(tester);
    expect(controller.markers, isEmpty);
  });

  testWidgets('disposal invalidates late network results and cache writes', (
    tester,
  ) async {
    final pending = Completer<Either<Failure, MapDataResponse>>();
    repo.pending = pending;
    final initial = controller.attachViewport(viewport, zoom: 20);
    await tester.pump();
    controller.dispose();
    pending.complete(Right(MapDataResponse(success: true, data: [house(1)])));
    await initial;
    expect(controller.markers, isEmpty);
    expect(store.entries, isEmpty);
  });

  testWidgets('overlapping labels keep one identity and selection wins', (
    tester,
  ) async {
    repo.response = MapDataResponse(success: true, data: [house(1), house(2)]);
    viewport.samePoint = true;
    await controller.attachViewport(viewport, zoom: 20);
    await frames(tester);
    expect(controller.markers.single.markerId.value, 'h_1');
    controller.updateHighlight('h_2');
    await frames(tester, 15);
    expect(controller.markers.single.markerId.value, 'h_2');
  });

  testWidgets(
    'known incomplete responses render but do not claim reusable coverage',
    (tester) async {
      repo.response = MapDataResponse(
        success: true,
        count: 100,
        data: [house(1)],
        hasMore: true,
      );
      await controller.attachViewport(viewport, zoom: 20);
      await frames(tester);
      expect(controller.markers, hasLength(1));
      expect(controller.loadIssue.value, contains('Some'));
      expect(store.entries, isEmpty);
      await controller.fetchHouseNumbersOptimized();
      expect(repo.requests.length, 2);
    },
  );

  testWidgets('nearby pan inside buffered coverage does not fetch again', (
    tester,
  ) async {
    await controller.attachViewport(viewport, zoom: 20);
    viewport.bounds = LatLngBounds(
      southwest: const LatLng(27.69901, 85.29901),
      northeast: const LatLng(27.70101, 85.30101),
    );
    controller.onCameraMove(
      const CameraPosition(target: LatLng(27.70001, 85.30001), zoom: 20),
    );
    await controller.fetchHouseNumbersOptimized();
    await frames(tester);
    expect(repo.requests.length, 1);
  });

  testWidgets('camera movement cancels a pending idle request', (tester) async {
    await controller.attachViewport(viewport, zoom: 20);
    viewport.bounds = LatLngBounds(
      southwest: const LatLng(28, 86),
      northeast: const LatLng(28.001, 86.001),
    );
    controller.onCameraIdle();
    await tester.pump(const Duration(milliseconds: 100));
    controller.onCameraMoveStarted();
    await frames(tester, 12);
    expect(repo.requests.length, 1);
    controller.onCameraIdle();
    await frames(tester, 12);
    expect(repo.requests.length, 2);
  });

  testWidgets('a failed retry leaves the successful cached dataset available', (
    tester,
  ) async {
    await controller.attachViewport(viewport, zoom: 20);
    await frames(tester);
    repo.fail = true;
    await controller.fetchHouseNumbersOptimized(force: true);
    expect(controller.loadIssue.value, isNotNull);
    await controller.fetchHouseNumbersOptimized();
    expect(repo.requests.length, 2);
    expect(controller.markers, hasLength(1));
  });

  testWidgets('overlapping UI obstacles both remain reserved', (tester) async {
    controller.updateMapLayout(
      usableRect: const Rect.fromLTWH(0, 0, 800, 800),
      obstacles: const [
        Rect.fromLTWH(0, 0, 80, 80),
        Rect.fromLTWH(50, 50, 150, 150),
      ],
    );
    await controller.attachViewport(viewport, zoom: 20);
    await frames(tester);
    expect(controller.markers, isEmpty);
  });

  testWidgets('duplicate and invalid IDs do not create duplicate markers', (
    tester,
  ) async {
    repo.response = MapDataResponse(
      success: true,
      data: [
        house(1),
        house(1),
        AddressData(latitude: 'NaN', longitude: '85.3', houseNum: '2'),
      ],
    );
    await controller.attachViewport(viewport, zoom: 20);
    await frames(tester);
    expect(controller.markers, hasLength(1));
    expect(store.entries.values.single.houses, hasLength(1));
  });

  testWidgets('map overlays exclude labels from the usable area', (
    tester,
  ) async {
    controller.updateMapLayout(
      usableRect: const Rect.fromLTWH(500, 500, 100, 100),
    );
    await controller.attachViewport(viewport, zoom: 20);
    await frames(tester);
    expect(controller.markers, isEmpty);
  });
}

AddressData house(int i) => AddressData(
  id: i,
  latitude: (27.7 + (i ~/ 10) * .0001).toString(),
  longitude: (85.3 + (i % 10) * .0001).toString(),
  houseNum: '$i',
);

class _Repository implements HomeRepository {
  final requests = <MapDataRequest>[];
  MapDataResponse response = MapDataResponse(
    success: true,
    count: 1,
    data: [house(1)],
  );
  bool fail = false;
  Completer<Either<Failure, MapDataResponse>>? pending;
  @override
  Future<Either<Failure, MapDataResponse>> getMapData(
    MapDataRequest request,
  ) async {
    requests.add(request);
    if (pending != null) return pending!.future;
    return fail ? const Left(ServerFailure('Unavailable')) : Right(response);
  }
}

class _Store implements HouseAreaStore {
  final entries = <String, StoredHouseArea>{};
  @override
  StoredHouseArea? read(String key) => entries[key];
  @override
  Future<void> write(String key, StoredHouseArea area) async {
    entries[key] = area;
  }

  @override
  Future<void> clear() async => entries.clear();
}

class _Viewport implements HouseMapViewport {
  bool samePoint = false;
  LatLngBounds bounds = LatLngBounds(
    southwest: const LatLng(27.699, 85.299),
    northeast: const LatLng(27.701, 85.301),
  );
  @override
  Future<LatLngBounds> visibleBounds() async => bounds;
  @override
  Future<Offset> project(LatLng point) async => samePoint
      ? const Offset(100, 100)
      : Offset(
          100 + (point.longitude - 85.3) * 400000,
          100 + (point.latitude - 27.7) * 400000,
        );
}
