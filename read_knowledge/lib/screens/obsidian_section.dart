import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../services/obsidian_export.dart';
import '../services/vault_folder.dart';
import 'backup_actions.dart' show formatBackupDate;

/// Einstellungen für den Obsidian-Export: Vault-Ordner wählen und exportieren.
class ObsidianSection extends StatelessWidget {
  const ObsidianSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final export = context.watch<ObsidianExportService>();
    final folder = export.folder;
    final last = export.lastExportAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Text(
            l10n.obsidianHeading,
            style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.folder_outlined),
          title: Text(l10n.obsidianFolder),
          subtitle: Text(folder == null ? l10n.obsidianFolderHint : l10n.obsidianFolderChosen(folder.name)),
          onTap: export.busy ? null : () => _chooseFolder(context),
        ),
        ListTile(
          leading: const Icon(Icons.upload_file_outlined),
          title: Text(l10n.obsidianExport),
          subtitle: Text(last == null ? l10n.obsidianExportHint : l10n.obsidianLastExport(formatBackupDate(context, last))),
          trailing: export.busy
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : null,
          onTap: export.busy ? null : () => exportToObsidian(context),
        ),
      ],
    );
  }

  Future<void> _chooseFolder(BuildContext context) async {
    try {
      await context.read<ObsidianExportService>().chooseFolder(whenNotVault: _askNotVault(context));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.obsidianAccessLost)));
    }
  }
}

/// Exportiert die Bibliothek. Ist noch kein Ordner gewählt, wird zuerst einer
/// gewählt.
Future<void> exportToObsidian(BuildContext context) async {
  final service = context.read<ObsidianExportService>();
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);

  try {
    if (service.folder == null && !await service.chooseFolder(whenNotVault: _askNotVault(context))) return;
    final result = await service.export();
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.obsidianExportDone(result.written))));
    if (result.skipped.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.obsidianSkippedTitle),
          content: SingleChildScrollView(
            child: Text(l10n.obsidianSkippedBody(result.skipped.map((t) => '• $t').join('\n'))),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.ok)),
          ],
        ),
      );
    }
  } on VaultFolderAccessLost {
    messenger.showSnackBar(SnackBar(content: Text(l10n.obsidianAccessLost)));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.obsidianExportFailed)));
  }
}

/// Fragt nach, wenn der gewählte Ordner kein Vault ist, und nennt die Vaults
/// darin, falls der Ordner über den Vaults gewählt wurde.
Future<NotVaultChoice> Function(PickedFolder, VaultCheck) _askNotVault(BuildContext context) =>
    (folder, check) async {
      if (!context.mounted) return NotVaultChoice.cancel;
      final l10n = context.l10n;
      final body = [
        l10n.obsidianNotVaultBody(folder.name),
        if (check.vaultsInside.isNotEmpty)
          l10n.obsidianVaultsInside(check.vaultsInside.map((v) => '• $v').join('\n')),
      ].join('\n\n');
      final choice = await showDialog<NotVaultChoice>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.obsidianNotVaultTitle),
          content: SingleChildScrollView(child: Text(body)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, NotVaultChoice.useAnyway),
              child: Text(l10n.obsidianUseAnyway),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, NotVaultChoice.pickAgain),
              child: Text(l10n.obsidianPickAgain),
            ),
          ],
        ),
      );
      return choice ?? NotVaultChoice.cancel;
    };
