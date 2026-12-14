import '../../data/models/location_data_response.dart';
import '../../data/models/location_name_request.dart';
import '../usecases/get_location_name_usecase.dart';

typedef GoogleLocationNameLookup =
    Future<String> Function(double latitude, double longitude);

/// Resolves coordinates to the most useful address details available.
///
/// Ramro Postal data is preferred because it contains structured house fields.
/// Google is used only when Ramro returns no usable address or the request fails.
class LocationDetailsResolver {
  const LocationDetailsResolver({
    required this.getLocationNameUseCase,
    required this.googleLocationNameLookup,
    this.sourceTimeout = const Duration(seconds: 8),
  });

  final GetLocationNameUseCase getLocationNameUseCase;
  final GoogleLocationNameLookup googleLocationNameLookup;
  final Duration sourceTimeout;

  Future<LocationDataResponse?> resolve({
    required double latitude,
    required double longitude,
  }) async {
    LocationDataResponse? ramroResponse;

    try {
      final result = await getLocationNameUseCase(
        LocationNameRequest(
          latitude: latitude.toString(),
          longitude: longitude.toString(),
        ),
      ).timeout(sourceTimeout);
      ramroResponse = result.fold((_) => null, (response) => response);
    } catch (_) {
      // The Google fallback below keeps resolution failures silent for callers.
    }

    if (_hasUsableAddress(ramroResponse?.data)) return ramroResponse;

    try {
      final googleAddress = await googleLocationNameLookup(
        latitude,
        longitude,
      ).timeout(sourceTimeout);
      if (_isUsableGoogleAddress(googleAddress)) {
        final normalizedAddress = googleAddress.trim();
        return LocationDataResponse(
          success: true,
          data: LocationData(
            latitude: latitude.toString(),
            longitude: longitude.toString(),
            fullAddressDetail: normalizedAddress,
            locationName: normalizedAddress,
          ),
        );
      }
    } catch (_) {
      // Return the empty Ramro response (or null) without surfacing lookup noise.
    }

    return ramroResponse;
  }

  bool _hasUsableAddress(LocationData? location) {
    if (location == null) return false;

    return [
      location.fullAddressDetail,
      location.locationName,
      location.houseNum,
      location.street,
      location.subZone,
      location.zone,
      location.area,
    ].any((value) => value?.trim().isNotEmpty ?? false);
  }

  bool _isUsableGoogleAddress(String address) {
    final normalized = address.trim().toLowerCase();
    return normalized.isNotEmpty && normalized != 'unknown address';
  }
}
