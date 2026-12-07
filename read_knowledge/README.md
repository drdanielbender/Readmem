# Readmem

App für Android und iOS (Flutter): Highlights aus Büchern per Foto festhalten.
Dies ist die Basisversion (MVP). Sie baut auf der getesteten Testversion
`highlight_test_flutter` auf; Kamera, Texterkennung und Markieren stammen von dort.

## Was die App kann

- **Buch anlegen:** Suche in der Buchdatenbank (Titel, Autor oder ISBN), Auswahl
  aus der Trefferliste, sonst Eingabe von Hand mit eigenem Coverfoto.
  Die Bibliothek zeigt alle Bücher als Cover-Raster.
- **Highlight per Foto:** Buch öffnen, „Highlight hinzufügen“, Seite oder
  E-Reader-Display fotografieren (oder ein Foto wählen). Der Text wird auf dem
  Gerät erkannt, Anfang und Ende werden markiert; beim Ziehen eines Markers
  zeigt eine Lupe die Stelle unter dem Finger. Der markierte Text lässt sich
  schon in der Vorschau korrigieren; ein Tippen aufs Bild beendet diese
  Bearbeitung, ohne die Markierung zu verändern. „Zurücksetzen“ verwirft das
  Foto und öffnet die Kamera neu. Mit „+ Weitere Seite“ bleibt die Passage
  stehen und die nächste Seite wird fotografiert, so entsteht ein Highlight
  über mehrere Seiten. Dazu optional Seitenzahl, Notiz und Tags. Am Zeilenende
  getrennte Wörter werden wieder zusammengesetzt.
- **Buch-Metadaten:** Notiz und Tags zum Buch, Beginn und Ende der Lektüre.
  Die Daten werden aus dem ersten und letzten Highlight vorgeschlagen und
  lassen sich von Hand setzen.
- **Highlight teilen:** Im Menü am Highlight („…“ → „Teilen“) über das
  Teilen-Menü von iOS bzw. Android. Hat das Highlight eine Notiz, lässt sich
  wählen, ob sie mitgeht; die Wahl bleibt für das nächste Mal. Geteilt werden
  Zitat, Autor, Titel und Seite, am Ende „via Readmem“.
- **Sicherung:** Einstellungen → „Sicherung speichern …“ erstellt eine Datei mit
  allen Büchern, Highlights, Notizen, Tags, Lesedaten, Coverbildern (eigene
  Fotos und geladene Cover) und Einstellungen. Sie geht über das Teilen-Menü
  dorthin, wo man sie haben will (Google Drive, iCloud Drive, „Dateien“ ...).
  „Aus Sicherung wiederherstellen …“ ersetzt die Bibliothek durch eine solche
  Datei; vorher legt die App eine Kopie der bisherigen Bibliothek an, und
  „Letzte Wiederherstellung rückgängig machen“ holt sie zurück. Bei leerer
  Bibliothek (neues Telefon) steht der Knopf auch auf der Startseite.
  Optional mit Passwort (siehe unten).
- **Sprachen:** Deutsch, Englisch, Spanisch. Standard ist die Systemsprache,
  umstellbar in den Einstellungen.
- **Darstellung:** hell, dunkel oder wie das System, ebenfalls in den Einstellungen.

## Daten und Datenschutz

- Bücher, Highlights, Notizen und Tags liegen in einer SQLite-Datenbank auf dem Gerät.
  Ändert sich das Schema, die Version in `lib/data/database.dart` erhöhen und den
  Schritt in `onUpgrade` ergänzen, damit vorhandene Daten erhalten bleiben.
- Fotos dienen nur der Texterkennung (Google ML Kit, auf dem Gerät) und werden
  danach gelöscht. Gespeichert wird allein der Text.
- Das Gerät verlassen nur der Suchbegriff der Buchsuche und der Abruf der Cover,
  dazu ein Highlight oder eine Sicherung, wenn man sie selbst teilt.
- Eigene Coverfotos liegen in `covers/` im App-Ordner; in der Datenbank steht
  der Pfad relativ dazu (`lib/data/app_files.dart`), weil sich der absolute Pfad
  bei iOS-Updates und nach dem Wiederherstellen ändert (Datenbank-Version 3).

## Sicherungsformat

Eine Sicherung (`lib/services/backup_format.dart`) ist auf Android und iOS
gleich; eine Sicherung vom Android-Telefon lässt sich auf dem iPhone
wiederherstellen und umgekehrt. Ohne Passwort ist sie ein ZIP-Archiv
(`Readmem-Backup-2026-12-04-1830.zip`):

- `manifest.json`: Kennung `readmem-backup`, Formatversion, Zeitpunkt,
  App-Version, Plattform, Anzahl Bücher und Highlights
- `library.json`: Bücher und Highlights; Zeitpunkte als ISO 8601 in UTC,
  Lesedaten als Kalendertag
- `settings.json`: Sprache, Darstellung, Sortierung, „Notiz mitteilen“
- `covers/book-<id>.jpg`: Coverbilder

Ändert sich das Format so, dass ältere App-Versionen es falsch lesen würden,
`backupFormatVersion` erhöhen; ältere Apps lehnen solche Sicherungen dann mit
einer Meldung ab. Beim Wiederherstellen werden alle Cover zu Dateien der App,
auch geladene, damit sie bleiben, wenn es die Adresse im Netz nicht mehr gibt.

Mit Passwort wird das ganze Archiv mit AES-256-GCM verschlüsselt, der Schlüssel
mit PBKDF2-HMAC-SHA256 (200 000 Runden) aus dem Passwort abgeleitet; die Datei
endet dann auf `.readmem`. Das Passwort liegt im Schlüsselbund (iOS) bzw.
Keystore (Android), damit spätere automatische Sicherungen ohne Nachfrage
verschlüsseln können. Ein vergessenes Passwort lässt sich nicht ersetzen.

Geplant: automatische Sicherung in einen sichtbaren Ordner „Readmem“ in Google
Drive (Android) bzw. iCloud Drive (iPhone), täglich bei Änderungen, die 7
neuesten bleiben. iCloud braucht das kostenpflichtige Apple Developer Program.

## Buchdatenbank

Jede Suche fragt **Open Library** und die **Deutsche Nationalbibliothek (DNB)**
gleichzeitig; beide brauchen keinen Schlüssel und keine Registrierung. Die
Treffer erscheinen in einer gemeinsamen Liste (`rankHits` in
`lib/services/book_search.dart`):

- Nach der ersten Antwort wartet die App höchstens 3 Sekunden auf die andere
  Quelle. Fällt eine aus, zählt die andere; nur wenn beide ausfallen, erscheint
  die Fehlermeldung.
- Dasselbe Buch aus beiden Quellen erscheint einmal; fehlende Angaben (Cover,
  ISBN, Jahr) werden aus dem Doppel ergänzt.
- Sortiert wird nach Passgenauigkeit (`matchScore`): Kommen alle eingegebenen
  Wörter in Titel oder Autor vor? Wie viel des Titels deckt die Eingabe ab
  (Bücher *über* einen Roman haben längere Titel)? Nennen die übrigen Wörter den
  Autor? Bei Gleichstand wechseln sich die Quellen ab.
- Keine Quelle ist für eine Sprache zuständig: Open Library fehlen viele neue
  deutsche Bücher, der DNB viele englische und spanische Originale.

Zur DNB (`lib/services/book_search.dart`, Schnittstelle: <https://www.dnb.de/sru>):

- Die DNB sortiert nach Neuheit, nicht nach Relevanz. Die App stellt deshalb zwei
  Anfragen gleichzeitig (alle Wörter irgendwo im Datensatz, Eingabe als Titel);
  Open Library sortiert selbst nach Relevanz und braucht nur eine.
- Von mehreren Ausgaben eines Buchs gewinnt die in der App-Sprache.
- Die DNB schreibt Umlaute teils zerlegt („U" + Trema); die App setzt sie beim
  Einlesen zusammen.
- Ausgaben desselben Buchs (Taschenbuch, E-Book ...) werden zu einem Treffer
  zusammengefasst; Hörbücher und Zeitschriften entfallen.
- Bei sehr häufigen Titeln ohne Autor („Kairos") kann das gesuchte Buch fehlen,
  weil nur die 40 neuesten Datensätze je Anfrage geholt werden. Mit Autor oder
  ISBN klappt es.
- Die DNB sammelt, was in Deutschland erscheint, dazu Übersetzungen aus dem
  Deutschen. Englische und spanische Originalausgaben fehlen dort oft.
- Cover kommen vom Cover-Dienst der DNB (`portal.dnb.de/opac/mvb/cover`), der
  Bilder der Verlage ausliefert. Nutzungsbedingungen für die Nachnutzung in
  einer App sind dort nicht veröffentlicht – vor einer Veröffentlichung der App
  bei der DNB nachfragen.

## Entwickeln

```bash
flutter pub get
flutter analyze
flutter test
flutter run                      # auf dem angeschlossenen Gerät
flutter build apk --release      # Android-Installationsdatei
flutter build ios --release      # iOS (Signieren in Xcode)
```

Die Texte der Oberfläche stehen in `lib/l10n/app_*.arb`; nach Änderungen
`flutter gen-l10n` ausführen.

Aufbau von `lib/`:

| Ordner | Inhalt |
|---|---|
| `data/` | Modelle, SQLite, Bibliothek und Einstellungen |
| `services/` | Buchsuche, Texterkennung |
| `screens/` | Bibliothek, Buchsuche, Buch, Kamera, Markieren, Highlight |
| `widgets/` | Cover, Tag-Eingabe, Markier-Ansicht |
| `l10n/` | Übersetzungen |

## iOS und ML Kit

Zwei Einstellungen im Xcode-Projekt stammen aus der Testversion und sind nötig,
sonst stürzt die App bei der Texterkennung ab. `test/ios_config_test.dart` prüft beide.

- Der Ordner `ios/mlkit_bundles/LatinOCRResources.bundle` (die Modelle) wird als
  Ressource in die App kopiert.
- Das App-Ziel linkt mit `-ObjC -all_load`.

## Bekannte Grenzen

- Für Android-Release ist die Code-Verkleinerung (R8) wie in der Testversion
  abgeschaltet, weil ML Kit damit zur Laufzeit scheitert.
- Die Berechtigungstexte von iOS (Kamera, Mediathek) sind bisher nur englisch.
- Hochformat; die Markier-Ansicht hat keinen Zoom.
- Kein Konto, kein Sync; Sicherungen bisher nur von Hand über das Teilen-Menü.
  Geteilt wird nur Text, kein Bild.
