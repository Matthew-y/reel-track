package com.chao.reeltrack.android.ui

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import androidx.activity.compose.BackHandler
import androidx.compose.animation.Crossfade
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHostState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import com.chao.reeltrack.android.ui.screens.DetailScreen
import com.chao.reeltrack.android.ui.screens.FormScreen
import com.chao.reeltrack.android.ui.screens.HomeScreen
import com.chao.reeltrack.android.ui.screens.MoviesScreen
import com.chao.reeltrack.android.ui.screens.ProfileScreen
import com.chao.reeltrack.android.ui.screens.SearchScreen
import com.chao.reeltrack.android.ui.screens.SeriesScreen
import com.chao.reeltrack.android.ui.screens.TimeScreen

@Composable
fun AppRoot(viewModel: MainViewModel, state: UiState, dark: Boolean) {
    val snackbarHostState = remember { SnackbarHostState() }
    val view = LocalView.current

    SideEffect {
        if (!view.isInEditMode) {
            val window = findActivity(view.context)?.window ?: return@SideEffect
            WindowCompat.getInsetsController(window, view).apply {
                isAppearanceLightStatusBars = !dark
                isAppearanceLightNavigationBars = !dark
            }
        }
    }

    LaunchedEffect(state.toast) {
        val message = state.toast ?: return@LaunchedEffect
        snackbarHostState.showSnackbar(message)
        viewModel.clearToast()
    }

    BackHandler(enabled = !state.isTabScreen) {
        viewModel.back()
    }

    Scaffold(
        containerColor = MaterialTheme.colorScheme.surface,
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
        bottomBar = {
            if (state.isTabScreen) {
                RTNavigationBar(state.tab, viewModel::switchTab)
            }
        },
        floatingActionButton = {
            if (state.screen == Screen.Home || state.screen == Screen.Series || state.screen == Screen.Movies) {
                FloatingActionButton(
                    onClick = { viewModel.openForm() },
                    shape = RoundedCornerShape(16.dp),
                    containerColor = MaterialTheme.colorScheme.primaryContainer,
                    contentColor = MaterialTheme.colorScheme.onPrimaryContainer,
                ) {
                    Icon(Icons.Filled.Add, contentDescription = "添加作品")
                }
            }
        },
        snackbarHost = { RTSnackbarHost(snackbarHostState) },
    ) { innerPadding ->
        Box(
            Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .statusBarsPadding(),
        ) {
            Crossfade(targetState = state.screen, label = "screen") { screen ->
                when (screen) {
                    Screen.Home -> HomeScreen(state, viewModel)
                    Screen.Series -> SeriesScreen(state, viewModel)
                    Screen.Movies -> MoviesScreen(state, viewModel)
                    Screen.Profile -> ProfileScreen(state, viewModel)
                    Screen.Detail -> DetailScreen(state, viewModel)
                    Screen.Form -> FormScreen(state, viewModel)
                    Screen.Search -> SearchScreen(state, viewModel)
                    Screen.Time -> TimeScreen(state, viewModel)
                }
            }
        }
    }

    state.pendingCompletionPrompt?.let { id ->
        val item = state.series.firstOrNull { it.id == id }
        RTAlert(
            title = "标记为已看完？",
            message = "《${item?.title.orEmpty()}》会移到「已看完」，进度更新为 ${item?.total ?: 0} / ${item?.total ?: 0} 集。",
            confirmLabel = "确认",
            onConfirm = { viewModel.markCompleted(id) },
            onDismiss = { viewModel.clearCompletionPrompt() },
        )
    }
}

private fun findActivity(context: Context): Activity? {
    var current = context
    while (current is ContextWrapper) {
        if (current is Activity) return current
        current = current.baseContext
    }
    return null
}
