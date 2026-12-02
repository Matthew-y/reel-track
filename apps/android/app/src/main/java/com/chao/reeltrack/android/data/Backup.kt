package com.chao.reeltrack.android.data

import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter

/**
 * 与 Flutter / Swift 版同构的备份格式 v1。
 *
 * 两个跨端细节：
 * - 剧集更新时间字段名是 [airTime]（Swift 属性名），读取时兼容旧的 time
 * - exportedAt 精确到秒，Swift 的 .iso8601 不接受小数秒
 */
object Backup {
    const val APP_NAME = "ReelTrack"
    const val CURRENT_VERSION = 1

    private val exportedAtFormatter: DateTimeFormatter =
        DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss'Z'").withZone(ZoneOffset.UTC)

    data class Payload(
        val series: List<Series>,
        val movies: List<Movie>,
        val exportedAt: String,
    )

    class BackupException(message: String) : Exception(message)

    fun encode(
        series: List<Series>,
        movies: List<Movie>,
        exportedAt: Instant = Instant.now(),
    ): String {
        val root = JSONObject()
        root.put("app", APP_NAME)
        root.put("version", CURRENT_VERSION)
        root.put("exportedAt", exportedAtFormatter.format(exportedAt))
        root.put("series", seriesArray(series))
        root.put("movies", moviesArray(movies))
        return root.toString(2)
    }

    fun seriesArray(series: List<Series>): JSONArray = JSONArray().apply {
        series.forEach { put(seriesToJson(it)) }
    }

    fun moviesArray(movies: List<Movie>): JSONArray = JSONArray().apply {
        movies.forEach { put(movieToJson(it)) }
    }

    fun seriesToJson(series: Series): JSONObject = JSONObject().apply {
        put("id", series.id)
        put("kind", series.kind.name.lowercase())
        put("title", series.title)
        put("year", series.year)
        put("total", series.total)
        put("current", series.current)
        put("watch", series.watch.name.lowercase())
        put("release", series.release.name.lowercase())
        put("weekday", series.weekday ?: JSONObject.NULL)
        put("airTime", series.airTime ?: JSONObject.NULL)
        put("note", series.note)
    }

    fun movieToJson(movie: Movie): JSONObject = JSONObject().apply {
        put("id", movie.id)
        put("title", movie.title)
        put("year", movie.year)
        put("runtime", movie.runtime)
        put("watch", movie.watch.name.lowercase())
        put("rating", movie.rating)
        put("note", movie.note)
    }

    fun decode(raw: String): Payload {
        val root = try {
            JSONObject(raw)
        } catch (_: Exception) {
            throw BackupException(INVALID_MESSAGE)
        }

        val app = root.optString("app")
        val version = root.optInt("version", 0)
        if (app != APP_NAME || version > CURRENT_VERSION) throw BackupException(INVALID_MESSAGE)

        val seriesJson = root.optJSONArray("series") ?: JSONArray()
        val moviesJson = root.optJSONArray("movies") ?: JSONArray()
        val series = buildList {
            for (i in 0 until seriesJson.length()) {
                seriesJson.optJSONObject(i)?.let { add(seriesFromJson(it)) }
            }
        }
        val movies = buildList {
            for (i in 0 until moviesJson.length()) {
                moviesJson.optJSONObject(i)?.let { add(movieFromJson(it)) }
            }
        }
        if (series.isEmpty() && movies.isEmpty()) throw BackupException("备份文件里没有作品数据。")

        return Payload(series, movies, root.optString("exportedAt"))
    }

    fun seriesFromJson(json: JSONObject): Series {
        val time = when {
            !json.isNull("airTime") -> json.optString("airTime")
            !json.isNull("time") -> json.optString("time")
            else -> null
        }?.takeIf { it.isNotBlank() }
        val weekday = if (json.isNull("weekday")) null else json.optInt("weekday").takeIf { it in 1..7 }
        val total = json.optInt("total", 1).coerceAtLeast(1)
        return Series(
            id = json.optString("id", "imported"),
            kind = parseKind(json.optString("kind")),
            title = json.optString("title"),
            year = json.optInt("year", 0),
            total = total,
            current = json.optInt("current", 0).coerceIn(0, total),
            watch = parseSeriesWatch(json.optString("watch")),
            release = parseRelease(json.optString("release")),
            weekday = weekday,
            airTime = time,
            note = json.optString("note"),
        )
    }

    fun movieFromJson(json: JSONObject): Movie = Movie(
        id = json.optString("id", "imported"),
        title = json.optString("title"),
        year = json.optInt("year", 0),
        runtime = json.optInt("runtime", 0),
        watch = parseMovieWatch(json.optString("watch")),
        rating = json.optDouble("rating", 0.0).coerceIn(0.0, 5.0),
        note = json.optString("note"),
    )

    private fun parseKind(raw: String): MediaKind =
        MediaKind.entries.firstOrNull { it.name.equals(raw, ignoreCase = true) } ?: MediaKind.Anime

    private fun parseSeriesWatch(raw: String): SeriesWatch =
        SeriesWatch.entries.firstOrNull { it.name.equals(raw, ignoreCase = true) } ?: SeriesWatch.Planned

    private fun parseMovieWatch(raw: String): MovieWatch =
        MovieWatch.entries.firstOrNull { it.name.equals(raw, ignoreCase = true) } ?: MovieWatch.Planned

    private fun parseRelease(raw: String): ReleaseState =
        ReleaseState.entries.firstOrNull { it.name.equals(raw, ignoreCase = true) } ?: ReleaseState.Releasing

    private const val INVALID_MESSAGE = "这不是 ReelTrack 的备份文件，或文件版本过新。"
}
