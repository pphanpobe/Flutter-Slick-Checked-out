package com.slick.carclip

import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.view.Surface
import androidx.car.app.connection.CarConnection
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.IntentCompat
import androidx.lifecycle.LiveData
import androidx.lifecycle.Observer
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow

/**
 * Captures the phone screen for the car screen, once the user has agreed in Android's own
 * dialog. Each consent allows a single virtual display, so that display lives as long as the
 * service, and only its surface comes and goes with [CarActivity].
 */
class MirrorService : Service() {
    private var projection: MediaProjection? = null
    private var display: VirtualDisplay? = null

    private lateinit var connection: LiveData<Int>
    private var wasConnected = false
    private val stopWhenUnplugged = Observer<Int> { type ->
        val connected = type == CarConnection.CONNECTION_TYPE_PROJECTION
        if (wasConnected && !connected) stopSelf()
        wasConnected = connected
    }

    override fun onCreate() {
        super.onCreate()
        connection = CarConnection(this).type
        connection.observeForever(stopWhenUnplugged)
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ServiceCompat.startForeground(
            this,
            NOTIFICATION_ID,
            notification(),
            ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION,
        )
        val consent = intent?.let { IntentCompat.getParcelableExtra(it, EXTRA_CONSENT, Intent::class.java) }
        if (consent != null && projection == null) capture(consent)
        if (projection == null) stopSelf()
        return START_NOT_STICKY
    }

    private fun capture(consent: Intent) {
        val projection = getSystemService(MediaProjectionManager::class.java)
            .getMediaProjection(Activity.RESULT_OK, consent) ?: return
        projection.registerCallback(
            object : MediaProjection.Callback() {
                override fun onStop() = stopSelf()
            },
            Handler(Looper.getMainLooper()),
        )
        val metrics = resources.displayMetrics
        display = projection.createVirtualDisplay(
            "CarClip mirror",
            metrics.widthPixels,
            metrics.heightPixels,
            metrics.densityDpi,
            DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
            null,
            null,
            null,
        )
        this.projection = projection
        _current.value = this
    }

    fun show(surface: Surface, width: Int, height: Int) {
        display?.resize(width, height, resources.displayMetrics.densityDpi)
        display?.surface = surface
    }

    fun hide() {
        display?.surface = null
    }

    override fun onDestroy() {
        _current.value = null
        connection.removeObserver(stopWhenUnplugged)
        display?.release()
        projection?.stop()
        super.onDestroy()
    }

    private fun notification() = NotificationCompat.Builder(this, CHANNEL_ID)
        .setSmallIcon(R.drawable.ic_mirror)
        .setContentTitle(getString(R.string.mirror_notification))
        .setContentIntent(
            PendingIntent.getActivity(
                this,
                0,
                Intent(this, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE,
            ),
        )
        .setOngoing(true)
        .build()
        .also {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL_ID, getString(R.string.mirror_title), NotificationManager.IMPORTANCE_LOW),
            )
        }

    companion object {
        private const val CHANNEL_ID = "mirror"
        private const val NOTIFICATION_ID = 1
        private const val EXTRA_CONSENT = "consent"

        /** The running mirror, or null. Every component of the app lives in one process. */
        private val _current = MutableStateFlow<MirrorService?>(null)
        val current: StateFlow<MirrorService?> = _current

        /** [consent] is the result of MediaProjectionManager.createScreenCaptureIntent. */
        fun start(context: Context, consent: Intent) {
            context.startForegroundService(
                Intent(context, MirrorService::class.java).putExtra(EXTRA_CONSENT, consent),
            )
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, MirrorService::class.java))
        }
    }
}
