package com.slick.carclip

import android.content.Intent
import android.os.SystemClock
import android.webkit.WebView
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.util.concurrent.ArrayBlockingQueue
import java.util.concurrent.TimeUnit
import org.junit.Assert.fail
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class CarActivityTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()

    /** Android Auto hides the car screen when the car moves; the clip must not keep playing. */
    @Test
    fun pausesPlaybackWhenHidden() {
        val activity = instrumentation.startActivitySync(
            Intent(instrumentation.targetContext, CarActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        val web = activity.findViewById<WebView>(R.id.web)
        instrumentation.runOnMainSync {
            web.loadDataWithBaseURL(YouTubeLinks.HOME, PLAYING_VIDEO, "text/html", "utf-8", null)
        }
        awaitPaused(web, false)

        instrumentation.uiAutomation.executeShellCommand("input keyevent KEYCODE_HOME").close()
        awaitPaused(web, true)

        instrumentation.runOnMainSync { activity.finish() }
    }

    private fun awaitPaused(web: WebView, expected: Boolean) {
        val deadline = SystemClock.uptimeMillis() + 20_000
        var last: String? = null
        while (SystemClock.uptimeMillis() < deadline) {
            val answer = ArrayBlockingQueue<String>(1)
            instrumentation.runOnMainSync {
                web.evaluateJavascript("document.getElementById('clip').paused") { answer.offer(it ?: "null") }
            }
            last = answer.poll(2, TimeUnit.SECONDS)
            if (last == expected.toString()) return
            Thread.sleep(250)
        }
        fail("Expected paused=$expected, last answer was $last")
    }

    private companion object {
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
