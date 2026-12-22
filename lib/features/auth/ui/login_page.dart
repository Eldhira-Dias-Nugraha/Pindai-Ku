import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/constants.dart';

/// Layar login opsional sesuai Brief Bagian 11 & 12:
/// Google | Apple (iOS) | Lanjut sebagai tamu.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  bool _loading = false;

  Future<void> _handleAction(Future<void> Function() action) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await action();
      if (mounted) context.go('/home');
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Terjadi kendala saat masuk. Silakan coba lagi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              const Spacer(),
              // Logo resmi PindaiKu (tidak diubah proporsi/warna sesuai Arahan Desain Bagian 1)
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 96,
                  height: 96,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppConstants.primaryBlue,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.document_scanner_rounded,
                      color: AppConstants.pureWhite,
                      size: 48,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                AppConstants.appName,
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Scan Cepat, Hasil Jernih',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: isDark ? AppConstants.foldLightBlue : AppConstants.primaryBlue,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Gratis penuh • Tanpa iklan • Tanpa watermark\nData tersimpan aman & terenkripsi di perangkat.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
              const Spacer(),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: CircularProgressIndicator(),
                ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _loading
                      ? null
                      : () => _handleAction(
                            () => ref.read(authUserProvider.notifier).signInWithGoogle(),
                          ),
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Masuk dengan Google'),
                ),
              ),
              if (Platform.isIOS) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? AppConstants.pureWhite : AppConstants.slateDark,
                      foregroundColor: isDark ? AppConstants.slateDark : AppConstants.pureWhite,
                    ),
                    onPressed: _loading
                        ? null
                        : () => _handleAction(
                              () => ref.read(authUserProvider.notifier).signInWithApple(),
                            ),
                    icon: const Icon(Icons.apple),
                    label: const Text('Masuk dengan Apple'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _loading
                      ? null
                      : () => _handleAction(
                            () => ref.read(authUserProvider.notifier).continueAsGuest(),
                          ),
                  icon: const Icon(Icons.person_outline_rounded),
                  label: const Text('Lanjut sebagai tamu'),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Login bersifat opsional. Semua fitur pemindaian inti berjalan offline.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
