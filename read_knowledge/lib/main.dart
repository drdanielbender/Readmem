import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_files.dart';
import 'data/database.dart';
import 'data/library_store.dart';
import 'data/settings_store.dart';
import 'l10n/l10n.dart';
import 'screens/library_screen.dart';
import 'services/backup_service.dart';
import 'services/obsidian_export.dart';
import 'services/vault_folder.dart';
import 'theme.dart';
import 'version.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Lizenz der mitgelieferten Schrift (SIL OFL) im Lizenzverzeichnis der App.
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/Manrope-OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Manrope'], text);
  });
  // Die Markier-Ansicht ist für das Hochformat gebaut und getestet.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  appDocumentsPath = (await getApplicationDocumentsDirectory()).path;
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsStore(prefs);
  final library = LibraryStore(await openAppDatabase());
  await library.load();
  final backup = BackupService(
    library: library,
    settings: settings,
    prefs: prefs,
    vault: SecurePasswordVault(),
    tempPath: (await getTemporaryDirectory()).path,
    appVersion: appVersion,
  );
  await backup.init();
  final obsidian = ObsidianExportService(
    library: library,
    prefs: prefs,
    access: PlatformVaultFolderAccess(),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: library),
        ChangeNotifierProvider.value(value: backup),
        ChangeNotifierProvider.value(value: obsidian),
      ],
      child: const ReadKnowledgeApp(),
    ),
  );
}

class ReadKnowledgeApp extends StatelessWidget {
  const ReadKnowledgeApp({super.key});

  static const localizationsDelegates = <LocalizationsDelegate<Object?>>[
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsStore>();
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: settings.themeMode,
      // null folgt der Systemsprache; nicht unterstützte Sprachen fallen auf
      // Englisch zurück (erste Sprache in supportedLocales).
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: localizationsDelegates,
      home: const LibraryScreen(),
    );
  }
}
