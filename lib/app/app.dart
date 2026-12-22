import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/constants.dart';
import 'providers.dart';
import 'router.dart';
import 'theme.dart';

class PindaiKuApp extends ConsumerStatefulWidget {
  const PindaiKuApp({super.key});

  @override
  ConsumerState<PindaiKuApp> createState() => _PindaiKuAppState();
}

class _PindaiKuAppState extends ConsumerState<PindaiKuApp> with WidgetsBindingObserver {
  bool _isLocked = false;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkInitialLock());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkInitialLock() async {
    final enabled = await ref.read(appLockServiceProvider).isLockEnabled();
    if (enabled && mounted) {
      setState(() => _isLocked = true);
      await _unlock();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final enabled = ref.read(appLockEnabledProvider);
      if (enabled && _pausedAt != null) {
        final elapsed = DateTime.now().difference(_pausedAt!).inSeconds;
        if (elapsed >= AppConstants.defaultAutoLockSeconds) {
          setState(() => _isLocked = true);
          _unlock();
        }
      }
      _pausedAt = null;
    }
  }

  Future<void> _unlock() async {
    final ok = await ref.read(appLockServiceProvider).authenticate();
    if (ok && mounted) {
      setState(() => _isLocked = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: const Locale('id'),
      supportedLocales: const [
        Locale('id'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        if (!_isLocked) return child ?? const SizedBox.shrink();
        return Stack(
          children: [
            if (child != null) child,
            Positioned.fill(
              child: Material(
                color: AppConstants.slateDark,
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.lock_rounded,
                        size: 56,
                        color: AppConstants.scanLineYellow,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'PindaiKu Terkunci',
                        style: TextStyle(
                          color: AppConstants.pureWhite,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Verifikasi PIN atau biometrik untuk melanjutkan.',
                        style: TextStyle(color: AppConstants.foldLightBlue),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _unlock,
                        icon: const Icon(Icons.fingerprint_rounded),
                        label: const Text('Buka Kunci'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
