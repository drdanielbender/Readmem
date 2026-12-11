import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/settings_store.dart';
import '../services/backup_service.dart';
import '../widgets/backup_actions.dart';
import '../widgets/obsidian_section.dart';
import '../l10n/l10n.dart';
import '../version.dart';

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
        padding: const EdgeInsets.only(top: 8, bottom: 32),
        children: [
          _DropdownSetting<ThemeMode>(
            icon: Icons.brightness_6_outlined,
            label: l10n.appearanceHeading,
            value: settings.themeMode,
            options: {
              ThemeMode.system: l10n.themeSystem,
              ThemeMode.light: l10n.themeLight,
              ThemeMode.dark: l10n.themeDark,
            },
            onChanged: settings.setThemeMode,
          ),
          _DropdownSetting<String>(
            icon: Icons.language,
            label: l10n.languageHeading,
            // Ein leerer Code steht für "Systemsprache".
            value: settings.locale?.languageCode ?? '',
            options: {
              '': l10n.languageSystem,
              for (final code in SettingsStore.languageCodes) code: _languageNames[code]!,
            },
            onChanged: (code) => settings.setLanguage(code.isEmpty ? null : code),
          ),
          const Divider(height: 32),
          const _BackupSection(),
          const Divider(height: 32),
          const ObsidianSection(),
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
          const Divider(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${l10n.appTitle} v$appVersion',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sicherung speichern, wiederherstellen, Passwortschutz und das Rückgängigmachen
/// des letzten Wiederherstellens.
class _BackupSection extends StatelessWidget {
  const _BackupSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final backup = context.watch<BackupService>();
    final last = backup.lastBackupAt;
    final safetyCopyAt = backup.safetyCopyAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Text(
            l10n.backupHeading,
            style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.save_alt),
          title: Text(l10n.backupSave),
          subtitle: Text(last == null ? l10n.backupSaveHint : l10n.backupLast(formatBackupDate(context, last))),
          onTap: () => saveBackup(context),
        ),
        ListTile(
          leading: const Icon(Icons.settings_backup_restore),
          title: Text(l10n.backupRestore),
          subtitle: Text(l10n.backupRestoreHint),
          onTap: () => restoreBackup(context),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.lock_outline),
          title: Text(l10n.backupPassword),
          subtitle: Text(l10n.backupPasswordHint),
          value: backup.passwordProtected,
          onChanged: (on) async {
            if (!on) {
              if (await confirmPasswordOff(context)) await backup.setPassword(null);
              return;
            }
            final password = await askNewBackupPassword(context);
            if (password != null) await backup.setPassword(password);
          },
        ),
        if (safetyCopyAt != null)
          ListTile(
            leading: const Icon(Icons.undo),
            title: Text(l10n.backupUndo),
            subtitle: Text(l10n.backupUndoHint(formatBackupDate(context, safetyCopyAt))),
            onTap: () => undoLastRestore(context),
          ),
      ],
    );
  }
}

/// Eine Einstellung als Zeile: links die Bezeichnung, rechts die Auswahl als
/// Dropdown-Menü.
class _DropdownSetting<T> extends StatelessWidget {
  const _DropdownSetting({
    required this.icon,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final T value;

  /// Auswahlmöglichkeiten mit ihrer Beschriftung, in Anzeigereihenfolge.
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
          const SizedBox(width: 12),
          // Nimmt höchstens den halben Platz; lange Einträge werden gekürzt.
          Flexible(
            child: DropdownButton<T>(
              value: value,
              isExpanded: false,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(12),
              alignment: AlignmentDirectional.centerEnd,
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.primary),
              iconEnabledColor: theme.colorScheme.primary,
              onChanged: (selected) {
                if (selected != null) onChanged(selected);
              },
              items: [
                for (final MapEntry(:key, value: text) in options.entries)
                  DropdownMenuItem<T>(
                    value: key,
                    child: Text(text, overflow: TextOverflow.ellipsis),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
