package com.chao.reeltrack.android.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import java.io.File
import java.time.Instant

class BackupTest {
    @Test
    fun encodeUsesAirTimeAndSecondPrecision() {
        val raw = Backup.encode(SeedData.series.take(1), SeedData.movies.take(1), Instant.parse("2026-11-28T16:54:47Z"))
        assertTrue(raw.contains("\"airTime\""))
        assertFalse(raw.contains("\"time\""))
        assertTrue(raw.contains("2026-11-28T16:54:47Z"))
        assertTrue(Regex("\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}Z").containsMatchIn(raw))
    }

    @Test
    fun rejectsInvalidFiles() {
        val cases = listOf(
            "not json",
            "{}",
            "{\"app\":\"ReelTrack\",\"version\":2,\"series\":[],\"movies\":[]}",
            "{\"app\":\"Other\",\"version\":1,\"series\":[{\"title\":\"x\"}],\"movies\":[]}",
            "{\"app\":\"ReelTrack\",\"version\":1,\"series\":[],\"movies\":[]}",
        )
        cases.forEach { raw ->
            assertTrue(
                "应拒绝: " + raw,
                runCatching { Backup.decode(raw) }.exceptionOrNull() is Backup.BackupException,
            )
        }
    }

    @Test
    fun decodesSharedFixture() {
        val file = File("../../../shared/fixtures/backup-v1.json")
        assumeTrue("缺少共享 fixture", file.exists())
        val payload = Backup.decode(file.readText())
        assertEquals(11, payload.series.size)
        assertEquals(7, payload.movies.size)
        assertTrue(payload.series.any { it.airTime != null })
    }

    @Test
    fun importIsIdempotent() {
        val file = File("../../../shared/fixtures/backup-v1.json")
        assumeTrue("缺少共享 fixture", file.exists())
        val payload = Backup.decode(file.readText())
        val library = Library(emptyList(), emptyList())

        val first = library.importBackup(payload)
        assertEquals(11, first.addedSeries)
        assertEquals(7, first.addedMovies)
        assertEquals(18, library.series.size + library.movies.size)

        val second = library.importBackup(payload)
        assertEquals(0, second.addedSeries)
        assertEquals(0, second.addedMovies)
        assertEquals(11, second.skippedSeries)
        assertEquals(7, second.skippedMovies)
    }
}
