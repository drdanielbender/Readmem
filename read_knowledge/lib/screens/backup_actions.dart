import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/l10n.dart';
import '../services/backup_format.dart';
import '../services/backup_service.dart';

/// Öffnet das Teilen-Menü für die Sicherungsdatei. In Tests austauschbar.
@visibleForTesting
Future<ShareResult> Function(ShareParams params) backupShareSink =
    (params) => SharePlus.instance.share(params);

/// Lässt eine Sicherungsdatei wählen; null, wenn abgebrochen. In Tests austauschbar.
@visibleForTesting
Future<XFile?> Function() pickBackupFile = () async {
  final files = await FilePicker.pickFiles();
  return files.isEmpty ? null : files.first.xFile;
};

/// Datum mit Uhrzeit in der Sprache der Oberfläche ("4. Dez. 2026, 18:30").
String formatBackupDate(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toString();
  return DateFormat.yMMMd(locale).add_Hm().format(date);
}

/// Erstellt eine Sicherung und öffnet das Teilen-Menü, über das sie z. B. in
/// Google Drive, iCloud Drive oder „Dateien“ landet.
Future<void> saveBackup(BuildContext context) async {
  final service = context.read<BackupService>();
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final origin = _originOf(context);

  String? password;
  if (service.passwordProtected) {
    password = await service.storedPassword();
    // Passwortschutz an, aber kein Passwort mehr da (z. B. nach Neuinstallation).
    if (password == null) {
      if (!context.mounted) return;
      password = await askNewBackupPassword(context);
      if (password == null) return;
      await service.setPassword(password);
    }
  }
  if (!context.mounted) return;

  final file = await _withProgress(context, l10n.backupCreating,
      () => service.createBackupFile(password: password));
  if (file == null) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupCreateFailed)));
    return;
  }
  final result = await backupShareSink(ShareParams(
    files: [XFile(file.path)],
    sharePositionOrigin: origin,
  ));
  // Android meldet oft nicht, ob geteilt wurde ("unavailable"); nur ein
  // ausdrücklicher Abbruch zählt nicht als Sicherung.
  if (result.status != ShareResultStatus.dismissed) await service.markBackedUp();
}

/// Lässt eine Sicherungsdatei wählen, zeigt, was drinsteckt, und ersetzt nach
/// Bestätigung die Bibliothek.
Future<void> restoreBackup(BuildContext context) async {
  final service = context.read<BackupService>();
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);

  final XFile? picked;
  try {
    picked = await pickBackupFile();
  } catch (_) {
    return;
  }
  if (picked == null || !context.mounted) return;

  BackupContents? contents;
  try {
    final bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    contents = await service.open(bytes, askPassword: (wrong) => _askPassword(context, wrong));
  } on BackupException catch (e) {
    if (context.mounted) await _showError(context, _errorText(context, e.error));
    return;
  } catch (_) {
    if (context.mounted) await _showError(context, l10n.backupErrorDamaged);
    return;
  }
  if (contents == null || !context.mounted) return;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.backupRestoreConfirmTitle),
      content: Text(l10n.backupRestoreConfirmBody(
        formatBackupDate(context, contents!.createdAt),
        l10n.bookCount(contents.books.length),
        l10n.highlightCount(contents.highlights.length),
      )),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.backupRestoreAction)),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final done = await _withProgress(context, l10n.backupRestoring, () async {
    await service.restore(contents!);
    return true;
  });
  messenger.showSnackBar(SnackBar(
    content: Text(done == true ? l10n.backupRestored : l10n.backupRestoreFailed),
  ));
}

/// Holt die Bibliothek von vor dem letzten Wiederherstellen zurück.
Future<void> undoLastRestore(BuildContext context) async {
  final service = context.read<BackupService>();
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final at = service.safetyCopyAt;
  if (at == null) return;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.backupUndoConfirmTitle),
      content: Text(l10n.backupUndoConfirmBody(formatBackupDate(context, at))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.backupUndoAction)),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final done = await _withProgress(context, l10n.backupRestoring, () async {
    await service.undoRestore();
    return true;
  });
  messenger.showSnackBar(SnackBar(
    content: Text(done == true ? l10n.backupUndone : l10n.backupRestoreFailed),
  ));
}

/// Fragt ein neues Passwort für Sicherungen ab (zweimal eingegeben).
Future<String?> askNewBackupPassword(BuildContext context) => showDialog<String>(
      context: context,
      builder: (_) => const _NewPasswordDialog(),
    );

/// Fragt nach, bevor der Passwortschutz ausgeschaltet wird: Neue Sicherungen
/// sind dann für jeden lesbar, der die Datei hat.
Future<bool> confirmPasswordOff(BuildContext context) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.backupPasswordOffTitle),
      content: Text(l10n.backupPasswordOffBody),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.backupPasswordOffAction)),
      ],
    ),
  );
  return confirmed == true;
}

Future<String?> _askPassword(BuildContext context, bool wrong) {
  if (!context.mounted) return Future.value();
  return showDialog<String>(
    context: context,
    builder: (_) => _PasswordDialog(wrong: wrong),
  );
}

String _errorText(BuildContext context, BackupError error) {
  final l10n = context.l10n;
  return switch (error) {
    BackupError.notABackup => l10n.backupErrorNotABackup,
    BackupError.tooNew => l10n.backupErrorTooNew,
    BackupError.wrongPassword => l10n.backupWrongPassword,
    BackupError.damaged => l10n.backupErrorDamaged,
  };
}

Future<void> _showError(BuildContext context, String message) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.ok)),
        ],
      ),
    );

/// Zeigt einen nicht schließbaren Fortschrittsdialog, solange [task] läuft.
/// Gibt null zurück, wenn [task] scheitert.
Future<T?> _withProgress<T>(BuildContext context, String message, Future<T> Function() task) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3)),
            const SizedBox(width: 20),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
  try {
    return await task();
  } catch (e, stack) {
    debugPrint('Sicherung: $e\n$stack');
    return null;
  } finally {
    navigator.pop();
  }
}

Rect? _originOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.wrong});
  final bool wrong;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.isNotEmpty) Navigator.pop(context, _controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.backupEnterPasswordTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.backupEnterPasswordBody),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: l10n.backupPasswordField,
              errorText: widget.wrong ? l10n.backupWrongPassword : null,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _submit, child: Text(l10n.backupRestoreAction)),
      ],
    );
  }
}

class _NewPasswordDialog extends StatefulWidget {
  const _NewPasswordDialog();

  @override
  State<_NewPasswordDialog> createState() => _NewPasswordDialogState();
}

class _NewPasswordDialogState extends State<_NewPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _second = TextEditingController();

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) Navigator.pop(context, _first.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.backupSetPasswordTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.backupPasswordHint),
            const SizedBox(height: 12),
            TextFormField(
              controller: _first,
              autofocus: true,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              // Zu kurz schon beim Wechsel ins zweite Feld melden, nicht erst bei OK.
              autovalidateMode: AutovalidateMode.onUnfocus,
              decoration: InputDecoration(labelText: l10n.backupPasswordField),
              validator: (value) => (value ?? '').length < 4 ? l10n.backupPasswordTooShort : null,
            ),
            TextFormField(
              controller: _second,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(labelText: l10n.backupPasswordRepeat),
              validator: (value) => value != _first.text ? l10n.backupPasswordMismatch : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _submit, child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    );
  }
}
