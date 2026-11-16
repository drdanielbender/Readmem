import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/settings_store.dart';
import '../l10n/l10n.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Sprachnamen stehen in der jeweiligen Sprache, damit man die eigene auch
  /// dann findet, wenn die Oberfläche gerade in einer fremden Sprache ist.
  static const _languageNames = {'de': 'Deutsch', 'en': 'English', 'es': 'Español'};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = context.watch<SettingsStore>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              l10n.languageHeading,
              style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
            ),
          ),
          RadioGroup<String>(
            // Ein leerer Code steht für "Systemsprache".
            groupValue: settings.locale?.languageCode ?? '',
            onChanged: (code) => settings.setLanguage(code == null || code.isEmpty ? null : code),
            child: Column(
              children: [
                RadioListTile<String>(value: '', title: Text(l10n.languageSystem)),
                for (final code in SettingsStore.languageCodes)
                  RadioListTile<String>(value: code, title: Text(_languageNames[code]!)),
              ],
            ),
          ),
          const Divider(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              l10n.privacyHeading,
              style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(l10n.privacyBody, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
