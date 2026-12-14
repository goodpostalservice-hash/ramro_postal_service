abstract class Failure {
  final String message;
  final String? errorCode;
  final Map<String, List<String>> errors;

  const Failure(this.message, {this.errorCode, this.errors = const {}});
}

class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.errorCode, super.errors});
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.errorCode, super.errors});
}

class TimeoutFailure extends Failure {
  const TimeoutFailure(super.message, {super.errorCode, super.errors});
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message, {super.errorCode, super.errors});
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure(super.message, {super.errorCode, super.errors});
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.errorCode, super.errors});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {super.errorCode, super.errors});
}

class RequestCancelledFailure extends Failure {
  const RequestCancelledFailure(super.message, {super.errorCode, super.errors});
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message, {super.errorCode, super.errors});
}
