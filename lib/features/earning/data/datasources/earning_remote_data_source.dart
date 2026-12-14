import 'package:ramro_postal_service/core/constants/app_exports.dart';

import '../../../../core/network/api_client.dart';
import '../models/today_earning_response.dart';
import '../models/earning_response.dart';

abstract class EarningRemoteDataSource {
  Future<TodayEarningResponse> getTodayEarning();
  Future<EarningResponse> getEarning();
}

class EarningRemoteDataSourceImpl implements EarningRemoteDataSource {
  final ApiClient apiClient;
  const EarningRemoteDataSourceImpl({required this.apiClient});
  @override
  Future<TodayEarningResponse> getTodayEarning() async {
    final response = await apiClient.get(
      ApiConstant.todayEarning,
      needToken: true,
      checkConnectivity: true,
      maxRetries: 1,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
    );

    return TodayEarningResponse.fromJson(
      _responseMap(response.data, endpoint: ApiConstant.todayEarning),
    );
  }

  @override
  Future<EarningResponse> getEarning() async {
    final response = await apiClient.get(
      ApiConstant.earning,
      needToken: true,
      checkConnectivity: true,
      maxRetries: 1,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
    );

    return EarningResponse.fromJson(
      _responseMap(response.data, endpoint: ApiConstant.earning),
    );
  }
}

Map<String, dynamic> _responseMap(dynamic data, {required String endpoint}) {
  if (data is Map) return Map<String, dynamic>.from(data);
  throw FormatException(
    'Expected a JSON object from $endpoint, received ${data.runtimeType}',
  );
}
