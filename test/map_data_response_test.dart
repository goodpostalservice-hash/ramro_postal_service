import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:ramro_postal_service/features/home/data/models/map_data_response.dart';

void main() {
  test('large responses can be decoded in a background isolate', () async {
    final response = await compute(MapDataResponse.fromJson, {
      'success': true,
      'data': List.generate(
        1200,
        (id) => {
          'id': id,
          'latitude': 27.7,
          'longitude': 85.3,
          'house_num': '0012-A',
        },
      ),
    });
    expect(response.data, hasLength(1200));
    expect(response.data!.last.hasValidMapIdentity, isTrue);
  });

  test(
    'accepts numeric and string coordinates, IDs, counts, and real bounds',
    () {
      final response = MapDataResponse.fromJson({
        'success': true,
        'zoom_level': '19.5',
        'count': '2',
        'map_bounds': {
          'north': 27.8,
          'south': '27.6',
          'east': '85.4',
          'west': 85.2,
        },
        'data': [
          {
            'id': '12',
            'latitude': 27.7,
            'longitude': '85.3',
            'house_num': '0012-A',
          },
          {'id': 13, 'latitude': '27.71', 'longitude': 85.31, 'house_num': 13},
        ],
      });
      expect(response.zoomLevel, 19.5);
      expect(response.count, 2);
      expect(response.mapBounds!.north, 27.8);
      expect(response.mapBounds!.west, 85.2);
      expect(response.data!.every((h) => h.hasValidMapIdentity), isTrue);
      expect(response.data!.first.houseNum, '0012-A');
      expect(response.data!.last.houseNum, '13');
    },
  );

  test(
    'invalid identity, nonfinite coordinates and out-of-range points are excluded',
    () {
      for (final row in [
        {'latitude': 27.7, 'longitude': 85.3, 'house_num': '12'},
        {'id': 1, 'latitude': 'NaN', 'longitude': 85.3, 'house_num': '12'},
        {'id': 1, 'latitude': 91, 'longitude': 85.3, 'house_num': '12'},
        {'id': 1, 'latitude': 27.7, 'longitude': 181, 'house_num': '12'},
        {'id': 1, 'latitude': 0, 'longitude': 0, 'house_num': '12'},
        {'id': 1, 'latitude': 27.7, 'longitude': 85.3, 'house_num': '  '},
      ]) {
        expect(AddressData.fromJson(row).hasValidMapIdentity, isFalse);
      }
    },
  );

  test('empty data is distinct from absent or malformed data', () {
    expect(MapDataResponse.fromJson({'data': []}).data, isEmpty);
    expect(MapDataResponse.fromJson({}).data, isNull);
    expect(MapDataResponse.fromJson({'data': 'bad'}).data, isNull);
  });
}
