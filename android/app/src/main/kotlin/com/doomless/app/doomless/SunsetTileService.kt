package com.doomless.app.doomless

import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * Android Quick Settings Tile allowing one-tap Start / Pause Tonight from anywhere.
 */
class SunsetTileService : TileService() {
    companion object {
        fun requestRefresh(context: Context) {
            try {
                requestListeningState(
                    context,
                    ComponentName(context, SunsetTileService::class.java)
                )
            } catch (_: Exception) {
                // Safe to ignore when tile hasn't been added by user.
            }
        }
    }

    override fun onStartListening() {
        super.onStartListening()
        updateTileState()
    }

    override fun onClick() {
        super.onClick()
        SunsetScheduler.toggleSunset(this)
        updateTileState()
    }

    private fun updateTileState() {
        val tile = qsTile ?: return
        val snapshot = SunsetScheduler.computeSnapshot(SunsetScheduler.getPrefs(this))
        val isActive = snapshot.progress > 0.0 || snapshot.isManual

        tile.state = if (isActive) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.label = "DoomLess"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = when {
                isActive -> "${(snapshot.progress * 100).toInt().coerceIn(1, 100)}% dimming"
                snapshot.isSkipped -> "Paused tonight"
                else -> "Start sunset"
            }
        }
        tile.updateTile()
    }
}

