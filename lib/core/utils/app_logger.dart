import 'package:flutter/foundation.dart';

/// Logger aman sesuai Brief Bagian 13:
/// - Tidak mencetak isi/nama/path dokumen sensitif ke log.
/// - Nonaktif pada build rilis.
class AppLogger {
  AppLogger._();

  static void info(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$tag] INFO: ${_redact(message)}');
    }
  }

  static void error(String tag, String message, [Object? error]) {
    if (kDebugMode) {
      final errType = error != null ? ' (${error.runtimeType})' : '';
      debugPrint('[$tag] ERROR: ${_redact(message)}$errType');
    }
  }

  static String _redact(String input) {
    return input
        .replaceAll(RegExp(r'/[^\s]+\.(pdf|jpg|jpeg|png|enc)', caseSensitive: false), '[REDACTED_PATH]')
        .replaceAll(RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'), '[REDACTED_EMAIL]');
  }
}
