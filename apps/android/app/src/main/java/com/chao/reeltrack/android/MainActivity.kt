package com.chao.reeltrack.android

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.chao.reeltrack.android.ui.AppRoot
import com.chao.reeltrack.android.ui.MainViewModel
import com.chao.reeltrack.android.ui.ReelTrackTheme

class MainActivity : ComponentActivity() {
    private val viewModel: MainViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val state by viewModel.state.collectAsStateWithLifecycle()
            val dark = if (state.followSystem) isSystemInDarkTheme() else state.darkMode
            ReelTrackTheme(darkTheme = dark) {
                AppRoot(viewModel = viewModel, state = state, dark = dark)
            }
        }
    }

    override fun onResume() {
        super.onResume()
        viewModel.refreshClock()
    }
}