package com.chao.reeltrack.android.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDateTime

class LibraryTest {
    private fun series(
        id: String = "a",
        total: Int = 10,
        current: Int = 0,
        watch: SeriesWatch = SeriesWatch.Planned,
        release: ReleaseState = ReleaseState.Releasing,
        weekday: Int? = 5,
        airTime: String? = "20:00",
    ) = Series(id, MediaKind.Anime, "作品", 2024, total, current, watch, release, weekday, airTime)

    @Test
    fun progressClampsAndPromotesPlanned() {
        val library = Library(listOf(series()), emptyList())
        assertTrue(library.setSeriesProgress("a", 11))
        val item = library.seriesById("a")!!
        assertEquals(10, item.current)
        assertEquals(SeriesWatch.Watching, item.watch)
    }

    @Test
    fun completedClearsSchedule() {
        val library = Library(listOf(series(watch = SeriesWatch.Watching, current = 3)), emptyList())
        library.markSeriesCompleted("a")
        val item = library.seriesById("a")!!
        assertEquals(SeriesWatch.Completed, item.watch)
        assertEquals(10, item.current)
        assertEquals(ReleaseState.Finished, item.release)
        assertNull(item.weekday)
        assertNull(item.airTime)
    }

    @Test
    fun settingPlannedResetsProgress() {
        val library = Library(listOf(series(watch = SeriesWatch.Watching, current = 4)), emptyList())
        library.setSeriesWatch("a", SeriesWatch.Planned)
        assertEquals(0, library.seriesById("a")!!.current)
    }

    @Test
    fun movieRatingRoundsToHalfStep() {
        val library = Library(emptyList(), listOf(Movie("m", "电影", 2024, 100, MovieWatch.Planned)))
        library.setMovieRating("m", 4.26)
        assertEquals(4.5, library.movieById("m")!!.rating, 0.0001)
        library.setMovieRating("m", 9.0)
        assertEquals(5.0, library.movieById("m")!!.rating, 0.0001)
    }

    @Test
    fun nextUpdateMovesToNextWeekWhenTimePassed() {
        val now = LocalDateTime.of(2026, 11, 26, 21, 0) // 周四
        val item = series(weekday = 4, airTime = "20:00")
        val target = item.nextUpdate(now)!!
        assertTrue(target.isAfter(now))
        assertEquals(7L, java.time.temporal.ChronoUnit.DAYS.between(now.toLocalDate(), target.toLocalDate()))
    }

    @Test
    fun finishedHasNoNextUpdate() {
        assertNull(series(release = ReleaseState.Finished, weekday = null, airTime = null).nextUpdate())
    }

    @Test
    fun importNormalizesBadValues() {
        val raw = """
        {
          "app": "ReelTrack", "version": 1, "exportedAt": "2026-11-24T11:51:57Z",
          "series": [
            { "id": "x", "kind": "movie", "title": "  怪数据  ", "year": 2020, "total": -3,
              "current": 99, "watch": "completed", "release": "releasing", "weekday": 3, "airTime": "21:00", "note": "" }
          ],
          "movies": [
            { "id": "y", "title": "怪电影", "year": 2020, "runtime": -10, "watch": "seen", "rating": 9.7, "note": "" }
          ]
        }
        """.trimIndent()
        val library = Library(emptyList(), emptyList())
        library.importBackup(Backup.decode(raw))
        val item = library.seriesById(library.series.first().id)!!
        assertEquals(MediaKind.Anime, item.kind)
        assertEquals("怪数据", item.title)
        assertTrue(item.total >= 1)
        assertTrue(item.current <= item.total)
        assertEquals(ReleaseState.Finished, item.release)
        assertNull(item.weekday)
        assertNull(item.airTime)
        assertEquals(5.0, library.movies.first().rating, 0.0001)
        assertEquals(0, library.movies.first().runtime)
    }
}
