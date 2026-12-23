package com.slick.carclip

import android.content.Context
import android.content.SharedPreferences
import androidx.core.content.edit
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * Shared between the phone UI and the car UI, which run in one process. Everything is
 * persisted because clips are often sent long before the phone is plugged into the car.
 * Main thread only.
 */
object ClipStore {
    private const val KEY_CLIPS = "clips"
    private const val KEY_PENDING = "pending_url"
    private const val MAX_CLIPS = 50

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private lateinit var prefs: SharedPreferences

    private val _clips = MutableStateFlow<List<Clip>>(emptyList())
    val clips: StateFlow<List<Clip>> = _clips

    /** The page the car screen should open next, or null when there is nothing waiting. */
    private val _pendingUrl = MutableStateFlow<String?>(null)
    val pendingUrl: StateFlow<String?> = _pendingUrl

    /** Whether [CarActivity] is visible right now. */
    val carScreenOpen = MutableStateFlow(false)

    fun init(context: Context) {
        prefs = context.getSharedPreferences("clips", Context.MODE_PRIVATE)
        _clips.value = decode(prefs.getString(KEY_CLIPS, null))
        _pendingUrl.value = prefs.getString(KEY_PENDING, null)
    }

    /** Puts [clip] at the top of the list and opens it on the car screen. */
    fun send(clip: Clip) {
        val known = _clips.value.find { it.id == clip.id }
        saveClips((listOf(known ?: clip) + _clips.value.filter { it.id != clip.id }).take(MAX_CLIPS))
        openOnCar(clip.url)
        if (known?.title == null) scope.launch { loadDetails(clip) }
    }

    fun openOnCar(url: String) = setPending(url)

    fun consumePending() = setPending(null)

    fun remove(clip: Clip) = saveClips(_clips.value.filter { it.id != clip.id })

    private fun setPending(url: String?) {
        prefs.edit { putString(KEY_PENDING, url) }
        _pendingUrl.value = url
    }

    private fun saveClips(clips: List<Clip>) {
        prefs.edit { putString(KEY_CLIPS, encode(clips)) }
        _clips.value = clips
    }

    private suspend fun loadDetails(clip: Clip) {
        val details = withContext(Dispatchers.IO) { fetchOEmbed(clip.url) } ?: return
        saveClips(
            _clips.value.map {
                if (it.id != clip.id) it
                else it.copy(
                    title = details.text("title"),
                    author = details.text("author_name"),
                    thumbnail = it.thumbnail ?: details.text("thumbnail_url"),
                )
            },
        )
    }

    /** YouTube's public oEmbed endpoint. A failure only costs the title, so it is ignored. */
    private fun fetchOEmbed(url: String): JSONObject? = runCatching {
        val endpoint = "https://www.youtube.com/oembed?format=json&url=" + URLEncoder.encode(url, "UTF-8")
        val connection = URL(endpoint).openConnection() as HttpURLConnection
        connection.connectTimeout = 10_000
        connection.readTimeout = 10_000
        try {
            JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
        } finally {
            connection.disconnect()
        }
    }.getOrNull()

    private fun encode(clips: List<Clip>) = JSONArray(
        clips.map {
            JSONObject()
                .put("id", it.id)
                .put("url", it.url)
                .putOpt("thumbnail", it.thumbnail)
                .putOpt("title", it.title)
                .putOpt("author", it.author)
        },
    ).toString()

    private fun decode(json: String?): List<Clip> = try {
        val array = JSONArray(json ?: "[]")
        List(array.length()) { index ->
            val item = array.getJSONObject(index)
            Clip(
                id = item.getString("id"),
                url = item.getString("url"),
                thumbnail = item.text("thumbnail"),
                title = item.text("title"),
                author = item.text("author"),
            )
        }
    } catch (_: JSONException) {
        emptyList()
    }

    private fun JSONObject.text(key: String): String? = optString(key).ifEmpty { null }
}
