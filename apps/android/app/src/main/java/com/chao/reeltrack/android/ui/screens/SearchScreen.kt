package com.chao.reeltrack.android.ui.screens

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.ArrowBack
import androidx.compose.material.icons.outlined.Inbox
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.unit.dp
import com.chao.reeltrack.android.data.MediaKind
import com.chao.reeltrack.android.data.Series
import com.chao.reeltrack.android.ui.MainViewModel
import com.chao.reeltrack.android.ui.RTCard
import com.chao.reeltrack.android.ui.RTEmpty
import com.chao.reeltrack.android.ui.RTIconButton
import com.chao.reeltrack.android.ui.RTRow
import com.chao.reeltrack.android.ui.RTSearchField
import com.chao.reeltrack.android.ui.RTSectionHeader
import com.chao.reeltrack.android.ui.UiState

@Composable
fun SearchScreen(state: UiState, viewModel: MainViewModel) {
    val c = MaterialTheme.colorScheme
    val focusRequester = remember { FocusRequester() }
    LaunchedEffect(Unit) { focusRequester.requestFocus() }

    val query = state.searchQuery.trim()
    val anime = if (query.isEmpty()) emptyList() else state.series.filter {
        it.kind == MediaKind.Anime && it.title.contains(query, ignoreCase = true)
    }
    val tv = if (query.isEmpty()) emptyList() else state.series.filter {
        it.kind == MediaKind.Tv && it.title.contains(query, ignoreCase = true)
    }
    val movies = if (query.isEmpty()) emptyList() else state.movies.filter {
        it.title.contains(query, ignoreCase = true)
    }

    Column(Modifier.fillMaxSize()) {
        Row(
            Modifier.fillMaxWidth().heightIn(min = 64.dp).padding(start = 4.dp, top = 8.dp, end = 12.dp, bottom = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            RTIconButton(Icons.AutoMirrored.Outlined.ArrowBack, "返回", viewModel::closeSearch)
            Spacer(Modifier.width(4.dp))
            RTSearchField(
                value = state.searchQuery,
                onValueChange = viewModel::setQuery,
                onClear = { viewModel.setQuery("") },
                modifier = Modifier.weight(1f),
                focusRequester = focusRequester,
            )
        }
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
        ) {
            when {
                query.isEmpty() -> item {
                    RTEmpty(
                        icon = Icons.Outlined.Search,
                        title = "输入作品名称开始搜索",
                        description = "动漫、美剧与电影一起搜，按标题匹配。",
                    )
                }
                anime.isEmpty() && tv.isEmpty() && movies.isEmpty() -> item {
                    RTEmpty(
                        icon = Icons.Outlined.Inbox,
                        title = "没有找到「$query」",
                        description = "换个关键词，或检查作品名称是否完整。",
                    )
                }
                else -> {
                    if (anime.isNotEmpty()) {
                        item {
                            ResultGroup(
                                title = "动漫",
                                items = anime,
                                onOpen = { viewModel.openSeries(it.id) },
                            )
                            Spacer(Modifier.height(20.dp))
                        }
                    }
                    if (tv.isNotEmpty()) {
                        item {
                            ResultGroup(
                                title = "美剧",
                                items = tv,
                                onOpen = { viewModel.openSeries(it.id) },
                            )
                            Spacer(Modifier.height(20.dp))
                        }
                    }
                    if (movies.isNotEmpty()) {
                        item {
                            RTSectionHeader("电影", count = movies.size)
                            RTCard {
                                Column {
                                    movies.forEachIndexed { index, movie ->
                                        if (index > 0) {
                                            HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                                        }
                                        RTRow(
                                            title = movie.title,
                                            subtitle = "电影 · ${movie.year} · ${movie.runtime} 分钟",
                                            tight = true,
                                            onClick = { viewModel.openMovie(movie.id) },
                                        )
                                    }
                                }
                            }
                        }
                    }
                }
            }
            item { Spacer(Modifier.height(24.dp)) }
        }
    }
}

@Composable
private fun ResultGroup(title: String, items: List<Series>, onOpen: (Series) -> Unit) {
    val c = MaterialTheme.colorScheme
    RTSectionHeader(title, count = items.size)
    RTCard {
        Column {
            items.forEachIndexed { index, series ->
                if (index > 0) {
                    HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                }
                RTRow(
                    title = series.title,
                    subtitle = "${series.kind.label} · ${series.year} · ${series.total} 集",
                    tight = true,
                    onClick = { onOpen(series) },
                )
            }
        }
    }
}