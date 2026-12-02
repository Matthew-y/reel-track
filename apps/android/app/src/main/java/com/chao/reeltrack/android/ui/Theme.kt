package com.chao.reeltrack.android.ui

import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

data class RTExtraColors(
    val finishedBg: Color,
    val finishedFg: Color,
    val errorSoft: Color,
)

val LocalRTColors = staticCompositionLocalOf {
    RTExtraColors(Color(0xFFC6EBD3), Color(0xFF0E3F23), Color(0x14BA1A1A))
}

object RTType {
    val pageTitle = TextStyle(
        fontSize = 22.sp,
        fontWeight = FontWeight.SemiBold,
        letterSpacing = (-0.33).sp,
        lineHeight = 28.sp,
    )
    val detailTitle = TextStyle(
        fontSize = 26.sp,
        fontWeight = FontWeight.SemiBold,
        letterSpacing = (-0.78).sp,
        lineHeight = 33.sp,
    )
    val listTitle = TextStyle(
        fontSize = 16.sp,
        fontWeight = FontWeight.Medium,
        letterSpacing = (-0.08).sp,
        lineHeight = 22.sp,
    )
    val body = TextStyle(fontSize = 14.sp, fontWeight = FontWeight.Medium, lineHeight = 20.sp)
    val sub = TextStyle(fontSize = 13.sp, fontWeight = FontWeight.Normal, lineHeight = 18.sp)
    val label = TextStyle(
        fontSize = 12.sp,
        fontWeight = FontWeight.SemiBold,
        letterSpacing = 0.24.sp,
    )
    val button = TextStyle(fontSize = 14.sp, fontWeight = FontWeight.Medium)
    val badge = TextStyle(fontSize = 12.sp, fontWeight = FontWeight.Medium, lineHeight = 12.sp)
    val bigNum = TextStyle(
        fontSize = 44.sp,
        fontWeight = FontWeight.SemiBold,
        letterSpacing = (-1.98).sp,
        lineHeight = 44.sp,
        fontFeatureSettings = "tnum",
    )
    val statNum = TextStyle(
        fontSize = 24.sp,
        fontWeight = FontWeight.SemiBold,
        letterSpacing = (-0.72).sp,
        lineHeight = 27.sp,
        fontFeatureSettings = "tnum",
    )
    val navLabel = TextStyle(fontSize = 12.sp, fontWeight = FontWeight.Medium)
    val section = TextStyle(
        fontSize = 14.sp,
        fontWeight = FontWeight.Medium,
        letterSpacing = 0.21.sp,
    )
    val help = TextStyle(fontSize = 12.sp, fontWeight = FontWeight.Normal, lineHeight = 18.sp)
    val timeNum = TextStyle(
        fontSize = 22.sp,
        fontWeight = FontWeight.Medium,
        fontFeatureSettings = "tnum",
    )
    val num = TextStyle(
        fontSize = 13.sp,
        fontWeight = FontWeight.Medium,
        fontFeatureSettings = "tnum",
    )
    val value = TextStyle(
        fontSize = 14.sp,
        fontWeight = FontWeight.Medium,
        fontFeatureSettings = "tnum",
    )
}

private val LightColors = lightColorScheme(
    primary = Color(0xFF3F5687),
    onPrimary = Color(0xFFFFFFFF),
    primaryContainer = Color(0xFFDAE2FF),
    onPrimaryContainer = Color(0xFF001849),
    secondary = Color(0xFF5A5F71),
    onSecondary = Color(0xFFFFFFFF),
    secondaryContainer = Color(0xFFDEE2F2),
    onSecondaryContainer = Color(0xFF171B28),
    tertiary = Color(0xFF7A5900),
    onTertiary = Color(0xFFFFFFFF),
    tertiaryContainer = Color(0xFFFFDEA6),
    onTertiaryContainer = Color(0xFF261900),
    surface = Color(0xFFFBF8FF),
    onSurface = Color(0xFF1A1B21),
    onSurfaceVariant = Color(0xFF45464F),
    surfaceContainerLowest = Color(0xFFFFFFFF),
    surfaceContainerLow = Color(0xFFF5F2FA),
    surfaceContainer = Color(0xFFEFEDF6),
    surfaceContainerHigh = Color(0xFFE9E7F0),
    surfaceContainerHighest = Color(0xFFE3E1EA),
    outline = Color(0xFF757680),
    outlineVariant = Color(0xFFC5C6D0),
    error = Color(0xFFBA1A1A),
    onError = Color(0xFFFFFFFF),
    errorContainer = Color(0xFFFFDAD6),
    onErrorContainer = Color(0xFF410002),
    inverseSurface = Color(0xFF2F3038),
    inverseOnSurface = Color(0xFFF1F0F9),
    inversePrimary = Color(0xFFDAE2FF),
    scrim = Color(0x5714121C),
    surfaceTint = Color.Transparent,
)

private val DarkColors = darkColorScheme(
    primary = Color(0xFFB4C5FF),
    onPrimary = Color(0xFF0B2C6B),
    primaryContainer = Color(0xFF2A4585),
    onPrimaryContainer = Color(0xFFDAE2FF),
    secondary = Color(0xFFC2C5DD),
    onSecondary = Color(0xFF2C2F42),
    secondaryContainer = Color(0xFF424659),
    onSecondaryContainer = Color(0xFFDEE2F2),
    tertiary = Color(0xFFE8C46E),
    onTertiary = Color(0xFF402D00),
    tertiaryContainer = Color(0xFF5C4300),
    onTertiaryContainer = Color(0xFFFFDEA6),
    surface = Color(0xFF121318),
    onSurface = Color(0xFFE4E1E9),
    onSurfaceVariant = Color(0xFFC5C6D0),
    surfaceContainerLowest = Color(0xFF0C0D12),
    surfaceContainerLow = Color(0xFF1A1B21),
    surfaceContainer = Color(0xFF1E1F25),
    surfaceContainerHigh = Color(0xFF282A30),
    surfaceContainerHighest = Color(0xFF33353B),
    outline = Color(0xFF8F909A),
    outlineVariant = Color(0xFF45464F),
    error = Color(0xFFFFB4AB),
    onError = Color(0xFF690005),
    errorContainer = Color(0xFF93000A),
    onErrorContainer = Color(0xFFFFDAD6),
    inverseSurface = Color(0xFFE4E1E9),
    inverseOnSurface = Color(0xFF31303A),
    inversePrimary = Color(0xFF2A4585),
    scrim = Color(0x94000000),
    surfaceTint = Color.Transparent,
)

private val LightExtra = RTExtraColors(
    finishedBg = Color(0xFFC6EBD3),
    finishedFg = Color(0xFF0E3F23),
    errorSoft = Color(0x14BA1A1A),
)

private val DarkExtra = RTExtraColors(
    finishedBg = Color(0xFF1B4B2E),
    finishedFg = Color(0xFFA6DCB9),
    errorSoft = Color(0x1FFFB4AB),
)

private val RTShapes = Shapes(
    extraSmall = RoundedCornerShape(4.dp),
    small = RoundedCornerShape(8.dp),
    medium = RoundedCornerShape(12.dp),
    large = RoundedCornerShape(16.dp),
    extraLarge = RoundedCornerShape(28.dp),
)

private val RTTypeScale = Typography(
    displaySmall = RTType.bigNum,
    headlineSmall = RTType.detailTitle,
    titleLarge = RTType.pageTitle,
    titleMedium = RTType.listTitle,
    bodyLarge = RTType.listTitle,
    bodyMedium = RTType.sub,
    bodySmall = RTType.help,
    labelLarge = RTType.button,
    labelMedium = RTType.badge,
    labelSmall = RTType.badge,
)

@Composable
fun ReelTrackTheme(darkTheme: Boolean, content: @Composable () -> Unit) {
    CompositionLocalProvider(LocalRTColors provides if (darkTheme) DarkExtra else LightExtra) {
        MaterialTheme(
            colorScheme = if (darkTheme) DarkColors else LightColors,
            typography = RTTypeScale,
            shapes = RTShapes,
            content = content,
        )
    }
}

val rtExtra: RTExtraColors
    @Composable get() = LocalRTColors.current