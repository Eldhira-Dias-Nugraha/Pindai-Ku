import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/utils/constants.dart';
import '../features/auth/ui/login_page.dart';
import '../features/auth/ui/onboarding_page.dart';
import '../features/dashboard/ui/dashboard_page.dart';
import '../features/documents/ui/document_detail_page.dart';
import '../features/documents/ui/documents_page.dart';
import '../features/editor/ui/editor_page.dart';
import '../features/scanner/ui/scan_page.dart';
import '../features/settings/ui/settings_page.dart';
import 'providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final onboardingDone = ref.watch(onboardingDoneProvider);
  final authUser = ref.watch(authUserProvider);

  return GoRouter(
    initialLocation: '/home',
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (authUser.isLoading) return null;

      if (!onboardingDone) {
        return loc == '/onboarding' ? null : '/onboarding';
      }

      final hasSession = authUser.valueOrNull != null;
      if (!hasSession) {
        return loc == '/login' ? null : '/login';
      }

      if (loc == '/login') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginPage(),
      ),
      ShellRoute(
        builder: (context, state, child) => _MainShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (_, __) => const NoTransitionPage(child: DashboardPage()),
          ),
          GoRoute(
            path: '/files',
            pageBuilder: (_, __) => const NoTransitionPage(child: DocumentsPage()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (_, __) => const NoTransitionPage(child: SettingsPage()),
          ),
        ],
      ),
      GoRoute(
        path: '/scan',
        builder: (_, state) {
          final extra = state.extra;
          final initialPaths = extra is List<String> ? extra : const <String>[];
          return ScanPage(initialImagePaths: initialPaths);
        },
      ),
      GoRoute(
        path: '/document/:id',
        builder: (_, state) => DocumentDetailPage(
          documentId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/editor',
        builder: (_, __) => const EditorPage(),
      ),
    ],
  );
});

/// Shell navigasi utama sesuai Brief Bagian 2:
/// Tombol tengah menonjol `( 📷 SCAN )` + tab bawah `Beranda | File | Pengaturan`.
class _MainShell extends StatelessWidget {
  const _MainShell({required this.child});

  final Widget child;

  int _indexForLocation(String location) {
    if (location.startsWith('/files')) return 1;
    if (location.startsWith('/settings')) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final currentIndex = _indexForLocation(location);

    return Scaffold(
      body: child,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'pindaiku_scan_fab',
        onPressed: () => context.push('/scan'),
        backgroundColor: AppConstants.primaryBlue,
        foregroundColor: AppConstants.pureWhite,
        icon: const Icon(Icons.camera_alt_rounded),
        label: const Text(
          'SCAN',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) {
          switch (index) {
            case 0:
              context.go('/home');
              break;
            case 1:
              context.go('/files');
              break;
            case 2:
              context.go('/settings');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.folder_outlined),
            activeIcon: Icon(Icons.folder_rounded),
            label: 'File',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings_rounded),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
