import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/features/common/data/models/location_data_response.dart';
import 'package:ramro_postal_service/features/common/data/models/location_name_request.dart';
import 'package:ramro_postal_service/features/common/domain/repositories/common_repository.dart';
import 'package:ramro_postal_service/features/common/domain/services/location_details_resolver.dart';
import 'package:ramro_postal_service/features/common/domain/usecases/get_location_name_usecase.dart';

void main() {
  late _FakeCommonRepository repository;

  setUp(() {
    repository = _FakeCommonRepository();
  });

  test('returns structured Ramro details without calling Google', () async {
    final ramroResponse = LocationDataResponse(
      success: true,
      data: LocationData(
        houseNum: '12',
        street: 'Main Street',
        subZone: 'A',
        zone: 'Kathmandu',
      ),
    );
    repository.result = Right(ramroResponse);
    var googleCalls = 0;
    final resolver = _resolver(repository, (latitude, longitude) async {
      googleCalls++;
      return 'Google address';
    });

    final result = await resolver.resolve(latitude: 27.7, longitude: 85.3);

    expect(result, same(ramroResponse));
    expect(googleCalls, 0);
    expect(repository.lastRequest?.latitude, '27.7');
    expect(repository.lastRequest?.longitude, '85.3');
  });

  test('uses Google when Ramro returns no usable address', () async {
    repository.result = Right(LocationDataResponse(success: true));
    final resolver = _resolver(
      repository,
      (latitude, longitude) async => '  12 Main Street, Kathmandu  ',
    );

    final result = await resolver.resolve(latitude: 27.7, longitude: 85.3);

    expect(result?.success, isTrue);
    expect(result?.data?.latitude, '27.7');
    expect(result?.data?.longitude, '85.3');
    expect(result?.data?.fullAddressDetail, '12 Main Street, Kathmandu');
    expect(result?.data?.locationName, '12 Main Street, Kathmandu');
    expect(result?.data?.houseNum, isNull);
  });

  test('uses Google when the Ramro request fails', () async {
    repository.result = const Left(ServerFailure('Unavailable'));
    final resolver = _resolver(
      repository,
      (latitude, longitude) async => 'Fallback address',
    );

    final result = await resolver.resolve(latitude: 27.7, longitude: 85.3);

    expect(result?.data?.fullAddressDetail, 'Fallback address');
  });

  test('returns null silently when both lookups fail', () async {
    repository.error = StateError('Ramro failed');
    final resolver = _resolver(repository, (latitude, longitude) async {
      throw StateError('Google failed');
    });

    final result = await resolver.resolve(latitude: 27.7, longitude: 85.3);

    expect(result, isNull);
  });

  test(
    'preserves an empty Ramro response when Google has no address',
    () async {
      final emptyResponse = LocationDataResponse(success: true);
      repository.result = Right(emptyResponse);
      final resolver = _resolver(
        repository,
        (latitude, longitude) async => 'Unknown address',
      );

      final result = await resolver.resolve(latitude: 27.7, longitude: 85.3);

      expect(result, same(emptyResponse));
    },
  );

  test('falls back to Google when the Ramro lookup times out', () async {
    repository.pendingResult =
        Completer<Either<Failure, LocationDataResponse>>().future;
    final resolver = _resolver(
      repository,
      (latitude, longitude) async => 'Fallback after timeout',
      timeout: const Duration(milliseconds: 5),
    );

    final result = await resolver.resolve(latitude: 27.7, longitude: 85.3);

    expect(result?.data?.fullAddressDetail, 'Fallback after timeout');
  });

  test('returns an empty Ramro response when Google times out', () async {
    final emptyResponse = LocationDataResponse(success: true);
    repository.result = Right(emptyResponse);
    final googleCompleter = Completer<String>();
    final resolver = _resolver(
      repository,
      (latitude, longitude) => googleCompleter.future,
      timeout: const Duration(milliseconds: 5),
    );

    final result = await resolver.resolve(latitude: 27.7, longitude: 85.3);

    expect(result, same(emptyResponse));
  });

  test('normalizes numeric location fields from the API', () {
    final response = LocationDataResponse.fromJson({
      'success': true,
      'data': {
        'id': '12',
        'latitude': 27.7,
        'longitude': 85.3,
        'house_num': 42,
      },
    });

    expect(response.data?.id, 12);
    expect(response.data?.latitude, '27.7');
    expect(response.data?.longitude, '85.3');
    expect(response.data?.houseNum, '42');
  });
}

LocationDetailsResolver _resolver(
  _FakeCommonRepository repository,
  GoogleLocationNameLookup googleLookup, {
  Duration timeout = const Duration(seconds: 8),
}) {
  return LocationDetailsResolver(
    getLocationNameUseCase: GetLocationNameUseCase(repository),
    googleLocationNameLookup: googleLookup,
    sourceTimeout: timeout,
  );
}

class _FakeCommonRepository implements CommonRepository {
  Either<Failure, LocationDataResponse>? result;
  Future<Either<Failure, LocationDataResponse>>? pendingResult;
  Object? error;
  LocationNameRequest? lastRequest;

  @override
  Future<Either<Failure, LocationDataResponse>> getLocationName(
    LocationNameRequest request,
  ) async {
    lastRequest = request;
    if (error != null) throw error!;
    if (pendingResult != null) return pendingResult!;
    return result!;
  }
}
