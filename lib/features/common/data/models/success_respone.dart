import '../../../../core/models/api_response_metadata.dart';

class SuccessResponse {
  final bool success;
  final String message;
  final String? errorCode;
  final ApiValidationErrors errors;

  const SuccessResponse({
    required this.success,
    required this.message,
    this.errorCode,
    this.errors = const {},
  });

  factory SuccessResponse.fromJson(Map<String, dynamic> json) {
    final metadata = ApiResponseMetadata.fromJson(json);
    return SuccessResponse(
      success: metadata.success ?? false,
      message: metadata.message ?? '',
      errorCode: metadata.errorCode,
      errors: metadata.errors,
    );
  }
}
