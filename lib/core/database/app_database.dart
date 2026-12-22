import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../security/key_store.dart';
import '../utils/constants.dart';

/// Database SQLite terenkripsi memakai SQLCipher (Brief Bagian 13).
/// Kunci enkripsi disimpan di Android Keystore / iOS Keychain melalui [KeyStore].
class AppDatabase {
  AppDatabase({required KeyStore keyStore}) : _keyStore = keyStore;

  final KeyStore _keyStore;
  Database? _db;

  static const String _dbName = 'pindaiku_vault.db';
  static const int _dbVersion = 1;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _openEncryptedDatabase();
    return _db!;
  }

  Future<Database> _openEncryptedDatabase() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(docsDir.path, 'vault', _dbName);
    final password = await _keyStore.getOrCreateDatabaseKey();

    return openDatabase(
      dbPath,
      version: _dbVersion,
      password: password,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE folders (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            is_system INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE documents (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            folder_id TEXT NOT NULL,
            format TEXT NOT NULL DEFAULT 'pdf',
            paper_size TEXT NOT NULL DEFAULT 'A4',
            quality INTEGER NOT NULL DEFAULT 85,
            page_count INTEGER NOT NULL DEFAULT 0,
            file_size_bytes INTEGER NOT NULL DEFAULT 0,
            is_favorite INTEGER NOT NULL DEFAULT 0,
            is_trashed INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            FOREIGN KEY (folder_id) REFERENCES folders (id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE document_pages (
            id TEXT PRIMARY KEY,
            document_id TEXT NOT NULL,
            page_index INTEGER NOT NULL,
            encrypted_path TEXT NOT NULL,
            size_bytes INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (document_id) REFERENCES documents (id) ON DELETE CASCADE
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_documents_folder ON documents(folder_id)',
        );
        await db.execute(
          'CREATE INDEX idx_documents_updated ON documents(updated_at DESC)',
        );
        await db.execute(
          'CREATE INDEX idx_pages_document ON document_pages(document_id, page_index)',
        );

        final now = DateTime.now().millisecondsSinceEpoch;
        await db.insert('folders', {
          'id': AppConstants.folderWorkId,
          'name': 'Kerja',
          'is_system': 1,
          'created_at': now,
        });
        await db.insert('folders', {
          'id': AppConstants.folderReceiptId,
          'name': 'Nota',
          'is_system': 1,
          'created_at': now,
        });
        await db.insert('folders', {
          'id': AppConstants.folderPersonalId,
          'name': 'Pribadi',
          'is_system': 1,
          'created_at': now,
        });
      },
    );
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
