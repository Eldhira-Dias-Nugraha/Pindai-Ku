import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan kunci aman berbasis Android Keystore & iOS Keychain (Bagian 13).
class KeyStore {
  KeyStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
                keyCipherAlgorithm: KeyCipherAlgorithm.RSA_ECB_OAEPwithSHA_256andMGF1Padding,
                storageCipherAlgorithm: StorageCipherAlgorithm.AES_GCM_NoPadding,
              ),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  final FlutterSecureStorage _storage;

  static const String _fileKeyName = 'pindaiku_aes256_file_key_v1';
  static const String _dbKeyName = 'pindaiku_sqlcipher_db_key_v1';
  static const String _pinHashKeyName = 'pindaiku_app_pin_hash_v1';

  /// Mengambil kunci enkripsi file 256-bit (32 byte), atau membuatnya jika belum ada.
  Future<List<int>> getOrCreateFileKey() async {
    final existing = await _storage.read(key: _fileKeyName);
    if (existing != null && existing.isNotEmpty) {
      return base64Decode(existing);
    }
    final key = _generateSecureBytes(32);
    await _storage.write(key: _fileKeyName, value: base64Encode(key));
    return key;
  }

  /// Mengambil passphrase hex 256-bit untuk database SQLCipher.
  Future<String> getOrCreateDatabaseKey() async {
    final existing = await _storage.read(key: _dbKeyName);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final keyBytes = _generateSecureBytes(32);
    final keyBase64 = base64Encode(keyBytes);
    await _storage.write(key: _dbKeyName, value: keyBase64);
    return keyBase64;
  }

  Future<void> savePinHash(String hash) async {
    await _storage.write(key: _pinHashKeyName, value: hash);
  }

  Future<String?> readPinHash() => _storage.read(key: _pinHashKeyName);

  Future<void> deletePinHash() => _storage.delete(key: _pinHashKeyName);

  /// Hapus seluruh kunci (digunakan saat reset aplikasi / hapus akun total).
  Future<void> clearAll() => _storage.deleteAll();

  List<int> _generateSecureBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }
}
