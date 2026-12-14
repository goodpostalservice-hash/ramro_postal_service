import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ramro_postal_service/core/constants/app_strings.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';
import 'package:ramro_postal_service/features/home/data/datasources/house_area_store.dart';
import 'package:ramro_postal_service/features/home/data/models/map_data_response.dart';

void main() {
  late Directory directory;
  final store = HiveHouseAreaStore();
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('ramro-house-area-test');
    Hive.init(directory.path);
    await Hive.openBox<dynamic>(SAppStrings.application);
  });
  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'disk cache preserves complete data and the original timestamp',
    () async {
      final savedAt = DateTime.now().subtract(const Duration(minutes: 29));
      final houses = List.generate(
        80,
        (id) => AddressData(
          id: id,
          latitude: '27.7',
          longitude: '85.3',
          houseNum: '0012-A',
          subZone: 'A',
        ),
      );
      await SStorageUtil.saveData(
        key: 'house_cache_area_v3_test',
        value: {
          'at': savedAt.millisecondsSinceEpoch,
          'houses': houses.map((h) => h.toJson()).toList(),
        },
      );
      final cached = store.read('area_v3_test')!;
      expect(cached.houses, hasLength(80));
      expect(cached.houses.first.houseNum, '0012-A');
      expect(
        cached.savedAt.millisecondsSinceEpoch,
        savedAt.millisecondsSinceEpoch,
      );
      expect(cached.houses.first.mapLabel, 'A 0012-A');
    },
  );

  test('empty areas are cached and expired areas are ignored', () async {
    await store.write('area_v3_empty', StoredHouseArea([], DateTime.now()));
    expect(store.read('area_v3_empty')!.houses, isEmpty);
    await SStorageUtil.saveData(
      key: 'house_cache_area_v3_expired',
      value: {
        'at': DateTime.now()
            .subtract(const Duration(minutes: 31))
            .millisecondsSinceEpoch,
        'houses': <Map<String, dynamic>>[],
      },
    );
    expect(store.read('area_v3_expired'), isNull);
  });

  test(
    'browsing many regions bounds disk entries without touching other data',
    () async {
      await SStorageUtil.saveData(key: 'unrelated', value: 'keep');
      for (var i = 0; i < 70; i++) {
        await SStorageUtil.saveHouseCache(cacheKey: 'area_v3_$i', houses: []);
      }
      final box = Hive.box<dynamic>(SAppStrings.application);
      expect(
        box.keys.where((key) => key.toString().startsWith('house_cache_')),
        hasLength(64),
      );
      expect(box.get('unrelated'), 'keep');
    },
  );

  test(
    'oversized responses are not persisted as misleading partial subsets',
    () async {
      await SStorageUtil.saveHouseCache(
        cacheKey: 'oversized',
        houses: List.generate(20001, (i) => {'id': i}),
      );
      expect(SStorageUtil.getHouseCache(cacheKey: 'oversized'), isNull);
    },
  );
}
