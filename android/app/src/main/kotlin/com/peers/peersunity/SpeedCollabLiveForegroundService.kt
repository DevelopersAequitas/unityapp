package com.peers.peersunity

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

/**
 * Foreground Service hosting the Speed Networking LIVE sticky notification.
 *
 * Attaching the notification to an active Foreground Service sets
 * FLAG_FOREGROUND_SERVICE alongside FLAG_ONGOING_EVENT | FLAG_NO_CLEAR so it
 * stays pinned in the notification shade until the event ends.
 */
class SpeedCollabLiveForegroundService : Service() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var autoStopRunnable: Runnable? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        val eventId = intent?.getStringExtra(EXTRA_EVENT_ID) ?: ""
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "Speed Networking"
        val endTimeMs = intent?.getLongExtra(EXTRA_END_TIME_MS, 0L) ?: 0L
        val silent = intent?.getBooleanExtra(EXTRA_SILENT, true) ?: true
        val isLive = intent?.getBooleanExtra(EXTRA_IS_LIVE, true) ?: true
        val isRegistered = intent?.getBooleanExtra(EXTRA_IS_REGISTERED, false) ?: false

        val notification = SpeedCollabStickyHelper.buildNotification(
            context = applicationContext,
            eventId = eventId,
            title = title,
            endTimeMs = endTimeMs,
            silent = silent,
            useTimeoutAfter = false,
            isLive = isLive,
            isRegistered = isRegistered
        )

        val fgsType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
        } else {
            0
        }

        try {
            ServiceCompat.startForeground(
                this,
                SpeedCollabStickyHelper.NOTIFICATION_ID,
                notification,
                fgsType
            )
            isRunning = true
        } catch (_: Exception) {
            // Android 12+ refuses startForeground() when this start was not triggered by a
            // high-priority FCM push or an exact alarm. Still show the notification (sound
            // included) instead of ending with nothing on screen.
            isRunning = false
            if (!(isLive && endTimeMs > 0L && endTimeMs <= System.currentTimeMillis())) {
                try {
                    NotificationManagerCompat.from(this).notify(
                        SpeedCollabStickyHelper.NOTIFICATION_ID,
                        SpeedCollabStickyHelper.buildNotification(
                            context = applicationContext,
                            eventId = eventId,
                            title = title,
                            endTimeMs = endTimeMs,
                            silent = silent,
                            isLive = isLive,
                            isRegistered = isRegistered
                        )
                    )
                } catch (_: SecurityException) {
                    // POST_NOTIFICATIONS not granted.
                }
            }
            stopSelf()
            return START_NOT_STICKY
        }

        val now = System.currentTimeMillis()
        if (action == ACTION_STOP || (isLive && endTimeMs > 0L && endTimeMs <= now)) {
            stopServiceNow()
            return START_NOT_STICKY
        }

        if (isLive) {
            scheduleAutoStop(endTimeMs, now)
        } else {
            autoStopRunnable?.let { mainHandler.removeCallbacks(it) }
            autoStopRunnable = null
        }
        return START_NOT_STICKY
    }

    private fun scheduleAutoStop(endTimeMs: Long, nowMs: Long) {
        autoStopRunnable?.let { mainHandler.removeCallbacks(it) }
        if (endTimeMs <= nowMs) return

        val delayMs = (endTimeMs - nowMs + 2_000L).coerceIn(5_000L, 28_800_000L)
        val runnable = Runnable {
            SpeedCollabStickyHelper.cancel(applicationContext)
        }
        autoStopRunnable = runnable
        mainHandler.postDelayed(runnable, delayMs)
    }

    private fun stopServiceNow() {
        autoStopRunnable?.let { mainHandler.removeCallbacks(it) }
        autoStopRunnable = null
        isRunning = false
        try {
            ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        } catch (_: Exception) {
        }
        stopSelf()
    }

    override fun onDestroy() {
        autoStopRunnable?.let { mainHandler.removeCallbacks(it) }
        autoStopRunnable = null
        isRunning = false
        super.onDestroy()
    }

    companion object {
        private const val ACTION_START = "com.peers.peersunity.ACTION_SPEED_COLLAB_FGS_START"
        private const val ACTION_STOP = "com.peers.peersunity.ACTION_SPEED_COLLAB_FGS_STOP"
        private const val EXTRA_EVENT_ID = "extra_event_id"
        private const val EXTRA_TITLE = "extra_title"
        private const val EXTRA_END_TIME_MS = "extra_end_time_ms"
        private const val EXTRA_SILENT = "extra_silent"
        private const val EXTRA_IS_LIVE = "extra_is_live"
        private const val EXTRA_IS_REGISTERED = "extra_is_registered"

        @Volatile
        var isRunning: Boolean = false
            private set

        fun start(
            context: Context,
            eventId: String,
            title: String,
            endTimeMs: Long,
            silent: Boolean,
            isLive: Boolean = true,
            isRegistered: Boolean = false
        ) {
            val intent = Intent(context, SpeedCollabLiveForegroundService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_EVENT_ID, eventId)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_END_TIME_MS, endTimeMs)
                putExtra(EXTRA_SILENT, silent)
                putExtra(EXTRA_IS_LIVE, isLive)
                putExtra(EXTRA_IS_REGISTERED, isRegistered)
            }
            ContextCompat.startForegroundService(context, intent)
        }

        fun stop(context: Context) {
            if (!isRunning) {
                try {
                    context.stopService(Intent(context, SpeedCollabLiveForegroundService::class.java))
                } catch (_: Exception) {
                }
                return
            }
            try {
                context.stopService(Intent(context, SpeedCollabLiveForegroundService::class.java))
            } catch (_: Exception) {
            }
            isRunning = false
        }
    }
}
