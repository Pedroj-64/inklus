package com.inklus.inklus

import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import android.view.KeyEvent
import android.view.MotionEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// Recibe archivos (`.inklus`, PDF, Word…; desde Drive, Archivos, compartir): copia el
/// contenido a la caché y se lo da a Dart, que lo importa según su contenido. También
/// pasa la entrada del lápiz por [PenInput] antes de que la vea Flutter.
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pending: String? = null
    private var pen: PenInput? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        pen = PenInput(messenger)
        PdfPages(messenger)
        pending = copyIncoming(intent)
        channel = MethodChannel(messenger, "inklus/open").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "take") {
                    result.success(pending)
                    pending = null
                } else result.notImplemented()
            }
        }
    }

    override fun dispatchTouchEvent(event: MotionEvent): Boolean =
        normalized(event) { super.dispatchTouchEvent(it) }

    override fun dispatchGenericMotionEvent(event: MotionEvent): Boolean =
        normalized(event) { super.dispatchGenericMotionEvent(it) }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean =
        pen?.onKey(event) == true || super.dispatchKeyEvent(event)

    private inline fun normalized(event: MotionEvent, dispatch: (MotionEvent) -> Boolean): Boolean {
        val e = pen?.normalize(event) ?: event
        return dispatch(e).also { if (e !== event) e.recycle() }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val path = copyIncoming(intent) ?: return
        pending = null
        channel?.invokeMethod("file", path)
    }

    private fun copyIncoming(intent: Intent?): String? {
        val uri: Uri = when (intent?.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> @Suppress("DEPRECATION") intent.getParcelableExtra(Intent.EXTRA_STREAM)
            else -> null
        } ?: return null
        return try {
            val dir = File(cacheDir, "incoming").apply { deleteRecursively(); mkdirs() }
            val out = File(dir, displayName(uri))
            contentResolver.openInputStream(uri)?.use { i -> out.outputStream().use { i.copyTo(it) } }
                ?: return null
            out.path
        } catch (e: Exception) {
            null
        }
    }

    /// Nombre del archivo (será el título de la nota), sin nada que pueda salirse de la carpeta.
    private fun displayName(uri: Uri): String {
        val name = try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null }
        } catch (_: Exception) {
            null
        } ?: uri.lastPathSegment
        return name.orEmpty().replace(Regex("""[/\\:*?"<>|\x00-\x1F]"""), "_").trim('.', ' ').takeLast(120)
            .ifEmpty { "incoming.inklus" }
    }
}
