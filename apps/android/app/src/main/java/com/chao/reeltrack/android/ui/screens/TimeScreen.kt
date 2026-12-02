package com.chao.reeltrack.android.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.chao.reeltrack.android.data.weekdayNames
import com.chao.reeltrack.android.ui.MainViewModel
import com.chao.reeltrack.android.ui.RTCard
import com.chao.reeltrack.android.ui.RTIconButton
import com.chao.reeltrack.android.ui.RTSectionHeader
import com.chao.reeltrack.android.ui.RTTopBar
import com.chao.reeltrack.android.ui.RTType
import com.chao.reeltrack.android.ui.UiState
import kotlin.math.roundToInt

@Composable
fun TimeScreen(state: UiState, viewModel: MainViewModel) {
    val c = MaterialTheme.colorScheme
    Column(Modifier.fillMaxSize()) {
        RTTopBar(
            title = "更新时间",
            leading = { RTIconButton(Icons.Outlined.Close, "取消", viewModel::cancelTime) },
            actions = {
                TextButton(onClick = viewModel::confirmTime) {
                    Text("完成", style = RTType.button, color = c.primary)
                }
            },
        )
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
        ) {
            item {
                RTCard(padding = PaddingValues(16.dp)) {
                    Text(
                        String.format(java.util.Locale.ROOT, "%02d:%02d", state.timeHour, state.timeMinute),
                        style = RTType.bigNum,
                        color = c.onSurface,
                        modifier = Modifier.fillMaxWidth(),
                        textAlign = androidx.compose.ui.text.style.TextAlign.Center,
                    )
                    Spacer(Modifier.height(4.dp))
                    Box(Modifier.fillMaxWidth().height(176.dp)) {
                        Box(
                            Modifier
                                .fillMaxWidth()
                                .padding(horizontal = 8.dp)
                                .offset(y = 66.dp)
                                .height(44.dp)
                                .background(c.secondaryContainer, RoundedCornerShape(12.dp)),
                        )
                        Row(Modifier.fillMaxSize(), verticalAlignment = Alignment.CenterVertically) {
                            TimeWheel(
                                count = 24,
                                value = state.timeHour,
                                onChanged = { viewModel.setTimeDraft(hour = it) },
                                modifier = Modifier.weight(1f),
                            )
                            Text(":", style = RTType.timeNum, color = c.onSurfaceVariant)
                            TimeWheel(
                                count = 60,
                                value = state.timeMinute,
                                onChanged = { viewModel.setTimeDraft(minute = it) },
                                modifier = Modifier.weight(1f),
                            )
                        }
                    }
                }
                Spacer(Modifier.height(20.dp))
                RTSectionHeader("每周更新日")
                RTCard {
                    Column {
                        for (i in 1..7) {
                            if (i > 1) HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                            RadioRow(
                                label = weekdayNames[i - 1],
                                selected = state.timeWeekday == i,
                                onClick = { viewModel.setTimeDraft(weekday = i) },
                            )
                        }
                    }
                }
                Spacer(Modifier.height(10.dp))
                Text(
                    "用于「即将更新」排序与首页提醒，不影响观看进度。",
                    style = RTType.help,
                    color = c.onSurfaceVariant,
                )
                Spacer(Modifier.height(8.dp))
            }
        }
    }
}

@Composable
private fun TimeWheel(
    count: Int,
    value: Int,
    onChanged: (Int) -> Unit,
    modifier: Modifier = Modifier,
) {
    val c = MaterialTheme.colorScheme
    val listState = rememberLazyListState(initialFirstVisibleItemIndex = value.coerceIn(0, count - 1))
    val currentValue = rememberUpdatedState(value)
    val currentOnChanged = rememberUpdatedState(onChanged)

    LaunchedEffect(listState) {
        snapshotFlow { listState.firstVisibleItemIndex to listState.firstVisibleItemScrollOffset }
            .collect { (index, offset) ->
                val centered = (index + (offset / 44f).roundToInt()).coerceIn(0, count - 1)
                if (centered != currentValue.value) currentOnChanged.value(centered)
            }
    }

    LazyColumn(
        state = listState,
        modifier = modifier.fillMaxHeight(),
        contentPadding = PaddingValues(vertical = 66.dp),
        flingBehavior = rememberSnapFlingBehavior(listState),
    ) {
        repeat(count) { index ->
            item {
                Box(Modifier.fillMaxWidth().height(44.dp), contentAlignment = Alignment.Center) {
                    Text(
                        String.format(java.util.Locale.ROOT, "%02d", index),
                        fontSize = 22.sp,
                        fontWeight = if (index == value) FontWeight.SemiBold else FontWeight.Medium,
                        color = if (index == value) c.onSecondaryContainer else c.onSurfaceVariant,
                    )
                }
            }
        }
    }
}

@Composable
private fun RadioRow(label: String, selected: Boolean, onClick: () -> Unit) {
    val c = MaterialTheme.colorScheme
    Row(
        Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 16.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            Modifier
                .size(20.dp)
                .border(2.dp, if (selected) c.primary else c.onSurfaceVariant, CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            if (selected) {
                Box(Modifier.size(10.dp).background(c.primary, CircleShape))
            }
        }
        Spacer(Modifier.width(12.dp))
        Text(label, style = RTType.listTitle.copy(fontSize = 15.sp), color = c.onSurface)
    }
}