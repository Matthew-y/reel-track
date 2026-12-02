package com.chao.reeltrack.android.ui.screens

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Check
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.ExpandMore
import androidx.compose.material.icons.outlined.ChevronRight
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.chao.reeltrack.android.data.MediaKind
import com.chao.reeltrack.android.data.ReleaseState
import com.chao.reeltrack.android.data.SeriesWatch
import com.chao.reeltrack.android.ui.MainViewModel
import com.chao.reeltrack.android.ui.RTFieldLabel
import com.chao.reeltrack.android.ui.RTIconButton
import com.chao.reeltrack.android.ui.RTSegmented
import com.chao.reeltrack.android.ui.RTTextField
import com.chao.reeltrack.android.ui.RTTopBar
import com.chao.reeltrack.android.ui.RTType
import com.chao.reeltrack.android.ui.UiState

@Composable
fun FormScreen(state: UiState, viewModel: MainViewModel) {
    val draft = state.draft ?: return
    val c = MaterialTheme.colorScheme

    Column(Modifier.fillMaxSize()) {
        RTTopBar(
            title = if (state.isEditing) "编辑作品" else "添加作品",
            leading = { RTIconButton(Icons.Outlined.Close, "关闭", viewModel::closeForm) },
            actions = {
                TextButton(onClick = viewModel::save, enabled = state.canSave) {
                    Text(
                        "保存",
                        style = RTType.button,
                        color = if (state.canSave) c.primary else c.onSurfaceVariant.copy(alpha = 0.38f),
                    )
                }
            },
        )
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
        ) {
            item {
                RTTextField(
                    value = draft.title,
                    onValueChange = { value -> viewModel.updateDraft { it.title = value } },
                    label = "作品名称",
                    placeholder = "输入名称",
                    required = true,
                    error = if (draft.touched && draft.title.trim().isEmpty()) "请填写作品名称后保存" else null,
                )
                Spacer(Modifier.height(22.dp))
                RTFieldLabel("类型") {
                    val kindItems = when {
                        state.editingMovieId != null -> listOf("电影" to MediaKind.Movie)
                        state.editingSeriesId != null -> listOf(
                            "动漫" to MediaKind.Anime,
                            "美剧" to MediaKind.Tv,
                        )
                        else -> listOf(
                            "动漫" to MediaKind.Anime,
                            "美剧" to MediaKind.Tv,
                            "电影" to MediaKind.Movie,
                        )
                    }
                    RTSegmented(
                        items = kindItems,
                        value = draft.kind,
                        onSelected = { value -> viewModel.updateDraft { it.kind = value } },
                    )
                }
                Spacer(Modifier.height(22.dp))
                RTTextField(
                    value = draft.year,
                    onValueChange = { value -> viewModel.updateDraft { it.year = value } },
                    label = "上映年份",
                    placeholder = "例如 2024",
                    keyboardType = KeyboardType.Number,
                )
                Spacer(Modifier.height(22.dp))

                if (draft.kind == MediaKind.Movie) {
                    FormSection("电影信息") {
                        RTTextField(
                            value = draft.runtime,
                            onValueChange = { value -> viewModel.updateDraft { it.runtime = value } },
                            label = "时长（分钟）",
                            placeholder = "例如 166",
                            keyboardType = KeyboardType.Number,
                        )
                        Spacer(Modifier.height(22.dp))
                        RTTextField(
                            value = draft.rating,
                            onValueChange = { value -> viewModel.updateDraft { it.rating = value } },
                            label = "个人评分（可选）",
                            placeholder = "0 – 5",
                            keyboardType = KeyboardType.Decimal,
                        )
                    }
                } else {
                    FormSection("剧集信息") {
                        RTTextField(
                            value = draft.total,
                            onValueChange = { value -> viewModel.updateDraft { it.total = value } },
                            label = "总集数",
                            placeholder = "例如 24",
                            keyboardType = KeyboardType.Number,
                        )
                        Spacer(Modifier.height(22.dp))
                        RTTextField(
                            value = draft.current,
                            onValueChange = { value -> viewModel.updateDraft { it.current = value } },
                            label = "已观看",
                            placeholder = "0",
                            keyboardType = KeyboardType.Number,
                        )
                        Spacer(Modifier.height(22.dp))
                        WatchSelect(
                            value = draft.watch,
                            onSelected = { value -> viewModel.updateDraft { it.watch = value } },
                        )
                        Spacer(Modifier.height(22.dp))
                        RTFieldLabel("作品更新状态") {
                            RTSegmented(
                                items = listOf(
                                    "更新中" to ReleaseState.Releasing,
                                    "已完结" to ReleaseState.Finished,
                                ),
                                value = draft.release,
                                onSelected = { value -> viewModel.updateDraft { it.release = value } },
                            )
                        }
                        Spacer(Modifier.height(22.dp))
                        if (draft.release == ReleaseState.Releasing) {
                            TimeTrigger(
                                text = com.chao.reeltrack.android.data.weekdayNames[draft.weekday - 1] + " · " + draft.airTime,
                                onTap = viewModel::openTime,
                            )
                        } else {
                            Text(
                                "已完结的作品不需要设置更新时间。",
                                style = RTType.help,
                                color = c.onSurfaceVariant,
                            )
                        }
                    }
                }

                Spacer(Modifier.height(22.dp))
                RTTextField(
                    value = draft.note,
                    onValueChange = { value -> viewModel.updateDraft { it.note = value } },
                    label = "备注",
                    placeholder = "可选",
                    singleLine = false,
                    minLines = 3,
                )
                Spacer(Modifier.height(12.dp))
            }
        }
    }
}

@Composable
private fun FormSection(title: String, content: @Composable ColumnScope.() -> Unit) {
    val c = MaterialTheme.colorScheme
    Column {
        HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
        Spacer(Modifier.height(22.dp))
        Text(title, style = RTType.label.copy(letterSpacing = 0.72.sp), color = c.onSurfaceVariant)
        Spacer(Modifier.height(22.dp))
        Column(content = content)
    }
}

@Composable
private fun WatchSelect(value: SeriesWatch, onSelected: (SeriesWatch) -> Unit) {
    val c = MaterialTheme.colorScheme
    var expanded by remember { mutableStateOf(false) }
    Column {
        RTFieldLabel("个人观看状态") {
            androidx.compose.foundation.layout.Box {
                Column {
                    Surface(
                        modifier = Modifier.fillMaxWidth(),
                        shape = androidx.compose.foundation.shape.RoundedCornerShape(topStart = 4.dp, topEnd = 4.dp),
                        color = c.surfaceContainerHighest,
                        onClick = { expanded = true },
                    ) {
                        Row(
                            Modifier.height(56.dp).padding(horizontal = 16.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Text(value.label, fontSize = 16.sp, color = c.onSurface, modifier = Modifier.weight(1f))
                            Icon(Icons.Outlined.ExpandMore, contentDescription = null, tint = c.onSurfaceVariant)
                        }
                    }
                    HorizontalDivider(thickness = 1.dp, color = c.onSurfaceVariant)
                }
                DropdownMenu(
                    expanded = expanded,
                    onDismissRequest = { expanded = false },
                ) {
                    SeriesWatch.entries.forEach { watch ->
                        DropdownMenuItem(
                            text = { Text(watch.label, style = RTType.body) },
                            onClick = {
                                expanded = false
                                onSelected(watch)
                            },
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun TimeTrigger(text: String, onTap: () -> Unit) {
    val c = MaterialTheme.colorScheme
    RTFieldLabel("更新时间") {
        Column {
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = androidx.compose.foundation.shape.RoundedCornerShape(topStart = 4.dp, topEnd = 4.dp),
                color = c.surfaceContainerHighest,
                onClick = onTap,
            ) {
                Row(
                    Modifier.height(56.dp).padding(horizontal = 16.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(text, fontSize = 16.sp, color = c.onSurface, modifier = Modifier.weight(1f))
                    Icon(Icons.Outlined.ChevronRight, contentDescription = null, tint = c.onSurfaceVariant)
                }
            }
            HorizontalDivider(thickness = 1.dp, color = c.onSurfaceVariant)
            Spacer(Modifier.height(7.dp))
            Text(
                "每周更新，用于「即将更新」排序。观看进度不在这里改。",
                style = RTType.help,
                color = c.onSurfaceVariant,
            )
        }
    }
}