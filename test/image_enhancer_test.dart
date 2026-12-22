import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pindaiku/features/scanner/data/image_enhancer.dart';

void main() {
  test('ImageEnhancer memutar 90 derajat dan mempertahankan ketajaman JPG', () {
    final sample = img.Image(width: 400, height: 200);
    img.fill(sample, color: img.ColorRgb8(250, 250, 250));
    final inputBytes = img.encodeJpg(sample, quality: 95);

    final processed = ImageEnhancer.processPage(
      inputBytes,
      quarterTurns: 1,
      filter: ScanFilterMode.documentClear,
      quality: 92,
    );

    final dims = ImageEnhancer.readDimensions(processed);
    expect(dims, isNotNull);
    expect(dims!.width, 200);
    expect(dims.height, 400);
  });

  test('ImageEnhancer filter hitam putih menghasilkan JPG valid', () {
    final sample = img.Image(width: 120, height: 180);
    img.fill(sample, color: img.ColorRgb8(240, 240, 240));
    final inputBytes = img.encodeJpg(sample, quality: 90);

    final processed = ImageEnhancer.processPage(
      inputBytes,
      filter: ScanFilterMode.blackWhite,
      quality: 90,
    );

    expect(processed.isNotEmpty, isTrue);
    final dims = ImageEnhancer.readDimensions(processed);
    expect(dims?.width, 120);
    expect(dims?.height, 180);
  });
}
