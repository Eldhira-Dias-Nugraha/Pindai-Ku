/// Kontrak layanan backup Google Drive (izin minimal `drive.file` — Brief Bagian 12).
/// Pada Tahap 1 (MVP), penyimpanan ke Google Drive / Dropbox dilakukan lewat menu Bagikan.
class DriveService {
  const DriveService();

  static const String driveFileScope = 'https://www.googleapis.com/auth/drive.file';

  bool get isCloudSyncAvailable => false;
}
