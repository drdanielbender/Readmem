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
      'Photos, recognized text, highlights and notes stay on this device. Only when you search for a book is the search term sent to the book database (Open Library and the German National Library).';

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
}
