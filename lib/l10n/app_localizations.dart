import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Readmem'**
  String get appTitle;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your library is empty'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add your first book, then capture highlights by photographing a page.'**
  String get libraryEmptyBody;

  /// No description provided for @libraryFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Search your library'**
  String get libraryFilterHint;

  /// No description provided for @libraryNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No book matches your search.'**
  String get libraryNoMatch;

  /// No description provided for @addBook.
  ///
  /// In en, this message translates to:
  /// **'Add book'**
  String get addBook;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Find a book'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Title, author or ISBN'**
  String get searchHint;

  /// No description provided for @searchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Search the book database and pick your book.'**
  String get searchPrompt;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No book found. Check the spelling or enter the book yourself.'**
  String get searchNoResults;

  /// No description provided for @searchError.
  ///
  /// In en, this message translates to:
  /// **'The book database could not be reached. Check your internet connection.'**
  String get searchError;

  /// No description provided for @searchRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get searchRetry;

  /// No description provided for @searchInLibrary.
  ///
  /// In en, this message translates to:
  /// **'In your library'**
  String get searchInLibrary;

  /// No description provided for @enterManually.
  ///
  /// In en, this message translates to:
  /// **'Enter manually'**
  String get enterManually;

  /// No description provided for @manualTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter book'**
  String get manualTitle;

  /// No description provided for @fieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get fieldTitle;

  /// No description provided for @fieldAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get fieldAuthor;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title.'**
  String get fieldRequired;

  /// No description provided for @chooseCover.
  ///
  /// In en, this message translates to:
  /// **'Choose cover photo'**
  String get chooseCover;

  /// No description provided for @changeCover.
  ///
  /// In en, this message translates to:
  /// **'Change cover photo'**
  String get changeCover;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @highlightsHeading.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get highlightsHeading;

  /// No description provided for @addHighlight.
  ///
  /// In en, this message translates to:
  /// **'Add highlight'**
  String get addHighlight;

  /// No description provided for @noHighlights.
  ///
  /// In en, this message translates to:
  /// **'No highlights yet. Photograph a page of the book or of your e-reader to capture the first one.'**
  String get noHighlights;

  /// No description provided for @cameraTitle.
  ///
  /// In en, this message translates to:
  /// **'Photograph the page'**
  String get cameraTitle;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The camera is not available. You can choose a photo from your library instead.'**
  String get cameraUnavailable;

  /// No description provided for @cameraShutter.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get cameraShutter;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose from photo library'**
  String get choosePhoto;

  /// No description provided for @selectTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark the passage'**
  String get selectTitle;

  /// No description provided for @recognizing.
  ///
  /// In en, this message translates to:
  /// **'Recognizing text on your device …'**
  String get recognizing;

  /// No description provided for @noTextFound.
  ///
  /// In en, this message translates to:
  /// **'No text was found in this photo. Try again with more light or closer to the page.'**
  String get noTextFound;

  /// No description provided for @ocrFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be read.'**
  String get ocrFailed;

  /// No description provided for @selectHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the first word, then the last one. Drag or tap a marker to move it.'**
  String get selectHint;

  /// No description provided for @resetSelection.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetSelection;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Add another page'**
  String get nextPage;

  /// No description provided for @showWordBoxes.
  ///
  /// In en, this message translates to:
  /// **'Show recognized words'**
  String get showWordBoxes;

  /// No description provided for @hideWordBoxes.
  ///
  /// In en, this message translates to:
  /// **'Hide recognized words'**
  String get hideWordBoxes;

  /// No description provided for @newHighlight.
  ///
  /// In en, this message translates to:
  /// **'New highlight'**
  String get newHighlight;

  /// No description provided for @editHighlight.
  ///
  /// In en, this message translates to:
  /// **'Edit highlight'**
  String get editHighlight;

  /// No description provided for @fieldHighlightText.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get fieldHighlightText;

  /// No description provided for @fieldHighlightTextEmpty.
  ///
  /// In en, this message translates to:
  /// **'The highlight has no text.'**
  String get fieldHighlightTextEmpty;

  /// No description provided for @fieldNote.
  ///
  /// In en, this message translates to:
  /// **'Your note (optional)'**
  String get fieldNote;

  /// No description provided for @tagsHeading.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsHeading;

  /// No description provided for @addTagHint.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get addTagHint;

  /// No description provided for @bookNoteHeading.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get bookNoteHeading;

  /// No description provided for @bookNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Your thoughts on this book …'**
  String get bookNoteHint;

  /// No description provided for @periodHeading.
  ///
  /// In en, this message translates to:
  /// **'Reading period'**
  String get periodHeading;

  /// No description provided for @dateStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get dateStarted;

  /// No description provided for @dateFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get dateFinished;

  /// No description provided for @dateSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested from your highlights'**
  String get dateSuggested;

  /// No description provided for @dateNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get dateNotSet;

  /// No description provided for @dateUseSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Back to suggestion'**
  String get dateUseSuggestion;

  /// No description provided for @dateClear.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get dateClear;

  /// No description provided for @deleteBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this book?'**
  String get deleteBookTitle;

  /// No description provided for @deleteHighlightTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this highlight?'**
  String get deleteHighlightTitle;

  /// No description provided for @deleteHighlightBody.
  ///
  /// In en, this message translates to:
  /// **'It will be removed permanently.'**
  String get deleteHighlightBody;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this highlight?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes have not been saved.'**
  String get discardBody;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @languageHeading.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageHeading;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get languageSystem;

  /// No description provided for @privacyHeading.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyHeading;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Photos, recognized text, highlights and notes stay on this device. Only when you search for a book is the search term sent to the book database (Open Library and the German National Library). A backup leaves the device only when you save it somewhere yourself.'**
  String get privacyBody;

  /// No description provided for @highlightCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No highlights} =1{1 highlight} other{{count} highlights}}'**
  String highlightCount(int count);

  /// No description provided for @deleteBookBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” and all of its highlights will be removed permanently.'**
  String deleteBookBody(String title);

  /// No description provided for @bookAdded.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is now in your library.'**
  String bookAdded(String title);

  /// No description provided for @fieldPage.
  ///
  /// In en, this message translates to:
  /// **'Page (optional)'**
  String get fieldPage;

  /// No description provided for @appearanceHeading.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceHeading;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System setting'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @pageShort.
  ///
  /// In en, this message translates to:
  /// **'p. {page}'**
  String pageShort(int page);

  /// No description provided for @librarySort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get librarySort;

  /// No description provided for @sortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently used'**
  String get sortRecent;

  /// No description provided for @sortAdded.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get sortAdded;

  /// No description provided for @sortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title (A–Z)'**
  String get sortTitle;

  /// No description provided for @sortAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author by last name (A–Z)'**
  String get sortAuthor;

  /// No description provided for @sortHighlights.
  ///
  /// In en, this message translates to:
  /// **'Most highlights'**
  String get sortHighlights;

  /// No description provided for @scanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get scanBarcode;

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan ISBN barcode'**
  String get scanTitle;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Hold the barcode on the back of the book inside the frame.'**
  String get scanHint;

  /// No description provided for @scanNotIsbn.
  ///
  /// In en, this message translates to:
  /// **'This is not an ISBN barcode. Look for the code that starts with 978 or 979.'**
  String get scanNotIsbn;

  /// No description provided for @scanUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The camera is not available. Type the ISBN into the search field instead.'**
  String get scanUnavailable;

  /// No description provided for @scanPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Scanning needs access to the camera. Allow it in your phone’s settings, or type the ISBN into the search field.'**
  String get scanPermissionDenied;

  /// No description provided for @torchOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on light'**
  String get torchOn;

  /// No description provided for @torchOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off light'**
  String get torchOff;

  /// No description provided for @librarySearchDatabase.
  ///
  /// In en, this message translates to:
  /// **'Find “{query}” in the book database'**
  String librarySearchDatabase(String query);

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @shareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share highlight'**
  String get shareTitle;

  /// No description provided for @shareIncludeNote.
  ///
  /// In en, this message translates to:
  /// **'Include my note'**
  String get shareIncludeNote;

  /// No description provided for @shareIncludeNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise only the marked text is shared.'**
  String get shareIncludeNoteHint;

  /// The highlight text in quotation marks, as it appears in the shared message.
  ///
  /// In en, this message translates to:
  /// **'“{text}”'**
  String shareQuote(String text);

  /// Short note at the end of a shared highlight naming the app.
  ///
  /// In en, this message translates to:
  /// **'via {app}'**
  String shareFooter(String app);

  /// No description provided for @backupHeading.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupHeading;

  /// No description provided for @backupSave.
  ///
  /// In en, this message translates to:
  /// **'Save backup…'**
  String get backupSave;

  /// No description provided for @backupSaveHint.
  ///
  /// In en, this message translates to:
  /// **'Books, highlights, notes, covers and settings in one file, e.g. for Google Drive or iCloud Drive'**
  String get backupSaveHint;

  /// No description provided for @backupLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}'**
  String backupLast(String date);

  /// No description provided for @backupCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating backup…'**
  String get backupCreating;

  /// No description provided for @backupCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be created.'**
  String get backupCreateFailed;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup…'**
  String get backupRestore;

  /// No description provided for @backupRestoreHint.
  ///
  /// In en, this message translates to:
  /// **'Replaces the current library with a backup file'**
  String get backupRestoreHint;

  /// No description provided for @backupPassword.
  ///
  /// In en, this message translates to:
  /// **'Password protection'**
  String get backupPassword;

  /// No description provided for @backupPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Backups can only be opened with your password. A forgotten password cannot be recovered.'**
  String get backupPasswordHint;

  /// No description provided for @backupSetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Password for backups'**
  String get backupSetPasswordTitle;

  /// No description provided for @backupPasswordOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off password protection?'**
  String get backupPasswordOffTitle;

  /// No description provided for @backupPasswordOffBody.
  ///
  /// In en, this message translates to:
  /// **'New backups will be saved without a password, so anyone who has the file can open it. Backups you already made stay protected and still need your password.'**
  String get backupPasswordOffBody;

  /// No description provided for @backupPasswordOffAction.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get backupPasswordOffAction;

  /// No description provided for @backupPasswordField.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get backupPasswordField;

  /// No description provided for @backupPasswordRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat password'**
  String get backupPasswordRepeat;

  /// No description provided for @backupPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least 4 characters'**
  String get backupPasswordTooShort;

  /// No description provided for @backupPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords don\'t match.'**
  String get backupPasswordMismatch;

  /// No description provided for @backupEnterPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Protected backup'**
  String get backupEnterPasswordTitle;

  /// No description provided for @backupEnterPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the password that was set when this backup was made.'**
  String get backupEnterPasswordBody;

  /// No description provided for @backupWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password.'**
  String get backupWrongPassword;

  /// No description provided for @backupRestoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore backup?'**
  String get backupRestoreConfirmTitle;

  /// No description provided for @backupRestoreConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Backup from {date}: {books}, {highlights}.\n\nIt replaces your current library. A copy of the current library is kept, so you can undo this in Settings.'**
  String backupRestoreConfirmBody(String date, String books, String highlights);

  /// No description provided for @backupRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreAction;

  /// No description provided for @backupRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get backupRestoring;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Library restored.'**
  String get backupRestored;

  /// No description provided for @backupRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be restored. Your library is unchanged.'**
  String get backupRestoreFailed;

  /// No description provided for @backupUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo last restore'**
  String get backupUndo;

  /// No description provided for @backupUndoHint.
  ///
  /// In en, this message translates to:
  /// **'Brings back the library as it was on {date}'**
  String backupUndoHint(String date);

  /// No description provided for @backupUndoConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Undo restore?'**
  String get backupUndoConfirmTitle;

  /// No description provided for @backupUndoConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your library goes back to how it was on {date}. Changes made since the restore are lost.'**
  String backupUndoConfirmBody(String date);

  /// No description provided for @backupUndoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get backupUndoAction;

  /// No description provided for @backupUndone.
  ///
  /// In en, this message translates to:
  /// **'Restore undone.'**
  String get backupUndone;

  /// No description provided for @backupErrorNotABackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Readmem backup.'**
  String get backupErrorNotABackup;

  /// No description provided for @backupErrorTooNew.
  ///
  /// In en, this message translates to:
  /// **'This backup was made with a newer version of Readmem. Please update the app first.'**
  String get backupErrorTooNew;

  /// No description provided for @backupErrorDamaged.
  ///
  /// In en, this message translates to:
  /// **'The backup file is damaged and cannot be read.'**
  String get backupErrorDamaged;

  /// No description provided for @bookCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No books} =1{1 book} other{{count} books}}'**
  String bookCount(int count);

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @obsidianHeading.
  ///
  /// In en, this message translates to:
  /// **'Obsidian'**
  String get obsidianHeading;

  /// No description provided for @obsidianFolder.
  ///
  /// In en, this message translates to:
  /// **'Vault folder'**
  String get obsidianFolder;

  /// No description provided for @obsidianFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Choose your Obsidian vault. Readmem writes one note per book into its \"Readmem\" folder.'**
  String get obsidianFolderHint;

  /// No description provided for @obsidianFolderChosen.
  ///
  /// In en, this message translates to:
  /// **'{folder}/Readmem'**
  String obsidianFolderChosen(String folder);

  /// No description provided for @obsidianExport.
  ///
  /// In en, this message translates to:
  /// **'Export to Obsidian'**
  String get obsidianExport;

  /// No description provided for @obsidianExportHint.
  ///
  /// In en, this message translates to:
  /// **'Only the Readmem part of each note is replaced. Text you write above or below it stays.'**
  String get obsidianExportHint;

  /// No description provided for @obsidianLastExport.
  ///
  /// In en, this message translates to:
  /// **'Last export: {date}'**
  String obsidianLastExport(String date);

  /// No description provided for @obsidianExportDone.
  ///
  /// In en, this message translates to:
  /// **'{written, plural, =0{Nothing new to export} =1{1 note updated} other{{written} notes updated}}'**
  String obsidianExportDone(int written);

  /// No description provided for @obsidianExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The export could not be written.'**
  String get obsidianExportFailed;

  /// No description provided for @obsidianAccessLost.
  ///
  /// In en, this message translates to:
  /// **'Readmem can no longer reach the vault folder. Choose it again.'**
  String get obsidianAccessLost;

  /// No description provided for @obsidianSkippedTitle.
  ///
  /// In en, this message translates to:
  /// **'Some notes were left unchanged'**
  String get obsidianSkippedTitle;

  /// No description provided for @obsidianSkippedBody.
  ///
  /// In en, this message translates to:
  /// **'These notes no longer contain the Readmem markers, so Readmem did not touch them:\n\n{titles}\n\nDelete a note to have it written again on the next export.'**
  String obsidianSkippedBody(String titles);

  /// No description provided for @obsidianNotVaultTitle.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t an Obsidian vault'**
  String get obsidianNotVaultTitle;

  /// No description provided for @obsidianNotVaultBody.
  ///
  /// In en, this message translates to:
  /// **'\"{folder}\" is not a vault, so Obsidian won\'t show the notes. Choose the vault folder itself.'**
  String obsidianNotVaultBody(String folder);

  /// No description provided for @obsidianVaultsInside.
  ///
  /// In en, this message translates to:
  /// **'Vaults in this folder:\n{vaults}'**
  String obsidianVaultsInside(String vaults);

  /// No description provided for @obsidianPickAgain.
  ///
  /// In en, this message translates to:
  /// **'Choose another folder'**
  String get obsidianPickAgain;

  /// No description provided for @obsidianUseAnyway.
  ///
  /// In en, this message translates to:
  /// **'Use anyway'**
  String get obsidianUseAnyway;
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
      <String>['de', 'en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
