import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/profile_response.dart';
import '../../domain/usecases/getProfile_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../data/models/update_profile_request.dart';
import '../../../qr/data/models/generate_qr_request.dart';
import '../../../qr/data/models/my_qr_response.dart';
import '../../../qr/domain/usecases/generateQR_usecase.dart';
import '../../../qr/domain/usecases/getMyQR_usecase.dart';
import '../../../qr/presentation/controllers/qr_controller.dart';
import '../../../search/data/models/search_response.dart';
import '../../../../core/storage/storage_util.dart';
import '../../../../core/models/user_model.dart';

class ProfileController extends GetxController {
  static const _coordinateTolerance = 0.0001;

  // USECASE_FIELDS_START

  final GetprofileUseCase getprofileUseCase;
  final UpdateProfileUseCase updateProfileUseCase;
  final GenerateqrUseCase generateqrUseCase;
  final GetmyqrUseCase getmyqrUseCase;
  // USECASE_FIELDS_END

  ProfileController({
    // USECASE_CONSTRUCTOR_START
    required this.getprofileUseCase,
    required this.updateProfileUseCase,
    required this.generateqrUseCase,
    required this.getmyqrUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isLoading = false.obs;
  Rx<ProfileResponse> resultList = ProfileResponse().obs;
  final profileSnapshot = Rxn<DataSnapshot<ProfileResponse>>();
  final profileError = RxnString();
  bool get canEditProfile =>
      profileSnapshot.value != null &&
      profileSnapshot.value?.isStale != true &&
      profileError.value == null;
  final RxBool notifEnabled = false.obs;
  final RxBool locationEnabled = true.obs;
  final isButtonVisible = true.obs;

  final isUpdateLoading = false.obs;
  final selectedImagePath = RxnString();
  SearchAddress? selectedAddress;
  final ImagePicker _imagePicker = ImagePicker();

  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final dobController = TextEditingController();
  final genderController = TextEditingController();

  // API_METHODS_START
  // API_METHODS_END

  @override
  onInit() {
    super.onInit();
    getprofile();
  }

  @override
  void onClose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    dobController.dispose();
    genderController.dispose();
    super.onClose();
  }

  Future<void> getprofile() async {
    try {
      isLoading.value = true;
      profileError.value = null;

      final result = await getprofileUseCase(const NoParams());

      await result.fold<Future<void>>(
        (failure) async {
          _recordProfileFailure(failure.message);
        },
        (snapshot) async {
          profileSnapshot.value = snapshot;
          if (snapshot.isStale) {
            _stopEditing();
          }
          final response = snapshot.data;
          resultList.value = response;
          firstNameController.text = response.firstName ?? '';
          lastNameController.text = response.lastName ?? '';
          emailController.text = response.email ?? '';
          phoneController.text = response.phone ?? '';
          addressController.text = response.address ?? '';
          await _cacheProfile(response);
        },
      );
    } catch (e) {
      _recordProfileFailure(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _cacheProfile(ProfileResponse profile) async {
    final currentUser = SStorageUtil.getUserData();
    if (currentUser == null) return;
    final name = [
      profile.firstName?.trim(),
      profile.lastName?.trim(),
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    await SStorageUtil.saveUserData(
      userData: UserData(
        name: name.isEmpty ? currentUser.name : name,
        email: profile.email?.trim().isNotEmpty == true
            ? profile.email!.trim()
            : currentUser.email,
        phone: profile.phone?.trim().isNotEmpty == true
            ? profile.phone!.trim()
            : currentUser.phone,
        image: profile.image?.trim().isNotEmpty == true
            ? profile.image!.trim()
            : currentUser.image,
      ),
    );
  }

  void _stopEditing() {
    isButtonVisible.value = true;
    selectedImagePath.value = null;
    selectedAddress = null;
  }

  void _recordProfileFailure(String message) {
    profileError.value = message;
    final snapshot = profileSnapshot.value;
    if (snapshot != null) {
      profileSnapshot.value = snapshot.asStale();
      AppSnackbar.error(message, title: 'Error');
    } else {
      AppSnackbar.error(message, title: 'Error');
    }
    _stopEditing();
  }

  Future<void> updateProfile(UpdateProfileRequest request) async {
    if (!canEditProfile) {
      AppSnackbar.info(
        'Refresh your saved profile before making changes.',
        title: 'Refresh required',
      );

      return;
    }
    final imagePath = request.imagePath?.trim();
    final isUploadingImage = imagePath != null && imagePath.isNotEmpty;

    try {
      isUpdateLoading.value = true;

      final result = await updateProfileUseCase(request);

      await result.fold<Future<void>>(
        (failure) async {
          AppSnackbar.error(failure.message, title: 'Error');
        },
        (response) async {
          await _generateHomeQrForSelectedAddress();
          selectedAddress = null;
          await getprofile();

          if (isUploadingImage && !_hasVerifiedProfileImage) {
            selectedImagePath.value = imagePath;
            isButtonVisible.value = false;
            AppSnackbar.info(
              'The profile update completed, but the server did not return '
              'the uploaded image. Your selected photo is kept so you can retry.',
              title: 'Photo not saved',
            );
            return;
          }

          _stopEditing();
          AppSnackbar.success(
            response.message ?? 'Profile updated successfully.',
            title: 'Success',
          );
        },
      );
    } catch (e) {
      AppSnackbar.error(e.toString(), title: 'Error');
    } finally {
      isUpdateLoading.value = false;
    }
  }

  bool get _hasVerifiedProfileImage {
    final snapshot = profileSnapshot.value;
    if (snapshot == null || snapshot.isStale || profileError.value != null) {
      return false;
    }
    return resultList.value.image?.trim().isNotEmpty == true;
  }

  Future<void> pickProfileImage(ImageSource source) async {
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (image != null) selectedImagePath.value = image.path;
    } catch (error) {
      AppSnackbar.error('Unable to select image', title: 'Error');
    }
  }

  Future<void> _generateHomeQrForSelectedAddress() async {
    final address = selectedAddress;
    if (address == null) return;

    final latitude = address.latitude?.trim() ?? '';
    final longitude = address.longitude?.trim() ?? '';
    if (double.tryParse(latitude) == null ||
        double.tryParse(longitude) == null) {
      AppSnackbar.error(
        'QR could not be generated because the selected address has no coordinates.',
        title: 'Address updated',
      );
      return;
    }

    final userType = SStorageUtil.getUserRole();
    if (userType == null || userType.isEmpty) {
      AppSnackbar.error('Session unavailable', title: 'Error');
      return;
    }
    final request = GenerateQrRequest(
      destinationLatitude: latitude,
      destinationLognitude: longitude,
      isStaticRoute: 0,
      userType: userType,
      auth: '1',
      label: 'home',
      fullAddress: address.displayAddress.isNotEmpty
          ? address.displayAddress
          : (address.locationName ?? addressController.text),
    );

    var result = await generateqrUseCase(request);
    final firstFailure = result.fold<String?>(
      (failure) => failure.message,
      (_) => null,
    );

    if (_isUnassignedQrCodeError(firstFailure)) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (await _homeQrExists(request)) return;
      result = await generateqrUseCase(request);
    }

    await result.fold<Future<void>>(
      (failure) async {
        AppSnackbar.error(failure.message, title: 'Error');
      },
      (response) async {
        if (response.success != true) {
          AppSnackbar.error('QR generation was not successful', title: 'Error');
          return;
        }

        final synchronized = await _refreshAndSyncHomeQr(request);
        if (!synchronized) {
          AppSnackbar.info(
            'Your home QR was generated, but the latest QR could not be loaded.',
            title: 'QR refresh needed',
          );
        }
      },
    );
  }

  bool _isUnassignedQrCodeError(String? message) {
    final normalized = message?.toLowerCase() ?? '';
    return normalized.contains('undefined variable') &&
        normalized.contains(r'$qrcode');
  }

  Future<bool> _homeQrExists(GenerateQrRequest request) async {
    return _refreshAndSyncHomeQr(request);
  }

  Future<bool> _refreshAndSyncHomeQr(GenerateQrRequest request) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final result = await getmyqrUseCase.refresh();
        final synchronized = result.fold((_) => false, (snapshot) {
          _synchronizeActiveQrController(snapshot);
          return _containsHomeQr(snapshot.data, request);
        });
        if (synchronized) return true;
      } catch (_) {
        // A second bounded attempt handles short propagation/network delays.
      }

      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
    return false;
  }

  void _synchronizeActiveQrController(
    DataSnapshot<List<MyQRResponse>> snapshot,
  ) {
    final controllerIsActive =
        Get.isRegistered<QrController>() && !Get.isPrepared<QrController>();
    if (controllerIsActive) {
      Get.find<QrController>().synchronizeSnapshot(snapshot);
    }
  }

  bool _containsHomeQr(List<MyQRResponse> qrCodes, GenerateQrRequest request) {
    final requestedLatitude = double.tryParse(
      request.destinationLatitude ?? '',
    );
    final requestedLongitude = double.tryParse(
      request.destinationLognitude ?? '',
    );

    return qrCodes.any((qr) {
      final latitude = double.tryParse(qr.destinationLatitude ?? '');
      final longitude = double.tryParse(qr.destinationLongitude ?? '');
      return requestedLatitude != null &&
          requestedLongitude != null &&
          latitude != null &&
          longitude != null &&
          (latitude - requestedLatitude).abs() <= _coordinateTolerance &&
          (longitude - requestedLongitude).abs() <= _coordinateTolerance &&
          (qr.label ?? '').trim().toLowerCase() == 'home';
    });
  }

  void handleClick() {
    if (isButtonVisible.value == true) {
      if (!canEditProfile) {
        AppSnackbar.info(
          'Refresh your saved profile before editing.',
          title: 'Refresh required',
        );
        return;
      }
      isButtonVisible.value = false;
    } else {
      selectedImagePath.value = null;
      isButtonVisible.value = true;
    }
  }
}
