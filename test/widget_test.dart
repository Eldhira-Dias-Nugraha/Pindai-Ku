import 'package:flutter_test/flutter_test.dart';
import 'package:pindaiku/core/utils/constants.dart';
import 'package:pindaiku/core/utils/file_utils.dart';

void main() {
  test('palet warna PindaiKu sesuai brief', () {
    expect(AppConstants.primaryBlue.value, 0xFF1D4ED8);
    expect(AppConstants.slateDark.value, 0xFF0F172A);
    expect(AppConstants.scanLineYellow.value, 0xFFFBBF24);
    expect(AppConstants.foldLightBlue.value, 0xFF93C5FD);
    expect(AppConstants.pureWhite.value, 0xFFFFFFFF);
  });

  test('formatBytes memformat ukuran dengan benar', () {
    expect(FileUtils.formatBytes(500), '500 B');
    expect(FileUtils.formatBytes(2048), '2.0 KB');
    expect(FileUtils.formatBytes(2 * 1024 * 1024), '2.00 MB');
  });

  test('sanitizeFileName menghapus karakter terlarang', () {
    expect(FileUtils.sanitizeFileName('Kontrak/Sewa:2026*?.pdf'), 'Kontrak_Sewa_2026__.pdf');
  });
}
