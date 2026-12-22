import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id')
  ];

  /// No description provided for @appName.
  ///
  /// In id, this message translates to:
  /// **'PindaiKu'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In id, this message translates to:
  /// **'Scan Cepat, Hasil Jernih'**
  String get tagline;

  /// No description provided for @freeBadge.
  ///
  /// In id, this message translates to:
  /// **'Gratis • Tanpa Iklan • Tanpa Watermark'**
  String get freeBadge;

  /// No description provided for @searchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari dokumen…'**
  String get searchHint;

  /// No description provided for @actionImport.
  ///
  /// In id, this message translates to:
  /// **'Impor'**
  String get actionImport;

  /// No description provided for @actionOcr.
  ///
  /// In id, this message translates to:
  /// **'OCR'**
  String get actionOcr;

  /// No description provided for @actionPdf.
  ///
  /// In id, this message translates to:
  /// **'PDF'**
  String get actionPdf;

  /// No description provided for @actionPrint.
  ///
  /// In id, this message translates to:
  /// **'Cetak'**
  String get actionPrint;

  /// No description provided for @folderAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get folderAll;

  /// No description provided for @recentTitle.
  ///
  /// In id, this message translates to:
  /// **'Terbaru'**
  String get recentTitle;

  /// No description provided for @navHome.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get navHome;

  /// No description provided for @navFiles.
  ///
  /// In id, this message translates to:
  /// **'File'**
  String get navFiles;

  /// No description provided for @navSettings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get navSettings;

  /// No description provided for @scanButton.
  ///
  /// In id, this message translates to:
  /// **'SCAN'**
  String get scanButton;

  /// No description provided for @continueAsGuest.
  ///
  /// In id, this message translates to:
  /// **'Lanjut sebagai tamu'**
  String get continueAsGuest;

  /// No description provided for @signInGoogle.
  ///
  /// In id, this message translates to:
  /// **'Masuk dengan Google'**
  String get signInGoogle;

  /// No description provided for @signInApple.
  ///
  /// In id, this message translates to:
  /// **'Masuk dengan Apple'**
  String get signInApple;

  /// No description provided for @emptyDocumentsTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada dokumen'**
  String get emptyDocumentsTitle;

  /// No description provided for @emptyDocumentsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Ketuk tombol SCAN untuk memindai dokumen pertamamu secara offline.'**
  String get emptyDocumentsSubtitle;

  /// No description provided for @menuOpen.
  ///
  /// In id, this message translates to:
  /// **'Buka'**
  String get menuOpen;

  /// No description provided for @menuEdit.
  ///
  /// In id, this message translates to:
  /// **'Edit'**
  String get menuEdit;

  /// No description provided for @menuRename.
  ///
  /// In id, this message translates to:
  /// **'Ganti nama'**
  String get menuRename;

  /// No description provided for @menuShare.
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get menuShare;

  /// No description provided for @menuPrint.
  ///
  /// In id, this message translates to:
  /// **'Cetak'**
  String get menuPrint;

  /// No description provided for @menuMove.
  ///
  /// In id, this message translates to:
  /// **'Pindahkan'**
  String get menuMove;

  /// No description provided for @menuFavorite.
  ///
  /// In id, this message translates to:
  /// **'Favorit'**
  String get menuFavorite;

  /// No description provided for @menuDelete.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get menuDelete;

  /// No description provided for @saveTitle.
  ///
  /// In id, this message translates to:
  /// **'Simpan Dokumen'**
  String get saveTitle;

  /// No description provided for @comingSoonStage2.
  ///
  /// In id, this message translates to:
  /// **'Tersedia di Tahap 2'**
  String get comingSoonStage2;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
