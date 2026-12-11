package com.peers.peersunity

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

/** Keeps the app process important while its Flutter Shorts upload is active. */
class ShortsUploadForegroundService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                isRunning = false
                isForeground = false
                ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
            ACTION_PROGRESS -> {
                val percent = intent.getIntExtra(EXTRA_PROGRESS, 0).coerceIn(0, 100)
                if (isForeground) {
                    notificationManager().notify(NOTIFICATION_ID, buildNotification(percent))
                } else {
                    startAsForeground(percent)
                }
            }
            else -> startAsForeground(0)
        }
        return START_NOT_STICKY
    }

    private var isForeground = false

    private fun startAsForeground(percent: Int) {
        createNotificationChannel()
        val serviceType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
        } else {
            0
        }
        try {
            ServiceCompat.startForeground(this, NOTIFICATION_ID, buildNotification(percent), serviceType)
            isForeground = true
            isRunning = true
        } catch (_: Exception) {
            stopSelf()
        }
    }

    private fun buildNotification(percent: Int): Notification {
        val openApp = PendingIntent.getActivity(
            this,
            NOTIFICATION_ID,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val body = if (percent >= 100) "Publishing your Short…" else "$percent% uploaded"
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Uploading your Short")
            .setContentText(body)
            .setContentIntent(openApp)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setProgress(100, percent, false)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        notificationManager().createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Short uploads", NotificationManager.IMPORTANCE_LOW).apply {
                description = "Progress while a Short is uploading"
                setShowBadge(false)
            },
        )
    }

    private fun notificationManager() = getSystemService(NotificationManager::class.java)

    override fun onDestroy() {
        isForeground = false
        isRunning = false
        super.onDestroy()
    }

    companion object {
        const val CHANNEL_ID = "peers_shorts_uploads"
        const val NOTIFICATION_ID = 904202
        private const val ACTION_START = "com.peers.peersunity.SHORTS_UPLOAD_START"
        private const val ACTION_PROGRESS = "com.peers.peersunity.SHORTS_UPLOAD_PROGRESS"
        private const val ACTION_STOP = "com.peers.peersunity.SHORTS_UPLOAD_STOP"
        private const val EXTRA_PROGRESS = "progress"

        @Volatile
        var isRunning: Boolean = false
            private set

        fun start(context: Context) {
            val intent = Intent(context, ShortsUploadForegroundService::class.java).setAction(ACTION_START)
            ContextCompat.startForegroundService(context, intent)
        }

        fun updateProgress(context: Context, percent: Int) {
            val intent = Intent(context, ShortsUploadForegroundService::class.java)
                .setAction(ACTION_PROGRESS)
                .putExtra(EXTRA_PROGRESS, percent.coerceIn(0, 100))
            context.startService(intent)
        }

        fun stop(context: Context) {
            val intent = Intent(context, ShortsUploadForegroundService::class.java).setAction(ACTION_STOP)
            try {
                context.startService(intent)
            } catch (_: Exception) {
                context.stopService(Intent(context, ShortsUploadForegroundService::class.java))
            }
        }
    }
}
