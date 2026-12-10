package com.inklus.inklus

import android.os.Build
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/// Unifica lo que manda cada marca de lápiz antes de que llegue a Flutter.
///
/// - El motor de Flutter solo mira BUTTON_STYLUS_* y descarta BUTTON_SECONDARY /
///   BUTTON_TERTIARY, que es como muchas tabletas informan el botón lateral.
/// - Los S Pen antiguos cambian la acción (211–214) con el botón pulsado y Flutter
///   ignora esos eventos: el trazo entero se perdía.
/// - Los lápices Bluetooth (y el doble toque de Huawei) mandan teclas, no botones.
class PenInput(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "inklus/pen")
    private var active = false
    private var capture = false
    private var learned: Set<String> = emptySet()
    private var reportedDevice: Int? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "configure") {
                active = call.argument<Boolean>("active") == true
                capture = call.argument<Boolean>("capture") == true
                learned = call.argument<List<String>>("learned").orEmpty().toSet()
                reportedDevice = null // quien se conecta ahora necesita saber qué lápiz es
                result.success(null)
            } else result.notImplemented()
        }
    }

    /// true si la tecla era del lápiz y ya se atendió.
    fun onKey(event: KeyEvent): Boolean {
        if (!active || event.keyCode in SYSTEM_KEYS) return false
        val device = event.device
        val name = device?.name.orEmpty()
        val fromPen = event.keyCode in STYLUS_KEYS || "${event.keyCode}|$name" in learned ||
            (device != null && isPen(device))
        if (!fromPen && !capture) return false
        if (device != null && isPen(device)) report(device)
        if (event.repeatCount == 0 && event.action != KeyEvent.ACTION_MULTIPLE) {
            channel.invokeMethod(
                "key",
                mapOf("code" to event.keyCode, "down" to (event.action == KeyEvent.ACTION_DOWN), "device" to name),
            )
        }
        return true
    }

    /// El mismo evento, o una copia con los botones y la acción que Flutter entiende.
    fun normalize(e: MotionEvent): MotionEvent {
        val stylus = (0 until e.pointerCount).any {
            e.getToolType(it) == MotionEvent.TOOL_TYPE_STYLUS || e.getToolType(it) == MotionEvent.TOOL_TYPE_ERASER
        }
        if (!stylus) return e
        if (active) e.device?.let(::report)

        var buttons = e.buttonState
        if (buttons and MotionEvent.BUTTON_SECONDARY != 0) buttons = buttons or MotionEvent.BUTTON_STYLUS_PRIMARY
        if (buttons and MotionEvent.BUTTON_TERTIARY != 0) buttons = buttons or MotionEvent.BUTTON_STYLUS_SECONDARY
        val action = when (e.action) {
            SPEN_DOWN -> MotionEvent.ACTION_DOWN
            SPEN_UP -> MotionEvent.ACTION_UP
            SPEN_MOVE -> MotionEvent.ACTION_MOVE
            SPEN_CANCEL -> MotionEvent.ACTION_CANCEL
            else -> e.action
        }
        if (action != e.action) buttons = buttons or MotionEvent.BUTTON_STYLUS_PRIMARY
        if (action == e.action && buttons == e.buttonState) return e

        val n = e.pointerCount
        val props = Array(n) { i -> MotionEvent.PointerProperties().also { e.getPointerProperties(i, it) } }
        fun coords(h: Int) = Array(n) { i ->
            MotionEvent.PointerCoords().also {
                if (h < e.historySize) e.getHistoricalPointerCoords(i, h, it) else e.getPointerCoords(i, it)
            }
        }
        fun time(h: Int) = if (h < e.historySize) e.getHistoricalEventTime(h) else e.eventTime
        val out = MotionEvent.obtain(
            e.downTime, time(0), action, n, props, coords(0), e.metaState, buttons,
            e.xPrecision, e.yPrecision, e.deviceId, e.edgeFlags, e.source, e.flags,
        )
        // Las muestras intermedias son las que dan suavidad al trazo: se conservan.
        for (h in 1..e.historySize) out.addBatch(time(h), coords(h), e.metaState)
        return out
    }

    private fun report(device: InputDevice) {
        if (reportedDevice == device.id) return
        reportedDevice = device.id
        channel.invokeMethod(
            "device",
            mapOf(
                "name" to device.name,
                "vendor" to device.vendorId,
                "product" to device.productId,
                "maker" to Build.MANUFACTURER,
                "model" to Build.MODEL,
            ),
        )
    }

    private fun isPen(device: InputDevice): Boolean =
        !device.isVirtual &&
            // El M-Pencil se presenta como ratón y teclado: manda el nombre.
            (PEN_NAME.containsMatchIn(device.name) ||
                (device.supportsSource(InputDevice.SOURCE_STYLUS) &&
                    device.keyboardType != InputDevice.KEYBOARD_TYPE_ALPHABETIC))

    private companion object {
        const val SPEN_DOWN = 211
        const val SPEN_UP = 212
        const val SPEN_MOVE = 213
        const val SPEN_CANCEL = 214

        /// KEYCODE_STYLUS_BUTTON_PRIMARY…TAIL (el número vale en cualquier versión).
        /// Android 15 se las queda (comprobado): ahí el botón solo llega en buttonState.
        val STYLUS_KEYS = 308..311
        val PEN_NAME = Regex("""\b(pen|stylo)\b|pencil|stylus""", RegexOption.IGNORE_CASE)
        val SYSTEM_KEYS = setOf(
            KeyEvent.KEYCODE_BACK, KeyEvent.KEYCODE_HOME, KeyEvent.KEYCODE_APP_SWITCH, KeyEvent.KEYCODE_POWER,
            KeyEvent.KEYCODE_SLEEP, KeyEvent.KEYCODE_WAKEUP, KeyEvent.KEYCODE_MENU,
            KeyEvent.KEYCODE_VOLUME_UP, KeyEvent.KEYCODE_VOLUME_DOWN, KeyEvent.KEYCODE_VOLUME_MUTE,
            KeyEvent.KEYCODE_BRIGHTNESS_UP, KeyEvent.KEYCODE_BRIGHTNESS_DOWN,
        )
    }
}
