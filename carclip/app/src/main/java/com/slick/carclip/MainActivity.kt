package com.slick.carclip

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.media.projection.MediaProjectionConfig
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.inputmethod.EditorInfo
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts.StartActivityForResult
import androidx.appcompat.app.AppCompatActivity
import androidx.car.app.connection.CarConnection
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import androidx.core.view.updatePadding
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import com.google.android.material.snackbar.Snackbar
import com.slick.carclip.databinding.ActivityMainBinding
import kotlinx.coroutines.launch

/** Phone UI: connection status, mirroring, sending clips or searches, and the setup steps. */
class MainActivity : AppCompatActivity() {
    private lateinit var binding: ActivityMainBinding
    private var mirrorRequested = false

    private val screenCapture = registerForActivityResult(StartActivityForResult()) { result ->
        val consent = result.data
        if (result.resultCode == RESULT_OK && consent != null) {
            MirrorService.start(this, consent)
            openYouTube()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        binding = ActivityMainBinding.inflate(layoutInflater)
        setContentView(binding.root)
        ViewCompat.setOnApplyWindowInsetsListener(binding.root) { view, insets ->
            val bars = insets.getInsets(
                WindowInsetsCompat.Type.systemBars() or
                    WindowInsetsCompat.Type.displayCutout() or
                    WindowInsetsCompat.Type.ime(),
            )
            view.updatePadding(bars.left, bars.top, bars.right, bars.bottom)
            WindowInsetsCompat.CONSUMED
        }

        binding.mirrorToggle.setOnClickListener {
            if (MirrorService.current.value == null) startMirror() else MirrorService.stop(this)
        }
        binding.mirrorOnConnect.isChecked = TouchService.mirrorOnConnect(this)
        binding.mirrorOnConnect.setOnCheckedChangeListener { _, on -> TouchService.setMirrorOnConnect(this, on) }
        binding.touchEnable.setOnClickListener { startFirst(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)) }
        binding.send.setOnClickListener { sendInput() }
        binding.input.setOnEditorActionListener { _, action, _ ->
            if (action == EditorInfo.IME_ACTION_SEARCH) sendInput()
            action == EditorInfo.IME_ACTION_SEARCH
        }
        binding.openYoutube.setOnClickListener { openYouTube() }
        binding.openAutoSettings.setOnClickListener { openAndroidAutoSettings() }
        binding.preview.setOnClickListener { startActivity(Intent(this, CarActivity::class.java)) }

        val adapter = ClipAdapter(
            onOpen = { clip ->
                confirmSent()
                ClipStore.openOnCar(clip.url)
            },
            onRemove = ClipStore::remove,
        )
        binding.clips.adapter = adapter
        lifecycleScope.launch {
            repeatOnLifecycle(Lifecycle.State.STARTED) {
                launch {
                    ClipStore.clips.collect { clips ->
                        adapter.submitList(clips)
                        binding.clipsEmpty.isVisible = clips.isEmpty()
                    }
                }
                launch {
                    MirrorService.current.collect { mirror ->
                        binding.mirrorToggle.setText(
                            if (mirror == null) R.string.action_mirror_start else R.string.action_mirror_stop,
                        )
                    }
                }
                launch {
                    TouchService.current.collect { touch ->
                        binding.touchSetup.isVisible = touch == null
                        binding.mirrorOnConnect.isVisible = touch != null
                    }
                }
            }
        }

        showStatus(CarConnection.CONNECTION_TYPE_NOT_CONNECTED)
        CarConnection(this).type.observe(this, ::showStatus)

        if (savedInstanceState == null) mirrorRequested = intent.getBooleanExtra(EXTRA_START_MIRROR, false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        mirrorRequested = intent.getBooleanExtra(EXTRA_START_MIRROR, false)
    }

    /** A request that arrives on a locked phone waits here until the phone is unlocked. */
    override fun onResume() {
        super.onResume()
        if (mirrorRequested) {
            mirrorRequested = false
            startMirror()
        }
    }

    /** Shows Android's own consent dialog; nothing is captured until the user accepts it. */
    private fun startMirror() {
        if (MirrorService.current.value != null) {
            openYouTube()
            return
        }
        val manager = getSystemService(MediaProjectionManager::class.java)
        screenCapture.launch(
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                manager.createScreenCaptureIntent(MediaProjectionConfig.createConfigForDefaultDisplay())
            } else {
                manager.createScreenCaptureIntent()
            },
        )
    }

    private fun showStatus(connection: Int) {
        val connected = connection == CarConnection.CONNECTION_TYPE_PROJECTION
        when {
            Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM -> {
                binding.statusTitle.setText(R.string.status_unsupported_title)
                binding.statusDetail.text = getString(R.string.status_unsupported_detail, Build.VERSION.RELEASE)
            }
            connected -> {
                binding.statusTitle.setText(R.string.status_connected_title)
                binding.statusDetail.setText(R.string.status_connected_detail)
            }
            else -> {
                binding.statusTitle.setText(R.string.status_disconnected_title)
                binding.statusDetail.setText(R.string.status_disconnected_detail)
            }
        }
    }

    /** A YouTube link plays as a clip; anything else becomes a search on the car screen. */
    private fun sendInput() {
        val text = binding.input.text?.toString()?.trim().orEmpty()
        if (text.isEmpty()) return
        confirmSent()
        val clip = YouTubeLinks.parse(text)
        if (clip != null) ClipStore.send(clip) else ClipStore.openOnCar(YouTubeLinks.searchUrl(text))
        binding.input.text = null
    }

    private fun confirmSent() {
        val message = if (ClipStore.carScreenOpen.value) R.string.sent_playing else R.string.sent_waiting
        Snackbar.make(binding.root, message, Snackbar.LENGTH_LONG).show()
    }

    private fun openYouTube() = startFirst(
        packageManager.getLaunchIntentForPackage(YOUTUBE),
        Intent(Intent.ACTION_VIEW, Uri.parse("https://www.youtube.com/")),
    )

    private fun openAndroidAutoSettings() = startFirst(
        Intent("com.google.android.projection.gearhead.SETTINGS").setPackage(ANDROID_AUTO),
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", ANDROID_AUTO, null)),
        Intent(Settings.ACTION_SETTINGS),
    )

    private fun startFirst(vararg intents: Intent?) {
        for (intent in intents.filterNotNull()) {
            try {
                startActivity(intent)
                return
            } catch (_: ActivityNotFoundException) {
            } catch (_: SecurityException) {
            }
        }
    }

    companion object {
        private const val EXTRA_START_MIRROR = "start_mirror"

        /** Asks to mirror. Android shows its consent dialog on the phone, so this opens there. */
        fun startMirrorIntent(context: Context): Intent = Intent(context, MainActivity::class.java)
            .putExtra(EXTRA_START_MIRROR, true)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

        private const val ANDROID_AUTO = "com.google.android.projection.gearhead"
        private const val YOUTUBE = "com.google.android.youtube"
    }
}
