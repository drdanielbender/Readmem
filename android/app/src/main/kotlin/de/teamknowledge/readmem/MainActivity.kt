package de.teamknowledge.readmem

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private var pendingPick: MethodChannel.Result? = null
    private val io = Executors.newSingleThreadExecutor()
    private val mainThread = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "readmem/vault_folder")
            .setMethodCallHandler { call, result ->
                val folder = call.argument<String>("folder")?.let(Uri::parse)
                when (call.method) {
                    "pick" -> pickFolder(result)
                    "hasAccess" -> result.success(folder != null && hasAccess(folder))
                    "read" -> inBackground(result) {
                        VaultFolder(contentResolver, folder!!).readMarkdown(call.argument("subdir")!!)
                    }
                    "checkVault" -> inBackground(result) { VaultFolder(contentResolver, folder!!).checkVault() }
                    "write" -> inBackground(result) {
                        VaultFolder(contentResolver, folder!!)
                            .write(call.argument("subdir")!!, call.argument<Map<String, String>>("files")!!)
                        null
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// Ordnerauswahl des Systems (Storage Access Framework).
    private fun pickFolder(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "Folder picker already open", null)
            return
        }
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
        )
        startActivityForResult(intent, PICK_FOLDER)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_FOLDER) return
        val result = pendingPick ?: return
        pendingPick = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            contentResolver.takePersistableUriPermission(uri, flags)
            // Nur der zuletzt gewählte Ordner behält die Berechtigung.
            for (permission in contentResolver.persistedUriPermissions) {
                if (permission.uri != uri) contentResolver.releasePersistableUriPermission(permission.uri, flags)
            }
            result.success(mapOf("id" to uri.toString(), "name" to VaultFolder(contentResolver, uri).displayName()))
        } catch (e: Exception) {
            result.error("no_access", e.message, null)
        }
    }

    private fun hasAccess(uri: Uri) =
        contentResolver.persistedUriPermissions.any { it.uri == uri && it.isWritePermission }

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        io.execute {
            try {
                val value = work()
                mainThread.post { result.success(value) }
            } catch (e: SecurityException) {
                mainThread.post { result.error("no_access", e.message, null) }
            } catch (e: Exception) {
                mainThread.post { result.error("io", e.message, null) }
            }
        }
    }

    companion object {
        private const val PICK_FOLDER = 7311
    }
}

/// Dateien in einem Ordner, den der Nutzer über die Ordnerauswahl freigegeben hat.
private class VaultFolder(private val resolver: ContentResolver, private val tree: Uri) {
    private data class Entry(val id: String, val name: String, val isDir: Boolean)

    private val rootId = DocumentsContract.getTreeDocumentId(tree)

    fun displayName(): String =
        resolver.query(docUri(rootId), arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        } ?: tree.lastPathSegment ?: ""

    /// Ob der Ordner ein Obsidian-Vault ist (enthält ".obsidian"), und welche
    /// Unterordner Vaults sind, falls der Nutzer den Ordner über den Vaults gewählt hat.
    fun checkVault(): Map<String, Any> {
        val entries = children(rootId)
        if (entries.any { it.isDir && it.name == ".obsidian" }) return mapOf("isVault" to true, "vaults" to emptyList<String>())
        val vaults = entries
            .filter { it.isDir && !it.name.startsWith(".") }
            .take(50)
            .filter { dir -> children(dir.id).any { it.isDir && it.name == ".obsidian" } }
            .map { it.name }
            .sorted()
        return mapOf("isVault" to false, "vaults" to vaults)
    }

    fun readMarkdown(subdir: String): Map<String, String> {
        val dir = children(rootId).firstOrNull { it.isDir && it.name == subdir } ?: return emptyMap()
        return children(dir.id)
            .filter { !it.isDir && it.name.endsWith(".md") }
            .associate { entry ->
                entry.name to (resolver.openInputStream(docUri(entry.id))!!.use { it.readBytes() }.toString(Charsets.UTF_8))
            }
    }

    fun write(subdir: String, files: Map<String, String>) {
        if (files.isEmpty()) return
        val dirId = children(rootId).firstOrNull { it.isDir && it.name == subdir }?.id
            ?: DocumentsContract.getDocumentId(
                DocumentsContract.createDocument(resolver, docUri(rootId), Document.MIME_TYPE_DIR, subdir)
                    ?: throw IllegalStateException("Could not create $subdir")
            )
        val existing = children(dirId).filter { !it.isDir }.associateBy { it.name }
        for ((name, content) in files) {
            // octet-stream: Der Anbieter übernimmt den Namen samt ".md" unverändert.
            val uri = existing[name]?.let { docUri(it.id) }
                ?: DocumentsContract.createDocument(resolver, docUri(dirId), "application/octet-stream", name)
                ?: throw IllegalStateException("Could not create $name")
            val bytes = content.toByteArray(Charsets.UTF_8)
            // "wt" kürzt die Datei vorher; nur wenn ein Anbieter das nicht kann, "w".
            val stream = try {
                resolver.openOutputStream(uri, "wt")
            } catch (e: IllegalArgumentException) {
                resolver.openOutputStream(uri, "w")
            } ?: throw IllegalStateException("Could not open $name")
            stream.use { it.write(bytes) }
        }
    }

    private fun docUri(id: String) = DocumentsContract.buildDocumentUriUsingTree(tree, id)

    private fun children(parentId: String): List<Entry> {
        val uri = DocumentsContract.buildChildDocumentsUriUsingTree(tree, parentId)
        val columns = arrayOf(Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME, Document.COLUMN_MIME_TYPE)
        val list = mutableListOf<Entry>()
        resolver.query(uri, columns, null, null, null)?.use {
            while (it.moveToNext()) {
                list.add(Entry(it.getString(0), it.getString(1), it.getString(2) == Document.MIME_TYPE_DIR))
            }
        }
        return list
    }
}
