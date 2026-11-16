# Highlight-App: Testversion in Flutter und Expo

## Ziel

Wir bauen dieselbe minimale Testversion zweimal, einmal in Flutter und einmal in Expo (React Native), um zu entscheiden, mit welchem Framework wir die eigentliche App bauen. Beide Versionen sind Wegwerf-Code. Entwickelt wird auf einem Mac, getestet auf einem echten iPhone und einem echten Android-Gerät.

## Hintergrund: das App-Konzept (MVP)

Eine App für Android und iOS, mit der man Highlights aus Büchern per Foto festhält.

- **Buch anlegen:** Buch suchen und aus einer Buchdatenbank auswählen. Übersicht der gelesenen Bücher mit Covern, bewusst ansprechend gestaltet wie im Readwise Reader.
- **Highlight per Foto (Hauptfeature):** Buch öffnen, „Highlight hinzufügen“, Seite fotografieren. Gilt für gedruckte Bücher und für E-Reader-Displays (Kindle, Kobo). Texterkennung im Bild, Anfang und Ende der Passage markieren, optional Notiz und Tags.
- **Buch-Metadaten:** Notiz und Tags zum Buch, Start- und Enddatum (aus erstem und letztem Highlight vorgeschlagen, manuell korrigierbar).

## Umfang der Testversion

Nur das Hauptfeature, weil dort das technische Risiko liegt. Enthalten:

1. Foto mit der Kamera aufnehmen.
2. Alternativ ein Foto aus der Mediathek wählen (für vergleichbare Testbilder auf beiden Geräten).
3. Texterkennung auf dem Gerät, ohne Cloud.
4. Das Foto mit den erkannten Wörtern als antippbare Rahmen anzeigen.
5. Anfangs- und Endwort antippen oder ziehen; die Wörter dazwischen werden markiert.
6. Den markierten Text als reinen Text anzeigen, mit Kopieren-Knopf.

Nicht enthalten: Buchsuche, Buchliste, Speichern, Tags, Notizen, Konten, Sync, Gestaltung.

## Technische Vorgaben

- **Texterkennung nur lokal.** Kein Foto und kein Text verlässt das Gerät.
- **Wortpositionen nötig.** Die Erkennung muss pro Wort einen Rahmen liefern, nicht nur den Fließtext.
- **Android:** Google ML Kit, Variante mit in die App gebündeltem Modell (kein Nachladen über Google Play).
- **iOS:** Google ML Kit oder Apple Vision. Apple Vision sendet keinerlei Nutzungsstatistik; ML Kit sendet laut Google technische Messwerte, aber keine Bildinhalte.
- **Sprache der Testtexte:** Deutsch und Englisch (lateinische Schrift).

**Entscheidung vom 15.11.2026:** Beide Varianten nutzen auf beiden Plattformen ML Kit, damit die Frameworks verglichen werden und nicht zwei Erkennungs-Engines.

## Variante A: Flutter (Dart)

| Zweck | Paket | Geprüfter Stand |
|---|---|---|
| Texterkennung | `google_mlkit_text_recognition` | 1.0.3, November 2026 |
| Kamera | `camera` | 0.12.2, Oktober 2026 |
| Foto aus Mediathek | `image_picker` | nicht geprüft |

Markier-Oberfläche mit Bordmitteln: `CustomPainter` für die Wortrahmen, `GestureDetector` für Tippen und Ziehen.

```bash
flutter create highlight_test_flutter
cd highlight_test_flutter
flutter pub add google_mlkit_text_recognition camera image_picker
flutter run                # startet auf dem angeschlossenen Gerät
flutter build apk          # Android-Installationsdatei
```

## Variante B: Expo (React Native, TypeScript)

| Zweck | Paket | Geprüfter Stand |
|---|---|---|
| Texterkennung, Kandidat 1 | `@react-native-ml-kit/text-recognition` | 2.0.0, September 2025 |
| Texterkennung, Kandidat 2 | `expo-text-extractor` | 2.0.0, Februar 2026 |
| Texterkennung, Kandidat 3 | `react-native-vision-camera-ocr-plus` | 2.1.2, November 2026 |
| Kamera | `expo-camera` | 58.0.14, Oktober 2026 |
| Foto aus Mediathek | `expo-image-picker` | nicht geprüft |
| Zeichnen der Rahmen | `@shopify/react-native-skia` | 2.14.0, Oktober 2026 |
| Gesten | `react-native-gesture-handler` | nicht geprüft |

Zuerst klären, welcher Texterkennungs-Kandidat Wortrahmen liefert und mit der aktuellen Expo-Version läuft. Die App „Expo Go“ reicht nicht, weil native Module gebraucht werden; nötig ist ein eigener Entwicklungs-Build.

```bash
npx create-expo-app highlight-test-expo
cd highlight-test-expo
npx expo install expo-camera expo-image-picker
npx expo run:ios --device      # baut und startet auf dem iPhone
npx expo run:android           # baut und startet auf dem Android-Gerät
```

## Voraussetzungen auf dem Mac

- Xcode (aus dem Mac App Store) samt Kommandozeilenwerkzeugen
- Android Studio (bringt Android SDK und Geräte-Werkzeuge mit)
- Flutter SDK
- Node.js (aktuelle LTS-Version)
- CocoaPods

`flutter doctor` zeigt, was für Flutter noch fehlt.

## Auf Geräten testen

**Android**
- Am Mac: Auf dem Telefon Entwickleroptionen und USB-Debugging einschalten, per Kabel anschließen, App starten.
- Ohne Mac: APK-Datei aufs Telefon schicken, öffnen, Installation aus dieser Quelle einmalig erlauben.

**iOS**
- Kabel und kostenlose Apple-ID: iPhone anschließen, auf dem iPhone den Entwicklermodus einschalten, in Xcode mit der Apple-ID signieren. Die App läuft 7 Tage, danach neu aufspielen.
- TestFlight: braucht das Apple Developer Program (99 USD pro Jahr). Sinnvoll, sobald Personen ohne Mac mittesten.

Für diese Testversion reicht der Kabelweg. Simulatoren haben keine brauchbare Kamera.

## Testbilder

Dieselben Motive auf beiden Geräten und in beiden Varianten:

1. Gedruckte Buchseite, gutes Licht, gerade fotografiert
2. Gedruckte Buchseite, schräg und mit gewölbter Seite nahe am Buchrücken
3. Gedruckte Buchseite bei schwachem Licht
4. Kindle- oder Kobo-Display
5. Seite mit Silbentrennung am Zeilenende und Umlauten
6. Doppelseite, bei der nur ein Absatz gebraucht wird

## Bewertung

| Kriterium | Flutter | Expo |
|---|---|---|
| Erkennungsqualität je Testbild | | |
| Wortrahmen sitzen genau auf den Wörtern | | |
| Markieren fühlt sich flüssig an (iOS) | | |
| Markieren fühlt sich flüssig an (Android) | | |
| Zeit von Auslösen bis Ergebnis | | |
| Aufwand bis zur lauffähigen Version | | |
| Probleme bei Einrichtung und Build | | |
| Größe der App | | |

## Bekannte Unterschiede der Frameworks

| | Flutter | Expo |
|---|---|---|
| Sprache | Dart | TypeScript |

<!-- Die eingefügte Vorgabe endete hier; weitere Zeilen dieser Tabelle fehlen. -->
