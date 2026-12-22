import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pindaiku/core/errors/app_exception.dart';
import 'package:pindaiku/core/security/encryption_service.dart';
import 'package:pindaiku/core/security/key_store.dart';

class _FakeKeyStore extends KeyStore {
  final List<int> _key = List<int>.generate(32, (i) => i + 1);

  @override
  Future<List<int>> getOrCreateFileKey() async => _key;
}

void main() {
  late EncryptionService encryptionService;

  setUp(() {
    encryptionService = EncryptionService(keyStore: _FakeKeyStore());
  });

  test('enkripsi dan dekripsi AES-256-GCM mengembalikan data identik', () async {
    final original = Uint8List.fromList('Dokumen Rahasia PindaiKu 123'.codeUnits);
    final encrypted = await encryptionService.encryptBytes(original);

    expect(encrypted, isNot(equals(original)));
    expect(encrypted.sublist(0, 4), equals([0x50, 0x44, 0x4B, 0x31])); // PDK1

    final decrypted = await encryptionService.decryptBytes(encrypted);
    expect(decrypted, equals(original));
  });

  test('data terenkripsi yang diubah memicu SecurityException', () async {
    final original = Uint8List.fromList('Kontrak Sewa 2026'.codeUnits);
    final encrypted = await encryptionService.encryptBytes(original);

    final tampered = Uint8List.fromList(encrypted);
    tampered[tampered.length - 1] ^= 0xFF;

    expect(
      () => encryptionService.decryptBytes(tampered),
      throwsA(isA<SecurityException>()),
    );
  });
}
