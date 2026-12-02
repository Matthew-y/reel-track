package com.chao.reeltrack.android.ui.screens

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Download
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material.icons.outlined.Notifications
import androidx.compose.material.icons.outlined.Sync
import androidx.compose.material.icons.outlined.Upload
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.chao.reeltrack.android.ui.ImportResult
import com.chao.reeltrack.android.ui.MainViewModel
import com.chao.reeltrack.android.ui.RTActionGroup
import com.chao.reeltrack.android.ui.RTActionRow
import com.chao.reeltrack.android.ui.RTAlert
import com.chao.reeltrack.android.ui.RTCard
import com.chao.reeltrack.android.ui.RTRow
import com.chao.reeltrack.android.ui.RTSectionHeader
import com.chao.reeltrack.android.ui.RTSheet
import com.chao.reeltrack.android.ui.RTSwitch
import com.chao.reeltrack.android.ui.RTTopBar
import com.chao.reeltrack.android.ui.RTType
import com.chao.reeltrack.android.ui.UiState
import java.time.LocalDate

@Composable
fun ProfileScreen(state: UiState, viewModel: MainViewModel) {
    val c = MaterialTheme.colorScheme
    val context = LocalContext.current
    var showTransfer by remember { mutableStateOf(false) }
    var dialog by remember { mutableStateOf<Pair<String, String>?>(null) }

    val exportLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.CreateDocument("application/json"),
    ) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        runCatching {
            context.contentResolver.openOutputStream(uri)?.use { output ->
                output.write(viewModel.exportBackup().toByteArray(Charsets.UTF_8))
            }
        }.onSuccess {
            viewModel.showToast("已导出备份")
        }.onFailure {
            dialog = "导出失败" to (it.message ?: "无法写入文件。")
        }
    }

    val importLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument(),
    ) { uri ->
        if (uri == null) return@rememberLauncherForActivityResult
        val raw = runCatching {
            context.contentResolver.openInputStream(uri)?.bufferedReader()?.use { it.readText() }
        }.getOrNull()
        if (raw == null) {
            dialog = "导入失败" to "文件读取失败。"
            return@rememberLauncherForActivityResult
        }
        when (val result = viewModel.importBackup(raw)) {
            is ImportResult.Success -> dialog = "导入完成" to result.summary.message
            is ImportResult.Failure -> dialog = "导入失败" to result.message
        }
    }

    Column(Modifier.fillMaxSize()) {
        RTTopBar(title = "我的")
        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp),
        ) {
            item {
                RTSectionHeader("观看统计")
                RTCard {
                    Column {
                        StatRow("动漫已看完", state.animeCompleted.toString())
                        RowDivider()
                        StatRow("美剧已看完", state.tvCompleted.toString())
                        RowDivider()
                        StatRow("电影已看", state.movieSeen.toString())
                        RowDivider()
                        StatRow("正在追", state.watching.size.toString())
                        RowDivider()
                        StatRow("待看", state.plannedCount.toString())
                    }
                }
            }
            item {
                Spacer(Modifier.height(20.dp))
                RTSectionHeader("外观")
                RTCard {
                    Column {
                        RTRow(
                            title = "跟随系统",
                            titleSize = 15.sp,
                            subtitle = "随 Android 深色主题自动切换",
                            trailing = {
                                RTSwitch(state.followSystem, viewModel::setFollowSystem)
                            },
                        )
                        RowDivider()
                        RTRow(
                            title = "深色外观",
                            titleSize = 15.sp,
                            subtitle = if (state.followSystem) "由系统决定" else "手动切换",
                            trailing = {
                                RTSwitch(
                                    checked = if (state.followSystem) {
                                        androidx.compose.foundation.isSystemInDarkTheme()
                                    } else state.darkMode,
                                    onCheckedChange = viewModel::setDark,
                                    enabled = !state.followSystem,
                                )
                            },
                        )
                    }
                }
            }
            item {
                Spacer(Modifier.height(20.dp))
                RTSectionHeader("设置")
                RTCard {
                    Column {
                        RTRow(
                            title = "更新提醒",
                            titleSize = 15.sp,
                            leading = {
                                androidx.compose.material3.Icon(
                                    Icons.Outlined.Notifications,
                                    contentDescription = null,
                                    tint = c.onSurfaceVariant,
                                )
                            },
                            trailing = { RTSwitch(state.reminder, viewModel::setReminder) },
                        )
                        RowDivider()
                        RTRow(
                            title = "数据导入与导出",
                            titleSize = 15.sp,
                            leading = {
                                androidx.compose.material3.Icon(
                                    Icons.Outlined.Sync,
                                    contentDescription = null,
                                    tint = c.onSurfaceVariant,
                                )
                            },
                            onClick = { showTransfer = true },
                        )
                        RowDivider()
                        RTRow(
                            title = "关于 ReelTrack",
                            titleSize = 15.sp,
                            leading = {
                                androidx.compose.material3.Icon(
                                    Icons.Outlined.Info,
                                    contentDescription = null,
                                    tint = c.onSurfaceVariant,
                                )
                            },
                            onClick = { viewModel.showToast("ReelTrack 1.0 · Compose 构建") },
                        )
                    }
                }
            }
            item {
                Spacer(Modifier.height(12.dp))
                Text(
                    "Material 3 · 版本 1.0",
                    style = RTType.sub,
                    color = c.onSurfaceVariant,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.fillMaxWidth(),
                )
                Spacer(Modifier.height(64.dp))
            }
        }
    }

    if (showTransfer) {
        RTSheet(onDismiss = { showTransfer = false }, title = "数据导入与导出") {
            RTActionGroup {
                RTActionRow("导出备份", Icons.Outlined.Upload) {
                    showTransfer = false
                    exportLauncher.launch("ReelTrack-Backup-${LocalDate.now()}.json")
                }
                HorizontalDivider(thickness = 1.dp, color = c.outlineVariant)
                RTActionRow("导入备份", Icons.Outlined.Download) {
                    showTransfer = false
                    importLauncher.launch(arrayOf("application/json", "text/plain"))
                }
            }
        }
    }

    dialog?.let { (title, message) ->
        RTAlert(
            title = title,
            message = message,
            confirmLabel = "好",
            onConfirm = { dialog = null },
            onDismiss = { dialog = null },
            dismissLabel = null,
        )
    }
}

@Composable
private fun StatRow(label: String, value: String) {
    RTRow(title = label, titleSize = 15.sp, value = value, tight = true)
}

@Composable
private fun RowDivider() {
    HorizontalDivider(thickness = 1.dp, color = MaterialTheme.colorScheme.outlineVariant)
}