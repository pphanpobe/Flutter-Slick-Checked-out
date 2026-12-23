package com.slick.carclip

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.widget.Toast

/** Receives a link shared from the YouTube app, forwards it to the car screen and closes. */
class ShareActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val clip = intent.getStringExtra(Intent.EXTRA_TEXT)?.let(YouTubeLinks::parse)
        val message = when {
            clip == null -> R.string.share_not_youtube
            ClipStore.carScreenOpen.value -> R.string.sent_playing
            else -> R.string.sent_waiting
        }
        if (clip != null) ClipStore.send(clip)
        Toast.makeText(this, message, Toast.LENGTH_LONG).show()
        finish()
    }
}
