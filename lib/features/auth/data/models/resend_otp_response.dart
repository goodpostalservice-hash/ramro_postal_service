import '../../../../core/models/api_response_metadata.dart';

class ResendOtpResponse extends ApiResponseMetadata {
  const ResendOtpResponse({
    super.success,
    super.message,
    super.errorCode,
    super.errors,
  });

  factory ResendOtpResponse.fromJson(Map<String, dynamic> json) {
    final metadata = ApiResponseMetadata.fromJson(json);
    return ResendOtpResponse(
      success: metadata.success,
      message: metadata.message,
      errorCode: metadata.errorCode,
      errors: metadata.errors,
    );
  }
}
