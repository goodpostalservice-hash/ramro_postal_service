import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../common/data/models/success_respone.dart';
import '../models/terms_data.dart';

abstract class SettingsRemoteDataSource {
  Future<TermsData> getTermsAndConditions();
  Future<TermsData> getPrivacyPolicy();
  Future<SuccessResponse> deleteMyAccount();
}

class SettingsRemoteDataSourceImpl implements SettingsRemoteDataSource {
  final ApiClient apiClient;
  const SettingsRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<TermsData> getTermsAndConditions() =>
      _getDocument(ApiConstant.termsAndConditions);

  @override
  Future<TermsData> getPrivacyPolicy() =>
      _getDocument(ApiConstant.privacyPolicy);

  Future<TermsData> _getDocument(String endpoint) async {
    final response = await apiClient.get(
      endpoint,
      needToken: false,
      checkConnectivity: true,
      maxRetries: 1,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
    );

    return TermsData.fromJson(response.data);
  }

  @override
  Future<SuccessResponse> deleteMyAccount() async {
    final response = await apiClient.get(
      ApiConstant.deleteMyAccount,
      needToken: true,
      maxRetries: 0,
    );

    return SuccessResponse.fromJson(response.data);
  }
}
