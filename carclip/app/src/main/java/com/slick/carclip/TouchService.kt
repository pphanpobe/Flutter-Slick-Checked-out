package com.slick.carclip

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.accessibilityservice.GestureDescription.StrokeDescription
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.graphics.Path
import android.graphics.PixelFormat
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import androidx.car.app.connection.CarConnection
import androidx.core.content.edit
import androidx.lifecycle.LiveData
import androidx.lifecycle.Observer
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow

/**
 * Repeats touches made on the car screen on the phone while it is mirrored. Android offers
 * this only to accessibility services, which the user turns on in Settings. It asks for no
 * events and no window content, so it cannot read the screen.
 *
 * Android keeps this service running, which also makes it the place to notice that the phone
 * was plugged into the car and offer to mirror.
 */
class TouchService : AccessibilityService() {
    private var stroke: StrokeDescription? = null
    private var lastX = 0
    private var lastY = 0
    private var lastTime = 0L
    private var screenHold: View? = null

    private var connection: LiveData<Int>? = null
    private var connected: Boolean? = null
    private val connectionObserver = Observer<Int>(::onCarConnection)

    override fun onServiceConnected() {
        _current.value = this
        connection = CarConnection(this).type.also { it.observeForever(connectionObserver) }
    }

    override fun onUnbind(intent: Intent?): Boolean {
        _current.value = null
        connection?.removeObserver(connectionObserver)
        connection = null
        return super.onUnbind(intent)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) = Unit

    override fun onInterrupt() = Unit

    /** The first report only says how things are now; asking is for the moment of plugging in. */
    fun onCarConnection(type: Int) {
        val now = type == CarConnection.CONNECTION_TYPE_PROJECTION
        if (now && connected == false && mirrorOnConnect(this)) {
            startActivity(MainActivity.startMirrorIntent(this))
        }
        connected = now
    }

    /**
     * Passes on one touch event, in phone pixels, as it happens. Each move continues the
     * stroke so far; whole pixels make every piece start exactly where the last one ended,
     * which Android requires.
     */
    fun touch(action: Int, x: Int, y: Int, time: Long) {
        val next = when (action) {
            MotionEvent.ACTION_DOWN -> StrokeDescription(line(x, y, x, y), 0, 1, true)
            MotionEvent.ACTION_MOVE -> {
                if (x == lastX && y == lastY) return
                stroke?.continueStroke(line(lastX, lastY, x, y), 0, maxOf(1, time - lastTime), true)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL ->
                stroke?.continueStroke(line(lastX, lastY, x, y), 0, maxOf(1, time - lastTime).coerceAtMost(20), false)
            else -> return
        } ?: return
        dispatchGesture(GestureDescription.Builder().addStroke(next).build(), null, null)
        stroke = next.takeIf { it.willContinue() }
        lastX = x
        lastY = y
        lastTime = time
    }

    private fun line(fromX: Int, fromY: Int, toX: Int, toY: Int) = Path().apply {
        moveTo(fromX.toFloat(), fromY.toFloat())
        if (fromX != toX || fromY != toY) lineTo(toX.toFloat(), toY.toFloat())
    }

    /** Keeps the phone awake and, for a wide car screen, in landscape so the picture fills it. */
    fun holdScreen(landscape: Boolean) {
        if (screenHold != null) return
        val params = WindowManager.LayoutParams(
            1,
            1,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
            PixelFormat.TRANSLUCENT,
        )
        if (landscape) params.screenOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
        screenHold = View(this).also { getSystemService(WindowManager::class.java).addView(it, params) }
    }

    fun releaseScreen() {
        screenHold?.let { getSystemService(WindowManager::class.java).removeView(it) }
        screenHold = null
    }

    companion object {
        /** The connected service, or null while the user has not turned it on. */
        private val _current = MutableStateFlow<TouchService?>(null)
        val current: StateFlow<TouchService?> = _current

        private const val KEY_MIRROR_ON_CONNECT = "mirror_on_connect"

        private fun settings(context: Context) =
            context.getSharedPreferences("settings", Context.MODE_PRIVATE)

        fun mirrorOnConnect(context: Context): Boolean =
            settings(context).getBoolean(KEY_MIRROR_ON_CONNECT, true)

        fun setMirrorOnConnect(context: Context, on: Boolean) =
            settings(context).edit { putBoolean(KEY_MIRROR_ON_CONNECT, on) }
    }
}
