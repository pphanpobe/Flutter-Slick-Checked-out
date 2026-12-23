package com.slick.carclip

import android.app.Application

class CarClipApp : Application() {
    override fun onCreate() {
        super.onCreate()
        ClipStore.init(this)
    }
}
