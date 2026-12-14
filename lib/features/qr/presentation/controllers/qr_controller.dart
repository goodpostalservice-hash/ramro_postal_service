import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import '../../../../core/models/data_snapshot.dart';
import '../../data/models/delete_qr_request.dart';
import '../../data/models/my_qr_response.dart';
import '../../domain/usecases/generateQR_usecase.dart';
import '../../data/models/generate_qr_request.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/getMyQR_usecase.dart';
import '../../domain/usecases/delete_qr_usecase.dart';

class QrController extends GetxController {
  // USECASE_FIELDS_START

  final GenerateqrUseCase generateqrUseCase;
  final GetmyqrUseCase getmyqrUseCase;
  final DeleteQrUseCase deleteQrUseCase;
  // USECASE_FIELDS_END

  QrController({
    // USECASE_CONSTRUCTOR_START
    required this.generateqrUseCase,
    required this.getmyqrUseCase,
    required this.deleteQrUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isLoading = false.obs;
  final isDeleting = false.obs;
  RxBool isBottomPanelLoading = false.obs;
  RxList<MyQRResponse> qrList = <MyQRResponse>[].obs;
  final qrSnapshot = Rxn<DataSnapshot<List<MyQRResponse>>>();
  final qrLoadError = RxnString();
  int _loadGeneration = 0;

  MyQRResponse? get homeQr {
    MyQRResponse? newest;
    for (final qr in qrList.where(_isHomeQr)) {
      if (newest == null || _isNewerThan(qr, newest)) newest = qr;
    }
    return newest;
  }

  // API_METHODS_START
  // API_METHODS_END

  @override
  void onInit() {
    super.onInit();
    getmyqr();
  }

  Future<bool> generateqr(GenerateQrRequest request) async {
    try {
      isBottomPanelLoading.value = true;

      final result = await generateqrUseCase(request);

      return await result.fold<Future<bool>>(
        (failure) async {
          AppSnackbar.error(failure.message, title: 'Error');
          return false;
        },
        (response) async {
          if (response.success != true) {
            AppSnackbar.error(
              'QR generation was not successful',
              title: 'Error',
            );
            return false;
          }
          await getmyqr(forceRefresh: true);
          AppSnackbar.success('QR generated successfully', title: 'Success');
          return true;
        },
      );
    } catch (e) {
      AppSnackbar.error(e.toString(), title: 'Error');
      return false;
    } finally {
      isBottomPanelLoading.value = false;
    }
  }

  Future<void> getmyqr({bool forceRefresh = false}) async {
    final loadGeneration = ++_loadGeneration;
    try {
      isLoading.value = true;
      qrLoadError.value = null;

      final result = forceRefresh
          ? await getmyqrUseCase.refresh()
          : await getmyqrUseCase(const NoParams());

      if (loadGeneration != _loadGeneration) return;
      result.fold((failure) {
        _recordLoadFailure(failure.message);
      }, _applySnapshot);
    } catch (e) {
      if (loadGeneration == _loadGeneration) {
        _recordLoadFailure(e.toString());
      }
    } finally {
      if (loadGeneration == _loadGeneration) {
        isLoading.value = false;
      }
    }
  }

  void synchronizeSnapshot(DataSnapshot<List<MyQRResponse>> snapshot) {
    _loadGeneration++;
    isLoading.value = false;
    _applySnapshot(snapshot);
  }

  void _applySnapshot(DataSnapshot<List<MyQRResponse>> snapshot) {
    qrLoadError.value = null;
    qrSnapshot.value = snapshot;
    qrList.assignAll(snapshot.data);
  }

  bool _isHomeQr(MyQRResponse qr) =>
      (qr.label ?? '').trim().toLowerCase() == 'home';

  bool _isNewerThan(MyQRResponse candidate, MyQRResponse current) {
    final candidateDate = _qrDate(candidate);
    final currentDate = _qrDate(current);

    if (candidateDate != null && currentDate != null) {
      final comparison = candidateDate.compareTo(currentDate);
      if (comparison != 0) return comparison > 0;
    } else if (candidateDate != null) {
      return true;
    } else if (currentDate != null) {
      return false;
    }

    final candidateId = candidate.id;
    final currentId = current.id;
    return candidateId != null && currentId != null && candidateId > currentId;
  }

  DateTime? _qrDate(MyQRResponse qr) =>
      DateTime.tryParse(qr.updatedAt ?? '') ??
      DateTime.tryParse(qr.createdAt ?? '');

  void _recordLoadFailure(String message) {
    qrLoadError.value = message;
    final snapshot = qrSnapshot.value;
    if (snapshot != null) {
      qrSnapshot.value = snapshot.asStale();
      AppSnackbar.error(message, title: 'Error');
    }
  }

  Future<void> deleteQr(DeleteQrRequest request) async {
    if (qrSnapshot.value?.isStale != false) {
      AppSnackbar.info(
        'Refresh your QR codes before deleting one.',
        title: 'Refresh required',
      );
      return;
    }

    try {
      isDeleting.value = true;

      final result = await deleteQrUseCase(request);

      result.fold(
        (failure) {
          AppSnackbar.error(failure.message, title: 'Error');
        },
        (response) {
          qrList.removeWhere((item) => item.id == request.qrcode_id);
          AppSnackbar.success('QR deleted successfully');
        },
      );
    } catch (e) {
      AppSnackbar.error(e.toString(), title: 'Error');
    } finally {
      isDeleting.value = false;
    }
  }
}
