import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/core/models/data_snapshot.dart';
import 'package:ramro_postal_service/features/qr/data/models/delete_qr_request.dart';
import 'package:ramro_postal_service/features/qr/data/models/delete_qr_response.dart';
import 'package:ramro_postal_service/features/qr/data/models/generate_qr_request.dart';
import 'package:ramro_postal_service/features/qr/data/models/generated_qr_response.dart';
import 'package:ramro_postal_service/features/qr/data/models/my_qr_response.dart';
import 'package:ramro_postal_service/features/qr/domain/repositories/qr_repository.dart';
import 'package:ramro_postal_service/features/qr/domain/usecases/delete_qr_usecase.dart';
import 'package:ramro_postal_service/features/qr/domain/usecases/generateQR_usecase.dart';
import 'package:ramro_postal_service/features/qr/domain/usecases/getMyQR_usecase.dart';
import 'package:ramro_postal_service/features/qr/presentation/controllers/qr_controller.dart';

void main() {
  test('synchronized QR catalog exposes the newest home QR immediately', () {
    final repository = _FakeQrRepository();
    final controller = QrController(
      generateqrUseCase: GenerateqrUseCase(repository),
      getmyqrUseCase: GetmyqrUseCase(repository),
      deleteQrUseCase: DeleteQrUseCase(repository),
    );
    final snapshot = DataSnapshot.remote([
      MyQRResponse(
        id: 10,
        label: 'home',
        fullAddress: 'Old address',
        updatedAt: '2026-07-01T10:00:00Z',
      ),
      MyQRResponse(
        id: 11,
        label: ' HOME ',
        fullAddress: 'Updated address',
        updatedAt: '2026-08-01T10:00:00Z',
      ),
    ]);

    controller.synchronizeSnapshot(snapshot);

    expect(controller.qrSnapshot.value, same(snapshot));
    expect(controller.qrList, hasLength(2));
    expect(controller.homeQr?.id, 11);
    expect(controller.homeQr?.fullAddress, 'Updated address');
  });

  test(
    'a late older request cannot overwrite a synchronized QR catalog',
    () async {
      final repository = _FakeQrRepository();
      final controller = QrController(
        generateqrUseCase: GenerateqrUseCase(repository),
        getmyqrUseCase: GetmyqrUseCase(repository),
        deleteQrUseCase: DeleteQrUseCase(repository),
      );
      final pendingLoad = controller.getmyqr(forceRefresh: true);
      final synchronizedSnapshot = DataSnapshot.remote([
        MyQRResponse(id: 2, label: 'home', fullAddress: 'Updated address'),
      ]);

      controller.synchronizeSnapshot(synchronizedSnapshot);
      repository.getQrCompleter.complete(
        Right(
          DataSnapshot.remote([
            MyQRResponse(id: 1, label: 'home', fullAddress: 'Old address'),
          ]),
        ),
      );
      await pendingLoad;

      expect(controller.qrSnapshot.value, same(synchronizedSnapshot));
      expect(controller.homeQr?.fullAddress, 'Updated address');
    },
  );
}

class _FakeQrRepository implements QrRepository {
  final getQrCompleter =
      Completer<Either<Failure, DataSnapshot<List<MyQRResponse>>>>();

  @override
  Future<Either<Failure, GeneratedQRResponse>> generateqr(
    GenerateQrRequest request,
  ) => throw UnimplementedError();

  @override
  Future<Either<Failure, DataSnapshot<List<MyQRResponse>>>> getmyqr({
    bool forceRefresh = false,
  }) => getQrCompleter.future;

  @override
  Future<Either<Failure, DeleteQrResponse>> deleteQr(DeleteQrRequest request) =>
      throw UnimplementedError();
}
