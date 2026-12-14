import '../../../../core/models/api_response_metadata.dart';

class LogOutResponse {
  final bool success;
  final String message;
  final String? errorCode;
  final ApiValidationErrors errors;

  const LogOutResponse({
    required this.success,
    required this.message,
    this.errorCode,
    this.errors = const {},
  });

  factory LogOutResponse.fromJson(Map<String, dynamic> json) {
    final metadata = ApiResponseMetadata.fromJson(json);
    return LogOutResponse(
      success: metadata.success ?? false,
      message: metadata.message ?? '',
      errorCode: metadata.errorCode,
      errors: metadata.errors,
    );
  }
}
