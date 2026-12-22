/// Hierarki exception aplikasi PindaiKu tanpa membocorkan detail sensitif ke UI.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class SecurityException extends AppException {
  const SecurityException(super.message, {super.code});
}

class ScannerException extends AppException {
  const ScannerException(super.message, {super.code});
}

class StorageException extends AppException {
  const StorageException(super.message, {super.code});
}

class ExportException extends AppException {
  const ExportException(super.message, {super.code});
}

class AuthException extends AppException {
  const AuthException(super.message, {super.code});
}
