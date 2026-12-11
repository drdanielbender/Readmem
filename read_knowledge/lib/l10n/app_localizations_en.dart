// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Readmem';

  @override
  String get libraryTitle => 'Library';

  @override
  String get libraryEmptyTitle => 'Your library is empty';

  @override
  String get libraryEmptyBody =>
      'Add your first book, then capture highlights by photographing a page.';

  @override
  String get libraryFilterHint => 'Search your library';

  @override
  String get libraryNoMatch => 'No book matches your search.';

  @override
  String get addBook => 'Add book';

  @override
  String get searchTitle => 'Find a book';

  @override
  String get searchHint => 'Title, author or ISBN';

  @override
  String get searchPrompt => 'Search the book database and pick your book.';

  @override
  String get searchNoResults =>
      'No book found. Check the spelling or enter the book yourself.';

  @override
  String get searchError =>
      'The book database could not be reached. Check your internet connection.';

  @override
  String get searchRetry => 'Try again';

  @override
  String get searchInLibrary => 'In your library';

  @override
  String get enterManually => 'Enter manually';

  @override
  String get manualTitle => 'Enter book';

  @override
  String get fieldTitle => 'Title';

  @override
  String get fieldAuthor => 'Author';

  @override
  String get fieldRequired => 'Please enter a title.';

  @override
  String get chooseCover => 'Choose cover photo';

  @override
  String get changeCover => 'Change cover photo';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get continueLabel => 'Continue';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get highlightsHeading => 'Highlights';

  @override
  String get addHighlight => 'Add highlight';

  @override
  String get noHighlights =>
      'No highlights yet. Photograph a page of the book or of your e-reader to capture the first one.';

  @override
  String get cameraTitle => 'Photograph the page';

  @override
  String get cameraUnavailable =>
      'The camera is not available. You can choose a photo from your library instead.';

  @override
  String get cameraShutter => 'Take photo';

  @override
  String get choosePhoto => 'Choose from photo library';

  @override
  String get selectTitle => 'Mark the passage';

  @override
  String get recognizing => 'Recognizing text on your device …';

  @override
  String get noTextFound =>
      'No text was found in this photo. Try again with more light or closer to the page.';

  @override
  String get ocrFailed => 'The photo could not be read.';

  @override
  String get selectHint =>
      'Tap the first word, then the last one. Drag or tap a marker to move it.';

  @override
  String get resetSelection => 'Reset';

  @override
  String get nextPage => 'Add another page';

  @override
  String get showWordBoxes => 'Show recognized words';

  @override
  String get hideWordBoxes => 'Hide recognized words';

  @override
  String get newHighlight => 'New highlight';

  @override
  String get editHighlight => 'Edit highlight';

  @override
  String get fieldHighlightText => 'Highlight';

  @override
  String get fieldHighlightTextEmpty => 'The highlight has no text.';

  @override
  String get fieldNote => 'Your note (optional)';

  @override
  String get tagsHeading => 'Tags';

  @override
  String get addTagHint => 'Add tag';

  @override
  String get bookNoteHeading => 'Note';

  @override
  String get bookNoteHint => 'Your thoughts on this book …';

  @override
  String get periodHeading => 'Reading period';

  @override
  String get dateStarted => 'Started';

  @override
  String get dateFinished => 'Finished';

  @override
  String get dateSuggested => 'Suggested from your highlights';

  @override
  String get dateNotSet => 'Not set';

  @override
  String get dateUseSuggestion => 'Back to suggestion';

  @override
  String get dateClear => 'Clear date';

  @override
  String get deleteBookTitle => 'Delete this book?';

  @override
  String get deleteHighlightTitle => 'Delete this highlight?';

  @override
  String get deleteHighlightBody => 'It will be removed permanently.';

  @override
  String get discardTitle => 'Discard this highlight?';

  @override
  String get discardBody => 'Your changes have not been saved.';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageHeading => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get privacyHeading => 'Privacy';

  @override
  String get privacyBody =>
      'Photos, recognized text, highlights and notes stay on this device. Only when you search for a book is the search term sent to the book database (Open Library and the German National Library). A backup leaves the device only when you save it somewhere yourself.';

  @override
  String highlightCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count highlights',
      one: '1 highlight',
      zero: 'No highlights',
    );
    return '$_temp0';
  }

  @override
  String deleteBookBody(String title) {
    return '“$title” and all of its highlights will be removed permanently.';
  }

  @override
  String bookAdded(String title) {
    return '“$title” is now in your library.';
  }

  @override
  String get fieldPage => 'Page (optional)';

  @override
  String get appearanceHeading => 'Appearance';

  @override
  String get themeSystem => 'System setting';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String pageShort(int page) {
    return 'p. $page';
  }

  @override
  String get librarySort => 'Sort';

  @override
  String get sortRecent => 'Recently used';

  @override
  String get sortAdded => 'Recently added';

  @override
  String get sortTitle => 'Title (A–Z)';

  @override
  String get sortAuthor => 'Author by last name (A–Z)';

  @override
  String get sortHighlights => 'Most highlights';

  @override
  String get scanBarcode => 'Scan barcode';

  @override
  String get scanTitle => 'Scan ISBN barcode';

  @override
  String get scanHint =>
      'Hold the barcode on the back of the book inside the frame.';

  @override
  String get scanNotIsbn =>
      'This is not an ISBN barcode. Look for the code that starts with 978 or 979.';

  @override
  String get scanUnavailable =>
      'The camera is not available. Type the ISBN into the search field instead.';

  @override
  String get scanPermissionDenied =>
      'Scanning needs access to the camera. Allow it in your phone’s settings, or type the ISBN into the search field.';

  @override
  String get torchOn => 'Turn on light';

  @override
  String get torchOff => 'Turn off light';

  @override
  String librarySearchDatabase(String query) {
    return 'Find “$query” in the book database';
  }

  @override
  String get share => 'Share';

  @override
  String get shareTitle => 'Share highlight';

  @override
  String get shareIncludeNote => 'Include my note';

  @override
  String get shareIncludeNoteHint =>
      'Otherwise only the marked text is shared.';

  @override
  String shareQuote(String text) {
    return '“$text”';
  }

  @override
  String shareFooter(String app) {
    return 'via $app';
  }

  @override
  String get backupHeading => 'Backup';

  @override
  String get backupSave => 'Save backup…';

  @override
  String get backupSaveHint =>
      'Books, highlights, notes, covers and settings in one file, e.g. for Google Drive or iCloud Drive';

  @override
  String backupLast(String date) {
    return 'Last backup: $date';
  }

  @override
  String get backupCreating => 'Creating backup…';

  @override
  String get backupCreateFailed => 'The backup could not be created.';

  @override
  String get backupRestore => 'Restore from backup…';

  @override
  String get backupRestoreHint =>
      'Replaces the current library with a backup file';

  @override
  String get backupPassword => 'Password protection';

  @override
  String get backupPasswordHint =>
      'Backups can only be opened with your password. A forgotten password cannot be recovered.';

  @override
  String get backupSetPasswordTitle => 'Password for backups';

  @override
  String get backupPasswordOffTitle => 'Turn off password protection?';

  @override
  String get backupPasswordOffBody =>
      'New backups will be saved without a password, so anyone who has the file can open it. Backups you already made stay protected and still need your password.';

  @override
  String get backupPasswordOffAction => 'Turn off';

  @override
  String get backupPasswordField => 'Password';

  @override
  String get backupPasswordRepeat => 'Repeat password';

  @override
  String get backupPasswordTooShort => 'At least 4 characters';

  @override
  String get backupPasswordMismatch => 'The passwords don\'t match.';

  @override
  String get backupEnterPasswordTitle => 'Protected backup';

  @override
  String get backupEnterPasswordBody =>
      'Enter the password that was set when this backup was made.';

  @override
  String get backupWrongPassword => 'Wrong password.';

  @override
  String get backupRestoreConfirmTitle => 'Restore backup?';

  @override
  String backupRestoreConfirmBody(
    String date,
    String books,
    String highlights,
  ) {
    return 'Backup from $date: $books, $highlights.\n\nIt replaces your current library. A copy of the current library is kept, so you can undo this in Settings.';
  }

  @override
  String get backupRestoreAction => 'Restore';

  @override
  String get backupRestoring => 'Restoring…';

  @override
  String get backupRestored => 'Library restored.';

  @override
  String get backupRestoreFailed =>
      'The backup could not be restored. Your library is unchanged.';

  @override
  String get backupUndo => 'Undo last restore';

  @override
  String backupUndoHint(String date) {
    return 'Brings back the library as it was on $date';
  }

  @override
  String get backupUndoConfirmTitle => 'Undo restore?';

  @override
  String backupUndoConfirmBody(String date) {
    return 'Your library goes back to how it was on $date. Changes made since the restore are lost.';
  }

  @override
  String get backupUndoAction => 'Undo';

  @override
  String get backupUndone => 'Restore undone.';

  @override
  String get backupErrorNotABackup => 'This file is not a Readmem backup.';

  @override
  String get backupErrorTooNew =>
      'This backup was made with a newer version of Readmem. Please update the app first.';

  @override
  String get backupErrorDamaged =>
      'The backup file is damaged and cannot be read.';

  @override
  String bookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count books',
      one: '1 book',
      zero: 'No books',
    );
    return '$_temp0';
  }

  @override
  String get ok => 'OK';

  @override
  String get obsidianHeading => 'Obsidian';

  @override
  String get obsidianFolder => 'Vault folder';

  @override
  String get obsidianFolderHint =>
      'Choose your Obsidian vault. Readmem writes one note per book into its \"Readmem\" folder.';

  @override
  String obsidianFolderChosen(String folder) {
    return '$folder/Readmem';
  }

  @override
  String get obsidianExport => 'Export to Obsidian';

  @override
  String get obsidianExportHint =>
      'Only the Readmem part of each note is replaced. Text you write above or below it stays.';

  @override
  String obsidianLastExport(String date) {
    return 'Last export: $date';
  }

  @override
  String obsidianExportDone(int written) {
    String _temp0 = intl.Intl.pluralLogic(
      written,
      locale: localeName,
      other: '$written notes updated',
      one: '1 note updated',
      zero: 'Nothing new to export',
    );
    return '$_temp0';
  }

  @override
  String get obsidianExportFailed => 'The export could not be written.';

  @override
  String get obsidianAccessLost =>
      'Readmem can no longer reach the vault folder. Choose it again.';

  @override
  String get obsidianSkippedTitle => 'Some notes were left unchanged';

  @override
  String obsidianSkippedBody(String titles) {
    return 'These notes no longer contain the Readmem markers, so Readmem did not touch them:\n\n$titles\n\nDelete a note to have it written again on the next export.';
  }

  @override
  String get obsidianNotVaultTitle => 'This isn\'t an Obsidian vault';

  @override
  String obsidianNotVaultBody(String folder) {
    return '\"$folder\" is not a vault, so Obsidian won\'t show the notes. Choose the vault folder itself.';
  }

  @override
  String obsidianVaultsInside(String vaults) {
    return 'Vaults in this folder:\n$vaults';
  }

  @override
  String get obsidianPickAgain => 'Choose another folder';

  @override
  String get obsidianUseAnyway => 'Use anyway';
}
