package com.chao.reeltrack.android.ui.screens

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.ExpandMore
import androidx.compose.material.icons.outlined.Tune
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.unit.dp
import com.chao.reeltrack.android.data.MediaKind
import com.chao.reeltrack.android.data.SeriesFilter
import com.chao.reeltrack.android.data.SeriesWatch
import com.chao.reeltrack.android.ui.MainViewModel
import com.chao.reeltrack.android.ui.RTBadge
import com.chao.reeltrack.android.ui.RTCard
import com.chao.reeltrack.android.ui.RTEmpty
import com.chao.reeltrack.android.ui.RTFilterChip
import com.chao.reeltrack.android.ui.RTRow
import com.chao.reeltrack.android.ui.RTSectionHeader
import com.chao.reeltrack.android.ui.RTSegmented
import com.chao.reeltrack.android.ui.RTTopBar
import com.chao.reeltrack.android.ui.RTWatchingRow
import com.chao.reeltrack.android.ui.RTType
import com.chao.reeltrack.android.ui.UiState

@Composable
fun SeriesScreen(state: UiState, viewModel: MainViewModel) {
    val c = MaterialTheme.colorScheme
    val list = state.series.filter { it.kind == state.kind }
    fun passes(release: com.chao.reeltrack.android.data.ReleaseState): Boolean = when (state.filter) {
        SeriesFilter.All -> true
        SeriesFilter.Releasing -> release == com.chao.reeltrack.android.data.ReleaseState.Releasing
        SeriesFilter.Finished -> release == com.chao.reeltrack.android.data.ReleaseState.Finished
    }
    val watching = list.filter { it.watch == SeriesWatch.Watching && passes(it.release) }
    val planned = list.filter { it.watch == SeriesWatch.Planned && passes(it.release) }
    val done = list.filter { it.watch == SeriesWatch.Completed && passes(it.release) }
    val empty = watching.isEmpty() && planned.isEmpty() && done.isEmpty()

    Column(Modifier.fillMaxSize()) {
        RTTopBar(title = "追剧")
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
        ) {
            item {
                RTSegmented(
                    items = listOf("动漫" to MediaKind.Anime, "美剧" to MediaKind.Tv),
                    value = state.kind,
                    onSelected = viewModel::setKind,
                )
                Spacer(Modifier.height(12.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    RTFilterChip("全部", state.filter == SeriesFilter.All) {
                        viewModel.setFilter(SeriesFilter.All)
                    }
                    RTFilterChip("更新中", state.filter == SeriesFilter.Releasing) {
                        viewModel.setFilter(SeriesFilter.Releasing)
                    }
                    RTFilterChip("已完结", state.filter == SeriesFilter.Finished) {
                        viewModel.setFilter(SeriesFilter.Finished)
                    }
                }
                Spacer(Modifier.height(18.dp))
            }

            if (empty) {
                item {
                    RTCard {
                        RTEmpty(
                            icon = Icons.Outlined.Tune,
                            title = "没有符合条件的作品",
                            description = "当前的更新状态筛选下没有内容，换个条件试试。",
                            actionLabel = "清除筛选",
                            onAction = { viewModel.setFilter(SeriesFilter.All) },
                        )
                    }
                }
            }

            if (watching.isNotEmpty()) {
                item {
                    RTSectionHeader("正在观看", count = watching.size)
                    RTCard {
                        Column {
                            watching.forEachIndexed { index, item ->
                                if (index > 0) HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                                RTWatchingRow(
                                    title = item.title,
                                    release = item.release,
                                    current = item.current,
                                    total = item.total,
                                    onClick = { viewModel.openSeries(item.id) },
                                )
                            }
                        }
                    }
                    Spacer(Modifier.height(18.dp))
                }
            }

            if (planned.isNotEmpty()) {
                item {
                    RTSectionHeader("待看", count = planned.size)
                    RTCard {
                        Column {
                            planned.forEachIndexed { index, item ->
                                if (index > 0) HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                                RTRow(
                                    title = item.title,
                                    subtitle = "${item.total} 集 · ${item.release.label}",
                                    tight = true,
                                    onClick = { viewModel.openSeries(item.id) },
                                )
                            }
                        }
                    }
                    Spacer(Modifier.height(18.dp))
                }
            }

            if (done.isNotEmpty()) {
                item {
                    val rotation by animateFloatAsState(if (state.showDone) 180f else 0f, label = "done-chevron")
                    RTCard {
                        Column {
                            RTRow(
                                title = "已看完",
                                trailing = {
                                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                        RTBadge(done.size.toString())
                                        Icon(
                                            Icons.Outlined.ExpandMore,
                                            contentDescription = null,
                                            tint = c.onSurfaceVariant,
                                            modifier = Modifier.rotate(rotation),
                                        )
                                    }
                                },
                                onClick = viewModel::toggleDone,
                            )
                            if (state.showDone) {
                                HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                                done.forEachIndexed { index, item ->
                                    if (index > 0) HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                                    RTRow(
                                        title = item.title,
                                        value = "${item.total} 集",
                                        tight = true,
                                        onClick = { viewModel.openSeries(item.id) },
                                    )
                                }
                            }
                        }
                    }
                }
            }

            item { Spacer(Modifier.height(64.dp)) }
        }
    }
}