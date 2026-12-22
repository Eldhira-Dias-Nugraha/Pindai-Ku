import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/security/encryption_service.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/constants.dart';
import 'document_model.dart';

/// Repository penyimpanan dokumen & folder secara offline dan terenkripsi.
/// Semua halaman gambar dienkripsi dengan AES-256-GCM sebelum ditulis ke disk.
class DocumentRepository {
  DocumentRepository({
    required AppDatabase database,
    required EncryptionService encryptionService,
  })  : _database = database,
        _encryptionService = encryptionService;

  final AppDatabase _database;
  final EncryptionService _encryptionService;
  final Uuid _uuid = const Uuid();

  Future<String> _getVaultDir() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final vaultDir = Directory(p.join(docsDir.path, 'vault', 'pages'));
    if (!await vaultDir.exists()) {
      await vaultDir.create(recursive: true);
    }
    return vaultDir.path;
  }

  Future<List<DocumentFolder>> getFolders() async {
    final db = await _database.database;
    final rows = await db.query('folders', orderBy: 'is_system DESC, created_at ASC');
    return rows.map(DocumentFolder.fromMap).toList();
  }

  Future<DocumentFolder> createFolder(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const StorageException('Nama folder tidak boleh kosong.');
    }
    final db = await _database.database;
    final folder = DocumentFolder(
      id: _uuid.v4(),
      name: trimmed,
      isSystem: false,
      createdAt: DateTime.now(),
    );
    await db.insert('folders', folder.toMap());
    return folder;
  }

  Future<List<ScannedDocument>> getDocuments({
    String? folderId,
    String? query,
    bool favoritesOnly = false,
    bool includeTrashed = false,
  }) async {
    final db = await _database.database;
    final whereClauses = <String>[];
    final args = <Object?>[];

    if (!includeTrashed) {
      whereClauses.add('is_trashed = 0');
    }
    if (folderId != null && folderId.isNotEmpty && folderId != AppConstants.folderAllId) {
      whereClauses.add('folder_id = ?');
      args.add(folderId);
    }
    if (favoritesOnly) {
      whereClauses.add('is_favorite = 1');
    }
    if (query != null && query.trim().isNotEmpty) {
      whereClauses.add('LOWER(title) LIKE ?');
      args.add('%${query.trim().toLowerCase()}%');
    }

    final rows = await db.query(
      'documents',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'updated_at DESC',
    );
    return rows.map(ScannedDocument.fromMap).toList();
  }

  Future<ScannedDocument?> getDocumentById(String id) async {
    final db = await _database.database;
    final rows = await db.query('documents', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return ScannedDocument.fromMap(rows.first);
  }

  Future<List<DocumentPageItem>> getDocumentPages(String documentId) async {
    final db = await _database.database;
    final rows = await db.query(
      'document_pages',
      where: 'document_id = ?',
      whereArgs: [documentId],
      orderBy: 'page_index ASC',
    );
    return rows.map(DocumentPageItem.fromMap).toList();
  }

  /// Membaca & mendekripsi bytes gambar satu halaman ke memori (tanpa menulis plain file ke disk).
  Future<Uint8List> readPageBytes(DocumentPageItem page) {
    return _encryptionService.readEncryptedFile(page.encryptedPath);
  }

  /// Membaca & mendekripsi semua halaman dokumen.
  Future<List<Uint8List>> readAllPagesBytes(String documentId) async {
    final pages = await getDocumentPages(documentId);
    final result = <Uint8List>[];
    for (final page in pages) {
      result.add(await _encryptionService.readEncryptedFile(page.encryptedPath));
    }
    return result;
  }

  /// Menyimpan dokumen baru dari daftar path gambar hasil scan / impor.
  /// Setiap gambar dikompresi sesuai [quality] lalu dienkripsi AES-256-GCM.
  Future<ScannedDocument> saveScannedDocument({
    required String title,
    required String folderId,
    required List<String> sourceImagePaths,
    ExportFormat format = ExportFormat.pdf,
    PaperSizeOption paperSize = PaperSizeOption.a4,
    int quality = 85,
  }) async {
    if (sourceImagePaths.isEmpty) {
      throw const StorageException('Tidak ada halaman yang dapat disimpan.');
    }

    final db = await _database.database;
    final vaultDir = await _getVaultDir();
    final docId = _uuid.v4();
    final now = DateTime.now();

    var totalBytes = 0;
    final pageItems = <DocumentPageItem>[];

    for (var i = 0; i < sourceImagePaths.length; i++) {
      final srcFile = File(sourceImagePaths[i]);
      if (!await srcFile.exists()) continue;

      final rawBytes = await srcFile.readAsBytes();
      final optimizedBytes = _compressImage(rawBytes, quality);

      final pageId = _uuid.v4();
      final encryptedPath = p.join(vaultDir, '${docId}_$pageId.pdk.enc');
      await _encryptionService.writeEncryptedFile(encryptedPath, optimizedBytes);

      totalBytes += optimizedBytes.length;
      pageItems.add(
        DocumentPageItem(
          id: pageId,
          documentId: docId,
          pageIndex: i,
          encryptedPath: encryptedPath,
          sizeBytes: optimizedBytes.length,
          createdAt: now,
        ),
      );
    }

    if (pageItems.isEmpty) {
      throw const StorageException('File gambar hasil pindai tidak ditemukan.');
    }

    final document = ScannedDocument(
      id: docId,
      title: title.trim().isEmpty ? 'Dokumen Baru' : title.trim(),
      folderId: folderId,
      format: format,
      paperSize: paperSize,
      quality: quality,
      pageCount: pageItems.length,
      fileSizeBytes: totalBytes,
      isFavorite: false,
      isTrashed: false,
      createdAt: now,
      updatedAt: now,
    );

    await db.transaction((txn) async {
      await txn.insert('documents', document.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      for (final page in pageItems) {
        await txn.insert('document_pages', page.toMap());
      }
    });

    AppLogger.info('DocumentRepo', 'Dokumen baru disimpan (${pageItems.length} halaman)');
    return document;
  }

  Future<void> renameDocument(String documentId, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) {
      throw const StorageException('Judul dokumen tidak boleh kosong.');
    }
    final db = await _database.database;
    await db.update(
      'documents',
      {
        'title': trimmed,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [documentId],
    );
  }

  Future<void> moveDocument(String documentId, String targetFolderId) async {
    final db = await _database.database;
    await db.update(
      'documents',
      {
        'folder_id': targetFolderId,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [documentId],
    );
  }

  Future<void> toggleFavorite(String documentId, bool isFavorite) async {
    final db = await _database.database;
    await db.update(
      'documents',
      {
        'is_favorite': isFavorite ? 1 : 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [documentId],
    );
  }

  /// Menghapus dokumen beserta file terenkripsi dari perangkat secara permanen.
  Future<void> deleteDocument(String documentId) async {
    final db = await _database.database;
    final pages = await getDocumentPages(documentId);

    await db.delete('documents', where: 'id = ?', whereArgs: [documentId]);

    for (final page in pages) {
      try {
        final file = File(page.encryptedPath);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        AppLogger.error('DocumentRepo', 'Gagal menghapus file terenkripsi', e);
      }
    }
  }

  Uint8List _compressImage(Uint8List rawBytes, int quality) {
    try {
      final decoded = img.decodeImage(rawBytes);
      if (decoded == null) return rawBytes;

      // Batasi sisi terpanjang 2200px agar tajam untuk A4 tapi ukuran file hemat.
      img.Image processed = decoded;
      const maxDim = 2200;
      if (decoded.width > maxDim || decoded.height > maxDim) {
        processed = decoded.width >= decoded.height
            ? img.copyResize(decoded, width: maxDim)
            : img.copyResize(decoded, height: maxDim);
      }

      return Uint8List.fromList(
        img.encodeJpg(processed, quality: quality.clamp(40, 95)),
      );
    } catch (_) {
      return rawBytes;
    }
  }
}
