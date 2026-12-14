import 'package:dio/dio.dart';
import 'package:ramro_postal_service/core/constants/app_constants.dart';

Future<String> getGoogleLocationName(double latitude, double longitude) async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
    ),
  );
  try {
    final googleResponse = await dio.get<Map<String, dynamic>>(
      'https://maps.googleapis.com/maps/api/geocode/json',
      queryParameters: {
        'latlng': '$latitude,$longitude',
        'key': AppConstant.googleMapAPI,
      },
      options: Options(headers: const {}),
    );
    final results = googleResponse.data?['results'];
    if (results is! List || results.isEmpty) return 'Unknown address';

    final firstResult = results.first;
    if (firstResult is! Map) return 'Unknown address';
    return firstResult['formatted_address']?.toString().trim().isNotEmpty ==
            true
        ? firstResult['formatted_address'].toString().trim()
        : 'Unknown address';
  } catch (e) {
    return "Unknown address";
  }
}
