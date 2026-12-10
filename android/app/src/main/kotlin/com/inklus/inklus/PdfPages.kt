package com.inklus.inklus

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.roundToInt

/// Páginas de un PDF a PNG, **de una en una** y directas a disco.
///
/// `printing` rasteriza todo el documento sin esperar a nadie: cada página (9–20 MB
/// en crudo) se acumulaba en memoria y un libro cerraba la app.
class PdfPages(messenger: BinaryMessenger) {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var renderer: PdfRenderer? = null

    init {
        MethodChannel(messenger, "inklus/pdf").setMethodCallHandler { call, result ->
            val task: (() -> Any?)? = when (call.method) {
                "open" -> { { open(call.argument<String>("path")!!) } }
                "page" -> {
                    { page(call.argument<Int>("index")!!, call.argument<Int>("maxSide")!!, call.argument<String>("out")!!) }
                }
                // null y no Unit: el canal no sabe enviar Unit y cerraba la app.
                "close" -> { { close(); null } }
                else -> null
            }
            if (task == null) {
                result.notImplemented()
            } else {
                worker.execute {
                    // Throwable: una página enorme puede dar OutOfMemoryError.
                    val done = runCatching(task)
                    main.post {
                        done.fold(result::success) {
                            result.error(if (it is SecurityException) "locked" else "failed", it.message, null)
                        }
                    }
                }
            }
        }
    }

    private fun open(path: String): Int {
        close()
        val fd = ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY)
        try {
            return PdfRenderer(fd).also { renderer = it }.pageCount
        } catch (e: Throwable) {
            fd.close()
            throw e
        }
    }

    /// Dibuja la página [index] con su lado mayor a [maxSide] px. Devuelve [ancho, alto].
    private fun page(index: Int, maxSide: Int, out: String): List<Int> =
        renderer!!.openPage(index).use { p ->
            val scale = maxSide.toFloat() / max(p.width, p.height).coerceAtLeast(1)
            val w = (p.width * scale).roundToInt().coerceAtLeast(1)
            val h = (p.height * scale).roundToInt().coerceAtLeast(1)
            val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            try {
                bitmap.eraseColor(Color.WHITE)
                p.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                File(out).outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
            } finally {
                bitmap.recycle()
            }
            listOf(w, h)
        }

    private fun close() {
        renderer?.close()
        renderer = null
    }
}
