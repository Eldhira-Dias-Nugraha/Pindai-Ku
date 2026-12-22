import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/utils/constants.dart';
import '../../../core/utils/file_utils.dart';
import '../data/document_model.dart';

/// Halaman File (Brief Bagian 3 & 11): Semua, Folder, Favorit, buat folder baru.
class DocumentsPage extends ConsumerWidget {
  const DocumentsPage({super.key});

  Future<void> _createFolderDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Folder Baru'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Contoh: Pajak, Kampus, Identitas'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Buat'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null && name.isNotEmpty) {
      await ref.read(documentRepositoryProvider).createFolder(name);
      ref.read(documentsRefreshTriggerProvider.notifier).state++;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('File Saya'),
          actions: [
            IconButton(
              tooltip: 'Buat folder baru',
              icon: const Icon(Icons.create_new_folder_outlined),
              onPressed: () => _createFolderDialog(context, ref),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Semua'),
              Tab(text: 'Folder'),
              Tab(text: 'Favorit'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _AllDocumentsTab(),
            _FoldersTab(),
            _FavoritesTab(),
          ],
        ),
      ),
    );
  }
}

class _AllDocumentsTab extends ConsumerWidget {
  const _AllDocumentsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(filteredDocumentsProvider);
    return docsAsync.when(
      data: (docs) => _DocumentListView(docs: docs, emptyLabel: 'Belum ada file dokumen.'),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Gagal memuat file: $e')),
    );
  }
}

class _FavoritesTab extends ConsumerWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favsAsync = ref.watch(favoriteDocumentsProvider);
    return favsAsync.when(
      data: (docs) => _DocumentListView(docs: docs, emptyLabel: 'Belum ada dokumen favorit.'),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Gagal memuat favorit: $e')),
    );
  }
}

class _FoldersTab extends ConsumerWidget {
  const _FoldersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foldersAsync = ref.watch(foldersProvider);
    return foldersAsync.when(
      data: (folders) {
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.35,
          ),
          itemCount: folders.length,
          itemBuilder: (context, index) {
            final folder = folders[index];
            return Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  ref.read(selectedFolderProvider.notifier).state = folder.id;
                  context.go('/home');
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.folder_rounded,
                        size: 36,
                        color: AppConstants.primaryBlue,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        folder.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        folder.isSystem ? 'Folder bawaan' : 'Folder kustom',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Gagal memuat folder: $e')),
    );
  }
}

class _DocumentListView extends ConsumerWidget {
  const _DocumentListView({required this.docs, required this.emptyLabel});

  final List<ScannedDocument> docs;
  final String emptyLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (docs.isEmpty) {
      return Center(
        child: Text(emptyLabel, style: Theme.of(context).textTheme.bodyMedium),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
      itemCount: docs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final doc = docs[index];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.description_rounded, color: AppConstants.primaryBlue, size: 30),
            title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              '${doc.pageCount} hlm • ${doc.format.label} • ${FileUtils.formatBytes(doc.fileSizeBytes)}',
            ),
            trailing: IconButton(
              icon: Icon(
                doc.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                color: doc.isFavorite ? AppConstants.scanLineYellow : null,
              ),
              onPressed: () async {
                await ref.read(documentRepositoryProvider).toggleFavorite(doc.id, !doc.isFavorite);
                ref.read(documentsRefreshTriggerProvider.notifier).state++;
              },
            ),
            onTap: () => context.push('/document/${doc.id}'),
          ),
        );
      },
    );
  }
}
