import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/constants.dart';

/// Status akun pengguna PindaiKu (Bagian 12): login opsional atau mode tamu.
class AuthUser {
  const AuthUser({
    required this.uid,
    required this.isGuest,
    this.displayName,
    this.email,
    this.photoUrl,
    this.provider,
  });

  final String uid;
  final bool isGuest;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final String? provider;

  static const AuthUser guest = AuthUser(
    uid: 'guest',
    isGuest: true,
    displayName: 'Mode Tamu',
    provider: 'guest',
  );
}

/// Repository autentikasi sesuai Brief Bagian 12:
/// - Login Google (`google_sign_in` + `firebase_auth`)
/// - Sign in with Apple (`sign_in_with_apple`, wajib iOS App Store 4.8)
/// - Mode Tamu (offline penuh tanpa akun)
/// - Hapus akun di dalam aplikasi
class AuthRepository {
  AuthRepository();

  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: const ['email']);

  bool get isFirebaseInitialized => Firebase.apps.isNotEmpty;

  Future<AuthUser?> loadCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final isGuest = prefs.getBool(AppConstants.prefGuestMode) ?? false;

    if (isFirebaseInitialized) {
      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser != null) {
        return AuthUser(
          uid: firebaseUser.uid,
          isGuest: false,
          displayName: firebaseUser.displayName ?? 'Pengguna PindaiKu',
          email: firebaseUser.email,
          photoUrl: firebaseUser.photoURL,
          provider: firebaseUser.providerData.isNotEmpty
              ? firebaseUser.providerData.first.providerId
              : 'firebase',
        );
      }
    }

    if (isGuest) return AuthUser.guest;
    return null;
  }

  Future<AuthUser> continueAsGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefGuestMode, true);
    AppLogger.info('AuthRepo', 'Pengguna masuk dalam mode tamu');
    return AuthUser.guest;
  }

  Future<AuthUser> signInWithGoogle() async {
    if (!isFirebaseInitialized) {
      throw const AuthException(
        'Konfigurasi Firebase belum terpasang (google-services.json / GoogleService-Info.plist). '
        'Silakan gunakan Mode Tamu untuk mencoba seluruh fitur pemindai offline.',
      );
    }

    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw const AuthException('Login Google dibatalkan.');
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) {
        throw const AuthException('Gagal memuat profil Google.');
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.prefGuestMode, false);

      return AuthUser(
        uid: user.uid,
        isGuest: false,
        displayName: user.displayName ?? 'Pengguna Google',
        email: user.email,
        photoUrl: user.photoURL,
        provider: 'google.com',
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      AppLogger.error('AuthRepo', 'Login Google gagal', e);
      throw const AuthException('Login Google gagal. Periksa koneksi internet dan coba lagi.');
    }
  }

  Future<AuthUser> signInWithApple() async {
    if (!Platform.isIOS) {
      throw const AuthException('Sign in with Apple hanya tersedia di perangkat iOS.');
    }
    if (!isFirebaseInitialized) {
      throw const AuthException(
        'Konfigurasi Firebase belum terpasang (GoogleService-Info.plist). '
        'Silakan gunakan Mode Tamu untuk mencoba seluruh fitur pemindai offline.',
      );
    }

    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      final userCredential = await FirebaseAuth.instance.signInWithCredential(oauthCredential);
      final user = userCredential.user;
      if (user == null) {
        throw const AuthException('Gagal memuat profil Apple ID.');
      }

      final fullName = [
        appleCredential.givenName,
        appleCredential.familyName,
      ].whereType<String>().where((s) => s.isNotEmpty).join(' ');

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.prefGuestMode, false);

      return AuthUser(
        uid: user.uid,
        isGuest: false,
        displayName: fullName.isNotEmpty ? fullName : (user.displayName ?? 'Pengguna Apple'),
        email: user.email,
        provider: 'apple.com',
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      AppLogger.error('AuthRepo', 'Sign in with Apple gagal', e);
      throw const AuthException('Login Apple dibatalkan atau gagal.');
    }
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefGuestMode, false);
    if (isFirebaseInitialized) {
      await _googleSignIn.signOut();
      await FirebaseAuth.instance.signOut();
    }
  }

  /// Menghapus akun Firebase (kepatuhan kebijakan Play Store & App Store Bagian 12).
  Future<void> deleteAccount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefGuestMode, false);
    if (isFirebaseInitialized) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.delete();
      }
      await _googleSignIn.signOut();
    }
  }
}
