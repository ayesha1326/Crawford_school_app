/// Domain exceptions for Crawford Grammar School application layers.
class AppException implements Exception {
  final String message;
  final String? code;
  const AppException(this.message, {this.code});

  @override
  String toString() => message;
}

class ValidationException extends AppException {
  const ValidationException(super.message) : super(code: 'validation-error');
}

class ConflictException extends AppException {
  const ConflictException(super.message) : super(code: 'conflict');
}

class UnauthorizedException extends AppException {
  const UnauthorizedException(super.message) : super(code: 'unauthorized');
}
