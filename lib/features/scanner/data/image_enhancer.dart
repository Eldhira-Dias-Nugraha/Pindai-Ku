import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Mode filter pemindaian PindaiKu yang menjaga keterbacaan teks, gambar, dan tanda tangan.
enum ScanFilterMode {
  original('Asli', 'Warna asli kamera tanpa diubah'),
  documentClear('Jernih', 'Kontras & ketajaman optimal untuk teks dan TTD'),
  blackWhite('Hitam Putih', 'Grayscale kontras tinggi untuk cetak hemat tinta');

  const ScanFilterMode(this.label, this.description);
  final String label;
  final String description;
}

/// Pemroses gambar lokal agar hasil pindai tajam, tidak kabur, tidak terlalu terang,
/// dan mengikuti orientasi asli dokumen.
class ImageEnhancer {
  ImageEnhancer._();

  /// Memproses bytes gambar: memperbaiki orientasi EXIF, memutar sesuai [quarterTurns],
  /// menerapkan [filter], membatasi resolusi tinggi (maks 3000px untuk ketajaman cetak A4/F4),
  /// dan mengodekan ulang sebagai JPG berkualitas tinggi.
  static Uint8List processPage(
    Uint8List rawBytes, {
    int quarterTurns = 0,
    ScanFilterMode filter = ScanFilterMode.original,
    int quality = 92,
  }) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) return rawBytes;

    // 1. Terapkan orientasi EXIF agar foto kamera tidak miring 90°.
    img.Image image = img.bakeOrientation(decoded);

    // 2. Rotasi manual pengguna (kelipatan 90°).
    final turns = ((quarterTurns % 4) + 4) % 4;
    if (turns != 0) {
      image = img.copyRotate(image, angle: turns * 90);
    }

    // 3. Batasi sisi terpanjang 3000px (~260-300 DPI pada A4) agar teks kecil & TTD tajam.
    const maxDim = 3000;
    if (image.width > maxDim || image.height > maxDim) {
      image = image.width >= image.height
          ? img.copyResize(
              image,
              width: maxDim,
              interpolation: img.Interpolation.cubic,
            )
          : img.copyResize(
              image,
              height: maxDim,
              interpolation: img.Interpolation.cubic,
            );
    }

    // 4. Terapkan filter yang tidak memudarkan garis tipis maupun tanda tangan.
    switch (filter) {
      case ScanFilterMode.original:
        break;
      case ScanFilterMode.documentClear:
        image = _enhanceDocumentPreservingInk(image);
        break;
      case ScanFilterMode.blackWhite:
        image = _applyCrispGrayscale(image);
        break;
    }

    return Uint8List.fromList(
      img.encodeJpg(image, quality: quality.clamp(60, 98)),
    );
  }

  /// Peningkatan dokumen lembut:
  /// - Mencerahkan bayangan kertas tanpa menghapus teks abu-abu tipis atau TTD biru/hitam.
  /// - Menambah ketajaman ringan (unsharp convolution).
  static img.Image _enhanceDocumentPreservingInk(img.Image src) {
    final result = img.adjustColor(
      src,
      contrast: 1.18,
      brightness: 1.03,
      saturation: 1.05,
    );

    // Kernel sharpen ringan agar huruf kecil & goresan pulpen tajam.
    const sharpenKernel = <num>[
      0, -0.35, 0,
      -0.35, 2.4, -0.35,
      0, -0.35, 0,
    ];
    return img.convolution(result, filter: sharpenKernel, div: 1, offset: 0);
  }

  /// Grayscale kontras tinggi yang tetap mempertahankan gradasi tanda tangan & stempel.
  static img.Image _applyCrispGrayscale(img.Image src) {
    final gray = img.grayscale(src);
    final boosted = img.adjustColor(
      gray,
      contrast: 1.32,
      brightness: 1.04,
    );
    const sharpenKernel = <num>[
      0, -0.3, 0,
      -0.3, 2.2, -0.3,
      0, -0.3, 0,
    ];
    return img.convolution(boosted, filter: sharpenKernel, div: 1, offset: 0);
  }

  /// Membaca dimensi gambar tanpa mendistorsi orientasi.
  static ({int width, int height})? readDimensions(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final oriented = img.bakeOrientation(decoded);
    return (width: oriented.width, height: oriented.height);
  }
}
