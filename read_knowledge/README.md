# Read Knowledge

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
  schon in der Vorschau korrigieren. Dazu optional Seitenzahl, Notiz und Tags.
  Am Zeilenende getrennte Wörter werden wieder zusammengesetzt.
- **Buch-Metadaten:** Notiz und Tags zum Buch, Beginn und Ende der Lektüre.
  Die Daten werden aus dem ersten und letzten Highlight vorgeschlagen und
  lassen sich von Hand setzen.
- **Sprachen:** Deutsch, Englisch, Spanisch. Standard ist die Systemsprache,
  umstellbar in den Einstellungen.
- **Darstellung:** hell, dunkel oder wie das System, ebenfalls in den Einstellungen.

## Daten und Datenschutz

- Bücher, Highlights, Notizen und Tags liegen in einer SQLite-Datenbank auf dem Gerät.
  Ändert sich das Schema, die Version in `lib/data/database.dart` erhöhen und den
  Schritt in `onUpgrade` ergänzen, damit vorhandene Daten erhalten bleiben.
- Fotos dienen nur der Texterkennung (Google ML Kit, auf dem Gerät) und werden
  danach gelöscht. Gespeichert wird allein der Text.
- Das Gerät verlassen nur der Suchbegriff der Buchsuche und der Abruf der Cover.

## Buchdatenbank

1. **Open Library** ist die erste Quelle (kein Schlüssel nötig).
2. **Google Books** ergänzt, wenn Open Library nichts findet oder ausfällt, und
   auf Wunsch über den Knopf am Ende der Trefferliste.

Google Books beantwortet Anfragen ohne API-Schlüssel nicht mehr (Stand
15.11.2026: Fehler 429, Tageskontingent 0). Ohne Schlüssel fragt die App Google
deshalb gar nicht an. Mit Schlüssel bauen:

```bash
flutter run --dart-define=GOOGLE_BOOKS_API_KEY=DEIN_SCHLUESSEL
```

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
- Kein Konto, kein Sync, kein Export.
