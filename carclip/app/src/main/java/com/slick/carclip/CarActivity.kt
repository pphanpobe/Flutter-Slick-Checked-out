package com.slick.carclip

import android.annotation.SuppressLint
import android.content.res.Configuration
import android.graphics.Bitmap
import android.os.Bundle
import android.view.Display
import android.view.View
import android.webkit.RenderProcessGoneDetail
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.addCallback
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.core.view.isVisible
import androidx.core.view.updatePadding
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import com.slick.carclip.databinding.ActivityCarBinding
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.launch

/**
 * The car screen. Android Auto starts this activity on the head unit's display and stops it
 * when the car is driven; [onStop] then pauses playback so no video or sound carries on.
 */
class CarActivity : AppCompatActivity() {
    private lateinit var binding: ActivityCarBinding
    private var fullscreenCallback: WebChromeClient.CustomViewCallback? = null
    private var onCarDisplay = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        onCarDisplay = isOnCarDisplay()
        WindowCompat.setDecorFitsSystemWindows(window, false)
        binding = ActivityCarBinding.inflate(layoutInflater)
        setContentView(binding.root)
        ViewCompat.setOnApplyWindowInsetsListener(binding.browser) { view, insets ->
            val bars = insets.getInsets(
                WindowInsetsCompat.Type.systemBars() or
                    WindowInsetsCompat.Type.displayCutout() or
                    WindowInsetsCompat.Type.ime(),
            )
            view.updatePadding(bars.left, bars.top, bars.right, bars.bottom)
            WindowInsetsCompat.CONSUMED
        }

        setUpWebView()
        setUpControls()

        if (ClipStore.pendingUrl.value == null) {
            binding.web.loadUrl(savedInstanceState?.getString(STATE_URL) ?: YouTubeLinks.HOME)
        }

        lifecycleScope.launch {
            repeatOnLifecycle(Lifecycle.State.STARTED) {
                ClipStore.pendingUrl.filterNotNull().collect { url ->
                    open(url)
                    ClipStore.consumePending()
                }
            }
        }
    }

    /** Unplugging removes the car display, and Android moves this activity onto the phone. */
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        val wasOnCarDisplay = onCarDisplay
        onCarDisplay = isOnCarDisplay()
        if (wasOnCarDisplay && !onCarDisplay) finish()
    }

    override fun onStart() {
        super.onStart()
        binding.web.onResume()
        ClipStore.carScreenOpen.value = true
    }

    override fun onStop() {
        ClipStore.carScreenOpen.value = false
        binding.web.evaluateJavascript("document.querySelectorAll('video').forEach(v => v.pause())", null)
        binding.web.onPause()
        super.onStop()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(STATE_URL, binding.web.url)
    }

    override fun onDestroy() {
        binding.webContainer.removeView(binding.web)
        binding.web.destroy()
        super.onDestroy()
    }

    private fun isOnCarDisplay() =
        ContextCompat.getDisplayOrDefault(this).displayId != Display.DEFAULT_DISPLAY

    private fun open(url: String) {
        exitFullscreen()
        binding.clipsPanel.isVisible = false
        binding.web.loadUrl(url)
    }

    private fun setUpControls() {
        binding.back.setOnClickListener { onBackPressedDispatcher.onBackPressed() }
        binding.home.setOnClickListener { open(YouTubeLinks.HOME) }
        binding.reload.setOnClickListener { binding.web.reload() }
        binding.retry.setOnClickListener { binding.web.reload() }
        binding.clipsToggle.setOnClickListener { binding.clipsPanel.isVisible = !binding.clipsPanel.isVisible }

        val adapter = ClipAdapter(onOpen = { open(it.url) })
        binding.clips.adapter = adapter
        lifecycleScope.launch {
            repeatOnLifecycle(Lifecycle.State.STARTED) {
                ClipStore.clips.collect { clips ->
                    adapter.submitList(clips)
                    binding.clipsEmpty.isVisible = clips.isEmpty()
                }
            }
        }

        onBackPressedDispatcher.addCallback(this) {
            when {
                fullscreenCallback != null -> exitFullscreen()
                binding.clipsPanel.isVisible -> binding.clipsPanel.isVisible = false
                binding.web.canGoBack() -> binding.web.goBack()
                else -> finish()
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun setUpWebView() {
        binding.web.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            // Lets a clip sent from the phone start without another tap in the car.
            mediaPlaybackRequiresUserGesture = false
        }
        binding.web.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean =
                request.isForMainFrame &&
                    !(request.url.scheme == "https" && YouTubeLinks.isAllowedHost(request.url.host))

            override fun onPageStarted(view: WebView, url: String?, favicon: Bitmap?) {
                binding.errorPanel.isVisible = false
            }

            override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) {
                if (request.isForMainFrame) binding.errorPanel.isVisible = true
            }

            override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
                recreate()
                return true
            }
        }
        binding.web.webChromeClient = object : WebChromeClient() {
            override fun onProgressChanged(view: WebView, newProgress: Int) {
                binding.progress.isVisible = newProgress < 100
                binding.progress.progress = newProgress
            }

            override fun onShowCustomView(view: View, callback: CustomViewCallback) {
                if (fullscreenCallback != null) {
                    callback.onCustomViewHidden()
                    return
                }
                fullscreenCallback = callback
                binding.fullscreen.addView(view)
                setFullscreen(true)
            }

            override fun onHideCustomView() {
                fullscreenCallback = null
                binding.fullscreen.removeAllViews()
                setFullscreen(false)
            }
        }
    }

    /** Asks the page to leave fullscreen; the page answers through onHideCustomView. */
    private fun exitFullscreen() {
        fullscreenCallback?.onCustomViewHidden()
    }

    private fun setFullscreen(on: Boolean) {
        binding.fullscreen.isVisible = on
        binding.browser.isVisible = !on
        WindowCompat.getInsetsController(window, binding.root).run {
            systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            if (on) hide(WindowInsetsCompat.Type.systemBars()) else show(WindowInsetsCompat.Type.systemBars())
        }
    }

    private companion object {
        const val STATE_URL = "url"
    }
}
