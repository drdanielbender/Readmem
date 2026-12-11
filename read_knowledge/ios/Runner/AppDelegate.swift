import Flutter
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VaultFolderPlugin") {
      VaultFolderPlugin.register(with: registrar)
    }
  }
}

/// Lesen und Schreiben in einem Ordner, den der Nutzer in "Dateien" gewählt hat
/// (etwa ein Obsidian-Vault in iCloud Drive oder "Auf meinem iPhone"). Der
/// Zugriff bleibt über ein Lesezeichen erhalten, das die Dart-Seite speichert.
class VaultFolderPlugin: NSObject, FlutterPlugin, UIDocumentPickerDelegate {
  private var pendingPick: FlutterResult?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "readmem/vault_folder", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(VaultFolderPlugin(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    let folder = (args["folder"] as? String).flatMap(resolve)
    switch call.method {
    case "pick":
      pick(result)
    case "hasAccess":
      result(folder != nil)
    case "checkVault":
      inBackground(result, folder) { try self.checkVault($0) }
    case "read":
      let subdir = args["subdir"] as? String ?? ""
      inBackground(result, folder) { try self.readMarkdown(in: $0.appendingPathComponent(subdir, isDirectory: true)) }
    case "write":
      let subdir = args["subdir"] as? String ?? ""
      let files = args["files"] as? [String: String] ?? [:]
      inBackground(result, folder) {
        try self.write(files, to: $0.appendingPathComponent(subdir, isDirectory: true))
        return nil
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func pick(_ result: @escaping FlutterResult) {
    guard pendingPick == nil, let presenter = topViewController() else {
      result(FlutterError(code: "busy", message: "Folder picker unavailable", details: nil))
      return
    }
    pendingPick = result
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.folder])
    picker.delegate = self
    picker.allowsMultipleSelection = false
    presenter.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let result = pendingPick else { return }
    pendingPick = nil
    guard let url = urls.first else { result(nil); return }
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    do {
      let bookmark = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
      // Der angezeigte Name ("Obsidian" statt des Pfadnamens "Documents").
      let name = (try? url.resourceValues(forKeys: [.localizedNameKey]).localizedName) ?? url.lastPathComponent
      result(["id": bookmark.base64EncodedString(), "name": name])
    } catch {
      result(FlutterError(code: "no_access", message: error.localizedDescription, details: nil))
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pendingPick?(nil)
    pendingPick = nil
  }

  private func resolve(_ id: String) -> URL? {
    guard let data = Data(base64Encoded: id) else { return nil }
    var stale = false
    return try? URL(resolvingBookmarkData: data, options: [], relativeTo: nil, bookmarkDataIsStale: &stale)
  }

  private func inBackground(_ result: @escaping FlutterResult, _ folder: URL?, _ work: @escaping (URL) throws -> Any?) {
    guard let folder = folder else {
      result(FlutterError(code: "no_access", message: "Folder not available", details: nil))
      return
    }
    DispatchQueue.global(qos: .userInitiated).async {
      let scoped = folder.startAccessingSecurityScopedResource()
      defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
      do {
        let value = try work(folder)
        DispatchQueue.main.async { result(value) }
      } catch let error as CocoaError where error.code == .fileReadNoPermission || error.code == .fileWriteNoPermission {
        DispatchQueue.main.async { result(FlutterError(code: "no_access", message: error.localizedDescription, details: nil)) }
      } catch {
        DispatchQueue.main.async { result(FlutterError(code: "io", message: error.localizedDescription, details: nil)) }
      }
    }
  }

  /// Ob der Ordner ein Obsidian-Vault ist (enthält ".obsidian"), und welche
  /// Unterordner Vaults sind, falls der Nutzer den Ordner über den Vaults gewählt hat.
  private func checkVault(_ dir: URL) throws -> [String: Any] {
    let fm = FileManager.default
    func isVault(_ url: URL) -> Bool {
      var isDir: ObjCBool = false
      return fm.fileExists(atPath: url.appendingPathComponent(".obsidian").path, isDirectory: &isDir) && isDir.boolValue
    }
    if isVault(dir) { return ["isVault": true, "vaults": [String]()] }
    let vaults = try fm.contentsOfDirectory(atPath: dir.path)
      .filter { !$0.hasPrefix(".") }
      .prefix(50)
      .filter { isVault(dir.appendingPathComponent($0, isDirectory: true)) }
      .sorted()
    return ["isVault": false, "vaults": Array(vaults)]
  }

  /// Alle .md-Dateien im Ordner. Dateien, die iCloud noch nicht geladen hat,
  /// stehen als ".Name.md.icloud" da; der koordinierte Zugriff lädt sie.
  private func readMarkdown(in dir: URL) throws -> [String: String] {
    let fm = FileManager.default
    guard fm.fileExists(atPath: dir.path) else { return [:] }
    var files: [String: String] = [:]
    for name in try fm.contentsOfDirectory(atPath: dir.path) {
      var fileName = name
      if name.hasPrefix(".") && name.hasSuffix(".md.icloud") {
        fileName = String(name.dropFirst().dropLast(".icloud".count))
      }
      guard fileName.hasSuffix(".md"), !fileName.hasPrefix(".") else { continue }
      let url = dir.appendingPathComponent(fileName)
      if fileName != name { try? fm.startDownloadingUbiquitousItem(at: url) }
      files[fileName] = try coordinatedRead(url)
    }
    return files
  }

  private func write(_ files: [String: String], to dir: URL) throws {
    guard !files.isEmpty else { return }
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    for (name, content) in files {
      let url = dir.appendingPathComponent(name)
      var coordinationError: NSError?
      var writeError: Error?
      NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordinationError) { target in
        do { try Data(content.utf8).write(to: target, options: .atomic) } catch { writeError = error }
      }
      if let error = coordinationError ?? writeError { throw error }
    }
  }

  private func coordinatedRead(_ url: URL) throws -> String {
    var coordinationError: NSError?
    var text: String?
    var readError: Error?
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { target in
      do { text = try String(contentsOf: target, encoding: .utf8) } catch { readError = error }
    }
    if let error = coordinationError ?? readError { throw error }
    return text ?? ""
  }

  private func topViewController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    var top = window?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }
}
