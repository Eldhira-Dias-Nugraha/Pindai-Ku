import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/database/app_database.dart';
import '../core/security/app_lock.dart';
import '../core/security/encryption_service.dart';
import '../core/security/key_store.dart';
import '../core/utils/constants.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/documents/data/document_model.dart';
import '../features/documents/data/document_repository.dart';
import '../features/export/data/export_service.dart';
import '../features/scanner/data/scan_service.dart';

// Core singletons
final keyStoreProvider = Provider<KeyStore>((ref) => KeyStore());

final encryptionServiceProvider = Provider<EncryptionService>(
  (ref) => EncryptionService(keyStore: ref.watch(keyStoreProvider)),
);

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => AppDatabase(keyStore: ref.watch(keyStoreProvider)),
);

final appLockServiceProvider = Provider<AppLockService>((ref) => AppLockService());

// Feature services & repositories
final documentRepositoryProvider = Provider<DocumentRepository>(
  (ref) => DocumentRepository(
    database: ref.watch(appDatabaseProvider),
    encryptionService: ref.watch(encryptionServiceProvider),
  ),
);

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(repository: ref.watch(documentRepositoryProvider)),
);

final scanServiceProvider = Provider<ScanService>((ref) => ScanService());

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

// Onboarding status
final onboardingDoneProvider = StateNotifierProvider<OnboardingNotifier, bool>((ref) {
  return OnboardingNotifier();
});

class OnboardingNotifier extends StateNotifier<bool> {
  OnboardingNotifier() : super(false) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(AppConstants.prefOnboardingDone) ?? false;
  }

  Future<void> markDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefOnboardingDone, true);
    state = true;
  }
}

// Theme mode
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(AppConstants.prefThemeMode);
    if (saved == 'light') {
      state = ThemeMode.light;
    } else if (saved == 'dark') {
      state = ThemeMode.dark;
    } else {
      state = ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(AppConstants.prefThemeMode, value);
  }
}

// Auth state
final authUserProvider = StateNotifierProvider<AuthUserNotifier, AsyncValue<AuthUser?>>((ref) {
  return AuthUserNotifier(ref.watch(authRepositoryProvider));
});

class AuthUserNotifier extends StateNotifier<AsyncValue<AuthUser?>> {
  AuthUserNotifier(this._repo) : super(const AsyncValue.loading()) {
    refresh();
  }

  final AuthRepository _repo;

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final user = await _repo.loadCurrentUser();
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> continueAsGuest() async {
    final user = await _repo.continueAsGuest();
    state = AsyncValue.data(user);
  }

  Future<void> signInWithGoogle() async {
    final user = await _repo.signInWithGoogle();
    state = AsyncValue.data(user);
  }

  Future<void> signInWithApple() async {
    final user = await _repo.signInWithApple();
    state = AsyncValue.data(user);
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AsyncValue.data(null);
  }

  Future<void> deleteAccount() async {
    await _repo.deleteAccount();
    state = const AsyncValue.data(null);
  }
}

// App lock state
final appLockEnabledProvider = StateNotifierProvider<AppLockEnabledNotifier, bool>((ref) {
  return AppLockEnabledNotifier(ref.watch(appLockServiceProvider));
});

class AppLockEnabledNotifier extends StateNotifier<bool> {
  AppLockEnabledNotifier(this._service) : super(false) {
    _load();
  }

  final AppLockService _service;

  Future<void> _load() async {
    state = await _service.isLockEnabled();
  }

  Future<void> setEnabled(bool enabled) async {
    await _service.setLockEnabled(enabled);
    state = enabled;
  }
}

// Active filter & search
final selectedFolderProvider = StateProvider<String>((ref) => AppConstants.folderAllId);
final documentSearchQueryProvider = StateProvider<String>((ref) => '');
final documentsRefreshTriggerProvider = StateProvider<int>((ref) => 0);

// Folder list
final foldersProvider = FutureProvider<List<DocumentFolder>>((ref) async {
  ref.watch(documentsRefreshTriggerProvider);
  return ref.watch(documentRepositoryProvider).getFolders();
});

// Documents list (filtered by selected folder & search query)
final filteredDocumentsProvider = FutureProvider<List<ScannedDocument>>((ref) async {
  ref.watch(documentsRefreshTriggerProvider);
  final folderId = ref.watch(selectedFolderProvider);
  final query = ref.watch(documentSearchQueryProvider);
  return ref.watch(documentRepositoryProvider).getDocuments(
        folderId: folderId,
        query: query,
      );
});

// Favorite documents list
final favoriteDocumentsProvider = FutureProvider<List<ScannedDocument>>((ref) async {
  ref.watch(documentsRefreshTriggerProvider);
  return ref.watch(documentRepositoryProvider).getDocuments(favoritesOnly: true);
});
