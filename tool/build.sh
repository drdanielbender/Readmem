#!/usr/bin/env bash
# Baut Readmem und erhöht dabei jedes Mal die letzte Stelle der Versionsnummer
# (v0.1.10 -> v0.1.11 ...) sowie die Build-Nummer, die Android und iOS für
# Updates brauchen. Danach wird auf alle angeschlossenen Telefone installiert,
# immer als Update, damit Bibliothek und Highlights erhalten bleiben
# (adb install -r bzw. devicectl; nie `flutter install`, das löscht die Daten).
#
# Optional wird die APK zusätzlich als readmem-<version>.apk in einen eigenen
# Ordner kopiert. Dafür tool/build.local.example.sh nach tool/build.local.sh
# kopieren und APK_COPY_DIR setzen (build.local.sh ist von Git ignoriert).
#
# Aufruf:  tool/build.sh [android|ios|all]   (Standard: all)
set -euo pipefail
cd "$(dirname "$0")/.."

# Persönliche Einstellungen dieses Rechners, falls vorhanden.
APK_COPY_DIR=""
if [[ -f tool/build.local.sh ]]; then source tool/build.local.sh; fi

target="${1:-all}"
case "$target" in android|ios|all) ;; *) echo "Aufruf: tool/build.sh [android|ios|all]" >&2; exit 2 ;; esac

if [[ "$target" == ios && "$(uname)" != Darwin ]]; then
  echo "iOS-Builds erfordern macOS mit Xcode." >&2
  exit 1
fi

find_adb() {
  if command -v adb >/dev/null 2>&1; then
    command -v adb
    return
  fi
  local candidate
  for candidate in \
    "${ANDROID_HOME:-}/platform-tools/adb" \
    "${ANDROID_SDK_ROOT:-}/platform-tools/adb" \
    "$HOME/Library/Android/sdk/platform-tools/adb" \
    "$HOME/Android/Sdk/platform-tools/adb" \
    "/opt/android-sdk/platform-tools/adb"; do
    if [[ -x "$candidate" ]]; then
      echo "$candidate"
      return
    fi
  done
  return 1
}

# --- Version erhöhen ---------------------------------------------------------
current="$(sed -n -E 's/^version: *([0-9]+\.[0-9]+\.[0-9]+\+[0-9]+).*/\1/p' pubspec.yaml)"
if [[ -z "$current" ]]; then echo "Keine Version der Form x.y.z+n in pubspec.yaml gefunden." >&2; exit 1; fi
IFS=. read -r major minor patch <<< "${current%%+*}"
build="${current##*+}"
version="$major.$minor.$((patch + 1))"
build=$((build + 1))

if [[ "$(uname)" == Darwin ]]; then
  sed -i '' -E "s/^version: .*/version: $version+$build/" pubspec.yaml
else
  sed -i -E "s/^version: .*/version: $version+$build/" pubspec.yaml
fi
cat > lib/version.dart <<EOF
// Von tool/build.sh geschrieben, nicht von Hand ändern.

/// Versionsnummer der App, wie sie in den Einstellungen steht (ohne "v").
const appVersion = '$version';

/// Fortlaufende Build-Nummer (versionCode bzw. CFBundleVersion).
const appBuild = $build;
EOF
echo "Readmem v$version (Build $build)"

# --- Android -----------------------------------------------------------------
if [[ "$target" == android || "$target" == all ]]; then
  flutter build apk --release
  apk=build/app/outputs/flutter-apk/app-release.apk
  # Optional: jede APK mit Versionsnummer in den eigenen Ordner (APK_COPY_DIR).
  if [[ -n "$APK_COPY_DIR" ]]; then
    mkdir -p "$APK_COPY_DIR"
    cp "$apk" "$APK_COPY_DIR/readmem-$version.apk"
    echo "APK kopiert nach $APK_COPY_DIR/readmem-$version.apk"
  fi
  if adb="$(find_adb)"; then
    serials="$("$adb" devices 2>/dev/null | awk 'NR > 1 && $2 == "device" { print $1 }')"
    if [[ -z "$serials" ]]; then
      echo "Kein Android-Telefon angeschlossen; APK liegt unter $apk"
    fi
    for serial in $serials; do
      echo "Installiere auf Android $serial ..."
      "$adb" -s "$serial" install -r "$apk" || echo "Installation auf $serial fehlgeschlagen" >&2
    done
  else
    echo "adb nicht gefunden; APK liegt unter $apk"
  fi
fi

# --- iOS ---------------------------------------------------------------------
if [[ "$target" == ios || "$target" == all ]]; then
  if [[ "$(uname)" != Darwin ]]; then
    echo "iOS-Build übersprungen (nur auf macOS verfügbar)."
    exit 0
  fi
  flutter build ios --release
  app=build/ios/iphoneos/Runner.app
  list="$(mktemp)"
  xcrun devicectl list devices --json-output "$list" > /dev/null 2>&1 || true
  udids="$(python3 -I -c '
import json, sys
try:
    devices = json.load(open(sys.argv[1]))["result"]["devices"]
except Exception:
    devices = []
for d in devices:
    if d["hardwareProperties"].get("reality") == "physical" and d["connectionProperties"].get("pairingState") == "paired":
        print(d["hardwareProperties"]["udid"])
' "$list")"
  rm -f "$list"
  if [[ -z "$udids" ]]; then
    echo "Kein iPhone gekoppelt; App liegt unter $app"
  fi
  for udid in $udids; do
    echo "Installiere auf iPhone $udid ..."
    xcrun devicectl device install app --device "$udid" "$app" > /dev/null \
      && echo "Installiert." || echo "Installation auf $udid fehlgeschlagen (Telefon entsperrt und verbunden?)" >&2
  done
fi
