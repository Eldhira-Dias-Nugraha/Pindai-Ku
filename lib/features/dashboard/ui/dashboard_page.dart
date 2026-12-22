import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/constants.dart';
import '../../../core/utils/file_utils.dart';
import '../../documents/data/document_model.dart';

/// Dashboard sesuai desain Brief Bagian 2:
/// - Header PindaiKu + Settings ⚙️
/// - Search bar "Cari dokumen…"
/// - Aksi cepat: [Impor] [OCR] [PDF] [Cetak]
/// - Folder chips: Semua · Kerja · Nota · Pribadi
/// - Terbaru + menu ⋮ (Buka, Edit, Ganti nama, Bagikan, Cetak, Pindahkan, Favorit, Hapus)
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _refreshDocs() {
    ref.read(documentsRefreshTriggerProvider.notifier).state++;
  }

  Future<void> _importImages() async {
    try {
      final paths = await ref.read(scanServiceProvider).importFromGallery();
      if (paths.isEmpty || !mounted) return;
      context.push('/scan', extra: paths);
    } on ScannerException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  void _showStage2Info(String featureName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$featureName dijadwalkan pada Tahap 2.')),
    );
  }

  Future<void> _showDocumentMenu(ScannedDocument doc) async {
    final folders = await ref.read(documentRepositoryProvider).getFolders();
    if (!mounted) return;

    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.description_rounded, color: AppConstants.primaryBlue),
                title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${doc.pageCount} hlm • ${FileUtils.formatBytes(doc.fileSizeBytes)}'),
              ),
              const Divider(),
              _MenuTile(icon: Icons.open_in_new_rounded, label: 'Buka', value: 'open'),
              _MenuTile(icon: Icons.edit_note_rounded, label: 'Edit', value: 'edit'),
              _MenuTile(icon: Icons.drive_file_rename_outline_rounded, label: 'Ganti nama', value: 'rename'),
              _MenuTile(icon: Icons.share_rounded, label: 'Bagikan', value: 'share'),
              _MenuTile(icon: Icons.print_rounded, label: 'Cetak', value: 'print'),
              _MenuTile(icon: Icons.drive_file_move_rounded, label: 'Pindahkan', value: 'move'),
              _MenuTile(
                icon: doc.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                label: doc.isFavorite ? 'Hapus dari Favorit' : 'Favorit',
                value: 'favorite',
              ),
              _MenuTile(
                icon: Icons.delete_outline_rounded,
                label: 'Hapus',
                value: 'delete',
                isDestructive: true,
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (action == null || !mounted) return;

    final repo = ref.read(documentRepositoryProvider);
    final export = ref.read(exportServiceProvider);

    try {
      switch (action) {
        case 'open':
          context.push('/document/${doc.id}');
          break;
        case 'edit':
          _showStage2Info('Editor lengkap & tanda tangan');
          break;
        case 'rename':
          await _renameDialog(doc);
          break;
        case 'share':
          await export.shareDocument(doc);
          break;
        case 'print':
          await export.printDocument(doc);
          break;
        case 'move':
          await _moveDialog(doc, folders);
          break;
        case 'favorite':
          await repo.toggleFavorite(doc.id, !doc.isFavorite);
          _refreshDocs();
          break;
        case 'delete':
          final confirmed = await _confirmDelete(doc);
          if (confirmed) {
            await repo.deleteDocument(doc.id);
            _refreshDocs();
          }
          break;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memproses aksi: $e')),
        );
      }
    }
  }

  Future<void> _renameDialog(ScannedDocument doc) async {
    final controller = TextEditingController(text: doc.title);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ganti Nama Dokumen'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Masukkan nama baru'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.isNotEmpty) {
      await ref.read(documentRepositoryProvider).renameDocument(doc.id, result);
      _refreshDocs();
    }
  }

  Future<void> _moveDialog(ScannedDocument doc, List<DocumentFolder> folders) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pindahkan ke Folder'),
        children: folders.map((f) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(context, f.id),
            child: Row(
              children: [
                Icon(
                  f.id == doc.folderId ? Icons.folder_open_rounded : Icons.folder_rounded,
                  color: AppConstants.primaryBlue,
                ),
                const SizedBox(width: 12),
                Text(f.name),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (selected != null && selected != doc.folderId) {
      await ref.read(documentRepositoryProvider).moveDocument(doc.id, selected);
      _refreshDocs();
    }
  }

  Future<bool> _confirmDelete(ScannedDocument doc) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Dokumen?'),
        content: Text('Dokumen "${doc.title}" akan dihapus permanen dari perangkat.'),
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
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectedFolder = ref.watch(selectedFolderProvider);
    final foldersAsync = ref.watch(foldersProvider);
    final docsAsync = ref.watch(filteredDocumentsProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/logo.png',
                width: 30,
                height: 30,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.document_scanner_rounded,
                  color: AppConstants.primaryBlue,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(AppConstants.appName, style: theme.textTheme.headlineMedium),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: () => context.go('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refreshDocs(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          children: [
            // Search Bar
            TextField(
              controller: _searchController,
              onChanged: (value) => ref.read(documentSearchQueryProvider.notifier).state = value,
              decoration: InputDecoration(
                hintText: 'Cari dokumen…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(documentSearchQueryProvider.notifier).state = '';
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 18),

            // Aksi Cepat: [Impor] [OCR] [PDF] [Cetak]
            Row(
              children: [
                _QuickActionTile(
                  icon: Icons.photo_library_outlined,
                  label: 'Impor',
                  color: AppConstants.primaryBlue,
                  onTap: _importImages,
                ),
                const SizedBox(width: 10),
                _QuickActionTile(
                  icon: Icons.text_snippet_outlined,
                  label: 'OCR',
                  color: const Color(0xFF0284C7),
                  onTap: () => _showStage2Info('OCR Bahasa Indonesia'),
                ),
                const SizedBox(width: 10),
                _QuickActionTile(
                  icon: Icons.picture_as_pdf_outlined,
                  label: 'PDF',
                  color: const Color(0xFFD97706),
                  onTap: () => context.push('/scan'),
                ),
                const SizedBox(width: 10),
                _QuickActionTile(
                  icon: Icons.print_outlined,
                  label: 'Cetak',
                  color: const Color(0xFF059669),
                  onTap: () async {
                    final docs = docsAsync.valueOrNull ?? [];
                    if (docs.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Belum ada dokumen untuk dicetak.')),
                      );
                      return;
                    }
                    await ref.read(exportServiceProvider).printDocument(docs.first);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Folder filter chips: Semua · Kerja · Nota · Pribadi
            SizedBox(
              height: 40,
              child: foldersAsync.when(
                data: (folders) {
                  final items = [
                    const _FolderChipData(id: AppConstants.folderAllId, label: 'Semua'),
                    ...folders.map((f) => _FolderChipData(id: f.id, label: f.name)),
                  ];
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final selected = item.id == selectedFolder;
                      return ChoiceChip(
                        label: Text(item.label),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: AppConstants.primaryBlue,
                        labelStyle: theme.textTheme.labelLarge?.copyWith(
                          color: selected
                              ? AppConstants.pureWhite
                              : (isDark ? AppConstants.pureWhite : AppConstants.slateDark),
                        ),
                        backgroundColor: isDark ? AppConstants.darkSurface : AppConstants.pureWhite,
                        side: BorderSide(
                          color: selected
                              ? AppConstants.primaryBlue
                              : (isDark ? AppConstants.darkBorder : AppConstants.lightBorder),
                        ),
                        onSelected: (_) => ref.read(selectedFolderProvider.notifier).state = item.id,
                      );
                    },
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 22),

            // Header Terbaru
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Terbaru', style: theme.textTheme.titleLarge),
                TextButton(
                  onPressed: () => context.go('/files'),
                  child: const Text('Lihat semua'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Daftar Dokumen Terbaru
            docsAsync.when(
              data: (docs) {
                if (docs.isEmpty) {
                  return _EmptyStateCard(
                    onScanTap: () => context.push('/scan'),
                  );
                }
                return Column(
                  children: docs.map((doc) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          leading: Container(
                            width: 48,
                            height: 54,
                            decoration: BoxDecoration(
                              color: AppConstants.primaryBlue.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppConstants.foldLightBlue.withOpacity(0.5)),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Icon(
                                  Icons.description_rounded,
                                  color: AppConstants.primaryBlue,
                                  size: 26,
                                ),
                                if (doc.isFavorite)
                                  const Positioned(
                                    top: 4,
                                    right: 4,
                                    child: Icon(
                                      Icons.star_rounded,
                                      size: 13,
                                      color: AppConstants.scanLineYellow,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          title: Text(
                            doc.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${doc.pageCount} hlm • ${doc.format.label} • '
                              '${FileUtils.formatBytes(doc.fileSizeBytes)} • '
                              '${FileUtils.formatDate(doc.updatedAt)}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          trailing: IconButton(
                            tooltip: 'Opsi dokumen',
                            icon: const Icon(Icons.more_vert_rounded),
                            onPressed: () => _showDocumentMenu(doc),
                          ),
                          onTap: () => context.push('/document/${doc.id}'),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('Gagal memuat dokumen: $err'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Material(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.brightness == Brightness.dark
                    ? AppConstants.darkBorder
                    : AppConstants.lightBorder,
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(height: 8),
                Text(label, style: theme.textTheme.labelMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({required this.onScanTap});

  final VoidCallback onScanTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppConstants.primaryBlue.withOpacity(0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.document_scanner_rounded,
                size: 38,
                color: AppConstants.primaryBlue,
              ),
            ),
            const SizedBox(height: 16),
            Text('Belum ada dokumen', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Ketuk tombol SCAN di bawah untuk memindai kontrak, formulir, atau nota secara offline.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onScanTap,
              icon: const Icon(Icons.camera_alt_rounded),
              label: const Text('Mulai Scan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.value,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? const Color(0xFFDC2626) : null;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color)),
      onTap: () => Navigator.pop(context, value),
    );
  }
}

class _FolderChipData {
  const _FolderChipData({required this.id, required this.label});
  final String id;
  final String label;
}
