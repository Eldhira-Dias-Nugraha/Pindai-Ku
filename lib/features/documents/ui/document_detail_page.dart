import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/utils/constants.dart';
import '../../../core/utils/file_utils.dart';
import '../data/document_model.dart';

/// Halaman detail dokumen: pratinjau halaman terdekripsi di memori,
/// bagikan (PDF/JPG), cetak (Android Print / AirPrint), favorit, dan hapus.
class DocumentDetailPage extends ConsumerStatefulWidget {
  const DocumentDetailPage({super.key, required this.documentId});

  final String documentId;

  @override
  ConsumerState<DocumentDetailPage> createState() => _DocumentDetailPageState();
}

class _DocumentDetailPageState extends ConsumerState<DocumentDetailPage> {
  ScannedDocument? _document;
  List<Uint8List> _pages = [];
  bool _loading = true;
  bool _busy = false;
  int _activePage = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(documentRepositoryProvider);
      final doc = await repo.getDocumentById(widget.documentId);
      if (doc == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final pages = await repo.readAllPagesBytes(doc.id);
      if (mounted) {
        setState(() {
          _document = doc;
          _pages = pages;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mendekripsi dokumen: $e')),
        );
      }
    }
  }

  Future<void> _share(ExportFormat format) async {
    final doc = _document;
    if (doc == null || _busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(exportServiceProvider).shareDocument(doc, formatOverride: format);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal membagikan: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _print() async {
    final doc = _document;
    if (doc == null || _busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(exportServiceProvider).printDocument(doc);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mencetak: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleFavorite() async {
    final doc = _document;
    if (doc == null) return;
    final next = !doc.isFavorite;
    await ref.read(documentRepositoryProvider).toggleFavorite(doc.id, next);
    ref.read(documentsRefreshTriggerProvider.notifier).state++;
    setState(() => _document = doc.copyWith(isFavorite: next));
  }

  Future<void> _delete() async {
    final doc = _document;
    if (doc == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Dokumen?'),
        content: Text('Dokumen "${doc.title}" akan dihapus permanen dari penyimpanan terenkripsi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(documentRepositoryProvider).deleteDocument(doc.id);
    ref.read(documentsRefreshTriggerProvider.notifier).state++;
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final doc = _document;
    if (doc == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dokumen')),
        body: const Center(child: Text('Dokumen tidak ditemukan.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Favorit',
            onPressed: _toggleFavorite,
            icon: Icon(
              doc.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
              color: doc.isFavorite ? AppConstants.scanLineYellow : null,
            ),
          ),
          IconButton(
            tooltip: 'Hapus',
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            color: AppConstants.primaryBlue.withOpacity(0.08),
            child: Row(
              children: [
                const Icon(Icons.lock_rounded, size: 16, color: AppConstants.primaryBlue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Terenkripsi AES-256-GCM • ${doc.pageCount} halaman • '
                    '${FileUtils.formatBytes(doc.fileSizeBytes)}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppConstants.primaryBlue,
                        ),
                  ),
                ),
                Text(
                  '${_activePage + 1}/${_pages.length}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _activePage = i),
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Image.memory(
                      _pages[index],
                      fit: BoxFit.contain,
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color,
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppConstants.darkBorder
                        : AppConstants.lightBorder,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _share(ExportFormat.jpg),
                      icon: const Icon(Icons.image_outlined),
                      label: const Text('JPG'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : () => _share(ExportFormat.pdf),
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('Bagikan PDF'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    tooltip: 'Cetak',
                    onPressed: _busy ? null : _print,
                    icon: const Icon(Icons.print_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
