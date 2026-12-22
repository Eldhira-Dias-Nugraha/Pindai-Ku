import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/utils/constants.dart';
import '../../../core/utils/file_utils.dart';
import '../data/document_model.dart';

class SaveDocumentOptions {
  const SaveDocumentOptions({
    required this.title,
    required this.folderId,
    required this.format,
    required this.paperSize,
    required this.quality,
  });

  final String title;
  final String folderId;
  final ExportFormat format;
  final PaperSizeOption paperSize;
  final int quality;
}

/// Bottom sheet Simpan Dokumen sesuai Brief Bagian 3:
/// Nama, format (PDF/JPG), ukuran kertas, kualitas, dan folder tujuan.
class SaveDocumentSheet extends ConsumerStatefulWidget {
  const SaveDocumentSheet({super.key});

  @override
  ConsumerState<SaveDocumentSheet> createState() => _SaveDocumentSheetState();
}

class _SaveDocumentSheetState extends ConsumerState<SaveDocumentSheet> {
  late final TextEditingController _titleController;
  String _selectedFolderId = AppConstants.folderWorkId;
  ExportFormat _format = ExportFormat.pdf;
  PaperSizeOption _paperSize = PaperSizeOption.a4;
  int _quality = 92;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: FileUtils.defaultScanTitle());
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foldersAsync = ref.watch(foldersProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Simpan Dokumen', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 16),
              Text('Nama Dokumen', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(hintText: 'Contoh: Kontrak Sewa 2026'),
              ),
              const SizedBox(height: 16),
              Text('Folder', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              foldersAsync.when(
                data: (folders) {
                  if (folders.isNotEmpty && !folders.any((f) => f.id == _selectedFolderId)) {
                    _selectedFolderId = folders.first.id;
                  }
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: folders.map((f) {
                      final selected = f.id == _selectedFolderId;
                      return ChoiceChip(
                        label: Text(f.name),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedFolderId = f.id),
                      );
                    }).toList(),
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Folder bawaan: Kerja'),
              ),
              const SizedBox(height: 16),
              Text('Format Simpan', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<ExportFormat>(
                segments: const [
                  ButtonSegment(
                    value: ExportFormat.pdf,
                    icon: Icon(Icons.picture_as_pdf_outlined),
                    label: Text('PDF'),
                  ),
                  ButtonSegment(
                    value: ExportFormat.jpg,
                    icon: Icon(Icons.image_outlined),
                    label: Text('JPG'),
                  ),
                ],
                selected: {_format},
                onSelectionChanged: (set) => setState(() => _format = set.first),
              ),
              const SizedBox(height: 16),
              Text('Ukuran Kertas', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              DropdownButtonFormField<PaperSizeOption>(
                value: _paperSize,
                items: PaperSizeOption.values
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _paperSize = v);
                },
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Kualitas Gambar', style: theme.textTheme.labelLarge),
                  Text('$_quality%', style: theme.textTheme.labelMedium),
                ],
              ),
              Slider(
                value: _quality.toDouble(),
                min: 60,
                max: 98,
                divisions: 19,
                label: '$_quality%',
                onChanged: (v) => setState(() => _quality = v.round()),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(
                      context,
                      SaveDocumentOptions(
                        title: _titleController.text.trim(),
                        folderId: _selectedFolderId,
                        format: _format,
                        paperSize: _paperSize,
                        quality: _quality,
                      ),
                    );
                  },
                  icon: const Icon(Icons.lock_outline_rounded),
                  label: const Text('Simpan & Enkripsi Offline'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
