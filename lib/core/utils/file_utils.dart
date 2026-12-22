import 'package:intl/intl.dart';

/// Utilitas pemformatan file, tanggal, dan sanitasi nama dokumen.
class FileUtils {
  FileUtils._();

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static String formatDate(DateTime date, {String locale = 'id'}) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays == 0 && now.day == date.day) {
      return DateFormat('HH:mm', locale).format(date);
    }
    if (diff.inDays < 7) {
      return DateFormat('EEE, d MMM', locale).format(date);
    }
    return DateFormat('d MMM yyyy', locale).format(date);
  }

  /// Menghapus karakter terlarang agar aman dipakai sebagai nama file ekspor.
  static String sanitizeFileName(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) {
      return 'PindaiKu_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}';
    }
    return cleaned.length > 80 ? cleaned.substring(0, 80) : cleaned;
  }

  static String defaultScanTitle() {
    return 'Pindaian ${DateFormat('d MMM yyyy HH.mm').format(DateTime.now())}';
  }
}
