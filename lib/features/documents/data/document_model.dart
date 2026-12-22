enum ExportFormat {
  pdf('pdf', 'PDF'),
  jpg('jpg', 'JPG');

  const ExportFormat(this.code, this.label);
  final String code;
  final String label;

  static ExportFormat fromCode(String code) {
    return code.toLowerCase() == 'jpg' ? ExportFormat.jpg : ExportFormat.pdf;
  }
}

enum PaperSizeOption {
  a4('A4', 'A4 (210 × 297 mm)'),
  letter('Letter', 'Letter (216 × 279 mm)'),
  f4('F4', 'F4 / Folio (215 × 330 mm)'),
  autoFit('Auto', 'Sesuai Gambar');

  const PaperSizeOption(this.code, this.label);
  final String code;
  final String label;

  static PaperSizeOption fromCode(String code) {
    return PaperSizeOption.values.firstWhere(
      (e) => e.code.toLowerCase() == code.toLowerCase(),
      orElse: () => PaperSizeOption.a4,
    );
  }
}

class DocumentFolder {
  const DocumentFolder({
    required this.id,
    required this.name,
    required this.isSystem,
    required this.createdAt,
  });

  final String id;
  final String name;
  final bool isSystem;
  final DateTime createdAt;

  factory DocumentFolder.fromMap(Map<String, Object?> map) {
    return DocumentFolder(
      id: map['id'] as String,
      name: map['name'] as String,
      isSystem: (map['is_system'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'is_system': isSystem ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}

class DocumentPageItem {
  const DocumentPageItem({
    required this.id,
    required this.documentId,
    required this.pageIndex,
    required this.encryptedPath,
    required this.sizeBytes,
    required this.createdAt,
  });

  final String id;
  final String documentId;
  final int pageIndex;
  final String encryptedPath;
  final int sizeBytes;
  final DateTime createdAt;

  factory DocumentPageItem.fromMap(Map<String, Object?> map) {
    return DocumentPageItem(
      id: map['id'] as String,
      documentId: map['document_id'] as String,
      pageIndex: map['page_index'] as int,
      encryptedPath: map['encrypted_path'] as String,
      sizeBytes: map['size_bytes'] as int? ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'document_id': documentId,
        'page_index': pageIndex,
        'encrypted_path': encryptedPath,
        'size_bytes': sizeBytes,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}

class ScannedDocument {
  const ScannedDocument({
    required this.id,
    required this.title,
    required this.folderId,
    required this.format,
    required this.paperSize,
    required this.quality,
    required this.pageCount,
    required this.fileSizeBytes,
    required this.isFavorite,
    required this.isTrashed,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String folderId;
  final ExportFormat format;
  final PaperSizeOption paperSize;
  final int quality;
  final int pageCount;
  final int fileSizeBytes;
  final bool isFavorite;
  final bool isTrashed;
  final DateTime createdAt;
  final DateTime updatedAt;

  ScannedDocument copyWith({
    String? title,
    String? folderId,
    ExportFormat? format,
    PaperSizeOption? paperSize,
    int? quality,
    int? pageCount,
    int? fileSizeBytes,
    bool? isFavorite,
    bool? isTrashed,
    DateTime? updatedAt,
  }) {
    return ScannedDocument(
      id: id,
      title: title ?? this.title,
      folderId: folderId ?? this.folderId,
      format: format ?? this.format,
      paperSize: paperSize ?? this.paperSize,
      quality: quality ?? this.quality,
      pageCount: pageCount ?? this.pageCount,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      isFavorite: isFavorite ?? this.isFavorite,
      isTrashed: isTrashed ?? this.isTrashed,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ScannedDocument.fromMap(Map<String, Object?> map) {
    return ScannedDocument(
      id: map['id'] as String,
      title: map['title'] as String,
      folderId: map['folder_id'] as String,
      format: ExportFormat.fromCode(map['format'] as String? ?? 'pdf'),
      paperSize: PaperSizeOption.fromCode(map['paper_size'] as String? ?? 'A4'),
      quality: map['quality'] as int? ?? 85,
      pageCount: map['page_count'] as int? ?? 0,
      fileSizeBytes: map['file_size_bytes'] as int? ?? 0,
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      isTrashed: (map['is_trashed'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'folder_id': folderId,
        'format': format.code,
        'paper_size': paperSize.code,
        'quality': quality,
        'page_count': pageCount,
        'file_size_bytes': fileSizeBytes,
        'is_favorite': isFavorite ? 1 : 0,
        'is_trashed': isTrashed ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };
}
