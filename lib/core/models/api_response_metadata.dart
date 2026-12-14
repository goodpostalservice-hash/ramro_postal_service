typedef ApiValidationErrors = Map<String, List<String>>;

const apiGeneralErrorKey = '_general';
const unknownApiErrorCode = 'UNKNOWN_ERROR';

/// Fields shared by API responses, regardless of their endpoint-specific data.
class ApiResponseMetadata {
  final bool? success;
  final String? message;
  final String? errorCode;
  final ApiValidationErrors errors;

  const ApiResponseMetadata({
    this.success,
    this.message,
    this.errorCode,
    this.errors = const {},
  });

  factory ApiResponseMetadata.fromJson(Map<String, dynamic> json) {
    final rawSuccess = json['success'];
    final rawMessage = json['message'];
    final rawErrorCode = json['error_code'];
    final success = rawSuccess is bool ? rawSuccess : null;
    final parsedErrorCode = rawErrorCode?.toString().trim();

    return ApiResponseMetadata(
      success: success,
      message: rawMessage?.toString(),
      errorCode: parsedErrorCode?.isNotEmpty == true
          ? parsedErrorCode
          : success == false
          ? unknownApiErrorCode
          : null,
      errors: normalizeApiValidationErrors(json['errors']),
    );
  }

  String get failureErrorCode {
    final code = errorCode?.trim();
    return code == null || code.isEmpty ? unknownApiErrorCode : code;
  }

  String? get firstValidationMessage {
    for (final messages in errors.values) {
      if (messages.isNotEmpty) return messages.first;
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'success': success,
      'message': message,
      if (errorCode != null) 'error_code': errorCode,
      if (errors.isNotEmpty) 'errors': errors,
    };
  }
}

ApiValidationErrors normalizeApiValidationErrors(Object? rawErrors) {
  final normalized = <String, List<String>>{};

  void addMessages(String key, Object? value) {
    final messages = _stringMessages(value);
    if (messages.isNotEmpty) normalized[key] = messages;
  }

  if (rawErrors is Map) {
    for (final entry in rawErrors.entries) {
      addMessages(entry.key.toString(), entry.value);
    }
  } else if (rawErrors != null) {
    addMessages(apiGeneralErrorKey, rawErrors);
  }

  return Map<String, List<String>>.unmodifiable(normalized);
}

List<String> _stringMessages(Object? value) {
  if (value == null) return const [];

  if (value is Map) {
    return value.values.expand(_stringMessages).toList(growable: false);
  }

  if (value is Iterable && value is! String) {
    return value.expand(_stringMessages).toList(growable: false);
  }

  final message = value.toString().trim();
  return message.isEmpty ? const [] : <String>[message];
}
