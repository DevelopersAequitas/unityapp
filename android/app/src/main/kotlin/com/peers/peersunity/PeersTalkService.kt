package com.peers.peersunity

import android.app.*
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class PeersTalkService : Service() {
    companion object {
        private const val CHANNEL = "peers_talk_audio"
        private const val ID = 72904
        private var bridge: MethodChannel? = null
        private var active = false

        fun attach(activity: Activity, messenger: BinaryMessenger) {
            val context = activity.applicationContext
            bridge = MethodChannel(messenger, "unity/peers_talk").apply {
                setMethodCallHandler { call, result ->
                    val intent = Intent(context, PeersTalkService::class.java)
                    try {
                        when (call.method) {
                            "start" -> {
                                active = true
                                intent.putExtra("mic", call.argument<Boolean>("mic") == true)
                                ContextCompat.startForegroundService(context, intent)
                            }
                            "stop" -> {
                                active = false
                                context.stopService(intent)
                            }
                            else -> return@setMethodCallHandler result.notImplemented()
                        }
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("BACKGROUND_UNAVAILABLE", "Background audio unavailable", null)
                    }
                }
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!active) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (intent?.action == "leave") {
            bridge?.invokeMethod("leave", null)
            stopSelf()
            return START_NOT_STICKY
        }
        val mic = intent?.getBooleanExtra("mic", false) == true
        val immutable = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val open = PendingIntent.getActivity(this, ID,
            Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), immutable)
        val leave = PendingIntent.getService(this, ID,
            Intent(this, PeersTalkService::class.java).setAction("leave"), immutable)
        if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, "Group Discussion audio", NotificationManager.IMPORTANCE_LOW))
        }
        val notification = NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle("Group Discussion")
            .setContentText(if (mic) "Microphone on" else "Listening • Microphone off")
            .setContentIntent(open).setOngoing(true).setOnlyAlertOnce(true)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Leave", leave).build()
        try {
            if (Build.VERSION.SDK_INT >= 29) {
                var type = ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                if (mic && Build.VERSION.SDK_INT >= 30) {
                    type = type or ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
                }
                startForeground(ID, notification, type)
            } else {
                startForeground(ID, notification)
            }
        } catch (e: Exception) {
            bridge?.invokeMethod("leave", null)
            stopSelf()
        }
        return START_NOT_STICKY
    }
}
