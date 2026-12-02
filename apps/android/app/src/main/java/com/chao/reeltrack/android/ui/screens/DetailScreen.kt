package com.chao.reeltrack.android.ui.screens

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.outlined.Add
import androidx.compose.material.icons.automirrored.outlined.ArrowBack
import androidx.compose.material.icons.outlined.Check
import androidx.compose.material.icons.outlined.Delete
import androidx.compose.material.icons.outlined.Edit
import androidx.compose.material.icons.outlined.MoreVert
import androidx.compose.material.icons.outlined.Remove
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.chao.reeltrack.android.data.Movie
import com.chao.reeltrack.android.data.MovieWatch
import com.chao.reeltrack.android.data.Series
import com.chao.reeltrack.android.data.SeriesWatch
import com.chao.reeltrack.android.data.weekdayName
import com.chao.reeltrack.android.ui.MainViewModel
import com.chao.reeltrack.android.ui.RTActionGroup
import com.chao.reeltrack.android.ui.RTActionRow
import com.chao.reeltrack.android.ui.RTAlert
import com.chao.reeltrack.android.ui.RTBadge
import com.chao.reeltrack.android.ui.RTBadgeTone
import com.chao.reeltrack.android.ui.RTButton
import com.chao.reeltrack.android.ui.RTButtonVariant
import com.chao.reeltrack.android.ui.RTCard
import com.chao.reeltrack.android.ui.RTIconButton
import com.chao.reeltrack.android.ui.RTKeyValueRow
import com.chao.reeltrack.android.ui.RTProgress
import com.chao.reeltrack.android.ui.RTReleaseBadge
import com.chao.reeltrack.android.ui.RTSectionHeader
import com.chao.reeltrack.android.ui.RTSegmented
import com.chao.reeltrack.android.ui.RTSheet
import com.chao.reeltrack.android.ui.RTTopBar
import com.chao.reeltrack.android.ui.RTType
import com.chao.reeltrack.android.ui.UiState

@Composable
fun DetailScreen(state: UiState, viewModel: MainViewModel) {
    val series = state.detailSeries
    val movie = state.detailMovie
    if (series == null && movie == null) {
        Column(Modifier.fillMaxSize()) {
            RTTopBar(
                title = "详情",
                leading = { RTIconButton(Icons.AutoMirrored.Outlined.ArrowBack, "返回", viewModel::back) },
            )
        }
        return
    }

    val id = series?.id ?: movie!!.id
    val isMovie = series == null
    val title = series?.title ?: movie!!.title
    var showMore by remember { mutableStateOf(false) }
    var confirmDelete by remember { mutableStateOf(false) }
    var confirmComplete by remember { mutableStateOf(false) }

    Column(Modifier.fillMaxSize()) {
        RTTopBar(
            title = title,
            leading = { RTIconButton(Icons.AutoMirrored.Outlined.ArrowBack, "返回", viewModel::back) },
            actions = { RTIconButton(Icons.Outlined.MoreVert, "更多操作", onClick = { showMore = true }) },
        )
        LazyColumn(
            modifier = Modifier.fillMaxSize().navigationBarsPadding(),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
        ) {
            item {
                if (series != null) {
                    SeriesBody(
                        series = series,
                        percentText = "${series.percent}%",
                        updateText = series.nextUpdateText(state.now).orEmpty(),
                        onProgress = viewModel::bump,
                        onStatus = { value ->
                            when {
                                value == SeriesWatch.Completed && series.watch != SeriesWatch.Completed ->
                                    confirmComplete = true
                                value == SeriesWatch.Watching && series.watch == SeriesWatch.Completed ->
                                    viewModel.moveBackToWatching()
                                else -> viewModel.setSeriesWatch(value)
                            }
                        },
                        onEdit = { viewModel.openForm(seriesId = series.id) },
                        onDelete = { confirmDelete = true },
                        onComplete = { confirmComplete = true },
                    )
                } else {
                    MovieBody(
                        movie = movie!!,
                        onStatus = { viewModel.setMovieWatch(movie.id, it) },
                        onMark = {
                            viewModel.setMovieWatch(
                                movie.id,
                                if (movie.watch == MovieWatch.Seen) MovieWatch.Planned else MovieWatch.Seen,
                            )
                        },
                        onEdit = { viewModel.openForm(movieId = movie.id) },
                        onDelete = { confirmDelete = true },
                    )
                }
            }
        }
    }

    if (showMore) {
        RTSheet(onDismiss = { showMore = false }, title = title) {
            RTActionGroup {
                RTActionRow("编辑信息", Icons.Outlined.Edit) {
                    showMore = false
                    if (isMovie) viewModel.openForm(movieId = id) else viewModel.openForm(seriesId = id)
                }
                HorizontalDivider(thickness = 1.dp, color = MaterialTheme.colorScheme.outlineVariant)
                if (isMovie) {
                    val planned = movie!!.watch == MovieWatch.Planned
                    RTActionRow(if (planned) "标记为已看" else "移回待看", Icons.Outlined.Check) {
                        showMore = false
                        viewModel.setMovieWatch(
                            id,
                            if (planned) MovieWatch.Seen else MovieWatch.Planned,
                        )
                    }
                } else if (series.watch != SeriesWatch.Completed) {
                    RTActionRow("标记为已看完", Icons.Outlined.Check) {
                        showMore = false
                        confirmComplete = true
                    }
                }
                HorizontalDivider(thickness = 1.dp, color = MaterialTheme.colorScheme.outlineVariant)
                RTActionRow("删除作品", Icons.Outlined.Delete, danger = true) {
                    showMore = false
                    confirmDelete = true
                }
            }
        }
    }

    if (confirmComplete) {
        RTAlert(
            title = "标记为已看完？",
            message = "《${series?.title.orEmpty()}》会移到「已看完」，进度更新为 ${series?.total ?: 0} / ${series?.total ?: 0} 集。",
            confirmLabel = "确认",
            onConfirm = {
                confirmComplete = false
                viewModel.markCompleted(id)
            },
            onDismiss = { confirmComplete = false },
        )
    }

    if (confirmDelete) {
        RTAlert(
            title = "删除《$title》？",
            message = "删除后无法恢复，观看进度与更新时间也会一起清除。",
            confirmLabel = "删除",
            destructive = true,
            onConfirm = {
                confirmDelete = false
                viewModel.deleteItem(id, isMovie)
            },
            onDismiss = { confirmDelete = false },
        )
    }
}

@Composable
private fun SeriesBody(
    series: Series,
    percentText: String,
    updateText: String,
    onProgress: (Int) -> Unit,
    onStatus: (SeriesWatch) -> Unit,
    onEdit: () -> Unit,
    onDelete: () -> Unit,
    onComplete: () -> Unit,
) {
    val c = MaterialTheme.colorScheme
    val done = series.watch == SeriesWatch.Completed

    Column(Modifier.fillMaxWidth()) {
        RTCard(padding = PaddingValues(16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                RTBadge(series.kind.label, RTBadgeTone.Neutral)
                Spacer(Modifier.width(8.dp))
                RTReleaseBadge(series.release)
                Spacer(Modifier.weight(1f))
                Text(series.year.toString(), style = RTType.sub, color = c.onSurfaceVariant)
            }
            Spacer(Modifier.height(10.dp))
            Text(series.title, style = RTType.detailTitle, color = c.onSurface)
            Spacer(Modifier.height(7.dp))
            Text("共 ${series.total} 集", style = RTType.sub, color = c.onSurfaceVariant)
        }
        Spacer(Modifier.height(16.dp))

        RTCard(padding = PaddingValues(16.dp)) {
            Text("观看状态", style = RTType.label, color = c.onSurfaceVariant)
            Spacer(Modifier.height(12.dp))
            RTSegmented(
                items = listOf(
                    "待看" to SeriesWatch.Planned,
                    "正在追" to SeriesWatch.Watching,
                    "已看完" to SeriesWatch.Completed,
                ),
                value = series.watch,
                onSelected = onStatus,
            )
        }
        Spacer(Modifier.height(16.dp))

        RTCard(padding = PaddingValues(16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("观看进度", style = RTType.label, color = c.onSurfaceVariant, modifier = Modifier.weight(1f))
                Text(percentText, style = RTType.num, color = c.onSurface)
            }
            Spacer(Modifier.height(14.dp))
            Row(
                Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                StepButton(Icons.Outlined.Remove, series.current > 0) { onProgress(-1) }
                Row(verticalAlignment = Alignment.Bottom) {
                    Text(series.current.toString(), style = RTType.bigNum, color = c.onSurface)
                    Spacer(Modifier.width(6.dp))
                    Text(
                        "/ ${series.total}",
                        style = RTType.listTitle,
                        color = c.onSurfaceVariant,
                        modifier = Modifier.padding(bottom = 5.dp),
                    )
                }
                StepButton(Icons.Outlined.Add, series.current < series.total) { onProgress(1) }
            }
            Spacer(Modifier.height(14.dp))
            RTProgress(series.percent / 100f)
        }
        Spacer(Modifier.height(20.dp))

        RTSectionHeader("更新信息")
        RTCard {
            Column {
                RTKeyValueRow("更新状态", series.release.label)
                RowDivider()
                RTKeyValueRow("总集数", "${series.total} 集")
                if (series.weekday != null) {
                    RowDivider()
                    RTKeyValueRow(
                        "更新时间",
                        "${weekdayName(series.weekday)} · ${series.airTime.orEmpty()}",
                    )
                    RowDivider()
                    RTKeyValueRow("下次更新", updateText, emphasized = true)
                }
            }
        }
        Spacer(Modifier.height(20.dp))

        RTButton(
            label = if (done) "已看完" else "标记为已看完",
            onClick = onComplete,
            enabled = !done,
            modifier = Modifier.fillMaxWidth(),
            height = 48.dp,
        )
        Spacer(Modifier.height(10.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            RTButton(
                "编辑信息",
                onEdit,
                modifier = Modifier.weight(1f),
                variant = RTButtonVariant.Outlined,
                height = 44.dp,
                icon = Icons.Outlined.Edit,
            )
            OutlinedButton(
                onClick = onDelete,
                modifier = Modifier.weight(1f).height(44.dp),
                shape = CircleShape,
                colors = ButtonDefaults.outlinedButtonColors(contentColor = c.error),
            ) {
                Icon(Icons.Outlined.Delete, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
                Text("删除", style = RTType.button)
            }
        }
        Spacer(Modifier.height(24.dp))
    }
}

@Composable
private fun MovieBody(
    movie: Movie,
    onStatus: (MovieWatch) -> Unit,
    onMark: () -> Unit,
    onEdit: () -> Unit,
    onDelete: () -> Unit,
) {
    val c = MaterialTheme.colorScheme
    val seen = movie.watch == MovieWatch.Seen

    Column(Modifier.fillMaxWidth()) {
        RTCard(padding = PaddingValues(16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                RTBadge("电影", RTBadgeTone.Neutral)
                Spacer(Modifier.width(8.dp))
                Text(movie.year.toString(), style = RTType.sub, color = c.onSurfaceVariant)
            }
            Spacer(Modifier.height(10.dp))
            Text(movie.title, style = RTType.detailTitle, color = c.onSurface)
        }
        Spacer(Modifier.height(16.dp))

        RTCard(padding = PaddingValues(16.dp)) {
            Text("观看状态", style = RTType.label, color = c.onSurfaceVariant)
            Spacer(Modifier.height(12.dp))
            RTSegmented(
                items = listOf("待看" to MovieWatch.Planned, "已看" to MovieWatch.Seen),
                value = movie.watch,
                onSelected = onStatus,
            )
        }
        Spacer(Modifier.height(16.dp))

        RTCard {
            Column {
                RTKeyValueRow("上映年份", movie.year.toString())
                RowDivider()
                RTKeyValueRow("时长", "${movie.runtime} 分钟")
                RowDivider()
                Row(
                    Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 14.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text("我的评分", style = RTType.sub, color = c.onSurfaceVariant, modifier = Modifier.weight(1f))
                    if (movie.rating > 0) {
                        Icon(Icons.Filled.Star, contentDescription = null, tint = c.onSurface, modifier = Modifier.size(15.dp))
                        Spacer(Modifier.width(5.dp))
                        Text(movie.rating.toString(), style = RTType.value, color = c.onSurface)
                    } else {
                        Text("未评分", style = RTType.sub, color = c.onSurfaceVariant)
                    }
                }
            }
        }
        Spacer(Modifier.height(20.dp))

        RTButton(
            label = if (seen) "移回待看" else "标记为已看",
            onClick = onMark,
            modifier = Modifier.fillMaxWidth(),
            variant = if (seen) RTButtonVariant.Outlined else RTButtonVariant.Filled,
            height = 48.dp,
        )
        Spacer(Modifier.height(10.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            RTButton(
                "编辑信息",
                onEdit,
                modifier = Modifier.weight(1f),
                variant = RTButtonVariant.Outlined,
                height = 44.dp,
                icon = Icons.Outlined.Edit,
            )
            OutlinedButton(
                onClick = onDelete,
                modifier = Modifier.weight(1f).height(44.dp),
                shape = CircleShape,
                colors = ButtonDefaults.outlinedButtonColors(contentColor = c.error),
            ) {
                Icon(Icons.Outlined.Delete, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
                Text("删除", style = RTType.button)
            }
        }
        Spacer(Modifier.height(24.dp))
    }
}

@Composable
private fun StepButton(icon: ImageVector, enabled: Boolean, onClick: () -> Unit) {
    val c = MaterialTheme.colorScheme
    Surface(
        shape = CircleShape,
        color = if (enabled) c.secondaryContainer else c.surfaceContainerHighest,
        contentColor = if (enabled) c.onSecondaryContainer else c.onSurfaceVariant,
        modifier = Modifier.size(48.dp).clickable(enabled = enabled, onClick = onClick),
    ) {
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            Icon(icon, contentDescription = null, modifier = Modifier.size(24.dp))
        }
    }
}

@Composable
private fun RowDivider() {
    HorizontalDivider(thickness = 1.dp, color = MaterialTheme.colorScheme.outlineVariant)
}