package com.slick.carclip

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class YouTubeLinksTest {
    private fun url(text: String) = YouTubeLinks.parse(text)?.url

    @Test
    fun `reads every kind of video link`() {
        val expected = "https://m.youtube.com/watch?v=dQw4w9WgXcQ"
        listOf(
            "https://youtu.be/dQw4w9WgXcQ?si=AbCdEf123456",
            "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
            "https://m.youtube.com/watch?app=desktop&v=dQw4w9WgXcQ&t=42s",
            "https://youtube.com/shorts/dQw4w9WgXcQ?feature=share",
            "https://www.youtube.com/live/dQw4w9WgXcQ?si=x",
            "https://music.youtube.com/watch?v=dQw4w9WgXcQ&list=RDAMVM",
            "youtu.be/dQw4w9WgXcQ",
            "ดูคลิปนี้สิ https://youtu.be/dQw4w9WgXcQ แล้วบอกด้วย",
            "(https://youtu.be/dQw4w9WgXcQ).",
        ).forEach { assertEquals(it, expected, url(it)) }
    }

    @Test
    fun `reads playlist links`() {
        assertEquals(
            "https://m.youtube.com/playlist?list=PLrAXtmErZgOeiKm4sgNOknGvNjby9efdf",
            url("https://youtube.com/playlist?list=PLrAXtmErZgOeiKm4sgNOknGvNjby9efdf&si=abc"),
        )
    }

    @Test
    fun `ignores text without a clip`() {
        listOf(
            "เพลงไทยเพราะๆ",
            "https://example.com/watch?v=dQw4w9WgXcQ",
            "https://notyoutube.com/watch?v=dQw4w9WgXcQ",
            "https://www.youtube.com/@somechannel",
            "https://youtu.be/tooShort",
            "",
        ).forEach { assertNull(it, url(it)) }
    }

    @Test
    fun `encodes searches`() {
        assertEquals(
            "https://m.youtube.com/results?search_query=lofi+%26+chill",
            YouTubeLinks.searchUrl("lofi & chill"),
        )
    }

    @Test
    fun `allows only YouTube and Google hosts`() {
        listOf("m.youtube.com", "youtube.com", "youtu.be", "consent.youtube.com", "accounts.google.com")
            .forEach { assertTrue(it, YouTubeLinks.isAllowedHost(it)) }
        listOf("example.com", "notyoutube.com", "youtube.com.evil.net", null)
            .forEach { assertFalse(it.orEmpty(), YouTubeLinks.isAllowedHost(it)) }
    }
}
