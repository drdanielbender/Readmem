<div align="center">

<a href="https://drdanielbender.de/readmem">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/hero-dark.webp">
    <source media="(prefers-color-scheme: light)" srcset="docs/screenshots/hero-light.webp">
    <img alt="Readmem — Keep the passages worth remembering" src="docs/screenshots/hero-light.webp" width="100%">
  </picture>
</a>

<br>

<p>
  <a href="https://drdanielbender.de/readmem">
    <img alt="Join the Waitlist" src="https://img.shields.io/badge/Join%20the%20Waitlist-drdanielbender.de%2Freadmem-AD2E24?style=for-the-badge">
  </a>
  &nbsp;
  <img alt="Android & iOS" src="https://img.shields.io/badge/Android%20%26%20iOS-Flutter-211E1B?style=for-the-badge">
  &nbsp;
  <a href="LICENSE">
    <img alt="License: GPL-3.0" src="https://img.shields.io/badge/License-GPL--3.0-5D6559?style=for-the-badge">
  </a>
</p>

</div>

---

## How It Works

**Store your reading highlights locally on your phone.**

No typing out long quotes by hand. Just take a photo, drag the start and end points in the recognized text, add a note and get back to reading.

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/walkthrough-dark.webp">
  <source media="(prefers-color-scheme: light)" srcset="docs/screenshots/walkthrough-light.webp">
  <img alt="Readmem 4-step workflow: add books via search term or barcode scan, snap e-readers and printed pages, add page numbers, notes and tags, and build a highlight library" src="docs/screenshots/walkthrough-light.webp" width="100%">
</picture>

---

<div align="center">

<img src="docs/brand/readmem-icon.png" alt="Readmem" width="48">

<h3>Early Access Waitlist</h3>

<p>
  Readmem is currently in early access for Android and iOS.<br>
  Sign up to be notified as soon as it is ready for your phone:
</p>

<p>
  <a href="https://drdanielbender.de/readmem"><strong>drdanielbender.de/readmem &rarr;</strong></a>
</p>

</div>

---

## Thoughtful by Default

- **Obsidian Markdown export** — Point Readmem at your Obsidian vault (via Android SAF or iOS Files bookmarks) and export one clean Markdown file per book. Only the block between `%% readmem:start %%` and `%% readmem:end %%` updates; your own notes outside stay untouched.
- **Portable & encrypted backups** — Save books, highlights, notes, tags, covers, and settings in one cross-platform `.zip` archive, or lock it with AES-256-GCM password encryption (`.readmem`). Restoring automatically keeps a safety copy with one-tap undo.
- **Parallel book search & ISBN scan** — Query Open Library and the German National Library (DNB) simultaneously by title, author, or ISBN, scan a back-cover barcode, or take your own cover photo.
- **Share clean citations** — Send any highlight with quote, author, book title, and page number via your system share sheet, with a remembered toggle for including your personal note.
- **Paper & Ink Paper** — Warm book-paper light mode for daytime reading and calm Ink Paper dark mode for reading under a lamp, in **English**, **German**, and **Spanish**.

---

## Privacy

> **Your reading life stays on your device.**
>
> Photos are used strictly for on-device text extraction (bundled Google ML Kit Latin model) and deleted right afterward — only the text you select is saved, in a local SQLite database (`readmem.db`). The only requests that ever leave your phone are book title searches and cover lookups, plus any highlight or backup you choose to share yourself.
>
> `No account required` · `On-device text extraction` · `Photos deleted immediately` · `Zero cloud lock-in`

---

## Development

**Prerequisites:** Flutter SDK (Dart `^3.13.5`), Android Studio / Android SDK for Android builds, Xcode & CocoaPods on macOS for iOS builds.

```bash
flutter pub get
flutter gen-l10n                  # regenerate localizations after editing lib/l10n/app_*.arb
flutter analyze
flutter test
flutter run                       # run on connected device
tool/build.sh [android|ios|all]   # bump version/build, build release, and update connected phones
```

To copy each built APK as `readmem-<version>.apk` into a local folder, copy `tool/build.local.example.sh` to `tool/build.local.sh` (git-ignored) and set `APK_COPY_DIR`.

<details>
<summary><strong>Book search details (Open Library &amp; DNB)</strong></summary>
<br>

Every query searches **Open Library** and the **Deutsche Nationalbibliothek (DNB SRU / MARC21-XML)** in parallel with no API keys required (`lib/services/book_search.dart` and `lib/services/book_search/`):

- After the first provider responds, Readmem waits up to 3 seconds for the second; if one fails, results from the other are still shown.
- Duplicate books across sources are merged and enriched (filling missing covers, ISBNs, or years), then ranked by query match quality (`matchScore`).
- Because the DNB sorts by recency rather than relevance, Readmem queries both full-record words and title words, normalizes decomposed Unicode characters (e.g. `U` + diaeresis → `Ü`), filters out audiobooks and periodicals, and prefers editions in the active app language.
- *Note before public store release:* Confirm licensing terms with the DNB for displaying publisher covers served via `portal.dnb.de/opac/mvb/cover`.

</details>

<details>
<summary><strong>Backup format &amp; encryption</strong></summary>
<br>

Backups (`lib/services/backup_format.dart`) are identical across Android and iOS:

- **Unencrypted `.zip`** (`Readmem-Backup-YYYY-MM-DD-HHMM.zip`): `manifest.json` (`readmem-backup`, format version, timestamp, app version, platform, counts), `library.json` (UTC ISO-8601 timestamps, calendar reading dates), `settings.json`, and `covers/book-<id>.jpg`.
- **Encrypted `.readmem`**: the entire archive encrypted with **AES-256-GCM** using a key derived via **PBKDF2-HMAC-SHA256** (200,000 iterations). The password is stored in the iOS Keychain / Android Keystore.

</details>

<details>
<summary><strong>iOS &amp; ML Kit configuration</strong></summary>
<br>

Two Xcode project settings are required for ML Kit on iOS and verified by `test/ios_config_test.dart`:

1. `ios/mlkit_bundles/LatinOCRResources.bundle` is bundled as an app resource.
2. The `Runner` target links with `-ObjC -all_load`.

</details>

---

<div align="center">
  <sub>Licensed under the <a href="LICENSE">GNU General Public License v3.0</a> &middot; Bundled <strong>Manrope</strong> font under the SIL Open Font License (<code>assets/fonts/Manrope-OFL.txt</code>)</sub>
</div>
