import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/file_utils.dart';
import '../../documents/data/document_model.dart';
import '../../documents/data/document_repository.dart';
import '../../scanner/data/image_enhancer.dart';

/// Layanan ekspor PDF/JPG, bagikan (WhatsApp, Drive, email), dan cetak (Android Print / AirPrint).
/// Otomatis menyesuaikan orientasi halaman (portrait/landscape) dan rasio kertas
/// agar teks, gambar, dan tanda tangan selalu tampil besar, tajam, dan tidak terpotong.
class ExportService {
  ExportService({required DocumentRepository repository}) : _repository = repository;

  final DocumentRepository _repository;

  /// Membuat bytes PDF multi-halaman bersih tanpa watermark.
  Future<Uint8List> buildPdfBytes(ScannedDocument document) async {
    final pagesBytes = await _repository.readAllPagesBytes(document.id);
    if (pagesBytes.isEmpty) {
      throw const ExportException('Dokumen tidak memiliki halaman untuk diekspor.');
    }

    final pdf = pw.Document(
      title: document.title,
      author: 'PindaiKu',
      creator: 'PindaiKu Offline Scanner',
    );

    for (final imgBytes in pagesBytes) {
      final dims = ImageEnhancer.readDimensions(imgBytes);
      final pageFormat = _resolvePdfPageFormat(document.paperSize, dims);
      final margin = document.paperSize == PaperSizeOption.autoFit ? 0.0 : 8.0;
      final image = pw.MemoryImage(imgBytes);

      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat,
          margin: pw.EdgeInsets.all(margin),
          build: (context) {
            return pw.Center(
              child: pw.Image(
                image,
                fit: pw.BoxFit.contain,
                dpi: 300,
              ),
            );
          },
        ),
      );
    }

    return pdf.save();
  }

  /// Menyimpan PDF sementara ke cache untuk dibagikan atau diekspor.
  Future<File> createTemporaryPdf(ScannedDocument document) async {
    final pdfBytes = await buildPdfBytes(document);
    final tempDir = await getTemporaryDirectory();
    final safeName = FileUtils.sanitizeFileName(document.title);
    final outFile = File(p.join(tempDir.path, '$safeName.pdf'));
    await outFile.writeAsBytes(pdfBytes, flush: true);
    return outFile;
  }

  /// Menyimpan JPG sementara untuk setiap halaman dokumen.
  Future<List<File>> createTemporaryJpgs(ScannedDocument document) async {
    final pagesBytes = await _repository.readAllPagesBytes(document.id);
    if (pagesBytes.isEmpty) {
      throw const ExportException('Dokumen tidak memiliki halaman untuk diekspor.');
    }

    final tempDir = await getTemporaryDirectory();
    final safeName = FileUtils.sanitizeFileName(document.title);
    final files = <File>[];

    for (var i = 0; i < pagesBytes.length; i++) {
      final suffix = pagesBytes.length > 1 ? '_hal_${i + 1}' : '';
      final outFile = File(p.join(tempDir.path, '$safeName$suffix.jpg'));
      await outFile.writeAsBytes(pagesBytes[i], flush: true);
      files.add(outFile);
    }
    return files;
  }

  /// Bagikan dokumen sebagai PDF atau JPG melalui lembar berbagi native (WhatsApp, Google Drive, Dropbox, dll).
  Future<void> shareDocument(
    ScannedDocument document, {
    ExportFormat? formatOverride,
  }) async {
    final format = formatOverride ?? document.format;
    if (format == ExportFormat.jpg) {
      final files = await createTemporaryJpgs(document);
      await Share.shareXFiles(
        files.map((f) => XFile(f.path, mimeType: 'image/jpeg')).toList(),
        subject: document.title,
      );
      return;
    }

    final pdfFile = await createTemporaryPdf(document);
    await Share.shareXFiles(
      [XFile(pdfFile.path, mimeType: 'application/pdf')],
      subject: document.title,
    );
  }

  /// Cetak dokumen memakai layanan cetak bawaan Android atau AirPrint di iOS.
  Future<void> printDocument(ScannedDocument document) async {
    final pdfBytes = await buildPdfBytes(document);
    await Printing.layoutPdf(
      name: '${FileUtils.sanitizeFileName(document.title)}.pdf',
      onLayout: (format) async => pdfBytes,
    );
  }

  PdfPageFormat _resolvePdfPageFormat(
    PaperSizeOption option,
    ({int width, int height})? imageDims,
  ) {
    final isLandscape = imageDims != null && imageDims.width > imageDims.height;

    if (option == PaperSizeOption.autoFit && imageDims != null && imageDims.width > 0 && imageDims.height > 0) {
      // Gunakan lebar standar A4 dan tinggi proporsional agar 100% pas tanpa area putih berlebih.
      final ratio = imageDims.height / imageDims.width;
      final baseWidth = isLandscape ? PdfPageFormat.a4.height : PdfPageFormat.a4.width;
      return PdfPageFormat(baseWidth, baseWidth * ratio);
    }

    final baseFormat = switch (option) {
      PaperSizeOption.letter => PdfPageFormat.letter,
      PaperSizeOption.f4 => const PdfPageFormat(
          215 * PdfPageFormat.mm,
          330 * PdfPageFormat.mm,
        ),
      PaperSizeOption.a4 || PaperSizeOption.autoFit => PdfPageFormat.a4,
    };

    return isLandscape ? baseFormat.landscape : baseFormat.portrait;
  }
}
