import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ramro_postal_service/core/error/failures.dart';
import 'package:ramro_postal_service/core/models/data_snapshot.dart';
import 'package:ramro_postal_service/features/common/data/models/success_respone.dart';
import 'package:ramro_postal_service/features/package/data/models/available_package.dart';
import 'package:ramro_postal_service/features/package/domain/repositories/package_repository.dart';
import 'package:ramro_postal_service/features/package/domain/usecases/get_pacakge_usecase.dart';
import 'package:ramro_postal_service/features/package/presentation/controllers/package_controller.dart';
import 'package:ramro_postal_service/features/package/presentation/pages/available_package.dart';
import 'package:ramro_postal_service/features/subscription/data/models/my_subscription_response.dart';
import 'package:ramro_postal_service/features/subscription/data/models/subscribe_request.dart';
import 'package:ramro_postal_service/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:ramro_postal_service/features/subscription/domain/usecases/get_my_subscription_usecase.dart';
import 'package:ramro_postal_service/features/subscription/domain/usecases/renew_subscription_usecase.dart';
import 'package:ramro_postal_service/features/subscription/domain/usecases/subscribe_package_usecase.dart';
import 'package:ramro_postal_service/features/subscription/presentation/controllers/subscription_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => Get.testMode = true);

  tearDown(Get.reset);

  testWidgets(
    'Subscribe remains usable after the subscription lookup finishes with no data',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final packageRepository = _PackageRepository();
      final subscriptionRepository = _SubscriptionRepository();
      final packageController = Get.put(
        PackageController(
          getPacakgeUseCase: GetPacakgeUseCase(packageRepository),
        ),
      );
      final subscriptionController = Get.put(
        SubscriptionController(
          getMySubscriptionUseCase: GetMySubscriptionUseCase(
            subscriptionRepository,
          ),
          renewSubscriptionUseCase: RenewSubscriptionUseCase(
            subscriptionRepository,
          ),
          subscribePackageUseCase: SubscribePackageUseCase(
            subscriptionRepository,
          ),
        ),
      );

      await tester.pumpWidget(const GetMaterialApp(home: SizedBox.shrink()));
      await tester.pump();

      packageController
        ..packageSnapshot.value = DataSnapshot.remote(
          packageRepository.packages,
        )
        ..availablePackages.assignAll(packageRepository.packages)
        ..isLoading.value = false;
      subscriptionController
        ..mySubscription.value = null
        ..errorMessage.value = 'No active subscription found'
        ..isGettingMySubscription.value = true;

      await tester.pumpWidget(
        const GetMaterialApp(home: AvailablePackageScreen()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      ElevatedButton subscribeButton() => tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Subscribe'),
      );

      expect(packageController.packageSnapshot.value?.isStale, isFalse);
      expect(subscribeButton().onPressed, isNull);

      subscriptionController.isGettingMySubscription.value = false;
      await tester.pump();

      expect(subscribeButton().onPressed, isNotNull);

      await tester.tap(find.text('Subscribe'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));

      expect(subscriptionRepository.subscribedPackageIds, [7]);
    },
  );
}

class _PackageRepository implements PackageRepository {
  final packages = [
    AvailablePackageModel(
      id: 7,
      title: 'Starter',
      price: '49.64',
      tax: '0.00',
      packageType: 'one_time',
      availableTokens: 20,
      status: 'active',
      hasSubscribed: false,
    ),
  ];

  @override
  Future<Either<Failure, DataSnapshot<List<AvailablePackageModel>>>>
  getPacakge() async => Right(DataSnapshot.remote(packages));
}

class _SubscriptionRepository implements SubscriptionRepository {
  final subscribedPackageIds = <int>[];

  @override
  Future<Either<Failure, MySubscriptionResponse>> getMySubscription() async {
    return const Right(
      MySubscriptionResponse(success: true, subscription: null),
    );
  }

  @override
  Future<Either<Failure, SuccessResponse>> renewSubscription(
    SubscribeRequest request,
  ) async {
    return Right(SuccessResponse(success: true, message: 'Renewed'));
  }

  @override
  Future<Either<Failure, SuccessResponse>> subscribePackage(
    SubscribeRequest request,
  ) async {
    subscribedPackageIds.add(request.packageId);
    return Right(SuccessResponse(success: true, message: 'Subscribed'));
  }
}
