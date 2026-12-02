package com.chao.reeltrack.android.data

import java.util.Locale
import java.util.UUID
import kotlin.math.roundToInt

data class ImportSummary(
    val addedSeries: Int = 0,
    val skippedSeries: Int = 0,
    val addedMovies: Int = 0,
    val skippedMovies: Int = 0,
) {
    val message: String
        get() = "新增 ${addedSeries + addedMovies} 部，跳过 ${skippedSeries + skippedMovies} 部同名作品。"
}

/**
 * 纯业务层：数据、进度规则、导入合并都在这里，方便单元测试。
 * 页面不得直接改列表，统一调用这些方法。
 */
class Library(
    initialSeries: List<Series> = SeedData.series,
    initialMovies: List<Movie> = SeedData.movies,
) {
    private val _series = initialSeries.toMutableList()
    private val _movies = initialMovies.toMutableList()

    val series: List<Series> get() = _series
    val movies: List<Movie> get() = _movies

    fun seriesById(id: String?): Series? = id?.let { key -> _series.firstOrNull { it.id == key } }

    fun movieById(id: String?): Movie? = id?.let { key -> _movies.firstOrNull { it.id == key } }

    val watching: List<Series> get() = _series.filter { it.watch == SeriesWatch.Watching }

    val planned: List<Series> get() = _series.filter { it.watch == SeriesWatch.Planned }

    val animeCompleted: Int
        get() = _series.count { it.kind == MediaKind.Anime && it.watch == SeriesWatch.Completed }

    val tvCompleted: Int
        get() = _series.count { it.kind == MediaKind.Tv && it.watch == SeriesWatch.Completed }

    val movieSeen: Int get() = _movies.count { it.watch == MovieWatch.Seen }

    val plannedCount: Int
        get() = planned.size + _movies.count { it.watch == MovieWatch.Planned }

    fun upcoming(now: java.time.LocalDateTime): List<Series> =
        _series.filter { it.nextUpdate(now) != null }
            .sortedBy { it.nextUpdate(now) }

    fun seriesOf(kind: MediaKind): List<Series> = _series.filter { it.kind == kind }

    fun addSeries(
        kind: MediaKind,
        title: String,
        year: Int,
        total: Int,
        current: Int = 0,
        watch: SeriesWatch = SeriesWatch.Planned,
        release: ReleaseState = ReleaseState.Releasing,
        weekday: Int? = 5,
        airTime: String? = "20:00",
        note: String = "",
    ): String {
        val id = "s-" + UUID.randomUUID()
        val item = normalize(
            Series(
                id = id,
                kind = if (kind == MediaKind.Movie) MediaKind.Anime else kind,
                title = title.trim(),
                year = year,
                total = total,
                current = current,
                watch = watch,
                release = release,
                weekday = weekday,
                airTime = airTime,
                note = note,
            )
        )
        _series.add(0, item)
        return id
    }

    fun updateSeries(value: Series) {
        val index = _series.indexOfFirst { it.id == value.id }
        if (index < 0) return
        _series[index] = normalize(value)
    }

    fun deleteSeries(id: String) {
        _series.removeAll { it.id == id }
    }

    fun setSeriesWatch(id: String, watch: SeriesWatch) {
        val item = seriesById(id) ?: return
        if (watch == SeriesWatch.Completed) {
            markSeriesCompleted(id)
            return
        }
        val current = if (watch == SeriesWatch.Planned) 0 else item.current
        replaceSeries(item.copy(watch = watch, current = current.coerceIn(0, item.total)))
    }

    /** 返回 true 表示已加满且仍未标记完成，应弹「标记为已看完」。 */
    fun setSeriesProgress(id: String, value: Int): Boolean {
        val item = seriesById(id) ?: return false
        val next = value.coerceIn(0, item.total)
        val watch = if (item.watch == SeriesWatch.Planned && next > 0) SeriesWatch.Watching else item.watch
        replaceSeries(item.copy(current = next, watch = watch))
        return next == item.total && watch != SeriesWatch.Completed
    }

    fun stepSeriesProgress(id: String, delta: Int): Boolean {
        val item = seriesById(id) ?: return false
        return setSeriesProgress(id, item.current + delta)
    }

    fun markSeriesCompleted(id: String) {
        val item = seriesById(id) ?: return
        replaceSeries(
            item.copy(
                watch = SeriesWatch.Completed,
                current = item.total,
                release = ReleaseState.Finished,
                weekday = null,
                airTime = null,
            )
        )
    }

    fun moveSeriesToWatching(id: String) {
        val item = seriesById(id) ?: return
        replaceSeries(item.copy(watch = SeriesWatch.Watching))
    }

    fun setSeriesRelease(id: String, release: ReleaseState) {
        val item = seriesById(id) ?: return
        replaceSeries(
            if (release == ReleaseState.Finished) {
                item.copy(release = release, weekday = null, airTime = null)
            } else {
                item.copy(
                    release = release,
                    weekday = item.weekday ?: 5,
                    airTime = item.airTime ?: "20:00",
                )
            }
        )
    }

    fun setSeriesSchedule(id: String, weekday: Int?, airTime: String?) {
        val item = seriesById(id) ?: return
        replaceSeries(item.copy(weekday = weekday, airTime = airTime))
    }

    fun addMovie(title: String, year: Int, runtime: Int, rating: Double = 0.0): String {
        val id = "m-" + UUID.randomUUID()
        _movies.add(
            0,
            Movie(
                id = id,
                title = title.trim(),
                year = year,
                runtime = runtime.coerceAtLeast(0),
                watch = MovieWatch.Planned,
                rating = clampRating(rating),
            )
        )
        return id
    }

    fun updateMovie(value: Movie) {
        val index = _movies.indexOfFirst { it.id == value.id }
        if (index < 0) return
        _movies[index] = value.copy(
            title = value.title.trim(),
            runtime = value.runtime.coerceAtLeast(0),
            rating = clampRating(value.rating),
        )
    }

    fun deleteMovie(id: String) {
        _movies.removeAll { it.id == id }
    }

    fun setMovieWatch(id: String, watch: MovieWatch) {
        val index = _movies.indexOfFirst { it.id == id }
        if (index < 0) return
        _movies[index] = _movies[index].copy(watch = watch)
    }

    fun setMovieRating(id: String, rating: Double) {
        val index = _movies.indexOfFirst { it.id == id }
        if (index < 0) return
        _movies[index] = _movies[index].copy(rating = clampRating(rating))
    }

    fun importBackup(payload: Backup.Payload): ImportSummary {
        val seriesKeys = _series.map { seriesKey(it) }.toMutableSet()
        val movieKeys = _movies.map { movieKey(it) }.toMutableSet()
        var addedSeries = 0
        var skippedSeries = 0
        var addedMovies = 0
        var skippedMovies = 0

        payload.series.forEach { raw ->
            val item = normalize(raw).copy(id = "s-" + UUID.randomUUID())
            if (!seriesKeys.add(seriesKey(item))) {
                skippedSeries++
            } else {
                _series.add(item)
                addedSeries++
            }
        }
        payload.movies.forEach { raw ->
            val item = raw.copy(
                id = "m-" + UUID.randomUUID(),
                title = raw.title.trim(),
                runtime = raw.runtime.coerceAtLeast(0),
                rating = clampRating(raw.rating),
            )
            if (!movieKeys.add(movieKey(item))) {
                skippedMovies++
            } else {
                _movies.add(item)
                addedMovies++
            }
        }
        return ImportSummary(addedSeries, skippedSeries, addedMovies, skippedMovies)
    }

    private fun replaceSeries(value: Series) {
        val index = _series.indexOfFirst { it.id == value.id }
        if (index >= 0) _series[index] = value
    }

    private fun normalize(value: Series): Series {
        val kind = if (value.kind == MediaKind.Movie) MediaKind.Anime else value.kind
        val total = value.total.coerceAtLeast(1)
        var current = value.current.coerceIn(0, total)
        var release = value.release
        var weekday = value.weekday
        var airTime = value.airTime
        var watch = value.watch

        if (watch == SeriesWatch.Completed) release = ReleaseState.Finished
        if (watch == SeriesWatch.Planned) current = 0
        if (watch == SeriesWatch.Completed) current = total

        if (release == ReleaseState.Finished) {
            weekday = null
            airTime = null
        } else {
            if (weekday == null) weekday = 5
            if (airTime.isNullOrBlank()) airTime = "20:00"
        }

        return value.copy(
            kind = kind,
            title = value.title.trim(),
            total = total,
            current = current,
            watch = watch,
            release = release,
            weekday = weekday,
            airTime = airTime,
        )
    }

    private fun clampRating(value: Double): Double =
        ((value.coerceIn(0.0, 5.0) * 2).roundToInt() / 2.0)

    private fun seriesKey(value: Series): String =
        value.title.trim().lowercase(Locale.ROOT) + "|" + value.kind.name

    private fun movieKey(value: Movie): String =
        value.title.trim().lowercase(Locale.ROOT)
}
