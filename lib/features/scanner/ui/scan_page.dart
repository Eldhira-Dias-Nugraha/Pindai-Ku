import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/constants.dart';
import '../../documents/ui/save_document_sheet.dart';
import '../data/image_enhancer.dart';

class _ScannedPageDraft {
  _ScannedPageDraft({required this.path, this.quarterTurns = 0});

  final String path;
  int quarterTurns;
}

/// Layar pemindaian multi-halaman PindaiKu dengan pratinjau full layar,
/// pilihan kamera full-frame resolusi tinggi (tanpa crop sempit),
/// deteksi tepi otomatis, rotasi 90° per halaman, dan filter yang menjaga ketajaman teks & TTD.
class ScanPage extends ConsumerStatefulWidget {
  const ScanPage({super.key, this.initialImagePaths = const []});

  final List<String> initialImagePaths;

  @override
  ConsumerState<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends ConsumerState<ScanPage> {
  final List<_ScannedPageDraft> _pages = [];
  ScanFilterMode _filterMode = ScanFilterMode.documentClear;
  bool _scanning = false;
  bool _saving = false;
  int _activePreviewIndex = 0;

  @override
  void initState() {
    super.initState();
    for (final p in widget.initialImagePaths) {
      _pages.add(_ScannedPageDraft(path: p));
    }
  }

  Future<void> _captureFullFrame() async {
    if (_scanning) return;
    setState(() => _scanning = true);
    try {
      final path = await ref.read(scanServiceProvider).captureFullFramePhoto();
      if (path != null && mounted) {
        setState(() {
          _pages.add(_ScannedPageDraft(path: path));
          _activePreviewIndex = _pages.length - 1;
        });
      }
    } on ScannerException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _launchAutoEdgeScanner() async {
    if (_scanning) return;
    setState(() => _scanning = true);
    try {
      final result = await ref.read(scanServiceProvider).scanDocuments();
      if (result.isNotEmpty && mounted) {
        setState(() {
          for (final p in result) {
            _pages.add(_ScannedPageDraft(path: p));
          }
          _activePreviewIndex = _pages.length - 1;
        });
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
        setState(() {
          for (final p in result) {
            _pages.add(_ScannedPageDraft(path: p));
          }
          _activePreviewIndex = _pages.length - 1;
        });
      }
    } on ScannerException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  void _rotateActivePage() {
    if (_pages.isEmpty) return;
    setState(() {
      final page = _pages[_activePreviewIndex];
      page.quarterTurns = (page.quarterTurns + 1) % 4;
    });
  }

  void _removeActivePage() {
    if (_pages.isEmpty) return;
    setState(() {
      _pages.removeAt(_activePreviewIndex);
      if (_activePreviewIndex >= _pages.length && _pages.isNotEmpty) {
        _activePreviewIndex = _pages.length - 1;
      }
    });
  }

  void _openAddPageSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppConstants.primaryBlue),
              title: const Text('Kamera Full Layar (Disarankan)'),
              subtitle: const Text('Resolusi penuh, teks & TTD tajam, tanpa crop sempit'),
              onTap: () {
                Navigator.pop(context);
                _captureFullFrame();
              },
            ),
            ListTile(
              leading: const Icon(Icons.document_scanner_rounded, color: AppConstants.primaryBlue),
              title: const Text('Scan Auto Deteksi Tepi'),
              subtitle: const Text('Otomatis memotong tepi dokumen multi-halaman'),
              onTap: () {
                Navigator.pop(context);
                _launchAutoEdgeScanner();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppConstants.primaryBlue),
              title: const Text('Impor dari Galeri'),
              subtitle: const Text('Pilih satu atau beberapa foto dokumen'),
              onTap: () {
                Navigator.pop(context);
                _importFromGallery();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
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
            sourceImagePaths: _pages.map((e) => e.path).toList(),
            pageQuarterTurns: _pages.map((e) => e.quarterTurns).toList(),
            filterMode: _filterMode,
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

  ColorFilter? _previewColorFilter() {
    switch (_filterMode) {
      case ScanFilterMode.original:
        return null;
      case ScanFilterMode.documentClear:
        return const ColorFilter.matrix(<double>[
          1.12, 0, 0, 0, -10,
          0, 1.12, 0, 0, -10,
          0, 0, 1.12, 0, -10,
          0, 0, 0, 1, 0,
        ]);
      case ScanFilterMode.blackWhite:
        return const ColorFilter.matrix(<double>[
          0.35, 0.70, 0.12, 0, -18,
          0.35, 0.70, 0.12, 0, -18,
          0.35, 0.70, 0.12, 0, -18,
          0, 0, 0, 1, 0,
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_pages.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pindai Dokumen')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: AppConstants.primaryBlue.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: AppConstants.primaryBlue.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        Icons.document_scanner_rounded,
                        size: 52,
                        color: AppConstants.primaryBlue,
                      ),
                      Positioned(
                        bottom: 24,
                        left: 22,
                        right: 22,
                        child: SizedBox(
                          height: 4,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppConstants.scanLineYellow,
                              borderRadius: BorderRadius.all(Radius.circular(2)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text('Pilih Mode Pemindaian', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Gunakan Kamera Full Layar agar seluruh teks, gambar, dan tanda tangan terekam penuh & tajam.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _scanning ? null : _captureFullFrame,
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('Kamera Full Layar (Resolusi Penuh)'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _scanning ? null : _launchAutoEdgeScanner,
                    icon: const Icon(Icons.crop_free_rounded),
                    label: const Text('Scan Auto Deteksi Tepi'),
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
        ),
      );
    }

    final activePage = _pages[_activePreviewIndex];
    final colorFilter = _previewColorFilter();

    return Scaffold(
      backgroundColor: AppConstants.slateDark,
      appBar: AppBar(
        backgroundColor: AppConstants.slateDark,
        foregroundColor: AppConstants.pureWhite,
        title: Text(
          'Halaman ${_activePreviewIndex + 1} / ${_pages.length}',
          style: const TextStyle(color: AppConstants.pureWhite, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Putar 90°',
            onPressed: _rotateActivePage,
            icon: const Icon(Icons.rotate_right_rounded),
          ),
          IconButton(
            tooltip: 'Hapus halaman',
            onPressed: _removeActivePage,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
          TextButton.icon(
            onPressed: _saving ? null : _saveDocument,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppConstants.scanLineYellow,
                    ),
                  )
                : const Icon(Icons.check_rounded, color: AppConstants.scanLineYellow),
            label: const Text(
              'Simpan',
              style: TextStyle(color: AppConstants.scanLineYellow, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Pratinjau FULL LAYAR dengan pinch-to-zoom & rotasi langsung
          Expanded(
            child: InteractiveViewer(
              minScale: 0.9,
              maxScale: 4.5,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: RotatedBox(
                    quarterTurns: activePage.quarterTurns,
                    child: colorFilter != null
                        ? ColorFiltered(
                            colorFilter: colorFilter,
                            child: Image.file(
                              File(activePage.path),
                              fit: BoxFit.contain,
                            ),
                          )
                        : Image.file(
                            File(activePage.path),
                            fit: BoxFit.contain,
                          ),
                  ),
                ),
              ),
            ),
          ),

          // Pilihan filter ketajaman (Asli / Jernih / Hitam Putih)
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            color: const Color(0xFF1E293B),
            child: Row(
              children: ScanFilterMode.values.map((mode) {
                final selected = mode == _filterMode;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(
                          mode.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? AppConstants.slateDark : AppConstants.pureWhite,
                          ),
                        ),
                      ),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: AppConstants.scanLineYellow,
                      backgroundColor: AppConstants.slateDark,
                      side: BorderSide(
                        color: selected ? AppConstants.scanLineYellow : AppConstants.darkBorder,
                      ),
                      onSelected: (_) => setState(() => _filterMode = mode),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Strip thumbnail multi-halaman
          Container(
            height: 76,
            color: const Color(0xFF0F172A),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _pages.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == _pages.length) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _openAddPageSheet,
                    child: Container(
                      width: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppConstants.foldLightBlue, width: 1.5),
                      ),
                      child: const Icon(Icons.add_a_photo_outlined, color: AppConstants.foldLightBlue),
                    ),
                  );
                }

                final page = _pages[index];
                final active = index == _activePreviewIndex;
                return GestureDetector(
                  onTap: () => setState(() => _activePreviewIndex = index),
                  child: Container(
                    width: 52,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: active ? AppConstants.scanLineYellow : AppConstants.darkBorder,
                        width: active ? 2.5 : 1,
                      ),
                    ),
                    child: RotatedBox(
                      quarterTurns: page.quarterTurns,
                      child: Image.file(
                        File(page.path),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Bar aksi bawah
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              color: isDark ? AppConstants.slateDark : AppConstants.slateDark,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppConstants.pureWhite,
                        side: const BorderSide(color: AppConstants.foldLightBlue),
                      ),
                      onPressed: _scanning ? null : _openAddPageSheet,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Tambah Hal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.scanLineYellow,
                        foregroundColor: AppConstants.slateDark,
                      ),
                      onPressed: _saving ? null : _saveDocument,
                      icon: const Icon(Icons.picture_as_pdf_rounded),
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
