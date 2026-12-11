import 'package:path/path.dart' as p;

/// Ordner, in dem die App ihre eigenen Dateien ablegt (Coverfotos,
/// Sicherheitskopie vor dem Wiederherstellen). Wird in `main()` gesetzt.
String appDocumentsPath = '';

/// Unterordner für Coverbilder, relativ zu [appDocumentsPath].
const coversDirName = 'covers';

/// Ob ein Cover aus dem Netz kommt (sonst ist es eine Datei der App).
bool isRemoteCover(String url) => url.startsWith('http://') || url.startsWith('https://');

/// Lokale Cover stehen relativ zum App-Ordner in der Datenbank
/// ("covers/cover_1.jpg"), weil sich der absolute Pfad ändert: auf iOS bei
/// Updates, auf jedem Gerät nach dem Wiederherstellen einer Sicherung.
/// Alte Einträge mit absolutem Pfad werden weiter verstanden.
String resolveAppFile(String stored) =>
    p.isAbsolute(stored) ? stored : p.join(appDocumentsPath, stored);

/// Wandelt einen alten, absoluten Coverpfad in die relative Form um; null,
/// wenn [stored] kein solcher Pfad ist.
String? relativeCoverPath(String stored) {
  if (isRemoteCover(stored) || !p.isAbsolute(stored)) return null;
  return p.join(coversDirName, p.basename(stored));
}
