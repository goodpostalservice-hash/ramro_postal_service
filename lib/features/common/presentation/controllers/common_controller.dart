import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/address_split.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import '../../../home/presentation/controllers/home_controller.dart';
import '../../../home/presentation/widgets/get_location_name.dart';
import '../../data/models/location_data_response.dart';
import '../../domain/usecases/get_location_name_usecase.dart';
import '../../data/models/location_name_request.dart';

class CommonController extends GetxController {
  // USECASE_FIELDS_START

  final GetLocationNameUseCase getLocationNameUseCase;

  // USECASE_FIELDS_END

  CommonController({
    // USECASE_CONSTRUCTOR_START
    required this.getLocationNameUseCase,

    // USECASE_CONSTRUCTOR_END
  });

  final isGettingLocation = false.obs;

  final RxBool notifEnabled = false.obs;
  final RxBool locationEnabled = true.obs;
  final isButtonVisible = true.obs;
  final driverController = Get.find<HomeController>();

  // API_METHODS_START
  // API_METHODS_END
  Future<LocationDataResponse?> getLocationName(
    LocationNameRequest request, {
    bool showFailure = true,
    bool fallbackToGoogle = false,
  }) => _getRamroLocationName(
    request,
    updateCurrentLocation: false,
    showFailure: showFailure,
    fallbackToGoogle: fallbackToGoogle,
  );

  Future<LocationDataResponse?> getCurrentLocationName(
    LocationNameRequest request,
  ) => _getRamroLocationName(
    request,
    updateCurrentLocation: true,
    showFailure: false,
  );

  Future<LocationDataResponse?> _getRamroLocationName(
    LocationNameRequest request, {
    required bool updateCurrentLocation,
    bool showFailure = true,
    bool fallbackToGoogle = false,
  }) async {
    try {
      isGettingLocation.value = true;

      final result = await getLocationNameUseCase(request);

      return await result.fold(
        (failure) async {
          if (showFailure) AppSnackbar.error(failure.message);
          if (fallbackToGoogle) {
            await _setGoogleLocationName(
              request,
              updateCurrentLocation: updateCurrentLocation,
            );
          }
          return null;
        },
        (response) async {
          final location = response.data;
          if (location != null) {
            final ramroAddress = _buildRamroAddress(location);
            if (ramroAddress.isNotEmpty) {
              if (updateCurrentLocation) {
                driverController.myCurrentLocationName.value = ramroAddress;
              } else {
                driverController.setDestination(
                  coordinates: driverController.destinationCoordinates.value,
                  name: ramroAddress,
                  subtitle: _buildRamroSubtitle(location),
                );
              }

              return response;
            }
          }

          if (fallbackToGoogle) {
            await _setGoogleLocationName(
              request,
              updateCurrentLocation: updateCurrentLocation,
            );
            return response;
          }

          // Keep coordinates usable for callers that do not request a
          // human-readable Google fallback.
          final fallback = '${request.latitude}, ${request.longitude}';
          if (updateCurrentLocation) {
            driverController.myCurrentLocationName.value = fallback;
          } else {
            driverController.myDestinationName.value = fallback;
          }

          return response;
        },
      );
    } catch (e) {
      if (showFailure) AppSnackbar.error(e.toString());
      if (fallbackToGoogle) {
        await _setGoogleLocationName(
          request,
          updateCurrentLocation: updateCurrentLocation,
        );
      }
      return null;
    } finally {
      isGettingLocation.value = false;
    }
  }

  Future<void> _setGoogleLocationName(
    LocationNameRequest request, {
    required bool updateCurrentLocation,
  }) async {
    final latitude = double.tryParse(request.latitude);
    final longitude = double.tryParse(request.longitude);
    if (latitude == null || longitude == null) return;

    final googleAddress = await getGoogleLocationName(latitude, longitude);
    final normalized = googleAddress.trim();
    final displayName =
        normalized.isNotEmpty && normalized.toLowerCase() != 'unknown address'
        ? normalized
        : 'Address unavailable';

    if (updateCurrentLocation) {
      driverController.myCurrentLocationName.value = displayName;
    } else {
      driverController.setDestination(
        coordinates: driverController.destinationCoordinates.value,
        name: displayName,
        subtitle: '',
      );
    }
  }

  String _buildRamroAddress(LocationData location) {
    final fullAddress = location.fullAddressDetail?.trim() ?? '';
    if (fullAddress.isNotEmpty) {
      return splitCoordinateString(fullAddress);
    }

    final locationName = location.locationName?.trim() ?? '';
    if (locationName.isNotEmpty) return locationName;

    return [
          location.houseNum,
          location.street,
          location.subZone,
          location.zone,
          location.area,
        ]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(', ');
  }

  String _buildRamroSubtitle(LocationData location) {
    return [location.zone, location.subZone]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(', ');
  }
}
