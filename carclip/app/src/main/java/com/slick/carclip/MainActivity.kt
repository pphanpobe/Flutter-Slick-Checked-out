package com.slick.carclip

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.inputmethod.EditorInfo
import androidx.activity.enableEdgeToEdge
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

/** Phone UI: connection status, sending clips or searches to the car, and the setup steps. */
class MainActivity : AppCompatActivity() {
    private lateinit var binding: ActivityMainBinding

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
                ClipStore.clips.collect { clips ->
                    adapter.submitList(clips)
                    binding.clipsEmpty.isVisible = clips.isEmpty()
                }
            }
        }

        showStatus(CarConnection.CONNECTION_TYPE_NOT_CONNECTED)
        CarConnection(this).type.observe(this, ::showStatus)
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

    private fun openYouTube() =
        startFirst(Intent(Intent.ACTION_VIEW, Uri.parse("https://www.youtube.com/")))

    private fun openAndroidAutoSettings() = startFirst(
        Intent("com.google.android.projection.gearhead.SETTINGS").setPackage(ANDROID_AUTO),
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", ANDROID_AUTO, null)),
        Intent(Settings.ACTION_SETTINGS),
    )

    private fun startFirst(vararg intents: Intent) {
        for (intent in intents) {
            try {
                startActivity(intent)
                return
            } catch (_: ActivityNotFoundException) {
            } catch (_: SecurityException) {
            }
        }
    }

    private companion object {
        const val ANDROID_AUTO = "com.google.android.projection.gearhead"
    }
}
