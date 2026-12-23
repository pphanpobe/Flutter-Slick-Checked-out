package com.slick.carclip

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class MirrorFitTest {
    @Test
    fun `landscape phone leaves bars above and below`() {
        val fit = MirrorFit(viewWidth = 1200, viewHeight = 720, phoneWidth = 2400, phoneHeight = 1080)
        assertFalse(fit.contains(600f, 80f))
        assertTrue(fit.contains(600f, 100f))
        assertEquals(1200, fit.phoneX(600f))
        assertEquals(540, fit.phoneY(360f))
        assertEquals(0, fit.phoneY(90f))
    }

    @Test
    fun `portrait phone leaves bars at the sides`() {
        val fit = MirrorFit(viewWidth = 1280, viewHeight = 720, phoneWidth = 1080, phoneHeight = 2400)
        assertFalse(fit.contains(470f, 360f))
        assertTrue(fit.contains(480f, 360f))
        assertEquals(540, fit.phoneX(640f))
        assertEquals(1200, fit.phoneY(360f))
    }

    @Test
    fun `a drag past the edge stays on the phone screen`() {
        val fit = MirrorFit(viewWidth = 1200, viewHeight = 540, phoneWidth = 2400, phoneHeight = 1080)
        assertEquals(0, fit.phoneX(-50f))
        assertEquals(2399, fit.phoneX(1300f))
        assertEquals(1079, fit.phoneY(600f))
    }
}
