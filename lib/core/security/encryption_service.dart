import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../errors/app_exception.dart';
import 'key_store.dart';

/// Layanan enkripsi file lokal menggunakan AES-256-GCM (Brief Bagian 13).
/// Format file terenkripsi:
/// `[4 byte magic 'PDK1'] [12 byte nonce] [N byte ciphertext] [16 byte GCM tag]`
class EncryptionService {
  EncryptionService({required KeyStore keyStore}) : _keyStore = keyStore;

  final KeyStore _keyStore;
  final AesGcm _algorithm = AesGcm.with256bits();

  static const List<int> _magicHeader = [0x50, 0x44, 0x4B, 0x31]; // "PDK1"
  static const int _nonceLength = 12;
  static const int _macLength = 16;

  SecretKey? _cachedKey;

  Future<SecretKey> _getSecretKey() async {
    if (_cachedKey != null) return _cachedKey!;
    final raw = await _keyStore.getOrCreateFileKey();
    _cachedKey = SecretKey(raw);
    return _cachedKey!;
  }

  /// Mengenkripsi bytes dengan AES-256-GCM dan menambahkan header versi + nonce + tag.
  Future<Uint8List> encryptBytes(Uint8List plainBytes) async {
    try {
      final secretKey = await _getSecretKey();
      final nonce = _algorithm.newNonce();
      final secretBox = await _algorithm.encrypt(
        plainBytes,
        secretKey: secretKey,
        nonce: nonce,
      );

      final builder = BytesBuilder(copy: false)
        ..add(_magicHeader)
        ..add(secretBox.nonce)
        ..add(secretBox.cipherText)
        ..add(secretBox.mac.bytes);
      return builder.toBytes();
    } catch (e) {
      throw const SecurityException('Gagal mengenkripsi file dokumen.');
    }
  }

  /// Mendekripsi bytes yang sebelumnya dienkripsi dengan [encryptBytes].
  Future<Uint8List> decryptBytes(Uint8List encryptedBytes) async {
    try {
      const minLength = 4 + _nonceLength + _macLength;
      if (encryptedBytes.length < minLength) {
        throw const SecurityException('Format file terenkripsi tidak valid.');
      }

      for (var i = 0; i < _magicHeader.length; i++) {
        if (encryptedBytes[i] != _magicHeader[i]) {
          throw const SecurityException('Header file terenkripsi tidak dikenali.');
        }
      }

      final nonceStart = _magicHeader.length;
      final cipherStart = nonceStart + _nonceLength;
      final macStart = encryptedBytes.length - _macLength;

      final nonce = encryptedBytes.sublist(nonceStart, cipherStart);
      final cipherText = encryptedBytes.sublist(cipherStart, macStart);
      final macBytes = encryptedBytes.sublist(macStart);

      final secretKey = await _getSecretKey();
      final secretBox = SecretBox(
        cipherText,
        nonce: nonce,
        mac: Mac(macBytes),
      );
      final plain = await _algorithm.decrypt(secretBox, secretKey: secretKey);
      return Uint8List.fromList(plain);
    } on SecurityException {
      rethrow;
    } catch (e) {
      throw const SecurityException('Gagal mendekripsi file dokumen.');
    }
  }

  /// Menyimpan file terenkripsi ke [destinationPath].
  Future<File> writeEncryptedFile(String destinationPath, Uint8List plainBytes) async {
    final encrypted = await encryptBytes(plainBytes);
    final file = File(destinationPath);
    await file.parent.create(recursive: true);
    return file.writeAsBytes(encrypted, flush: true);
  }

  /// Membaca dan mendekripsi file dari [encryptedPath].
  Future<Uint8List> readEncryptedFile(String encryptedPath) async {
    final file = File(encryptedPath);
    if (!await file.exists()) {
      throw const StorageException('File dokumen tidak ditemukan di perangkat.');
    }
    final encrypted = await file.readAsBytes();
    return decryptBytes(encrypted);
  }
}
