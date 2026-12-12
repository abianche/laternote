package com.althenos.laternote

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.system.ErrnoException
import android.system.OsConstants
import io.flutter.embedding.engine.FlutterEngine
import java.io.ByteArrayOutputStream
import java.io.FileNotFoundException
import java.io.IOException
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext

/**
 * The backup folder: picked with the system folder picker (any document
 * provider), kept with a persistable URI permission so access survives
 * restarts and reboots, and written through `DocumentsContract`.
 */
class BackupFolder(private val activity: Activity) : BackupFolderHostApi {
    private var pending: Continuation<Uri?>? = null

    private val resolver get() = activity.contentResolver

    fun attach(engine: FlutterEngine) {
        BackupFolderHostApi.setUp(engine.dartExecutor.binaryMessenger, this)
    }

    /** Takes the picker's result; returns whether it was ours. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_PICK) return false
        val continuation = pending ?: return true
        pending = null
        continuation.resume(data?.data.takeIf { resultCode == Activity.RESULT_OK })
        return true
    }

    override suspend fun pickFolder(): PickedFolder? {
        if (pending != null) throw BackupFolderError("write_failed", "picker already open", null)
        val tree = suspendCancellableCoroutine<Uri?> { continuation ->
            pending = continuation
            continuation.invokeOnCancellation { pending = null }
            activity.startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), REQUEST_PICK)
        } ?: return null
        return withContext(Dispatchers.IO) {
            guarded {
                resolver.takePersistableUriPermission(
                    tree,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                )
                try {
                    probe(tree)
                } catch (e: Exception) {
                    release(tree)
                    throw e
                }
                PickedFolder(tree.toString(), displayName(tree))
            }
        }
    }

    override fun releaseFolder(access: String) {
        guarded { release(Uri.parse(access)) }
    }

    override fun readFile(access: String, name: String, maxBytes: Long): ByteArray? = guarded {
        val tree = folder(access)
        // A replace that never finished leaves the latest copy set aside.
        val file = find(tree, name) ?: find(tree, aside(name)) ?: return null
        val stream = resolver.openInputStream(file)
            ?: throw BackupFolderError("write_failed", null, null)
        stream.use { input ->
            val out = ByteArrayOutputStream()
            val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                if (out.size() + count > maxBytes) throw BackupFolderError("too_large", null, null)
                out.write(buffer, 0, count)
            }
            out.toByteArray()
        }
    }

    override fun writeFile(access: String, name: String, bytes: ByteArray): String? = guarded {
        val tree = folder(access)
        val file = find(tree, name) ?: create(tree, name)
        val stream = resolver.openOutputStream(file, "wt")
            ?: throw BackupFolderError("write_failed", null, null)
        stream.use { it.write(bytes) }
        null
    }

    override fun replaceFile(access: String, from: String, to: String) = guarded {
        val tree = folder(access)
        val aside = aside(to)
        // A copy set aside by a replace that never finished is the latest
        // complete one: put it back before anything else.
        if (find(tree, to) == null) find(tree, aside)?.let { rename(it, to) }
        val source = find(tree, from) ?: throw BackupFolderError("write_failed", "$from is gone", null)
        find(tree, aside)?.let { DocumentsContract.deleteDocument(resolver, it) }
        // Providers add a suffix instead of replacing, so the old file is
        // renamed aside first, and back if the new one can't take its name.
        val old = find(tree, to)?.let { rename(it, aside) }
        try {
            rename(source, to)
        } catch (e: Exception) {
            old?.let { runCatching { rename(it, to) } }
            throw e
        }
        old?.let { runCatching { DocumentsContract.deleteDocument(resolver, it) } }
        Unit
    }

    override fun deleteFile(access: String, name: String) = guarded {
        val tree = folder(access)
        find(tree, name)?.let { DocumentsContract.deleteDocument(resolver, it) }
        Unit
    }

    /** The name [name] is kept under while a new file takes its place. */
    private fun aside(name: String): String = "$name.old"

    private fun rename(file: Uri, name: String): Uri =
        DocumentsContract.renameDocument(resolver, file, name)
            ?: throw BackupFolderError("unsupported_folder", null, null)

    /** Creates, renames and deletes a file, so a folder that can't hold backups is refused now. */
    private fun probe(tree: Uri) {
        val file = create(tree, PROBE)
        try {
            val renamed = DocumentsContract.renameDocument(resolver, file, "$PROBE-renamed")
                ?: throw BackupFolderError("unsupported_folder", null, null)
            DocumentsContract.deleteDocument(resolver, renamed)
        } catch (e: Exception) {
            runCatching { DocumentsContract.deleteDocument(resolver, file) }
            throw e
        }
    }

    private fun release(tree: Uri) {
        val kept = resolver.persistedUriPermissions.any { it.uri == tree }
        if (kept) {
            resolver.releasePersistableUriPermission(
                tree,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
        }
    }

    /** The tree URI behind [access], if the app may still write there. */
    private fun folder(access: String): Uri {
        val tree = Uri.parse(access)
        val allowed = resolver.persistedUriPermissions.any { it.uri == tree && it.isWritePermission }
        if (!allowed) throw BackupFolderError("permission_lost", null, null)
        return tree
    }

    private fun folderDocument(tree: Uri): Uri =
        DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))

    private fun displayName(tree: Uri): String =
        resolver.query(folderDocument(tree), arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
            ?: throw BackupFolderError("folder_missing", null, null)

    private fun create(tree: Uri, name: String): Uri =
        // A binary type, so providers don't add an extension to the name.
        DocumentsContract.createDocument(resolver, folderDocument(tree), "application/octet-stream", name)
            ?: throw BackupFolderError("unsupported_folder", null, null)

    private fun find(tree: Uri, name: String): Uri? {
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(
            tree,
            DocumentsContract.getTreeDocumentId(tree),
        )
        val cursor = resolver.query(
            children,
            arrayOf(Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME),
            null,
            null,
            null,
        ) ?: throw BackupFolderError("folder_missing", null, null)
        cursor.use {
            while (it.moveToNext()) {
                if (it.getString(1) == name) {
                    return DocumentsContract.buildDocumentUriUsingTree(tree, it.getString(0))
                }
            }
        }
        return null
    }

    /** Runs [action], turning storage failures into the contract's codes. */
    private inline fun <T> guarded(action: () -> T): T {
        try {
            return action()
        } catch (e: BackupFolderError) {
            throw e
        } catch (e: SecurityException) {
            throw BackupFolderError("permission_lost", e.message, null)
        } catch (e: FileNotFoundException) {
            throw BackupFolderError("folder_missing", e.message, null)
        } catch (e: IllegalArgumentException) {
            // DocumentsContract's answer for a document that no longer exists.
            throw BackupFolderError("folder_missing", e.message, null)
        } catch (e: UnsupportedOperationException) {
            throw BackupFolderError("unsupported_folder", e.message, null)
        } catch (e: IOException) {
            val code = if (isNoSpace(e)) "no_space" else "write_failed"
            throw BackupFolderError(code, e.message, null)
        } catch (e: Exception) {
            throw BackupFolderError("write_failed", e.message, null)
        }
    }

    private fun isNoSpace(e: Throwable): Boolean {
        var cause: Throwable? = e
        while (cause != null) {
            if (cause is ErrnoException && cause.errno == OsConstants.ENOSPC) return true
            if (cause.message?.contains("ENOSPC") == true) return true
            cause = cause.cause
        }
        return false
    }

    private companion object {
        const val REQUEST_PICK = 0x1a7e
        const val PROBE = ".laternote-probe"
    }
}
