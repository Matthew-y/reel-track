package com.chao.reeltrack.android.ui

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandHorizontally
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkHorizontally
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Movie
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Tv
import androidx.compose.material.icons.outlined.Check
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.outlined.Movie
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material.icons.outlined.Tv
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Snackbar
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TextField
import androidx.compose.material3.TextFieldDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

// ── 卡片与列表 ─────────────────────────────────────────
@Composable
fun RTCard(
    modifier: Modifier = Modifier,
    outlined: Boolean = false,
    padding: PaddingValues = PaddingValues(0.dp),
    content: @Composable ColumnScope.() -> Unit,
) {
    val c = MaterialTheme.colorScheme
    Surface(
        modifier = modifier.fillMaxWidth(),
        shape = MaterialTheme.shapes.medium,
        color = if (outlined) c.surface else c.surfaceContainer,
        contentColor = c.onSurface,
        border = if (outlined) BorderStroke(1.dp, c.outlineVariant) else null,
    ) {
        Column(Modifier.padding(padding), content = content)
    }
}

@Composable
fun RTList(rows: List<@Composable () -> Unit>) {
    Column {
        rows.forEachIndexed { index, row ->
            if (index > 0) {
                HorizontalDivider(thickness = 1.dp, color = MaterialTheme.colorScheme.outlineVariant)
            }
            row()
        }
    }
}

// ── 分区标题 ───────────────────────────────────────────
@Composable
fun RTSectionHeader(
    title: String,
    modifier: Modifier = Modifier,
    count: Int? = null,
    actionLabel: String? = null,
    onAction: (() -> Unit)? = null,
) {
    val c = MaterialTheme.colorScheme
    Row(
        modifier = modifier.fillMaxWidth().padding(horizontal = 4.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            title,
            style = RTType.section,
            color = c.onSurfaceVariant,
            modifier = Modifier.alignByBaseline(),
        )
        if (count != null) {
            Spacer(Modifier.width(8.dp))
            Text(
                count.toString(),
                style = RTType.num.copy(
                    fontSize = 14.sp,
                    fontWeight = androidx.compose.ui.text.font.FontWeight.Medium,
                    lineHeight = 20.sp,
                ),
                color = c.onSurfaceVariant,
                modifier = Modifier.alignByBaseline(),
            )
        }
        Spacer(Modifier.weight(1f))
        if (actionLabel != null) {
            Text(
                actionLabel,
                style = RTType.button,
                color = c.primary,
                modifier = Modifier
                    .clip(MaterialTheme.shapes.small)
                    .clickable { onAction?.invoke() }
                    .padding(horizontal = 8.dp, vertical = 4.dp),
            )
        }
    }
}

// ── 徽标 ───────────────────────────────────────────────
enum class RTBadgeTone { Neutral, Outline, Releasing, Finished, Watching }

@Composable
fun RTBadge(text: String, tone: RTBadgeTone = RTBadgeTone.Neutral) {
    val c = MaterialTheme.colorScheme
    val extra = rtExtra
    val bg = when (tone) {
        RTBadgeTone.Neutral -> c.surfaceContainerHighest
        RTBadgeTone.Outline -> Color.Transparent
        RTBadgeTone.Releasing -> c.tertiaryContainer
        RTBadgeTone.Finished -> extra.finishedBg
        RTBadgeTone.Watching -> c.primaryContainer
    }
    val fg = when (tone) {
        RTBadgeTone.Neutral -> c.onSurfaceVariant
        RTBadgeTone.Outline -> c.onSurfaceVariant
        RTBadgeTone.Releasing -> c.onTertiaryContainer
        RTBadgeTone.Finished -> extra.finishedFg
        RTBadgeTone.Watching -> c.onPrimaryContainer
    }
    Surface(
        shape = MaterialTheme.shapes.small,
        color = bg,
        contentColor = fg,
        border = if (tone == RTBadgeTone.Outline) BorderStroke(1.dp, c.outlineVariant) else null,
    ) {
        Box(Modifier.height(24.dp).padding(horizontal = 8.dp), contentAlignment = Alignment.Center) {
            Text(text, style = RTType.badge)
        }
    }
}

@Composable
fun RTReleaseBadge(release: com.chao.reeltrack.android.data.ReleaseState) {
    val releasing = release == com.chao.reeltrack.android.data.ReleaseState.Releasing
    RTBadge(
        text = if (releasing) "更新中" else "已完结",
        tone = if (releasing) RTBadgeTone.Releasing else RTBadgeTone.Finished,
    )
}

// ── 观看中行 ───────────────────────────────────────────
@Composable
fun RTWatchingRow(
    title: String,
    release: com.chao.reeltrack.android.data.ReleaseState,
    current: Int,
    total: Int,
    onClick: () -> Unit,
) {
    val c = MaterialTheme.colorScheme
    val percent = if (total > 0) (current.toFloat() / total).coerceIn(0f, 1f) else 0f
    Column(
        Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick)
            .padding(horizontal = 16.dp, vertical = 14.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                title,
                style = RTType.listTitle,
                color = c.onSurface,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                modifier = Modifier.weight(1f),
            )
            Spacer(Modifier.width(8.dp))
            RTReleaseBadge(release)
        }
        Spacer(Modifier.height(9.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            RTProgress(percent, Modifier.weight(1f))
            Spacer(Modifier.width(12.dp))
            Text("$current/$total", style = RTType.num, color = c.onSurface)
        }
    }
}

// ── 进度条 ─────────────────────────────────────────────
@Composable
fun RTProgress(value: Float, modifier: Modifier = Modifier) {
    val c = MaterialTheme.colorScheme
    val animated by animateFloatAsState(
        targetValue = value.coerceIn(0f, 1f),
        animationSpec = tween(durationMillis = 420, easing = FastOutSlowInEasing),
        label = "progress",
    )
    Box(
        modifier
            .fillMaxWidth()
            .height(4.dp)
            .clip(CircleShape)
            .background(c.surfaceContainerHighest),
    ) {
        Box(
            Modifier
                .fillMaxWidth(animated)
                .fillMaxHeight()
                .background(c.primary),
        )
    }
}

// ── 列表行 ─────────────────────────────────────────────
@Composable
fun RTRow(
    title: String,
    modifier: Modifier = Modifier,
    subtitle: String? = null,
    value: String? = null,
    leading: (@Composable () -> Unit)? = null,
    trailing: (@Composable () -> Unit)? = null,
    danger: Boolean = false,
    tight: Boolean = false,
    titleSize: TextUnit = 16.sp,
    onClick: (() -> Unit)? = null,
) {
    val c = MaterialTheme.colorScheme
    val rowModifier = if (onClick != null) {
        modifier.fillMaxWidth().clickable(onClick = onClick)
    } else {
        modifier.fillMaxWidth()
    }
    Row(
        rowModifier.padding(
            horizontal = 16.dp,
            vertical = if (tight) 10.dp else 14.dp,
        ),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (leading != null) {
            leading()
            Spacer(Modifier.width(12.dp))
        }
        Column(Modifier.weight(1f)) {
            Text(
                title,
                style = RTType.listTitle.copy(fontSize = titleSize),
                color = if (danger) c.error else c.onSurface,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            if (subtitle != null) {
                Spacer(Modifier.height(3.dp))
                Text(subtitle, style = RTType.sub, color = c.onSurfaceVariant)
            }
        }
        if (value != null) {
            Spacer(Modifier.width(10.dp))
            Text(value, style = RTType.value, color = c.onSurface)
        }
        if (trailing != null) {
            Spacer(Modifier.width(8.dp))
            trailing()
        }
    }
}

@Composable
fun RTKeyValueRow(label: String, value: String, emphasized: Boolean = false) {
    val c = MaterialTheme.colorScheme
    Row(
        Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 14.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(label, style = RTType.sub, color = c.onSurfaceVariant, modifier = Modifier.weight(1f))
        Spacer(Modifier.width(10.dp))
        Text(
            value,
            style = RTType.value.copy(
                fontWeight = if (emphasized) androidx.compose.ui.text.font.FontWeight.SemiBold
                else androidx.compose.ui.text.font.FontWeight.Medium,
            ),
            color = c.onSurface,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

// ── 按钮 ───────────────────────────────────────────────
enum class RTButtonVariant { Filled, Tonal, Outlined, Text, Destructive, DangerText }

@Composable
fun RTButton(
    label: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    variant: RTButtonVariant = RTButtonVariant.Filled,
    enabled: Boolean = true,
    height: Dp = 40.dp,
    icon: ImageVector? = null,
) {
    val content: @Composable () -> Unit = {
        Row(verticalAlignment = Alignment.CenterVertically) {
            if (icon != null) {
                Icon(icon, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
            }
            Text(label, style = RTType.button)
        }
    }
    val shape = CircleShape
    when (variant) {
        RTButtonVariant.Filled -> Button(
            onClick = onClick,
            modifier = modifier.height(height),
            enabled = enabled,
            shape = shape,
            contentPadding = PaddingValues(horizontal = 24.dp),
        ) { content() }
        RTButtonVariant.Tonal -> FilledTonalButton(
            onClick = onClick,
            modifier = modifier.height(height),
            enabled = enabled,
            shape = shape,
            contentPadding = PaddingValues(horizontal = 24.dp),
        ) { content() }
        RTButtonVariant.Outlined -> OutlinedButton(
            onClick = onClick,
            modifier = modifier.height(height),
            enabled = enabled,
            shape = shape,
            contentPadding = PaddingValues(horizontal = 24.dp),
        ) { content() }
        RTButtonVariant.Text -> TextButton(
            onClick = onClick,
            modifier = modifier.height(height),
            enabled = enabled,
            shape = shape,
            contentPadding = PaddingValues(horizontal = 12.dp),
        ) { content() }
        RTButtonVariant.Destructive -> Button(
            onClick = onClick,
            modifier = modifier.height(height),
            enabled = enabled,
            shape = shape,
            colors = ButtonDefaults.buttonColors(
                containerColor = MaterialTheme.colorScheme.error,
                contentColor = MaterialTheme.colorScheme.onError,
            ),
            contentPadding = PaddingValues(horizontal = 24.dp),
        ) { content() }
        RTButtonVariant.DangerText -> TextButton(
            onClick = onClick,
            modifier = modifier.height(height),
            enabled = enabled,
            shape = shape,
            colors = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.error),
            contentPadding = PaddingValues(horizontal = 12.dp),
        ) { content() }
    }
}

@Composable
fun RTIconButton(
    icon: ImageVector,
    contentDescription: String?,
    onClick: () -> Unit,
    tint: Color = MaterialTheme.colorScheme.onSurfaceVariant,
) {
    IconButton(onClick = onClick, modifier = Modifier.size(48.dp)) {
        Icon(icon, contentDescription = contentDescription, tint = tint, modifier = Modifier.size(24.dp))
    }
}

// ── 分段控件 ───────────────────────────────────────────
@Composable
fun <T> RTSegmented(
    items: List<Pair<String, T>>,
    value: T,
    onSelected: (T) -> Unit,
    modifier: Modifier = Modifier,
) {
    val c = MaterialTheme.colorScheme
    Surface(
        modifier = modifier.fillMaxWidth(),
        shape = CircleShape,
        color = c.surfaceContainerHighest,
    ) {
        Row(Modifier.padding(4.dp).height(40.dp)) {
            items.forEach { (label, item) ->
                val selected = item == value
                val selectedBg = c.surfaceContainerLowest
                val bg by animateColorAsState(
                    // 不要用 Color.Transparent（黑色 0 透明度），否则中间帧会发黑；
                    // 用同色相 0 透明度，只过渡 alpha。
                    targetValue = if (selected) selectedBg else selectedBg.copy(alpha = 0f),
                    animationSpec = tween(durationMillis = 180),
                    label = "segment-bg",
                )
                val fg by animateColorAsState(
                    targetValue = if (selected) c.onSurface else c.onSurfaceVariant,
                    animationSpec = tween(durationMillis = 180),
                    label = "segment-fg",
                )
                val interactionSource = remember { MutableInteractionSource() }
                Box(
                    Modifier
                        .weight(1f)
                        .fillMaxHeight()
                        .padding(horizontal = 2.dp)
                        .clip(CircleShape)
                        .background(bg)
                        .clickable(
                            interactionSource = interactionSource,
                            indication = null,
                        ) { onSelected(item) },
                    contentAlignment = Alignment.Center,
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        AnimatedVisibility(
                            visible = selected,
                            enter = fadeIn(tween(140)) + expandHorizontally(tween(180)),
                            exit = fadeOut(tween(100)) + shrinkHorizontally(tween(140)),
                        ) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Icon(
                                    Icons.Outlined.Check,
                                    contentDescription = null,
                                    tint = fg,
                                    modifier = Modifier.size(18.dp),
                                )
                                Spacer(Modifier.width(6.dp))
                            }
                        }
                        Text(
                            label,
                            style = RTType.button,
                            color = fg,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                }
            }
        }
    }
}

// ── 筛选胶囊 ───────────────────────────────────────────
@Composable
fun RTFilterChip(label: String, selected: Boolean, onClick: () -> Unit) {
    val c = MaterialTheme.colorScheme
    val interactionSource = remember { MutableInteractionSource() }
    val selectedBg = c.secondaryContainer
    val bg by animateColorAsState(
        targetValue = if (selected) selectedBg else selectedBg.copy(alpha = 0f),
        animationSpec = tween(durationMillis = 180),
        label = "chip-bg",
    )
    val fg by animateColorAsState(
        targetValue = if (selected) c.onSecondaryContainer else c.onSurfaceVariant,
        animationSpec = tween(durationMillis = 180),
        label = "chip-fg",
    )
    val borderColor by animateColorAsState(
        targetValue = if (selected) c.outlineVariant.copy(alpha = 0f) else c.outlineVariant,
        animationSpec = tween(durationMillis = 180),
        label = "chip-border",
    )
    Surface(
        shape = MaterialTheme.shapes.small,
        color = bg,
        contentColor = fg,
        border = BorderStroke(1.dp, borderColor),
        modifier = Modifier.clickable(
            interactionSource = interactionSource,
            indication = null,
            onClick = onClick,
        ),
    ) {
        Row(
            Modifier.height(32.dp).padding(horizontal = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            AnimatedVisibility(
                visible = selected,
                enter = fadeIn(tween(140)) + expandHorizontally(tween(180)),
                exit = fadeOut(tween(100)) + shrinkHorizontally(tween(140)),
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Outlined.Check, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(Modifier.width(6.dp))
                }
            }
            Text(label, style = RTType.button)
        }
    }
}

// ── 顶栏 ───────────────────────────────────────────────
@Composable
fun RTTopBar(
    title: String,
    modifier: Modifier = Modifier,
    leading: (@Composable () -> Unit)? = null,
    actions: @Composable () -> Unit = {},
) {
    val c = MaterialTheme.colorScheme
    Row(
        modifier = modifier.fillMaxWidth().heightIn(min = 64.dp).padding(start = 4.dp, top = 8.dp, end = 8.dp, bottom = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (leading != null) leading()
        Text(
            title,
            style = RTType.pageTitle,
            color = c.onSurface,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f).padding(start = if (leading == null) 12.dp else 8.dp),
        )
        actions()
    }
}

// ── 搜索框 ─────────────────────────────────────────────
@Composable
fun RTSearchField(
    value: String,
    onValueChange: (String) -> Unit,
    onClear: () -> Unit,
    modifier: Modifier = Modifier,
    focusRequester: FocusRequester? = null,
) {
    val c = MaterialTheme.colorScheme
    Surface(
        modifier = modifier.fillMaxWidth().height(56.dp),
        shape = CircleShape,
        color = c.surfaceContainerHigh,
    ) {
        Row(
            Modifier.padding(start = 16.dp, end = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Icon(Icons.Outlined.Search, contentDescription = null, tint = c.onSurfaceVariant, modifier = Modifier.size(22.dp))
            Spacer(Modifier.width(8.dp))
            BasicTextField(
                value = value,
                onValueChange = onValueChange,
                singleLine = true,
                textStyle = TextStyle(fontSize = 16.sp, color = c.onSurface),
                cursorBrush = SolidColor(c.primary),
                modifier = Modifier.weight(1f).then(
                    if (focusRequester != null) Modifier.focusRequester(focusRequester) else Modifier
                ),
                decorationBox = { innerTextField ->
                    Box {
                        if (value.isEmpty()) {
                            Text("搜索作品名称", fontSize = 16.sp, color = c.onSurfaceVariant)
                        }
                        innerTextField()
                    }
                },
            )
            if (value.isNotEmpty()) {
                IconButton(onClick = onClear, modifier = Modifier.size(40.dp)) {
                    Icon(Icons.Outlined.Close, contentDescription = "清空搜索", tint = c.onSurfaceVariant, modifier = Modifier.size(18.dp))
                }
            }
        }
    }
}

// ── 字段标签 ───────────────────────────────────────────
@Composable
fun RTFieldLabel(label: String, content: @Composable () -> Unit) {
    Column {
        Text(label, style = RTType.label, color = MaterialTheme.colorScheme.onSurfaceVariant)
        Spacer(Modifier.height(7.dp))
        content()
    }
}

// ── 输入框 ─────────────────────────────────────────────
@Composable
fun RTTextField(
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    label: String? = null,
    placeholder: String? = null,
    error: String? = null,
    help: String? = null,
    required: Boolean = false,
    keyboardType: KeyboardType = KeyboardType.Text,
    singleLine: Boolean = true,
    minLines: Int = 1,
) {
    val c = MaterialTheme.colorScheme
    Column(modifier) {
        if (label != null) {
            Row {
                Text(label, style = RTType.label, color = c.onSurfaceVariant)
                if (required) Text("*", style = RTType.label, color = c.error)
            }
            Spacer(Modifier.height(7.dp))
        }
        TextField(
            value = value,
            onValueChange = onValueChange,
            modifier = Modifier.fillMaxWidth().heightIn(min = if (singleLine) 56.dp else 96.dp),
            textStyle = TextStyle(fontSize = 16.sp, color = c.onSurface),
            singleLine = singleLine,
            minLines = minLines,
            isError = error != null,
            shape = RoundedCornerShape(topStart = 4.dp, topEnd = 4.dp),
            keyboardOptions = KeyboardOptions(keyboardType = keyboardType),
            placeholder = {
                if (placeholder != null) {
                    Text(placeholder, fontSize = 16.sp, color = c.onSurfaceVariant)
                }
            },
            colors = TextFieldDefaults.colors(
                focusedContainerColor = c.surfaceContainerHigh,
                unfocusedContainerColor = c.surfaceContainerHighest,
                errorContainerColor = c.surfaceContainerHighest,
                focusedTextColor = c.onSurface,
                unfocusedTextColor = c.onSurface,
                cursorColor = c.primary,
                focusedIndicatorColor = c.primary,
                unfocusedIndicatorColor = c.onSurfaceVariant,
                errorIndicatorColor = c.error,
            ),
        )
        if (error != null) {
            Spacer(Modifier.height(7.dp))
            Text(error, style = RTType.help, color = c.error)
        } else if (help != null) {
            Spacer(Modifier.height(7.dp))
            Text(help, style = RTType.help, color = c.onSurfaceVariant)
        }
    }
}

// ── 开关 ───────────────────────────────────────────────
@Composable
fun RTSwitch(checked: Boolean, onCheckedChange: (Boolean) -> Unit, enabled: Boolean = true) {
    val c = MaterialTheme.colorScheme
    Switch(
        checked = checked,
        onCheckedChange = onCheckedChange,
        enabled = enabled,
        colors = SwitchDefaults.colors(
            checkedThumbColor = c.onPrimary,
            checkedTrackColor = c.primary,
            checkedBorderColor = c.primary,
            uncheckedThumbColor = c.outline,
            uncheckedTrackColor = c.surfaceContainerHighest,
            uncheckedBorderColor = c.outline,
        ),
    )
}

// ── 空态 ───────────────────────────────────────────────
@Composable
fun RTEmpty(
    icon: ImageVector,
    title: String,
    description: String,
    actionLabel: String? = null,
    onAction: (() -> Unit)? = null,
) {
    val c = MaterialTheme.colorScheme
    Column(
        Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 48.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Box(
            Modifier.size(48.dp).background(c.surfaceContainerHigh, CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            Icon(icon, contentDescription = null, tint = c.onSurfaceVariant, modifier = Modifier.size(22.dp))
        }
        Spacer(Modifier.height(12.dp))
        Text(title, style = RTType.listTitle, color = c.onSurface)
        Spacer(Modifier.height(6.dp))
        Text(
            description,
            style = RTType.sub,
            color = c.onSurfaceVariant,
            modifier = Modifier.widthIn(max = 246.dp),
        )
        if (actionLabel != null) {
            Spacer(Modifier.height(18.dp))
            RTButton(actionLabel, onAction ?: {}, variant = RTButtonVariant.Outlined)
        }
    }
}

// ── 底部面板 ───────────────────────────────────────────
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun RTSheet(
    onDismiss: () -> Unit,
    title: String? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    val c = MaterialTheme.colorScheme
    ModalBottomSheet(
        onDismissRequest = onDismiss,
        containerColor = c.surfaceContainerLow,
        shape = RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp),
        dragHandle = {
            Box(Modifier.fillMaxWidth().padding(top = 2.dp, bottom = 14.dp), contentAlignment = Alignment.Center) {
                Box(Modifier.size(width = 32.dp, height = 4.dp).background(c.outlineVariant, CircleShape))
            }
        },
    ) {
        Column(
            Modifier.fillMaxWidth().padding(start = 16.dp, end = 16.dp).navigationBarsPadding(),
        ) {
            if (title != null) {
                Text(
                    title,
                    style = RTType.listTitle.copy(fontWeight = androidx.compose.ui.text.font.FontWeight.SemiBold),
                    color = c.onSurface,
                    modifier = Modifier.padding(start = 4.dp, end = 4.dp, bottom = 10.dp),
                )
            }
            content()
            Spacer(Modifier.height(12.dp))
        }
    }
}

@Composable
fun RTActionGroup(content: @Composable ColumnScope.() -> Unit) {
    val c = MaterialTheme.colorScheme
    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = MaterialTheme.shapes.medium,
        color = c.surfaceContainerLowest,
        border = BorderStroke(1.dp, c.outlineVariant),
    ) {
        Column(content = content)
    }
}

@Composable
fun RTActionRow(
    label: String,
    icon: ImageVector,
    danger: Boolean = false,
    onClick: () -> Unit,
) {
    val c = MaterialTheme.colorScheme
    Row(
        Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 16.dp, vertical = 15.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(icon, contentDescription = null, tint = if (danger) c.error else c.onSurfaceVariant, modifier = Modifier.size(20.dp))
        Spacer(Modifier.width(14.dp))
        Text(
            label,
            style = RTType.body.copy(fontSize = 15.sp),
            color = if (danger) c.error else c.onSurface,
        )
    }
}

// ── 对话框 ─────────────────────────────────────────────
@Composable
fun RTAlert(
    title: String,
    message: String,
    confirmLabel: String,
    onConfirm: () -> Unit,
    onDismiss: () -> Unit,
    dismissLabel: String? = "取消",
    destructive: Boolean = false,
) {
    val c = MaterialTheme.colorScheme
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = c.surfaceContainerHigh,
        shape = MaterialTheme.shapes.extraLarge,
        title = { Text(title, fontSize = 24.sp, fontWeight = androidx.compose.ui.text.font.FontWeight.Medium) },
        text = { Text(message, style = RTType.body.copy(fontSize = 14.sp), color = c.onSurfaceVariant) },
        confirmButton = {
            TextButton(onClick = onConfirm) {
                Text(confirmLabel, color = if (destructive) c.error else c.primary, style = RTType.button)
            }
        },
        dismissButton = if (dismissLabel != null) {
            {
                TextButton(onClick = onDismiss) {
                    Text(dismissLabel, color = c.primary, style = RTType.button)
                }
            }
        } else null,
    )
}

// ── Snackbar ───────────────────────────────────────────
@Composable
fun RTSnackbarHost(hostState: SnackbarHostState) {
    val c = MaterialTheme.colorScheme
    SnackbarHost(hostState) { data ->
        Snackbar(
            shape = MaterialTheme.shapes.extraSmall,
            containerColor = c.inverseSurface,
            contentColor = c.inverseOnSurface,
            modifier = Modifier.padding(horizontal = 16.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Outlined.Check, contentDescription = null, modifier = Modifier.size(20.dp))
                Spacer(Modifier.width(12.dp))
                Text(data.visuals.message, style = RTType.body)
            }
        }
    }
}

// ── 导航栏 ─────────────────────────────────────────────
@Composable
fun RTNavigationBar(selected: Tab, onSelect: (Tab) -> Unit) {
    val c = MaterialTheme.colorScheme
    val items = listOf(
        Triple(Tab.Home, "首页", Pair(Icons.Outlined.Home, Icons.Filled.Home)),
        Triple(Tab.Series, "追剧", Pair(Icons.Outlined.Tv, Icons.Filled.Tv)),
        Triple(Tab.Movies, "电影", Pair(Icons.Outlined.Movie, Icons.Filled.Movie)),
        Triple(Tab.Profile, "我的", Pair(Icons.Outlined.Person, Icons.Filled.Person)),
    )
    NavigationBar(containerColor = c.surfaceContainer, tonalElevation = 0.dp) {
        items.forEach { (tab, label, icons) ->
            val isSelected = tab == selected
            NavigationBarItem(
                selected = isSelected,
                onClick = { onSelect(tab) },
                icon = {
                    Icon(
                        if (isSelected) icons.second else icons.first,
                        contentDescription = label,
                        modifier = Modifier.size(24.dp),
                    )
                },
                label = { Text(label, style = RTType.navLabel) },
                alwaysShowLabel = true,
                colors = NavigationBarItemDefaults.colors(
                    selectedIconColor = c.onSecondaryContainer,
                    selectedTextColor = c.onSurface,
                    indicatorColor = c.secondaryContainer,
                    unselectedIconColor = c.onSurfaceVariant,
                    unselectedTextColor = c.onSurfaceVariant,
                ),
            )
        }
    }
}