import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/utils/constants.dart';

/// Halaman Pengaturan (Brief Bagian 3 & 11):
/// Tema terang/gelap/sistem, kunci PIN/biometrik, akun/hapus akun, privasi, tentang.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final appLockEnabled = ref.watch(appLockEnabledProvider);
    final authState = ref.watch(authUserProvider);
    final user = authState.valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          // Kartu Profil / Akun
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: AppConstants.primaryBlue.withOpacity(0.12),
                child: Icon(
                  (user?.isGuest ?? true) ? Icons.person_outline_rounded : Icons.verified_user_rounded,
                  color: AppConstants.primaryBlue,
                ),
              ),
              title: Text(user?.displayName ?? 'Mode Tamu', style: theme.textTheme.titleMedium),
              subtitle: Text(
                (user?.isGuest ?? true)
                    ? 'Offline di perangkat • Login opsional'
                    : (user?.email ?? 'Akun terhubung'),
              ),
              trailing: TextButton(
                onPressed: () async {
                  await ref.read(authUserProvider.notifier).signOut();
                  if (context.mounted) context.go('/login');
                },
                child: Text((user?.isGuest ?? true) ? 'Masuk' : 'Keluar'),
              ),
            ),
          ),
          const SizedBox(height: 20),

          Text('Tampilan', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_rounded),
                    label: Text('Sistem'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_rounded),
                    label: Text('Terang'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_rounded),
                    label: Text('Gelap'),
                  ),
                ],
                selected: {themeMode},
                onSelectionChanged: (set) {
                  ref.read(themeModeProvider.notifier).setThemeMode(set.first);
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          Text('Keamanan & Privasi', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint_rounded, color: AppConstants.primaryBlue),
                  title: const Text('Kunci Aplikasi (PIN / Biometrik)'),
                  subtitle: const Text('Minta sidik jari, Face ID, atau PIN perangkat saat dibuka'),
                  value: appLockEnabled,
                  onChanged: (value) async {
                    final lockService = ref.read(appLockServiceProvider);
                    final available = await lockService.isBiometricAvailable();
                    if (!available && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Perangkat belum mengaktifkan PIN atau biometrik.'),
                        ),
                      );
                      return;
                    }
                    if (value) {
                      final ok = await lockService.authenticate(
                        reason: 'Konfirmasi untuk mengaktifkan kunci PindaiKu',
                      );
                      if (!ok) return;
                    }
                    await ref.read(appLockEnabledProvider.notifier).setEnabled(value);
                  },
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.enhanced_encryption_rounded, color: AppConstants.primaryBlue),
                  title: Text('Enkripsi Penyimpanan'),
                  subtitle: Text('AES-256-GCM + SQLCipher + Keystore/Keychain aktif'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.cloud_off_rounded, color: AppConstants.primaryBlue),
                  title: Text('Offline-First'),
                  subtitle: Text('Tanpa iklan, tanpa watermark, tanpa unggahan otomatis'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (user != null && !user.isGuest) ...[
            Text('Manajemen Akun', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_remove_outlined, color: Color(0xFFDC2626)),
                title: const Text('Hapus Akun', style: TextStyle(color: Color(0xFFDC2626))),
                subtitle: const Text('Menghapus akun login dari PindaiKu'),
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Hapus Akun?'),
                      content: const Text(
                        'Akun Anda akan dihapus. Dokumen lokal tetap berada di perangkat kecuali aplikasi dicopot.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Batal'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Hapus Akun'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    await ref.read(authUserProvider.notifier).deleteAccount();
                    if (context.mounted) context.go('/login');
                  }
                },
              ),
            ),
            const SizedBox(height: 20),
          ],

          Text('Tentang', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.slideshow_rounded, color: AppConstants.primaryBlue),
                  title: const Text('Lihat Pengenalan Fitur'),
                  subtitle: const Text('Tampilkan ulang panduan awal PindaiKu'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/onboarding'),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded, color: AppConstants.primaryBlue),
                  title: Text('${AppConstants.appName} v${AppConstants.appVersion} (MVP Tahap 1)'),
                  subtitle: Text('Gratis penuh • Tanpa iklan • Tanpa watermark • ${AppConstants.brandHandle}'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
