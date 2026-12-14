import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import 'package:ramro_postal_service/features/home/presentation/controllers/home_controller.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/storage/storage_util.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/add_location_request.dart';
import '../../domain/usecases/add_missing_place_usecase.dart';
import '../../data/models/saved_address_response.dart';
import '../../domain/usecases/getSavedAddress_usecase.dart';
import '../../domain/usecases/save_address_usecase.dart';
import '../../data/models/save_address_request.dart';
import '../../domain/usecases/delete_saved_address_usecase.dart';
import '../../../home/domain/usecases/get_map_data_usecase.dart';
import '../../../home/presentation/controllers/house_marker_controller.dart';

class AddressController extends GetxController {
  // USECASE_FIELDS_START

  final GetsavedaddressUseCase getsavedaddressUseCase;
  final SaveAddressUseCase saveAddressUseCase;
  final AddMissingPlaceUseCase addMissingPlaceUseCase;
  final DeleteSavedAddressUseCase deleteSavedAddressUseCase;
  final GetMapDataUseCase getMapDataUseCase;
  final bool loadSavedAddressesOnInit;
  // USECASE_FIELDS_END

  AddressController({
    // USECASE_CONSTRUCTOR_START
    required this.getsavedaddressUseCase,
    required this.saveAddressUseCase,
    required this.addMissingPlaceUseCase,
    required this.deleteSavedAddressUseCase,
    required this.getMapDataUseCase,
    this.loadSavedAddressesOnInit = true,
    // USECASE_CONSTRUCTOR_END
  }) {
    _houseMarkerController = HouseMarkerController(
      getMapDataUseCase: getMapDataUseCase,
      currentZoom: currentZoom,
    );
  }

  final isLoading = false.obs;
  final isSaving = false.obs;
  final resultList = <Addresses>[].obs;
  final savedAddressesSnapshot = Rxn<DataSnapshot<SavedAddressResponse>>();
  final savedAddressesError = RxnString();
  final addingPlace = false.obs;
  final isDeleting = false.obs;

  final LatLng initialPosition = // Initial map position;
      Get.find<HomeController>().myCurrentLocation.value;
  final currentZoom = 20.0.obs;
  late final HouseMarkerController _houseMarkerController;

  GoogleMapController? get mapController =>
      _houseMarkerController.mapController;
  Set<Marker> get houseMarkers => _houseMarkerController.markers;

  final latitudeController = TextEditingController();
  final longitudeController = TextEditingController();
  final zipCodeController = TextEditingController();
  final areaController = TextEditingController();
  final zoneController = TextEditingController();
  final subZoneController = TextEditingController();
  final streetController = TextEditingController();
  final houseNumberController = TextEditingController();
  final fullAddressNameController = TextEditingController();
  final noteController = TextEditingController();

  final isToLoadMore = false.obs;
  final selectedIndex = 0.obs;
  final selectedValue = ''.obs;

  void onMapCreated(GoogleMapController controller) {
    _houseMarkerController.onMapCreated(controller);
  }

  void onCameraMove(CameraPosition position) {
    _houseMarkerController.onCameraMove(position);
    latitudeController.text = position.target.latitude.toString();
    longitudeController.text = position.target.longitude.toString();
  }

  void onCameraIdle() {
    _houseMarkerController.onCameraIdle();
  }

  LatLng? parseCoordinates(String? coordinates) {
    if (coordinates == null) return null;

    final parts = coordinates.split(',');
    if (parts.length != 2) return null;

    final latitude = double.tryParse(parts[0].trim());
    final longitude = double.tryParse(parts[1].trim());
    if (latitude == null || longitude == null) return null;
    if (latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return null;
    }

    return LatLng(latitude, longitude);
  }

  @override
  void onClose() {
    _houseMarkerController.dispose();
    latitudeController.dispose();
    longitudeController.dispose();
    zipCodeController.dispose();
    areaController.dispose();
    zoneController.dispose();
    subZoneController.dispose();
    streetController.dispose();
    noteController.dispose();
    houseNumberController.dispose();
    fullAddressNameController.dispose();
    super.onClose();
  }

  // API_METHODS_START
  // API_METHODS_END
  Future<void> getsavedaddress({bool forceRefresh = false}) async {
    if (!_canUseSavedAddresses) {
      resultList.clear();
      savedAddressesSnapshot.value = null;
      savedAddressesError.value = null;
      return;
    }

    try {
      isLoading.value = true;
      savedAddressesError.value = null;

      final result = forceRefresh
          ? await getsavedaddressUseCase.refresh()
          : await getsavedaddressUseCase(const NoParams());

      result.fold(
        (failure) {
          _recordSavedAddressFailure(failure.message);
        },
        (snapshot) {
          savedAddressesSnapshot.value = snapshot;
          final response = snapshot.data;
          resultList.clear();
          resultList.assignAll(response.addresses ?? []);
        },
      );
    } catch (e) {
      _recordSavedAddressFailure(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> saveAddress(SaveAddressRequest request) async {
    try {
      isSaving.value = true;

      final result = await saveAddressUseCase(request);

      return await result.fold<Future<bool>>(
        (failure) {
          AppSnackbar.error(failure.message);
          return Future.value(false);
        },
        (response) async {
          final wasSaved = response.success == true;
          if (wasSaved) await getsavedaddress(forceRefresh: true);
          return wasSaved;
        },
      );
    } catch (e) {
      Get.snackbar('Error', e.toString());
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> addMissingPlace(AddLocationRequest request) async {
    try {
      addingPlace.value = true;

      final result = await addMissingPlaceUseCase(request);

      result.fold(
        (failure) {
          AppSnackbar.error(failure.message);
        },
        (response) {
          AppSnackbar.success(
            response.message ?? 'Request completed successfully',
          );
        },
      );
    } catch (e) {
      AppSnackbar.error(e.toString());
    } finally {
      addingPlace.value = false;
    }
  }

  @override
  void onInit() {
    super.onInit();
    latitudeController.text = initialPosition.latitude.toString();
    longitudeController.text = initialPosition.longitude.toString();
    if (loadSavedAddressesOnInit && _canUseSavedAddresses) {
      getsavedaddress();
    }
  }

  bool get _canUseSavedAddresses => SStorageUtil.getUserRole() == 'user';

  Future<void> deleteSavedAddress(int id, BuildContext ctx) async {
    if (savedAddressesSnapshot.value?.isStale != false) {
      AppSnackbar.error('Refresh required');
      return;
    }

    try {
      isDeleting.value = true;

      final result = await deleteSavedAddressUseCase(id);

      result.fold(
        (failure) {
          AppSnackbar.error(failure.message);
        },
        (response) async {
          if (response.success == true) {
            AppSnackbar.success(response.message);
            if (ctx.mounted) Navigator.of(ctx).pop();
            resultList.removeWhere((address) => address.id == id);
            savedAddressesSnapshot.value?.data.addresses?.removeWhere(
              (address) => address.id == id,
            );
            await getsavedaddress(forceRefresh: true);
          } else {
            AppSnackbar.error(response.message);
          }
        },
      );
    } catch (e) {
      AppSnackbar.error(e.toString());
    } finally {
      isDeleting.value = false;
    }
  }

  void _recordSavedAddressFailure(String message) {
    savedAddressesError.value = message;
    final snapshot = savedAddressesSnapshot.value;
    if (snapshot != null) {
      savedAddressesSnapshot.value = snapshot.asStale();
      AppSnackbar.error(message);
    }
  }
}
