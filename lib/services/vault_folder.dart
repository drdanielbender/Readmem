import 'package:flutter/services.dart';

/// Ein vom Nutzer gewählter Ordner außerhalb der App, etwa ein Obsidian-Vault.
/// [id] ist auf Android die Adresse mit dauerhafter Berechtigung, auf iOS ein
/// Lesezeichen des Ordners; [name] wird angezeigt.
typedef PickedFolder = ({String id, String name});

/// Ob ein Ordner ein Obsidian-Vault ist (er enthält ".obsidian"), und welche
/// seiner Unterordner Vaults sind, etwa wenn der Ordner über allen Vaults
/// gewählt wurde.
typedef VaultCheck = ({bool isVault, List<String> vaultsInside});

/// Lesen und Schreiben in einem gewählten Ordner. Android und iOS erlauben das
/// nur über die Ordnerauswahl des Systems; die App merkt sich den Zugriff.
abstract class VaultFolderAccess {
  /// Öffnet die Ordnerauswahl; null bei Abbruch.
  Future<PickedFolder?> pickFolder();

  /// Ob die App den Ordner noch erreicht.
  Future<bool> hasAccess(String folderId);

  /// Prüft, ob [folderId] ein Obsidian-Vault ist.
  Future<VaultCheck> checkVault(String folderId);

  /// Alle .md-Dateien im Unterordner [subdir]: Dateiname → Inhalt. Leer, wenn
  /// es den Unterordner noch nicht gibt.
  Future<Map<String, String>> readMarkdownFiles(String folderId, String subdir);

  /// Legt [subdir] bei Bedarf an und schreibt die Dateien (neu oder ersetzt).
  Future<void> writeFiles(String folderId, String subdir, Map<String, String> files);
}

/// Der Zugriff ging verloren (Ordner gelöscht, Berechtigung entzogen).
class VaultFolderAccessLost implements Exception {
  const VaultFolderAccessLost();
}

/// Ordnerzugriff über den nativen Code in MainActivity.kt und AppDelegate.swift.
class PlatformVaultFolderAccess implements VaultFolderAccess {
  static const _channel = MethodChannel('readmem/vault_folder');

  @override
  Future<PickedFolder?> pickFolder() async {
    final result = await _channel.invokeMapMethod<String, String>('pick');
    if (result == null) return null;
    return (id: result['id']!, name: result['name']!);
  }

  @override
  Future<bool> hasAccess(String folderId) async =>
      await _channel.invokeMethod<bool>('hasAccess', {'folder': folderId}) ?? false;

  @override
  Future<VaultCheck> checkVault(String folderId) => _guard(() async {
        final result = await _channel.invokeMapMethod<String, Object?>('checkVault', {'folder': folderId});
        return (
          isVault: result?['isVault'] as bool? ?? true,
          vaultsInside: (result?['vaults'] as List?)?.whereType<String>().toList() ?? <String>[],
        );
      });

  @override
  Future<Map<String, String>> readMarkdownFiles(String folderId, String subdir) =>
      _guard(() async =>
          await _channel.invokeMapMethod<String, String>(
              'read', {'folder': folderId, 'subdir': subdir}) ??
          {});

  @override
  Future<void> writeFiles(String folderId, String subdir, Map<String, String> files) =>
      _guard(() => _channel
          .invokeMethod<void>('write', {'folder': folderId, 'subdir': subdir, 'files': files}));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (e) {
      if (e.code == 'no_access') throw const VaultFolderAccessLost();
      rethrow;
    }
  }
}
