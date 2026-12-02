package com.chao.reeltrack.android.data

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class PersistedState(
    val series: List<Series>,
    val movies: List<Movie>,
    val followSystem: Boolean = true,
    val darkMode: Boolean = false,
    val reminder: Boolean = true,
)

class LibraryStore(context: Context) {
    private val prefs = context.getSharedPreferences(KEY, Context.MODE_PRIVATE)

    fun load(): PersistedState {
        val raw = prefs.getString(KEY, null) ?: return seed()
        return try {
            val root = JSONObject(raw)
            val seriesJson = root.optJSONArray("series") ?: JSONArray()
            val moviesJson = root.optJSONArray("movies") ?: JSONArray()
            PersistedState(
                series = buildList {
                    for (i in 0 until seriesJson.length()) {
                        seriesJson.optJSONObject(i)?.let { add(Backup.seriesFromJson(it)) }
                    }
                },
                movies = buildList {
                    for (i in 0 until moviesJson.length()) {
                        moviesJson.optJSONObject(i)?.let { add(Backup.movieFromJson(it)) }
                    }
                },
                followSystem = root.optBoolean("followSystem", true),
                darkMode = root.optBoolean("darkMode", false),
                reminder = root.optBoolean("reminder", true),
            )
        } catch (_: Exception) {
            seed()
        }
    }

    fun save(state: PersistedState) {
        val root = JSONObject()
        root.put("series", Backup.seriesArray(state.series))
        root.put("movies", Backup.moviesArray(state.movies))
        root.put("followSystem", state.followSystem)
        root.put("darkMode", state.darkMode)
        root.put("reminder", state.reminder)
        prefs.edit().putString(KEY, root.toString()).apply()
    }

    private fun seed() = PersistedState(
        series = SeedData.series,
        movies = SeedData.movies,
    )

    private companion object {
        const val KEY = "reeltrack.android.v1"
    }
}
