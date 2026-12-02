package com.chao.reeltrack.android.ui.screens

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.outlined.Movie
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.chao.reeltrack.android.data.MovieWatch
import com.chao.reeltrack.android.ui.MainViewModel
import com.chao.reeltrack.android.ui.RTCard
import com.chao.reeltrack.android.ui.RTEmpty
import com.chao.reeltrack.android.ui.RTRow
import com.chao.reeltrack.android.ui.RTSegmented
import com.chao.reeltrack.android.ui.RTTopBar
import com.chao.reeltrack.android.ui.RTType
import com.chao.reeltrack.android.ui.UiState

@Composable
fun MoviesScreen(state: UiState, viewModel: MainViewModel) {
    val c = MaterialTheme.colorScheme
    val planned = state.movieFilter == MovieWatch.Planned
    val list = state.movies.filter { it.watch == state.movieFilter }

    Column(Modifier.fillMaxSize()) {
        RTTopBar(title = "电影")
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
        ) {
            item {
                RTSegmented(
                    items = listOf("待看" to MovieWatch.Planned, "已看" to MovieWatch.Seen),
                    value = state.movieFilter,
                    onSelected = viewModel::setMovieFilter,
                )
                Spacer(Modifier.height(18.dp))
                if (list.isEmpty()) {
                    RTCard {
                        RTEmpty(
                            icon = Icons.Outlined.Movie,
                            title = if (planned) "待看列表是空的" else "还没有看过的电影",
                            description = if (planned) "添加一部想看的电影，它会出现在这里。" else "标记为已看后，电影会归档到这里。",
                            actionLabel = "添加电影",
                            onAction = { viewModel.openForm() },
                        )
                    }
                } else {
                    RTCard {
                        Column {
                            list.forEachIndexed { index, movie ->
                                if (index > 0) HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                                RTRow(
                                    title = movie.title,
                                    subtitle = "${movie.year} · ${movie.runtime} 分钟",
                                    trailing = {
                                        if (movie.rating > 0) {
                                            Row(verticalAlignment = Alignment.CenterVertically) {
                                                Icon(Icons.Filled.Star, contentDescription = null, tint = c.onSurface, modifier = Modifier.width(14.dp))
                                                Spacer(Modifier.width(4.dp))
                                                Text(movie.rating.toString(), style = RTType.num, color = c.onSurface)
                                            }
                                        }
                                    },
                                    onClick = { viewModel.openMovie(movie.id) },
                                )
                            }
                        }
                    }
                }
            }
            item { Spacer(Modifier.height(64.dp)) }
        }
    }
}