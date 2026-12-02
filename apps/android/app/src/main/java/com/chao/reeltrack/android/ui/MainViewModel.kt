package com.chao.reeltrack.android.ui

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.chao.reeltrack.android.data.Backup
import com.chao.reeltrack.android.data.Draft
import com.chao.reeltrack.android.data.ImportSummary
import com.chao.reeltrack.android.data.Library
import com.chao.reeltrack.android.data.LibraryStore
import com.chao.reeltrack.android.data.MediaKind
import com.chao.reeltrack.android.data.Movie
import com.chao.reeltrack.android.data.MovieWatch
import com.chao.reeltrack.android.data.PersistedState
import com.chao.reeltrack.android.data.ReleaseState
import com.chao.reeltrack.android.data.Series
import com.chao.reeltrack.android.data.SeriesFilter
import com.chao.reeltrack.android.data.SeriesWatch
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.format.DateTimeFormatter

enum class Screen { Home, Series, Movies, Profile, Detail, Form, Search, Time }

enum class Tab { Home, Series, Movies, Profile }

data class UiState(
    val screen: Screen = Screen.Home,
    val tab: Tab = Tab.Home,
    val series: List<Series> = emptyList(),
    val movies: List<Movie> = emptyList(),
    val kind: MediaKind = MediaKind.Anime,
    val filter: SeriesFilter = SeriesFilter.All,
    val movieFilter: MovieWatch = MovieWatch.Planned,
    val showDone: Boolean = false,
    val detailId: String? = null,
    val detailIsMovie: Boolean = false,
    val detailReturn: Screen = Screen.Home,
    val formReturn: Screen = Screen.Home,
    val searchReturn: Screen = Screen.Home,
    val searchQuery: String = "",
    val draft: Draft? = null,
    val editingSeriesId: String? = null,
    val editingMovieId: String? = null,
    val timeWeekday: Int = 5,
    val timeHour: Int = 20,
    val timeMinute: Int = 0,
    val followSystem: Boolean = true,
    val darkMode: Boolean = false,
    val reminder: Boolean = true,
    val toast: String? = null,
    val pendingCompletionPrompt: String? = null,
    val now: LocalDateTime = LocalDateTime.now(),
) {
    val isEditing: Boolean get() = editingSeriesId != null || editingMovieId != null
    val canSave: Boolean get() = draft?.title?.trim()?.isNotEmpty() == true
    val isTabScreen: Boolean
        get() = screen == Screen.Home || screen == Screen.Series ||
            screen == Screen.Movies || screen == Screen.Profile

    val watching: List<Series> get() = series.filter { it.watch == SeriesWatch.Watching }
    val plannedSeries: List<Series> get() = series.filter { it.watch == SeriesWatch.Planned }
    val upcoming: List<Series>
        get() = series.filter { it.nextUpdate(now) != null }.sortedBy { it.nextUpdate(now) }
    val plannedCount: Int
        get() = plannedSeries.size + movies.count { it.watch == MovieWatch.Planned }
    val animeCompleted: Int
        get() = series.count { it.kind == MediaKind.Anime && it.watch == SeriesWatch.Completed }
    val tvCompleted: Int
        get() = series.count { it.kind == MediaKind.Tv && it.watch == SeriesWatch.Completed }
    val movieSeen: Int get() = movies.count { it.watch == MovieWatch.Seen }
    val detailSeries: Series? get() = series.firstOrNull { it.id == detailId }
    val detailMovie: Movie? get() = movies.firstOrNull { it.id == detailId }
}


sealed interface ImportResult {
    data class Success(val summary: ImportSummary) : ImportResult
    data class Failure(val message: String) : ImportResult
}

class MainViewModel(application: Application) : AndroidViewModel(application) {
    private val store = LibraryStore(application)
    private val persisted = store.load()
    private val library = Library(persisted.series, persisted.movies)

    private val _state = MutableStateFlow(
        UiState(
            series = library.series.toList(),
            movies = library.movies.toList(),
            followSystem = persisted.followSystem,
            darkMode = persisted.darkMode,
            reminder = persisted.reminder,
        )
    )
    val state: StateFlow<UiState> = _state.asStateFlow()

    init {
        // 跨零点自动刷新「今天」，让「即将更新」文案与排序保持正确
        viewModelScope.launch {
            while (true) {
                val now = LocalDateTime.now()
                val nextMidnight = now.toLocalDate().plusDays(1).atStartOfDay()
                delay(java.time.Duration.between(now, nextMidnight).toMillis() + 1000L)
                refreshClock()
            }
        }
    }

    // ── 导航 ──────────────────────────────────────────────
    fun switchTab(tab: Tab) {
        _state.update {
            it.copy(
                screen = tab.screen(),
                tab = tab,
                detailReturn = tab.screen(),
                formReturn = tab.screen(),
                searchReturn = tab.screen(),
                showDone = false,
                searchQuery = "",
                draft = null,
                editingSeriesId = null,
                editingMovieId = null,
            )
        }
    }

    fun openSeries(id: String) {
        _state.update {
            it.copy(
                screen = Screen.Detail,
                detailId = id,
                detailIsMovie = false,
                detailReturn = it.screen,
            )
        }
    }

    fun openMovie(id: String) {
        _state.update {
            it.copy(
                screen = Screen.Detail,
                detailId = id,
                detailIsMovie = true,
                detailReturn = it.screen,
            )
        }
    }

    fun back() {
        val current = _state.value
        when (current.screen) {
            Screen.Detail -> _state.update {
                it.copy(screen = it.detailReturn, detailId = null)
            }
            Screen.Form -> closeForm()
            Screen.Search -> _state.update {
                it.copy(screen = it.searchReturn, searchQuery = "")
            }
            Screen.Time -> _state.update { it.copy(screen = Screen.Form) }
            else -> Unit
        }
    }

    fun openSearch() {
        _state.update {
            it.copy(
                screen = Screen.Search,
                searchReturn = it.screen,
                searchQuery = "",
            )
        }
    }

    fun closeSearch() {
        _state.update { it.copy(screen = it.searchReturn, searchQuery = "") }
    }

    fun setQuery(value: String) {
        _state.update { it.copy(searchQuery = value) }
    }

    fun openForm(seriesId: String? = null, movieId: String? = null) {
        val current = _state.value
        val series = library.seriesById(seriesId)
        val movie = library.movieById(movieId)
        val draft = when {
            series != null -> Draft.fromSeries(series)
            movie != null -> Draft.fromMovie(movie)
            current.screen == Screen.Movies -> Draft.blank(MediaKind.Movie)
            else -> Draft.blank(MediaKind.Anime)
        }
        _state.update {
            it.copy(
                screen = Screen.Form,
                formReturn = if (it.screen == Screen.Detail) Screen.Detail else it.screen,
                draft = draft,
                editingSeriesId = series?.id,
                editingMovieId = movie?.id,
                timeWeekday = draft.weekday,
                timeHour = parseHour(draft.airTime),
                timeMinute = parseMinute(draft.airTime),
            )
        }
    }

    fun closeForm() {
        _state.update {
            it.copy(
                screen = it.formReturn,
                draft = null,
                editingSeriesId = null,
                editingMovieId = null,
            )
        }
    }

    fun openTime() {
        val draft = _state.value.draft ?: return
        _state.update {
            it.copy(
                screen = Screen.Time,
                timeWeekday = draft.weekday,
                timeHour = parseHour(draft.airTime),
                timeMinute = parseMinute(draft.airTime),
            )
        }
    }

    fun cancelTime() {
        _state.update { it.copy(screen = Screen.Form) }
    }

    fun confirmTime() {
        val s = _state.value
        val time = String.format(java.util.Locale.ROOT, "%02d:%02d", s.timeHour, s.timeMinute)
        updateDraft {
            it.weekday = s.timeWeekday
            it.airTime = time
        }
        _state.update { it.copy(screen = Screen.Form) }
    }

    fun setTimeDraft(weekday: Int? = null, hour: Int? = null, minute: Int? = null) {
        _state.update {
            it.copy(
                timeWeekday = weekday ?: it.timeWeekday,
                timeHour = hour ?: it.timeHour,
                timeMinute = minute ?: it.timeMinute,
            )
        }
    }

    // ── 筛选与草稿 ────────────────────────────────────────
    fun setKind(value: MediaKind) = _state.update { it.copy(kind = value) }

    fun setFilter(value: SeriesFilter) = _state.update { it.copy(filter = value) }

    fun setMovieFilter(value: MovieWatch) = _state.update { it.copy(movieFilter = value) }

    fun toggleDone() = _state.update { it.copy(showDone = !it.showDone) }

    fun updateDraft(block: (Draft) -> Unit) {
        val draft = _state.value.draft ?: return
        val next = draft.copy()
        block(next)
        _state.update { it.copy(draft = next) }
    }

    fun save() {
        val s = _state.value
        val draft = s.draft ?: return
        if (!s.canSave) {
            updateDraft { it.touched = true }
            return
        }
        val year = draft.year.trim().toIntOrNull() ?: s.now.year
        val note = draft.note.trim()

        val movieId = s.editingMovieId
        if (movieId != null) {
            val existing = library.movieById(movieId) ?: return
            library.updateMovie(
                existing.copy(
                    title = draft.title,
                    year = year,
                    runtime = draft.runtime.trim().toIntOrNull() ?: 0,
                    rating = draft.rating.trim().toDoubleOrNull() ?: 0.0,
                    note = note,
                )
            )
            commitData()
            openSavedDetail(movieId, isMovie = true)
            return
        }

        val total = draft.total.trim().toIntOrNull()?.coerceAtLeast(1) ?: 1
        val current = draft.current.trim().toIntOrNull() ?: 0
        val seriesId = s.editingSeriesId
        if (seriesId != null) {
            val existing = library.seriesById(seriesId) ?: return
            library.updateSeries(
                existing.copy(
                    kind = if (draft.kind == MediaKind.Movie) MediaKind.Anime else draft.kind,
                    title = draft.title,
                    year = year,
                    total = total,
                    current = current,
                    watch = draft.watch,
                    release = draft.release,
                    weekday = draft.weekday,
                    airTime = draft.airTime,
                    note = note,
                )
            )
            commitData()
            openSavedDetail(seriesId, isMovie = false)
            return
        }

        if (draft.kind == MediaKind.Movie) {
            val id = library.addMovie(
                title = draft.title,
                year = year,
                runtime = draft.runtime.trim().toIntOrNull() ?: 0,
                rating = draft.rating.trim().toDoubleOrNull() ?: 0.0,
            )
            library.updateMovie(library.movieById(id)!!.copy(note = note))
            commitData()
            openSavedDetail(id, isMovie = true)
        } else {
            val id = library.addSeries(
                kind = draft.kind,
                title = draft.title,
                year = year,
                total = total,
                current = current,
                watch = draft.watch,
                release = draft.release,
                weekday = draft.weekday,
                airTime = draft.airTime,
                note = note,
            )
            commitData()
            openSavedDetail(id, isMovie = false)
        }
    }

    private fun openSavedDetail(id: String, isMovie: Boolean) {
        _state.update {
            it.copy(
                screen = Screen.Detail,
                detailId = id,
                detailIsMovie = isMovie,
                detailReturn = when (it.formReturn) {
                    Screen.Detail -> it.detailReturn
                    else -> it.formReturn
                },
                draft = null,
                editingSeriesId = null,
                editingMovieId = null,
            )
        }
    }

    // ── 数据修改 ──────────────────────────────────────────
    fun bump(delta: Int) {
        val id = _state.value.detailId ?: return
        val prompt = library.stepSeriesProgress(id, delta)
        commitData()
        if (prompt) {
            _state.update { it.copy(pendingCompletionPrompt = id) }
        }
    }

    fun setSeriesWatch(value: SeriesWatch) {
        val id = _state.value.detailId ?: return
        if (value == SeriesWatch.Completed) {
            markCompleted(id)
            return
        }
        library.setSeriesWatch(id, value)
        commitData()
    }

    fun markCompleted(id: String) {
        library.markSeriesCompleted(id)
        commitData()
        _state.update { it.copy(pendingCompletionPrompt = null) }
        showToast("已标记为已看完")
    }

    fun moveBackToWatching() {
        val id = _state.value.detailId ?: return
        library.moveSeriesToWatching(id)
        commitData()
    }

    fun setMovieWatch(id: String, value: MovieWatch) {
        library.setMovieWatch(id, value)
        commitData()
    }

    fun deleteItem(id: String, isMovie: Boolean) {
        if (isMovie) library.deleteMovie(id) else library.deleteSeries(id)
        commitData()
        _state.update { it.copy(screen = it.detailReturn, detailId = null) }
    }

    fun clearCompletionPrompt() {
        _state.update { it.copy(pendingCompletionPrompt = null) }
    }

    // ── 设置与提示 ────────────────────────────────────────
    fun setFollowSystem(value: Boolean) {
        _state.update { it.copy(followSystem = value) }
        persist()
    }

    fun setDark(value: Boolean) {
        _state.update { it.copy(darkMode = value) }
        persist()
    }

    fun setReminder(value: Boolean) {
        _state.update { it.copy(reminder = value) }
        persist()
    }

    fun showToast(message: String) {
        _state.update { it.copy(toast = message) }
        viewModelScope.launch {
            delay(1900)
            _state.update { if (it.toast == message) it.copy(toast = null) else it }
        }
    }

    fun clearToast() {
        _state.update { it.copy(toast = null) }
    }

    fun refreshClock() {
        _state.update { it.copy(now = LocalDateTime.now()) }
    }

    // ── 备份 ──────────────────────────────────────────────
    fun exportBackup(): String = Backup.encode(library.series, library.movies)

    fun importBackup(raw: String): ImportResult =
        try {
            val summary = library.importBackup(Backup.decode(raw))
            commitData()
            ImportResult.Success(summary)
        } catch (error: Backup.BackupException) {
            ImportResult.Failure(error.message ?: "备份文件无法识别。")
        } catch (error: Exception) {
            ImportResult.Failure(error.message ?: "文件读取失败。")
        }

    // ── 内部 ──────────────────────────────────────────────
    private fun commitData() {
        _state.update {
            it.copy(
                series = library.series.toList(),
                movies = library.movies.toList(),
            )
        }
        persist()
    }

    private fun persist() {
        val s = _state.value
        store.save(
            PersistedState(
                series = library.series.toList(),
                movies = library.movies.toList(),
                followSystem = s.followSystem,
                darkMode = s.darkMode,
                reminder = s.reminder,
            )
        )
    }

    private fun parseHour(value: String): Int =
        value.substringBefore(":").toIntOrNull()?.coerceIn(0, 23) ?: 20

    private fun parseMinute(value: String): Int =
        value.substringAfter(":", "0").toIntOrNull()?.coerceIn(0, 59) ?: 0
}

private fun Tab.screen(): Screen = when (this) {
    Tab.Home -> Screen.Home
    Tab.Series -> Screen.Series
    Tab.Movies -> Screen.Movies
    Tab.Profile -> Screen.Profile
}