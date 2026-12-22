import 'package:flutter/material.dart';

/// Placeholder layar editor lengkap (crop, filter, kecerahan, tanda tangan)
/// yang dijadwalkan pada Tahap 2 sesuai Brief Bagian 4.
class EditorPage extends StatelessWidget {
  const EditorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Editor Dokumen')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Fitur edit lengkap, filter dokumen, dan tanda tangan digital tersedia pada Tahap 2.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
