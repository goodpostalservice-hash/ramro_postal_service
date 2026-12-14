class ApiException implements Exception {
  final String message;
  final String? errorCode;
  final Map<String, List<String>> errors;

  const ApiException(this.message, {this.errorCode, this.errors = const {}});

  @override
  String toString() => message;
}

class NoInternetException extends ApiException {
  const NoInternetException(super.message, {super.errorCode, super.errors});
}

class TimeoutApiException extends ApiException {
  const TimeoutApiException(super.message, {super.errorCode, super.errors});
}

class BadRequestException extends ApiException {
  const BadRequestException(super.message, {super.errorCode, super.errors});
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException(super.message, {super.errorCode, super.errors});
}

class ForbiddenException extends ApiException {
  const ForbiddenException(super.message, {super.errorCode, super.errors});
}

class NotFoundException extends ApiException {
  const NotFoundException(super.message, {super.errorCode, super.errors});
}

class ValidationException extends ApiException {
  const ValidationException(super.message, {super.errorCode, super.errors});
}

class ServerException extends ApiException {
  const ServerException(super.message, {super.errorCode, super.errors});
}

class RequestCancelledException extends ApiException {
  const RequestCancelledException(
    super.message, {
    super.errorCode,
    super.errors,
  });
}
