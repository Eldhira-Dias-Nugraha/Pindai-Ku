import 'package:cunning_document_scanner/cunning_document_scanner.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/constants.dart';

/// Layanan pemindaian dokumen multi-halaman dengan deteksi tepi otomatis
/// (memakai `cunning_document_scanner` — ML Kit Document Scanner di Android & VisionKit di iOS)
/// serta dukungan impor gambar dari galeri atau file manager.
class ScanService {
  ScanService({ImagePicker? imagePicker}) : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  /// Membuka kamera pemindai dokumen native dengan deteksi tepi otomatis.
  /// Mengembalikan daftar path gambar hasil crop rapi (bisa multi-halaman).
  Future<List<String>> scanDocuments({
    int noOfPages = AppConstants.maxScanPages,
    bool isGalleryImportAllowed = true,
  }) async {
    try {
      final pictures = await CunningDocumentScanner.getPictures(
        noOfPages: noOfPages,
        isGalleryImportAllowed: isGalleryImportAllowed,
      );
      return pictures ?? <String>[];
    } catch (e) {
      AppLogger.error('ScanService', 'Pemindaian dokumen gagal', e);
      throw const ScannerException(
        'Kamera pemindai tidak dapat dibuka. Pastikan izin kamera aktif di Pengaturan perangkat.',
      );
    }
  }

  /// Mengambil foto dokumen full-frame resolusi penuh langsung dari kamera perangkat
  /// (tanpa crop otomatis yang memotong pinggir atau memudarkan tanda tangan).
  Future<String?> captureFullFramePhoto() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 100,
      );
      return picked?.path;
    } catch (e) {
      AppLogger.error('ScanService', 'Pengambilan foto kamera gagal', e);
      throw const ScannerException(
        'Kamera tidak dapat dibuka. Pastikan izin kamera aktif di Pengaturan perangkat.',
      );
    }
  }

  /// Impor satu atau banyak gambar dari galeri perangkat.
  Future<List<String>> importFromGallery() async {
    try {
      final picked = await _imagePicker.pickMultiImage(imageQuality: 98);
      return picked.map((x) => x.path).toList();
    } catch (e) {
      AppLogger.error('ScanService', 'Impor galeri gagal', e);
      throw const ScannerException('Gagal mengimpor gambar dari galeri.');
    }
  }

  /// Impor file gambar dari manajer file.
  Future<List<String>> importFromFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.image,
      );
      if (result == null) return <String>[];
      return result.paths.whereType<String>().toList();
    } catch (e) {
      AppLogger.error('ScanService', 'Impor file gagal', e);
      throw const ScannerException('Gagal memilih file gambar.');
    }
  }
}
