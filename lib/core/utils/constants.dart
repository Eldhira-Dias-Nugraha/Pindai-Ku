import 'package:flutter/material.dart';

/// Identitas visual dan konstanta aplikasi PindaiKu (Brief Bagian 1).
class AppConstants {
  AppConstants._();

  static const String appName = 'PindaiKu';
  static const String brandHandle = '@pindaiku';
  static const String appVersion = '1.0.0';

  // Palet Warna PindaiKu
  static const Color primaryBlue = Color(0xFF1D4ED8);
  static const Color slateDark = Color(0xFF0F172A);
  static const Color scanLineYellow = Color(0xFFFBBF24);
  static const Color foldLightBlue = Color(0xFF93C5FD);
  static const Color pureWhite = Color(0xFFFFFFFF);

  // Warna permukaan pendukung
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF0F172A);
  static const Color darkCard = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF334155);

  // Preferensi lokal (non-sensitif)
  static const String prefOnboardingDone = 'onboarding_done';
  static const String prefThemeMode = 'theme_mode';
  static const String prefLocaleCode = 'locale_code';
  static const String prefAppLockEnabled = 'app_lock_enabled';
  static const String prefAutoLockSeconds = 'auto_lock_seconds';
  static const String prefGuestMode = 'guest_mode';
  static const String prefDefaultQuality = 'default_quality';
  static const String prefDefaultPaperSize = 'default_paper_size';

  // Folder bawaan
  static const String folderAllId = 'all';
  static const String folderWorkId = 'kerja';
  static const String folderReceiptId = 'nota';
  static const String folderPersonalId = 'pribadi';

  // Batas default
  static const int maxScanPages = 50;
  static const int defaultAutoLockSeconds = 30;
}
