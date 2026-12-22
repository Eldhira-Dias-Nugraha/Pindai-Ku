import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'core/utils/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Kunci orientasi potret pada ponsel agar pengalaman pindai dokumen stabil.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Format tanggal lokal Bahasa Indonesia (id).
  await initializeDateFormatting('id', null);

  // Inisialisasi Firebase secara opsional:
  // Jika google-services.json / GoogleService-Info.plist belum dipasang,
  // aplikasi tetap berjalan penuh dalam Mode Tamu / Offline.
  try {
    await Firebase.initializeApp();
    AppLogger.info('Main', 'Firebase berhasil diinisialisasi.');
  } catch (_) {
    AppLogger.info('Main', 'Firebase belum dikonfigurasi; mode tamu offline aktif.');
  }

  runApp(
    const ProviderScope(
      child: PindaiKuApp(),
    ),
  );
}
