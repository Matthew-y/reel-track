package com.chao.reeltrack.android.data

import java.time.LocalDateTime
import java.time.LocalTime
import java.time.format.DateTimeFormatter
import kotlin.math.roundToInt

enum class MediaKind(val label: String) {
    Anime("动漫"),
    Tv("美剧"),
    Movie("电影");

    val isSeries: Boolean get() = this != Movie

    companion object {
        val seriesKinds = listOf(Anime, Tv)
    }
}

enum class SeriesWatch(val label: String) {
    Planned("待看"),
    Watching("正在追"),
    Completed("已看完"),
}

enum class MovieWatch(val label: String) {
    Planned("待看"),
    Seen("已看"),
}

enum class ReleaseState(val label: String) {
    Releasing("更新中"),
    Finished("已完结"),
}

enum class SeriesFilter(val label: String) {
    All("全部"),
    Releasing("更新中"),
    Finished("已完结"),
}

val weekdayNames = listOf("周一", "周二", "周三", "周四", "周五", "周六", "周日")

private val timeFormatter: DateTimeFormatter = DateTimeFormatter.ofPattern("HH:mm")

fun weekdayName(weekday: Int?): String =
    weekday?.takeIf { it in 1..7 }?.let { weekdayNames[it - 1] } ?: ""

data class Series(
    val id: String,
    val kind: MediaKind,
    val title: String,
    val year: Int,
    val total: Int,
    val current: Int,
    val watch: SeriesWatch,
    val release: ReleaseState,
    val weekday: Int? = null,
    val airTime: String? = null,
    val note: String = "",
) {
    val percent: Int
        get() = if (total <= 0) 0 else (current.toDouble() / total * 100).roundToInt()

    val hasSchedule: Boolean
        get() = release == ReleaseState.Releasing && weekday != null && airTime != null

    fun nextUpdate(now: LocalDateTime = LocalDateTime.now()): LocalDateTime? {
        if (!hasSchedule) return null
        val weekday = weekday ?: return null
        val airTime = airTime ?: return null
        val time = runCatching { LocalTime.parse(airTime, timeFormatter) }.getOrNull() ?: return null
        val delta = (weekday - now.dayOfWeek.value + 7) % 7
        val target = now.toLocalDate().plusDays(delta.toLong()).atTime(time)
        return if (target.isBefore(now)) target.plusWeeks(1) else target
    }

    fun nextUpdateText(now: LocalDateTime = LocalDateTime.now()): String? {
        val target = nextUpdate(now) ?: return null
        val days = java.time.temporal.ChronoUnit.DAYS.between(now.toLocalDate(), target.toLocalDate())
        val label = when (days) {
            0L -> "今天"
            1L -> "明天"
            2L -> "后天"
            else -> weekdayName(weekday)
        }
        return "$label ${target.toLocalTime().format(timeFormatter)}"
    }
}

data class Movie(
    val id: String,
    val title: String,
    val year: Int,
    val runtime: Int,
    val watch: MovieWatch,
    val rating: Double = 0.0,
    val note: String = "",
)

data class Draft(
    var kind: MediaKind = MediaKind.Anime,
    var title: String = "",
    var year: String = "",
    var total: String = "",
    var current: String = "0",
    var watch: SeriesWatch = SeriesWatch.Planned,
    var release: ReleaseState = ReleaseState.Releasing,
    var weekday: Int = 5,
    var airTime: String = "20:00",
    var runtime: String = "",
    var rating: String = "0",
    var note: String = "",
    var touched: Boolean = false,
) {
    companion object {
        fun blank(kind: MediaKind = MediaKind.Anime) = Draft(kind = kind)

        fun fromSeries(series: Series) = Draft(
            kind = series.kind,
            title = series.title,
            year = series.year.toString(),
            total = series.total.toString(),
            current = series.current.toString(),
            watch = series.watch,
            release = series.release,
            weekday = series.weekday ?: 5,
            airTime = series.airTime ?: "20:00",
            note = series.note,
        )

        fun fromMovie(movie: Movie) = Draft(
            kind = MediaKind.Movie,
            title = movie.title,
            year = movie.year.toString(),
            runtime = movie.runtime.toString(),
            rating = movie.rating.toString(),
            note = movie.note,
        )
    }
}
