/// Kontrak layanan OCR Bahasa Indonesia (disiapkan untuk Tahap 2 sesuai Brief Bagian 4).
/// Pada Tahap 1 (MVP), antarmuka sudah tersedia agar struktur folder Bagian 10 lengkap.
abstract class OcrService {
  Future<String> recognizeTextFromImage(String imagePath);
}

class OcrServiceStub implements OcrService {
  @override
  Future<String> recognizeTextFromImage(String imagePath) async {
    throw UnimplementedError('OCR Bahasa Indonesia dijadwalkan pada Tahap 2.');
  }
}
