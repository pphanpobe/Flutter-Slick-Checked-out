package com.slick.carclip

import java.net.URLEncoder

/** A video or playlist sent from the phone. [title] and [author] arrive later, from oEmbed. */
data class Clip(
    val id: String,
    val url: String,
    val thumbnail: String?,
    val title: String? = null,
    val author: String? = null,
)

object YouTubeLinks {
    const val HOME = "https://m.youtube.com/"

    private val LINK = Regex(
        """(?<![\w.-])(?:https?://)?(?:[\w-]+\.)*(?:youtube\.com|youtu\.be)/[^\s<>"]+""",
        RegexOption.IGNORE_CASE,
    )
    private val VIDEO_ID = Regex("""^[\w-]{11}(?![\w-])""")
    private val PLAYLIST_ID = Regex("""^[\w-]{12,}""")
    private val ID_IN_PATH = setOf("shorts", "live", "embed", "v")

    /** Finds the first YouTube video or playlist link in free text, such as a share message. */
    fun parse(text: String): Clip? = LINK.findAll(text).firstNotNullOfOrNull { toClip(it.value) }

    fun searchUrl(query: String): String =
        HOME + "results?search_query=" + URLEncoder.encode(query, "UTF-8")

    /** Hosts the car screen may navigate to; everything else (ads, app links) stays closed. */
    fun isAllowedHost(host: String?): Boolean {
        val name = host?.lowercase() ?: return false
        return listOf("youtube.com", "youtu.be", "google.com").any { name == it || name.endsWith(".$it") }
    }

    private fun toClip(link: String): Clip? {
        val address = link.substringAfter("://").substringBefore('#')
        val host = address.substringBefore('/').lowercase()
        val path = address.substringAfter('/').substringBefore('?').split('/')
        val query = address.substringAfter('?', "").split('&')
            .associate { it.substringBefore('=') to it.substringAfter('=', "") }

        val video = when {
            host.endsWith("youtu.be") -> path[0]
            path[0] in ID_IN_PATH -> path.getOrNull(1)
            else -> query["v"]
        }?.let { VIDEO_ID.find(it)?.value }
        if (video != null) {
            return Clip(
                id = video,
                url = HOME + "watch?v=" + video,
                thumbnail = "https://i.ytimg.com/vi/$video/mqdefault.jpg",
            )
        }

        val playlist = query["list"]?.let { PLAYLIST_ID.find(it)?.value } ?: return null
        return Clip(id = playlist, url = HOME + "playlist?list=" + playlist, thumbnail = null)
    }
}
