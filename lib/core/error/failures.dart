sealed class Failure implements Exception {
  const Failure(this.message);
  final String message;

  @override
  String toString() => message;
}

class NetworkFailure extends Failure {
  const NetworkFailure() : super('No internet connection');
}

class NotFoundFailure extends Failure {
  const NotFoundFailure() : super('Contact not found on server');
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server error, please try again']);
}