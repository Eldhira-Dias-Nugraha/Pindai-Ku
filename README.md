# PindaiKu — Proyek Flutter Tahap 1 (MVP)

Aplikasi pemindai dokumen gratis penuh, *offline-first*, tanpa iklan, dan tanpa watermark untuk **Android** dan **iOS**.

---

## Ringkasan Fitur MVP (Tahap 1)

- **Identitas Visual & Tema**: Tema terang & gelap dengan palet resmi PindaiKu (`#1D4ED8`, `#0F172A`, `#FBBF24`, `#93C5FD`, `#FFFFFF`) dan tipografi `Plus Jakarta Sans`.
- **Alur Login Opsional (Bagian 12)**: Onboarding 3 slide → Login Google (`firebase_auth` + `google_sign_in`), Sign in with Apple (iOS), atau **Lanjut sebagai tamu** (offline penuh). Termasuk fitur hapus akun.
- **Dashboard (Bagian 2)**: Header PindaiKu + pengaturan, kolom pencarian, 4 aksi cepat (`Impor`, `OCR`, `PDF`, `Cetak`), filter folder (`Semua`, `Kerja`, `Nota`, `Pribadi`), daftar terbaru dengan menu `⋮` lengkap, tombol tengah `( 📷 SCAN )`, dan bottom nav (`Beranda`, `File`, `Pengaturan`).
- **Pemindai Dokumen Multi-Halaman**: Memakai `cunning_document_scanner` (deteksi tepi otomatis native ML Kit di Android & VisionKit di iOS) plus impor galeri.
- **Simpan PDF / JPG Offline**: Kompresi gambar hemat ukuran, pilihan ukuran kertas (`A4`, `F4`, `Letter`, `Auto`), dan kualitas gambar.
- **Daftar File & Folder**: Tab `Semua`, `Folder` (bisa buat folder kustom), dan `Favorit`.
- **Bagikan & Cetak**: Kirim PDF/JPG ke WhatsApp, Google Drive, Dropbox, email lewat `share_plus`, serta cetak lewat layanan cetak Android / AirPrint iOS (`printing`).
- **Keamanan (Bagian 13)**:
  - Enkripsi file dokumen **AES-256-GCM** (`package:cryptography`)
  - Database **SQLCipher** (`sqflite_sqlcipher`)
  - Kunci enkripsi disimpan di **Android Keystore** / **iOS Keychain** (`flutter_secure_storage`)
  - Kunci aplikasi **PIN / Biometrik** (`local_auth`) dengan auto-lock saat kembali dari background
  - `allowBackup="false"`, `data_extraction_rules.xml`, dan `network_security_config.xml` (HTTPS only)
  - Logger aman tanpa mencetak path/email/data dokumen

---

## Struktur Folder (Bagian 10)

```
pindaiku/
  android/                 Konfigurasi Android (targetSdk 36, minSdk 24, R8)
  ios/                     Konfigurasi iOS (min 15.5, Info.plist, Runner.entitlements)
  assets/
    images/logo.png        Logo resmi PindaiKu
    fonts/                 Opsional font offline Plus Jakarta Sans
  lib/
    main.dart
    app/
      app.dart             MaterialApp + Auto-lock lifecycle
      providers.dart       Riverpod providers
      router.dart          GoRouter + ShellRoute (BottomNav + FAB SCAN)
      theme.dart           Tema terang/gelap + Plus Jakarta Sans
    core/
      security/            encryption_service.dart, key_store.dart, app_lock.dart
      database/            app_database.dart (SQLCipher)
      errors/              app_exception.dart
      utils/               constants.dart, app_logger.dart, file_utils.dart
    features/
      auth/                data/auth_repository.dart, ui/login_page.dart, ui/onboarding_page.dart
      dashboard/           ui/dashboard_page.dart
      scanner/             data/scan_service.dart, ui/scan_page.dart
      editor/              ui/editor_page.dart (siap Tahap 2)
      ocr/                 data/ocr_service.dart (siap Tahap 2)
      documents/           data/document_model.dart, document_repository.dart, ui/*
      export/              data/export_service.dart
      cloud/               data/drive_service.dart (kontrak drive.file)
      settings/            ui/settings_page.dart
    l10n/                  app_id.arb, app_en.arb
  test/                    Unit & widget tests
  integration_test/        Uji integrasi di HP asli
  pubspec.yaml
```

---

## Langkah Menjalankan Proyek (Windows / macOS)

> **Catatan**: Jika `flutter` belum terpasang di mesin ini, instal Flutter SDK stable terlebih dahulu lalu tambahkan `<flutter>/bin` ke `PATH`.

```bash
cd d:\pindaiku\pindaiku
flutter doctor
flutter pub get
flutter test
```

### Opsional: Mengaktifkan Login Google & Apple (Firebase)
Aplikasi sudah berjalan penuh dalam **Mode Tamu (Offline)** tanpa Firebase. Untuk mengaktifkan Login Google & Apple:
1. Buat proyek di [Firebase Console](https://console.firebase.google.com/).
2. Aktifkan penyedia **Google** (dan **Apple** untuk iOS).
3. Daftarkan aplikasi Android (`com.pindaiku.app`, SHA-1 & SHA-256) lalu letakkan `google-services.json` di `android/app/` dan buka komentar plugin `com.google.gms.google-services` di `android/app/build.gradle`.
4. Daftarkan aplikasi iOS (`com.pindaiku.app`), letakkan `GoogleService-Info.plist` di `ios/Runner/`, lalu ganti `GANTI_DENGAN_REVERSED_CLIENT_ID` di `ios/Runner/Info.plist`.

---

## Langkah Pengujian di HP Asli

### 1. Android (targetSdk 36, minSdk 24)
1. Pasang **Android Studio** + Android SDK Platform **36**, Build-Tools, dan Platform-Tools.
2. Di HP Android: aktifkan **Opsi Pengembang** → aktifkan **USB Debugging**.
3. Hubungkan HP ke komputer dengan kabel USB, izinkan debugging di layar HP.
4. Jalankan:
   ```bash
   flutter devices
   flutter run
   ```
5. Untuk build rilis obfuscated (Bagian 13):
   ```bash
   flutter build apk --release --obfuscate --split-debug-info=build/symbols
   ```
   Hasil APK ada di `build/app/outputs/flutter-apk/app-release.apk`.

### 2. iOS (min 15.5, wajib Mac + Xcode 26+)
1. Di Mac, jalankan:
   ```bash
   cd pindaiku
   flutter pub get
   cd ios && pod install && cd ..
   ```
2. Buka `ios/Runner.xcworkspace` di Xcode.
3. Pada tab **Signing & Capabilities**, pilih **Team (Apple ID)** dan pastikan capability **Sign in with Apple** aktif.
4. Sambungkan iPhone asli, percayai komputer, lalu jalankan:
   ```bash
   flutter run
   ```
5. Untuk TestFlight / App Store:
   ```bash
   flutter build ipa --obfuscate --split-debug-info=build/symbols
   ```

---

## Checklist Uji Selesai MVP (Kriteria Bagian 4)

- [ ] Buka aplikasi → lewati/selesaikan Onboarding → masuk **Lanjut sebagai tamu**.
- [ ] Uji pergantian tema **Terang / Gelap / Sistem** di tab **Pengaturan**.
- [ ] Ketuk tombol **SCAN** → pindai **3 halaman** dokumen kertas dengan deteksi tepi otomatis.
- [ ] Simpan sebagai **PDF (A4)** di folder **Kerja** → pastikan tampil di **Terbaru** dan **File**.
- [ ] Tutup dan buka ulang aplikasi → pastikan dokumen masih tersimpan offline & terenkripsi.
- [ ] Buka dokumen → ketuk **Bagikan PDF** → kirim ke **WhatsApp** (pastikan 3 halaman terbaca tajam tanpa watermark).
- [ ] Ketuk ikon **Cetak** → pastikan pratinjau cetak Android Print / AirPrint muncul normal.
- [ ] Aktifkan **Kunci Aplikasi (PIN / Biometrik)** di Pengaturan → keluar aplikasi >30 detik → buka kembali dan pastikan layar kunci muncul.
- [ ] Jalankan uji otomatis di perangkat:
  ```bash
  flutter test integration_test/mvp_flow_test.dart
  ```
