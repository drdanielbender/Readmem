// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Readmem';

  @override
  String get libraryTitle => 'Bibliothek';

  @override
  String get libraryEmptyTitle => 'Deine Bibliothek ist leer';

  @override
  String get libraryEmptyBody =>
      'Füge dein erstes Buch hinzu und halte Highlights fest, indem du eine Seite fotografierst.';

  @override
  String get libraryFilterHint => 'Bibliothek durchsuchen';

  @override
  String get libraryNoMatch => 'Kein Buch passt zur Suche.';

  @override
  String get addBook => 'Buch hinzufügen';

  @override
  String get searchTitle => 'Buch suchen';

  @override
  String get searchHint => 'Titel, Autor oder ISBN';

  @override
  String get searchPrompt =>
      'Suche in der Buchdatenbank und wähle dein Buch aus.';

  @override
  String get searchNoResults =>
      'Kein Buch gefunden. Prüfe die Schreibweise oder gib das Buch selbst ein.';

  @override
  String get searchError =>
      'Die Buchdatenbank ist nicht erreichbar. Prüfe deine Internetverbindung.';

  @override
  String get searchRetry => 'Erneut versuchen';

  @override
  String get searchInLibrary => 'In deiner Bibliothek';

  @override
  String get enterManually => 'Selbst eingeben';

  @override
  String get manualTitle => 'Buch eingeben';

  @override
  String get fieldTitle => 'Titel';

  @override
  String get fieldAuthor => 'Autor:in';

  @override
  String get fieldRequired => 'Bitte gib einen Titel ein.';

  @override
  String get chooseCover => 'Coverfoto wählen';

  @override
  String get changeCover => 'Coverfoto ändern';

  @override
  String get save => 'Speichern';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get delete => 'Löschen';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get continueLabel => 'Weiter';

  @override
  String get copy => 'Kopieren';

  @override
  String get copied => 'Kopiert';

  @override
  String get highlightsHeading => 'Highlights';

  @override
  String get addHighlight => 'Highlight hinzufügen';

  @override
  String get noHighlights =>
      'Noch keine Highlights. Fotografiere eine Buchseite oder deinen E-Reader, um das erste festzuhalten.';

  @override
  String get cameraTitle => 'Seite fotografieren';

  @override
  String get cameraUnavailable =>
      'Die Kamera ist nicht verfügbar. Du kannst stattdessen ein Foto aus der Mediathek wählen.';

  @override
  String get cameraShutter => 'Foto aufnehmen';

  @override
  String get choosePhoto => 'Aus der Mediathek wählen';

  @override
  String get selectTitle => 'Passage markieren';

  @override
  String get recognizing => 'Text wird auf dem Gerät erkannt …';

  @override
  String get noTextFound =>
      'In diesem Foto wurde kein Text erkannt. Versuche es mit mehr Licht oder näher an der Seite.';

  @override
  String get ocrFailed => 'Das Foto konnte nicht gelesen werden.';

  @override
  String get selectHint =>
      'Tippe das erste Wort an, dann das letzte. Marker ziehen oder antippen, um ihn zu versetzen.';

  @override
  String get resetSelection => 'Zurücksetzen';

  @override
  String get nextPage => 'Weitere Seite';

  @override
  String get showWordBoxes => 'Erkannte Wörter einblenden';

  @override
  String get hideWordBoxes => 'Erkannte Wörter ausblenden';

  @override
  String get newHighlight => 'Neues Highlight';

  @override
  String get editHighlight => 'Highlight bearbeiten';

  @override
  String get fieldHighlightText => 'Highlight';

  @override
  String get fieldHighlightTextEmpty => 'Das Highlight hat keinen Text.';

  @override
  String get fieldNote => 'Eigene Notiz (optional)';

  @override
  String get tagsHeading => 'Tags';

  @override
  String get addTagHint => 'Tag hinzufügen';

  @override
  String get bookNoteHeading => 'Notiz';

  @override
  String get bookNoteHint => 'Deine Gedanken zum Buch …';

  @override
  String get periodHeading => 'Lesezeitraum';

  @override
  String get dateStarted => 'Begonnen';

  @override
  String get dateFinished => 'Beendet';

  @override
  String get dateSuggested => 'Vorschlag aus deinen Highlights';

  @override
  String get dateNotSet => 'Nicht gesetzt';

  @override
  String get dateUseSuggestion => 'Zurück zum Vorschlag';

  @override
  String get dateClear => 'Datum entfernen';

  @override
  String get deleteBookTitle => 'Dieses Buch löschen?';

  @override
  String get deleteHighlightTitle => 'Dieses Highlight löschen?';

  @override
  String get deleteHighlightBody => 'Es wird endgültig entfernt.';

  @override
  String get discardTitle => 'Dieses Highlight verwerfen?';

  @override
  String get discardBody => 'Deine Änderungen sind nicht gespeichert.';

  @override
  String get discard => 'Verwerfen';

  @override
  String get keepEditing => 'Weiter bearbeiten';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get languageHeading => 'Sprache';

  @override
  String get languageSystem => 'Systemsprache';

  @override
  String get privacyHeading => 'Datenschutz';

  @override
  String get privacyBody =>
      'Fotos, erkannter Text, Highlights und Notizen bleiben auf diesem Gerät. Nur bei der Buchsuche wird der Suchbegriff an die Buchdatenbank gesendet (Open Library und Deutsche Nationalbibliothek). Eine Sicherung verlässt das Gerät nur, wenn du sie selbst irgendwo speicherst.';

  @override
  String highlightCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Highlights',
      one: '1 Highlight',
      zero: 'Keine Highlights',
    );
    return '$_temp0';
  }

  @override
  String deleteBookBody(String title) {
    return '„$title“ und alle zugehörigen Highlights werden endgültig entfernt.';
  }

  @override
  String bookAdded(String title) {
    return '„$title“ ist jetzt in deiner Bibliothek.';
  }

  @override
  String get fieldPage => 'Seite (optional)';

  @override
  String get appearanceHeading => 'Darstellung';

  @override
  String get themeSystem => 'Systemeinstellung';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String pageShort(int page) {
    return 'S. $page';
  }

  @override
  String get librarySort => 'Sortieren';

  @override
  String get sortRecent => 'Zuletzt benutzt';

  @override
  String get sortAdded => 'Zuletzt hinzugefügt';

  @override
  String get sortTitle => 'Titel (A–Z)';

  @override
  String get sortAuthor => 'Autor nach Nachname (A–Z)';

  @override
  String get sortHighlights => 'Meiste Highlights';

  @override
  String get scanBarcode => 'Barcode scannen';

  @override
  String get scanTitle => 'ISBN-Barcode scannen';

  @override
  String get scanHint =>
      'Halte den Barcode von der Rückseite des Buchs in den Rahmen.';

  @override
  String get scanNotIsbn =>
      'Das ist kein ISBN-Barcode. Suche den Code, der mit 978 oder 979 beginnt.';

  @override
  String get scanUnavailable =>
      'Die Kamera ist nicht verfügbar. Tippe die ISBN stattdessen ins Suchfeld.';

  @override
  String get scanPermissionDenied =>
      'Zum Scannen braucht die App Zugriff auf die Kamera. Erlaube ihn in den Einstellungen des Telefons oder tippe die ISBN ins Suchfeld.';

  @override
  String get torchOn => 'Licht einschalten';

  @override
  String get torchOff => 'Licht ausschalten';

  @override
  String librarySearchDatabase(String query) {
    return '„$query“ in der Buchdatenbank suchen';
  }

  @override
  String get share => 'Teilen';

  @override
  String get shareTitle => 'Highlight teilen';

  @override
  String get shareIncludeNote => 'Meine Notiz mitteilen';

  @override
  String get shareIncludeNoteHint =>
      'Sonst wird nur der markierte Text geteilt.';

  @override
  String shareQuote(String text) {
    return '„$text“';
  }

  @override
  String shareFooter(String app) {
    return 'via $app';
  }

  @override
  String get backupHeading => 'Sicherung';

  @override
  String get backupSave => 'Sicherung speichern …';

  @override
  String get backupSaveHint =>
      'Bücher, Highlights, Notizen, Cover und Einstellungen in einer Datei, z. B. für Google Drive oder iCloud Drive';

  @override
  String backupLast(String date) {
    return 'Letzte Sicherung: $date';
  }

  @override
  String get backupCreating => 'Sicherung wird erstellt …';

  @override
  String get backupCreateFailed =>
      'Die Sicherung konnte nicht erstellt werden.';

  @override
  String get backupRestore => 'Aus Sicherung wiederherstellen …';

  @override
  String get backupRestoreHint =>
      'Ersetzt die aktuelle Bibliothek durch eine Sicherungsdatei';

  @override
  String get backupPassword => 'Passwortschutz';

  @override
  String get backupPasswordHint =>
      'Sicherungen lassen sich nur mit deinem Passwort öffnen. Ein vergessenes Passwort lässt sich nicht wiederherstellen.';

  @override
  String get backupSetPasswordTitle => 'Passwort für Sicherungen';

  @override
  String get backupPasswordOffTitle => 'Passwortschutz ausschalten?';

  @override
  String get backupPasswordOffBody =>
      'Neue Sicherungen werden ohne Passwort gespeichert; wer die Datei hat, kann sie öffnen. Sicherungen, die du schon gemacht hast, bleiben geschützt und brauchen weiter dein Passwort.';

  @override
  String get backupPasswordOffAction => 'Ausschalten';

  @override
  String get backupPasswordField => 'Passwort';

  @override
  String get backupPasswordRepeat => 'Passwort wiederholen';

  @override
  String get backupPasswordTooShort => 'Mindestens 4 Zeichen';

  @override
  String get backupPasswordMismatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get backupEnterPasswordTitle => 'Geschützte Sicherung';

  @override
  String get backupEnterPasswordBody =>
      'Gib das Passwort ein, das beim Erstellen dieser Sicherung galt.';

  @override
  String get backupWrongPassword => 'Falsches Passwort.';

  @override
  String get backupRestoreConfirmTitle => 'Sicherung wiederherstellen?';

  @override
  String backupRestoreConfirmBody(
    String date,
    String books,
    String highlights,
  ) {
    return 'Sicherung vom $date: $books, $highlights.\n\nSie ersetzt deine aktuelle Bibliothek. Eine Kopie der aktuellen Bibliothek bleibt erhalten; in den Einstellungen lässt sich das rückgängig machen.';
  }

  @override
  String get backupRestoreAction => 'Wiederherstellen';

  @override
  String get backupRestoring => 'Wird wiederhergestellt …';

  @override
  String get backupRestored => 'Bibliothek wiederhergestellt.';

  @override
  String get backupRestoreFailed =>
      'Die Sicherung konnte nicht wiederhergestellt werden. Deine Bibliothek ist unverändert.';

  @override
  String get backupUndo => 'Letzte Wiederherstellung rückgängig machen';

  @override
  String backupUndoHint(String date) {
    return 'Holt die Bibliothek zurück, wie sie am $date war';
  }

  @override
  String get backupUndoConfirmTitle => 'Wiederherstellung rückgängig machen?';

  @override
  String backupUndoConfirmBody(String date) {
    return 'Deine Bibliothek kehrt zum Stand vom $date zurück. Änderungen seit dem Wiederherstellen gehen verloren.';
  }

  @override
  String get backupUndoAction => 'Rückgängig machen';

  @override
  String get backupUndone => 'Wiederherstellung rückgängig gemacht.';

  @override
  String get backupErrorNotABackup =>
      'Diese Datei ist keine Readmem-Sicherung.';

  @override
  String get backupErrorTooNew =>
      'Diese Sicherung stammt aus einer neueren Version von Readmem. Bitte aktualisiere zuerst die App.';

  @override
  String get backupErrorDamaged =>
      'Die Sicherungsdatei ist beschädigt und lässt sich nicht lesen.';

  @override
  String bookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bücher',
      one: '1 Buch',
      zero: 'Keine Bücher',
    );
    return '$_temp0';
  }

  @override
  String get ok => 'OK';

  @override
  String get obsidianHeading => 'Obsidian';

  @override
  String get obsidianFolder => 'Vault-Ordner';

  @override
  String get obsidianFolderHint =>
      'Wähle deinen Obsidian-Vault. Readmem schreibt pro Buch eine Notiz in dessen Ordner „Readmem“.';

  @override
  String obsidianFolderChosen(String folder) {
    return '$folder/Readmem';
  }

  @override
  String get obsidianExport => 'Nach Obsidian exportieren';

  @override
  String get obsidianExportHint =>
      'Ersetzt wird nur der Readmem-Teil jeder Notiz. Was du darüber oder darunter schreibst, bleibt.';

  @override
  String obsidianLastExport(String date) {
    return 'Letzter Export: $date';
  }

  @override
  String obsidianExportDone(int written) {
    String _temp0 = intl.Intl.pluralLogic(
      written,
      locale: localeName,
      other: '$written Notizen aktualisiert',
      one: '1 Notiz aktualisiert',
      zero: 'Nichts Neues zu exportieren',
    );
    return '$_temp0';
  }

  @override
  String get obsidianExportFailed =>
      'Der Export konnte nicht geschrieben werden.';

  @override
  String get obsidianAccessLost =>
      'Readmem erreicht den Vault-Ordner nicht mehr. Bitte wähle ihn neu.';

  @override
  String get obsidianSkippedTitle => 'Einige Notizen blieben unverändert';

  @override
  String obsidianSkippedBody(String titles) {
    return 'In diesen Notizen fehlen die Readmem-Markierungen, deshalb hat Readmem sie nicht angefasst:\n\n$titles\n\nLösche eine Notiz, damit sie beim nächsten Export neu geschrieben wird.';
  }

  @override
  String get obsidianNotVaultTitle => 'Das ist kein Obsidian-Vault';

  @override
  String obsidianNotVaultBody(String folder) {
    return '„$folder“ ist kein Vault, deshalb zeigt Obsidian die Notizen nicht an. Wähle den Vault-Ordner selbst.';
  }

  @override
  String obsidianVaultsInside(String vaults) {
    return 'Vaults in diesem Ordner:\n$vaults';
  }

  @override
  String get obsidianPickAgain => 'Anderen Ordner wählen';

  @override
  String get obsidianUseAnyway => 'Trotzdem verwenden';
}
