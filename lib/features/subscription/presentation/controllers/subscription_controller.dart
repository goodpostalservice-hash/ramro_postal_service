import 'package:get/get.dart';
import 'package:ramro_postal_service/core/constants/app_exports.dart';
import '../../../../core/usecases/usecase.dart';
import '../../data/models/my_subscription_response.dart';
import '../../domain/usecases/get_my_subscription_usecase.dart';
import '../../domain/usecases/renew_subscription_usecase.dart';
import '../../data/models/subscribe_request.dart';
import '../../domain/usecases/subscribe_package_usecase.dart';

class SubscriptionController extends GetxController {
  // USECASE_FIELDS_START

  final GetMySubscriptionUseCase getMySubscriptionUseCase;

  final RenewSubscriptionUseCase renewSubscriptionUseCase;
  final SubscribePackageUseCase subscribePackageUseCase;
  // USECASE_FIELDS_END

  SubscriptionController({
    // USECASE_CONSTRUCTOR_START
    required this.getMySubscriptionUseCase,
    required this.renewSubscriptionUseCase,
    required this.subscribePackageUseCase,
    // USECASE_CONSTRUCTOR_END
  });

  final isGettingMySubscription = false.obs;
  final isRenewingSubscription = false.obs;
  final renewingPackageId = RxnInt();
  final isSubscribingPackage = false.obs;
  final subscribingPackageId = RxnInt();
  final mySubscription = Rxn<MySubscriptionResponse>();
  final errorMessage = RxnString();

  Future<void> getMySubscription() async {
    try {
      isGettingMySubscription.value = true;
      errorMessage.value = null;

      final result = await getMySubscriptionUseCase(const NoParams());

      result.fold(
        (failure) {
          errorMessage.value = failure.message;
          AppSnackbar.error(failure.message, title: 'Error');
        },
        (response) {
          mySubscription.value = response;
        },
      );
    } catch (e) {
      errorMessage.value = e.toString();
      AppSnackbar.error(e.toString(), title: 'Error');
    } finally {
      isGettingMySubscription.value = false;
    }
  }

  bool isRenewing(int packageId) =>
      isRenewingSubscription.value && renewingPackageId.value == packageId;

  Future<bool> renewSubscription(SubscribeRequest request) async {
    try {
      isRenewingSubscription.value = true;
      renewingPackageId.value = request.packageId;

      final result = await renewSubscriptionUseCase(request);

      return await result.fold<Future<bool>>(
        (failure) {
          AppSnackbar.error(failure.message, title: 'Error');
          return Future.value(false);
        },
        (response) async {
          if (response.success != true) {
            AppSnackbar.error(response.message, title: 'Renewal failed');
            return false;
          }
          await getMySubscription();
          AppSnackbar.success(response.message, title: 'Subscription renewed');
          return true;
        },
      );
    } catch (e) {
      AppSnackbar.error(e.toString(), title: 'Error');
      return false;
    } finally {
      isRenewingSubscription.value = false;
      renewingPackageId.value = null;
    }
  }

  @override
  void onInit() {
    super.onInit();
    getMySubscription();
  }

  bool isSubscribing(int packageId) =>
      isSubscribingPackage.value && subscribingPackageId.value == packageId;

  Future<bool> subscribePackage(SubscribeRequest request) async {
    try {
      isSubscribingPackage.value = true;
      subscribingPackageId.value = request.packageId;

      final result = await subscribePackageUseCase(request);

      return await result.fold<Future<bool>>(
        (failure) {
          AppSnackbar.error(failure.message, title: 'Error');
          return Future.value(false);
        },
        (response) async {
          if (response.success == true) {
            await getMySubscription();
            AppSnackbar.success(response.message, title: 'Success');
            return true;
          } else {
            AppSnackbar.error(response.message, title: 'Subscription failed');
            return false;
          }
        },
      );
    } catch (e) {
      AppSnackbar.error(e.toString(), title: 'Error');
      return false;
    } finally {
      isSubscribingPackage.value = false;
      subscribingPackageId.value = null;
    }
  }
}
