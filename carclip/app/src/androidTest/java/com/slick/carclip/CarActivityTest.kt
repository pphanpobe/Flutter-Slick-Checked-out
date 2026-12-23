package com.slick.carclip

import android.app.Activity
import android.app.ActivityOptions
import android.app.UiAutomation
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Point
import android.hardware.display.DisplayManager
import android.os.Handler
import android.os.HandlerThread
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import android.view.Display
import android.view.MotionEvent
import android.view.PixelCopy
import android.view.SurfaceView
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import androidx.car.app.connection.CarConnection
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.runner.lifecycle.ActivityLifecycleMonitorRegistry
import androidx.test.runner.lifecycle.Stage
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.math.abs
import kotlin.math.min
import org.junit.After
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class CarActivityTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context: Context = instrumentation.targetContext
    private val displays = context.getSystemService(DisplayManager::class.java)

    // By default UiAutomation switches off every accessibility service, ours included.
    private val automation =
        instrumentation.getUiAutomation(UiAutomation.FLAG_DONT_SUPPRESS_ACCESSIBILITY_SERVICES)

    @After
    fun unplug() {
        MirrorService.stop(context)
        shell("settings delete global overlay_display_devices")
        // CarActivity is a single instance, so one left open would swallow the next launch.
        await("closed activities") {
            onMain { openActivities().onEach { it.finish() }.isEmpty() }
        }
    }

    /** Android Auto hides the car screen when the car moves; the clip must not keep playing. */
    @Test
    fun pausesPlaybackWhenHidden() {
        val activity = instrumentation.startActivitySync(launch(CarActivity::class.java))
        val web = activity.findViewById<WebView>(R.id.web)
        onMain { web.loadDataWithBaseURL(YouTubeLinks.HOME, PLAYING_VIDEO, "text/html", "utf-8", null) }
        await("playing clip") { isPaused(web) == "false" }

        shell("input keyevent KEYCODE_HOME")
        await("paused clip") { isPaused(web) == "true" }
    }

    @Test
    fun mirrorsThePhoneAndPassesTouchesBack() {
        // Stands in for the user turning on the touch service and accepting screen capture.
        enableTouchService()
        shell("appops set ${context.packageName} PROJECT_MEDIA allow")

        val main = instrumentation.startActivitySync(launch(MainActivity::class.java))
        onMain { main.findViewById<View>(R.id.mirror_toggle).performClick() }
        await("mirror service") { MirrorService.current.value != null }

        shell("settings put global overlay_display_devices 1280x720/160")
        await("car display") { carDisplay() != null }
        val options = ActivityOptions.makeBasic().setLaunchDisplayId(carDisplay()!!.displayId)
        val car = instrumentation.startActivitySync(launch(CarActivity::class.java), options.toBundle())
        val mirror = car.findViewById<SurfaceView>(R.id.mirror)
        await("phone in landscape") { phoneSize().let { it.x > it.y } }

        // Mirroring opens YouTube and turns the phone, which recreates MainActivity, so keep
        // covering the phone with a known picture until that picture shows up on the car.
        // The points are low on the screen, clear of the window that draws the car display.
        lateinit var probe: Probe
        await("mirrored picture") {
            onMain {
                val activity = resumedMainActivity()
                if (activity == null) context.startActivity(launch(MainActivity::class.java))
                else probe = activity.findViewById(PROBE_ID) ?: Probe(activity).also {
                    activity.addContentView(it, ViewGroup.LayoutParams(MATCH, MATCH))
                }
            }
            val left = pixel(mirror, 0.4f, 0.85f)
            val right = pixel(mirror, 0.9f, 0.85f)
            Color.red(left) > 180 && Color.blue(left) < 80 && Color.blue(right) > 180 && Color.red(right) < 80
        }

        drag(mirror, from = 0.5f to 0.6f, to = 0.8f to 0.8f)
        await("touches on the phone") { probe.touches.lastOrNull()?.action == MotionEvent.ACTION_UP }
        val touches = probe.touches.toList()
        assertTrue("$touches", touches.first().let { it.action == MotionEvent.ACTION_DOWN && it.isAt(0.5f, 0.6f) })
        assertTrue("$touches", touches.any { it.action == MotionEvent.ACTION_MOVE && it.isAt(0.65f, 0.7f, slack = 60) })
        assertTrue("$touches", touches.last().isAt(0.8f, 0.8f))

        onMain { car.finish() }
        await("phone back in portrait") { phoneSize().let { it.x < it.y } }
    }

    @Test
    fun startsMirroringWhenPluggedIn() {
        enableTouchService()
        shell("appops set ${context.packageName} PROJECT_MEDIA allow")

        onMain {
            val service = TouchService.current.value!!
            service.onCarConnection(CarConnection.CONNECTION_TYPE_NOT_CONNECTED)
            service.onCarConnection(CarConnection.CONNECTION_TYPE_PROJECTION)
        }
        await("mirror service") { MirrorService.current.value != null }
    }

    /**
     * Starting a test force-stops the app, and Android then turns its accessibility services
     * off, possibly just after this turned them on. So try again until the service connects.
     */
    private fun enableTouchService() {
        val service = "${context.packageName}/${TouchService::class.java.name}"
        var nextTry = 0L
        await("touch service") {
            if (TouchService.current.value == null && SystemClock.uptimeMillis() >= nextTry) {
                shell("settings delete secure enabled_accessibility_services")
                shell("settings put secure enabled_accessibility_services $service")
                shell("settings put secure accessibility_enabled 1")
                nextTry = SystemClock.uptimeMillis() + 6_000
            }
            TouchService.current.value != null
        }
    }

    private data class Touch(val action: Int, val x: Float, val y: Float)

    private fun Touch.isAt(fractionX: Float, fractionY: Float, slack: Int = 4): Boolean {
        val size = phoneSize()
        return abs(x - size.x * fractionX) <= slack && abs(y - size.y * fractionY) <= slack
    }

    /** Red on the left, blue on the right, and a record of the touches it receives. */
    private class Probe(context: Context) : View(context) {
        val touches = CopyOnWriteArrayList<Touch>()

        init {
            id = PROBE_ID
        }

        override fun onDraw(canvas: Canvas) {
            canvas.drawColor(Color.RED)
            canvas.clipRect(width / 2, 0, width, height)
            canvas.drawColor(Color.BLUE)
        }

        override fun onTouchEvent(event: MotionEvent): Boolean {
            touches += Touch(event.action, event.rawX, event.rawY)
            return true
        }
    }

    private fun launch(activity: Class<out Activity>) =
        Intent(context, activity).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

    private fun openActivities() = Stage.entries.filter { it != Stage.DESTROYED }
        .flatMap { ActivityLifecycleMonitorRegistry.getInstance().getActivitiesInStage(it) }

    private fun resumedMainActivity() = ActivityLifecycleMonitorRegistry.getInstance()
        .getActivitiesInStage(Stage.RESUMED).filterIsInstance<MainActivity>().firstOrNull()

    private fun carDisplay() = displays.displays.find { it.name.startsWith("Overlay") }

    private fun phoneSize() = Point().also {
        @Suppress("DEPRECATION")
        displays.getDisplay(Display.DEFAULT_DISPLAY).getRealSize(it)
    }

    /** Position in [mirror] of a point given as a fraction of the phone screen. */
    private fun place(mirror: View, fractionX: Float, fractionY: Float): Pair<Float, Float> {
        val phone = phoneSize()
        val scale = min(mirror.width / phone.x.toFloat(), mirror.height / phone.y.toFloat())
        return Pair(
            mirror.width / 2f + (fractionX - 0.5f) * phone.x * scale,
            mirror.height / 2f + (fractionY - 0.5f) * phone.y * scale,
        )
    }

    private fun drag(mirror: View, from: Pair<Float, Float>, to: Pair<Float, Float>) {
        val start = SystemClock.uptimeMillis()
        fun send(action: Int, progress: Float) {
            val (x, y) = place(
                mirror,
                from.first + (to.first - from.first) * progress,
                from.second + (to.second - from.second) * progress,
            )
            onMain { mirror.dispatchTouchEvent(MotionEvent.obtain(start, SystemClock.uptimeMillis(), action, x, y, 0)) }
            Thread.sleep(16)
        }
        send(MotionEvent.ACTION_DOWN, 0f)
        for (step in 1..20) send(MotionEvent.ACTION_MOVE, step / 20f)
        send(MotionEvent.ACTION_UP, 1f)
    }

    private fun pixel(mirror: SurfaceView, fractionX: Float, fractionY: Float): Int {
        if (mirror.width == 0 || !mirror.holder.surface.isValid) return Color.TRANSPARENT
        val bitmap = Bitmap.createBitmap(mirror.width, mirror.height, Bitmap.Config.ARGB_8888)
        val thread = HandlerThread("pixels").apply { start() }
        val done = CountDownLatch(1)
        PixelCopy.request(mirror, bitmap, { done.countDown() }, Handler(thread.looper))
        done.await(2, TimeUnit.SECONDS)
        thread.quitSafely()
        val (x, y) = place(mirror, fractionX, fractionY)
        return bitmap.getPixel(x.toInt(), y.toInt())
    }

    private fun isPaused(web: WebView): String? {
        var answer: String? = null
        val done = CountDownLatch(1)
        onMain {
            web.evaluateJavascript("document.getElementById('clip').paused") {
                answer = it
                done.countDown()
            }
        }
        done.await(2, TimeUnit.SECONDS)
        return answer
    }

    private fun shell(command: String) {
        ParcelFileDescriptor.AutoCloseInputStream(automation.executeShellCommand(command)).use { it.readBytes() }
    }

    private fun <T> onMain(block: () -> T): T {
        var result: Result<T>? = null
        instrumentation.runOnMainSync { result = runCatching(block) }
        return result!!.getOrThrow()
    }

    private fun await(what: String, condition: () -> Boolean) {
        val deadline = SystemClock.uptimeMillis() + 30_000
        while (!condition()) {
            if (SystemClock.uptimeMillis() > deadline) throw AssertionError("Timed out waiting for: $what")
            Thread.sleep(250)
        }
    }

    private companion object {
        const val MATCH = ViewGroup.LayoutParams.MATCH_PARENT
        const val PROBE_ID = 1

        /** A generated video, so the test does not depend on YouTube being reachable. */
        const val PLAYING_VIDEO = """
            <canvas id="source"></canvas>
            <video id="clip"></video>
            <script>
                const source = document.getElementById('source');
                source.getContext('2d').fillRect(0, 0, 10, 10);
                const clip = document.getElementById('clip');
                clip.srcObject = source.captureStream(10);
                clip.play();
            </script>
        """
    }
}
