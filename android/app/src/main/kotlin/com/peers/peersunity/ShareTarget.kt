package com.peers.peersunity

import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import androidx.core.content.IntentCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.UUID

/** Takes what another app shares with Peers and hands it to Flutter. */
object ShareTarget {
    private const val CHANNEL = "com.peers.peersunity/share_target"
    private const val TAKEN = "peers_share_taken"
    private const val MAX_BYTES = 100L * 1024 * 1024

    private var channel: MethodChannel? = null
    private var pending: Map<String, String?>? = null

    fun attach(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                if (call.method == "take") {
                    result.success(pending)
                    pending = null
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    fun receive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_SEND || intent.getBooleanExtra(TAKEN, false)) return
        // Opening Peers again from the recent apps brings the old share back.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        intent.putExtra(TAKEN, true)

        val app = context.applicationContext
        val text = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim().orEmpty()
        val uri = IntentCompat.getParcelableExtra(intent, Intent.EXTRA_STREAM, Uri::class.java)
        val sharedType = intent.type
        Thread {
            val item = try {
                when {
                    uri != null -> {
                        val type = app.contentResolver.getType(uri) ?: sharedType.orEmpty()
                        mapOf("text" to text, "path" to copy(app, uri), "mime" to type)
                    }
                    text.isNotEmpty() -> mapOf("text" to text)
                    else -> null
                }
            } catch (e: Exception) {
                mapOf("error" to if (e is TooLargeException) "too_large" else "unreadable")
            }
            if (item != null) {
                Handler(Looper.getMainLooper()).post {
                    pending = item
                    channel?.invokeMethod("shared", null)
                }
            }
        }.start()
    }

    private class TooLargeException : IOException()

    /**
     * Copies the file, since the permission to read it ends with this screen. Only files another
     * app offers are taken, so nobody can trick Peers into sending one of its own.
     */
    private fun copy(context: Context, uri: Uri): String {
        if (uri.scheme != ContentResolver.SCHEME_CONTENT ||
            uri.authority.orEmpty().startsWith(context.packageName)) {
            throw SecurityException("Not a shared file")
        }
        val root = File(context.cacheDir, "shared")
        root.deleteRecursively()
        val folder = File(root, UUID.randomUUID().toString()).apply { mkdirs() }
        val target = File(folder, name(context, uri))
        val input = context.contentResolver.openInputStream(uri) ?: throw IOException("Empty")
        input.use { source ->
            target.outputStream().use { out ->
                val buffer = ByteArray(64 * 1024)
                var total = 0L
                while (true) {
                    val read = source.read(buffer)
                    if (read < 0) break
                    total += read
                    if (total > MAX_BYTES) {
                        target.delete()
                        throw TooLargeException()
                    }
                    out.write(buffer, 0, read)
                }
            }
        }
        return target.absolutePath
    }

    private fun name(context: Context, uri: Uri): String {
        val shown = context.contentResolver
            .query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
        val clean = shown.orEmpty().replace(Regex("[^\\p{L}\\p{N}._ -]"), "_").trim('.', ' ').takeLast(80)
        return clean.ifEmpty { "shared" }
    }
}
