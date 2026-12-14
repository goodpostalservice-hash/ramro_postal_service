import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ramro_postal_service/core/constants/app_strings.dart';
import 'package:ramro_postal_service/core/design_system/design_system.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/core/models/data_snapshot.dart';
import 'package:ramro_postal_service/core/storage/storage_util.dart';
import 'package:ramro_postal_service/features/home/presentation/widgets/generate_qr_dialog.dart';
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
  TestWidgetsFlutterBinding.ensureInitialized();

  late Box<dynamic> applicationBox;

  setUpAll(() async {
    Hive.init(null);
    applicationBox = await Hive.openBox<dynamic>(
      SAppStrings.application,
      bytes: Uint8List(0),
    );
  });

  setUp(() async {
    Get.testMode = true;
    await applicationBox.clear();
    await SStorageUtil.saveUserRole('user');
  });

  tearDown(() async {
    Get.reset();
    await applicationBox.clear();
  });

  tearDownAll(Hive.close);

  testWidgets('successful generation closes only the dialog', (tester) async {
    final repository = _FakeQrRepository(
      generateResult: Right(GeneratedQRResponse(success: true, qrcode: 'qr')),
    );
    _registerController(repository);
    await _pumpHarness(tester);

    await tester.tap(find.text('Open QR dialog'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Office');
    await tester.tap(find.text('Generate QR'));
    await tester.pumpAndSettle();

    expect(repository.generateCalls, 1);
    expect(find.text('Generate address QR'), findsNothing);
    expect(find.text('Home screen'), findsOneWidget);
  });

  testWidgets('generation failure is not retried or dismissed', (tester) async {
    final repository = _FakeQrRepository(
      generateResult: const Left(ServerFailure(r'Undefined variable $qrcode')),
    );
    _registerController(repository);
    await _pumpHarness(tester);

    await tester.tap(find.text('Open QR dialog'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Office');
    await tester.tap(find.text('Generate QR'));
    await tester.pump();

    expect(repository.generateCalls, 1);
    expect(find.text('Generate address QR'), findsOneWidget);
    expect(find.text('Home screen'), findsOneWidget);
  });
}

void _registerController(_FakeQrRepository repository) {
  Get.put(
    QrController(
      generateqrUseCase: GenerateqrUseCase(repository),
      getmyqrUseCase: GetmyqrUseCase(repository),
      deleteQrUseCase: DeleteQrUseCase(repository),
    ),
  );
}

Future<void> _pumpHarness(WidgetTester tester) async {
  await tester.pumpWidget(
    GetMaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Column(
            children: [
              const Text('Home screen'),
              TextButton(
                onPressed: () => generateQRDialog(
                  context: context,
                  fullAddress: 'Kathmandu',
                  destinationLatitude: '27.7172',
                  destinationLongitude: '85.3240',
                ),
                child: const Text('Open QR dialog'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

class _FakeQrRepository implements QrRepository {
  _FakeQrRepository({required this.generateResult});

  final Either<Failure, GeneratedQRResponse> generateResult;
  int generateCalls = 0;

  @override
  Future<Either<Failure, GeneratedQRResponse>> generateqr(
    GenerateQrRequest request,
  ) async {
    generateCalls++;
    return generateResult;
  }

  @override
  Future<Either<Failure, DataSnapshot<List<MyQRResponse>>>> getmyqr({
    bool forceRefresh = false,
  }) async => Right(DataSnapshot.remote(const <MyQRResponse>[]));

  @override
  Future<Either<Failure, DeleteQrResponse>> deleteQr(DeleteQrRequest request) =>
      throw UnimplementedError();
}
