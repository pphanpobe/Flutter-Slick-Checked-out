package com.slick.carclip

import kotlin.math.min
import kotlin.math.roundToInt

/** Where Android draws the mirrored phone screen inside the car view: scaled to fit, centred. */
class MirrorFit(viewWidth: Int, viewHeight: Int, private val phoneWidth: Int, private val phoneHeight: Int) {
    private val scale = min(viewWidth / phoneWidth.toFloat(), viewHeight / phoneHeight.toFloat())
    private val left = (viewWidth - phoneWidth * scale) / 2
    private val top = (viewHeight - phoneHeight * scale) / 2

    /** False for the black bars around the picture. */
    fun contains(x: Float, y: Float): Boolean =
        x >= left && x <= left + phoneWidth * scale && y >= top && y <= top + phoneHeight * scale

    fun phoneX(x: Float): Int = ((x - left) / scale).roundToInt().coerceIn(0, phoneWidth - 1)

    fun phoneY(y: Float): Int = ((y - top) / scale).roundToInt().coerceIn(0, phoneHeight - 1)
}
