import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/constants.dart';
import '../../documents/ui/save_document_sheet.dart';

/// Layar pemindaian multi-halaman dengan deteksi tepi otomatis (`cunning_document_scanner`).
/// Mendukung tambah halaman, hapus halaman, atur ulang urutan, dan simpan PDF/JPG terenkripsi.
class ScanPage extends ConsumerStatefulWidget {
  const ScanPage({super.key, this.initialImagePaths = const []});

  final List<String> initialImagePaths;

  @override
  ConsumerState<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends ConsumerState<ScanPage> {
  final List<String> _pages = [];
  bool _scanning = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _pages.addAll(widget.initialImagePaths);
    if (_pages.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _launchScanner());
    }
  }

  Future<void> _launchScanner() async {
    if (_scanning) return;
    setState(() => _scanning = true);
    try {
      final result = await ref.read(scanServiceProvider).scanDocuments();
      if (result.isNotEmpty && mounted) {
        setState(() => _pages.addAll(result));
      }
    } on ScannerException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _importFromGallery() async {
    try {
      final result = await ref.read(scanServiceProvider).importFromGallery();
      if (result.isNotEmpty && mounted) {
        setState(() => _pages.addAll(result));
      }
    } on ScannerException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _saveDocument() async {
    if (_pages.isEmpty || _saving) return;

    final options = await showModalBottomSheet<SaveDocumentOptions>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const SaveDocumentSheet(),
    );
    if (options == null || !mounted) return;

    setState(() => _saving = true);
    try {
      final doc = await ref.read(documentRepositoryProvider).saveScannedDocument(
            title: options.title,
            folderId: options.folderId,
            sourceImagePaths: _pages,
            format: options.format,
            paperSize: options.paperSize,
            quality: options.quality,
          );
      ref.read(documentsRefreshTriggerProvider.notifier).state++;
      if (!mounted) return;
      context.pushReplacement('/document/${doc.id}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan dokumen: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_pages.isEmpty ? 'Pindai Dokumen' : '${_pages.length} Halaman'),
        actions: [
          if (_pages.isNotEmpty)
            TextButton.icon(
              onPressed: _saving ? null : _saveDocument,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: const Text('Simpan'),
            ),
        ],
      ),
      body: _pages.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppConstants.primaryBlue.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        size: 46,
                        color: AppConstants.primaryBlue,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _scanning ? 'Membuka kamera pemindai…' : 'Siap memindai dokumen',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Deteksi tepi otomatis aktif untuk hasil lurus & jernih. Bisa multi-halaman.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _scanning ? null : _launchScanner,
                        icon: const Icon(Icons.document_scanner_rounded),
                        label: const Text('Buka Kamera Scanner'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _scanning ? null : _importFromGallery,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Impor dari Galeri'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: _pages.length,
                    itemBuilder: (context, index) {
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(
                              File(_pages[index]),
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppConstants.slateDark.withOpacity(0.75),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Hal ${index + 1}',
                                  style: const TextStyle(
                                    color: AppConstants.pureWhite,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: AppConstants.slateDark.withOpacity(0.65),
                                  foregroundColor: AppConstants.pureWhite,
                                ),
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () => setState(() => _pages.removeAt(index)),
                              ),
                            ),
                          ],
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
                      color: theme.cardTheme.color,
                      border: Border(
                        top: BorderSide(
                          color: theme.brightness == Brightness.dark
                              ? AppConstants.darkBorder
                              : AppConstants.lightBorder,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _scanning ? null : _launchScanner,
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: const Text('Tambah'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _saving ? null : _saveDocument,
                            icon: const Icon(Icons.save_rounded),
                            label: const Text('Simpan PDF/JPG'),
                          ),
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
