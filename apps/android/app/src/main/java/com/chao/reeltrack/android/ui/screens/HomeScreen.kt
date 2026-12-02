package com.chao.reeltrack.android.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.chao.reeltrack.android.data.SeriesWatch
import com.chao.reeltrack.android.ui.MainViewModel
import com.chao.reeltrack.android.ui.RTBadge
import com.chao.reeltrack.android.ui.RTBadgeTone
import com.chao.reeltrack.android.ui.RTCard
import com.chao.reeltrack.android.ui.RTIconButton
import com.chao.reeltrack.android.ui.RTRow
import com.chao.reeltrack.android.ui.RTSectionHeader
import com.chao.reeltrack.android.ui.RTTopBar
import com.chao.reeltrack.android.ui.RTWatchingRow
import com.chao.reeltrack.android.ui.RTType
import com.chao.reeltrack.android.ui.UiState

@Composable
fun HomeScreen(state: UiState, viewModel: MainViewModel) {
    val c = MaterialTheme.colorScheme
    val watching = state.watching
    val upcoming = state.upcoming
    val planned = state.plannedSeries
    val doneSeries = state.series.count { it.watch == SeriesWatch.Completed }

    Column(Modifier.fillMaxSize()) {
        RTTopBar(
            title = "我的影视",
            actions = {
                RTIconButton(Icons.Outlined.Search, "搜索", viewModel::openSearch)
            },
        )
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
        ) {
            item {
                RTCard {
                    Row(Modifier.height(IntrinsicSize.Min)) {
                        StatCell(watching.size.toString(), "正在追", Modifier.weight(1f))
                        VerticalRule()
                        StatCell(state.plannedCount.toString(), "待看", Modifier.weight(1f))
                        VerticalRule()
                        StatCell(doneSeries.toString(), "剧集看完", Modifier.weight(1f))
                        VerticalRule()
                        StatCell(state.movieSeen.toString(), "电影已看", Modifier.weight(1f))
                    }
                }
            }
            item {
                Spacer(Modifier.height(20.dp))
                RTSectionHeader(
                    "正在观看",
                    count = watching.size,
                    actionLabel = "全部",
                    onAction = { viewModel.switchTab(com.chao.reeltrack.android.ui.Tab.Series) },
                )
                RTCard {
                    Column {
                        watching.take(3).forEachIndexed { index, series ->
                            if (index > 0) HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                            RTWatchingRow(
                                title = series.title,
                                release = series.release,
                                current = series.current,
                                total = series.total,
                                onClick = { viewModel.openSeries(series.id) },
                            )
                        }
                    }
                }
            }
            item {
                Spacer(Modifier.height(20.dp))
                RTSectionHeader("即将更新")
                RTCard {
                    Column {
                        upcoming.take(3).forEachIndexed { index, series ->
                            if (index > 0) HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                            RTRow(
                                title = series.title,
                                subtitle = "${series.kind.label} · 第 ${series.current} 集",
                                tight = true,
                                trailing = {
                                    Text(
                                        series.nextUpdateText(state.now).orEmpty(),
                                        style = RTType.num,
                                        color = c.primary,
                                    )
                                },
                                onClick = { viewModel.openSeries(series.id) },
                            )
                        }
                    }
                }
            }
            item {
                Spacer(Modifier.height(20.dp))
                RTSectionHeader(
                    "待看",
                    count = planned.size,
                    actionLabel = "全部",
                    onAction = { viewModel.switchTab(com.chao.reeltrack.android.ui.Tab.Series) },
                )
                RTCard {
                    Column {
                        planned.take(2).forEachIndexed { index, series ->
                            if (index > 0) HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                            RTRow(
                                title = series.title,
                                subtitle = "${series.kind.label} · ${series.total} 集",
                                tight = true,
                                trailing = { RTBadge("待看", RTBadgeTone.Neutral) },
                                onClick = { viewModel.openSeries(series.id) },
                            )
                        }
                    }
                }
            }
            item { Spacer(Modifier.height(64.dp)) }
        }
    }
}

@Composable
private fun StatCell(value: String, label: String, modifier: Modifier = Modifier) {
    val c = MaterialTheme.colorScheme
    Column(
        modifier.padding(vertical = 16.dp).fillMaxHeight(),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text(value, style = RTType.statNum, color = c.onSurface)
        Spacer(Modifier.height(3.dp))
        Text(label, style = RTType.help.copy(fontSize = 11.sp), color = c.onSurfaceVariant)
    }
}

@Composable
private fun VerticalRule() {
    Box(
        Modifier
            .width(1.dp)
            .fillMaxHeight()
            .background(MaterialTheme.colorScheme.outlineVariant),
    )
}