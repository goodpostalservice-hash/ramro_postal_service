import '../exceptions/api_exceptions.dart';
import 'failures.dart';

abstract final class FailureMapper {
  static bool isTransient(Failure failure) =>
      failure is NetworkFailure ||
      failure is TimeoutFailure ||
      failure is ServerFailure;

  static Failure from(Object error) {
    return switch (error) {
      NoInternetException(:final message, :final errorCode, :final errors) =>
        NetworkFailure(message, errorCode: errorCode, errors: errors),
      TimeoutApiException(:final message, :final errorCode, :final errors) =>
        TimeoutFailure(message, errorCode: errorCode, errors: errors),
      UnauthorizedException(:final message, :final errorCode, :final errors) =>
        UnauthorizedFailure(message, errorCode: errorCode, errors: errors),
      ForbiddenException(:final message, :final errorCode, :final errors) =>
        ForbiddenFailure(message, errorCode: errorCode, errors: errors),
      ValidationException(:final message, :final errorCode, :final errors) =>
        ValidationFailure(message, errorCode: errorCode, errors: errors),
      NotFoundException(:final message, :final errorCode, :final errors) =>
        NotFoundFailure(message, errorCode: errorCode, errors: errors),
      RequestCancelledException(
        :final message,
        :final errorCode,
        :final errors,
      ) =>
        RequestCancelledFailure(message, errorCode: errorCode, errors: errors),
      ServerException(:final message, :final errorCode, :final errors) =>
        ServerFailure(message, errorCode: errorCode, errors: errors),
      BadRequestException(:final message, :final errorCode, :final errors) =>
        ValidationFailure(message, errorCode: errorCode, errors: errors),
      ApiException(:final message, :final errorCode, :final errors) =>
        UnexpectedFailure(message, errorCode: errorCode, errors: errors),
      _ => UnexpectedFailure('Something went wrong. Please try again.'),
    };
  }
}
