package com.peers.peersunity

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.text.SimpleDateFormat
import java.time.Instant
import java.util.Locale
import java.util.TimeZone
import kotlin.math.abs

/**
 * Native Android manager for the Speed Networking LIVE sticky notification.
 *
 * Attaches the notification to [SpeedCollabLiveForegroundService] when allowed
 * (carrying FLAG_FOREGROUND_SERVICE | FLAG_ONGOING_EVENT | FLAG_NO_CLEAR) and
 * also configures a silent deleteIntent BroadcastReceiver
 * ([SpeedCollabStickyDismissReceiver]) as an extra fallback if the OS ever
 * dismisses an ongoing notification while the event is still running.
 */
object SpeedCollabStickyHelper {
    private const val PREFS_NAME = "speed_collab_live_prefs"
    private const val KEY_ACTIVE = "active"
    private const val KEY_EVENT_ID = "event_id"
    private const val KEY_TITLE = "title"
    private const val KEY_END_TIME_MS = "end_time_ms"
    private const val KEY_IS_LIVE = "is_live"
    private const val KEY_IS_REGISTERED = "is_registered"
    private const val KEY_ALERTED_EVENT_ID = "alerted_event_id"
    private const val KEY_LAST_REPOST_MS = "last_repost_ms"

    const val CHANNEL_ID = "peers_speed_collab_live_channel_v2"
    const val SILENT_CHANNEL_ID = "peers_speed_collab_live_silent"
    private const val CHANNEL_NAME = "Speed Networking Live"
    private const val SILENT_CHANNEL_NAME = "Speed Networking Live (Pinned)"
    private const val CHANNEL_DESC =
        "Persistent live notification while a Speed Networking event is active"
    const val NOTIFICATION_ID = 904201

    private const val ACTION_DISMISSED =
        "com.peers.peersunity.ACTION_SPEED_COLLAB_STICKY_DISMISSED"

    /**
     * True only while [MainActivity] is on screen (set from onStart / onStop).
     *
     * Do NOT replace this with ActivityManager process importance: when an FCM push or an alarm
     * wakes a terminated app, the process can be reported as "foreground" while our receiver is
     * running, which made the start notification go out on the silent channel (no sound).
     */
    @Volatile
    var isAppVisible: Boolean = false

    private fun isNotificationCurrentlyVisible(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val manager =
                    context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                if (manager != null) {
                    return manager.activeNotifications.any { it.id == NOTIFICATION_ID }
                }
            } catch (_: Exception) {
            }
        }
        return SpeedCollabLiveForegroundService.isRunning
    }

    @Synchronized
    fun show(
        context: Context,
        eventId: String,
        title: String,
        endTimeMs: Long,
        silent: Boolean = false,
        isLive: Boolean = true,
        isRegistered: Boolean = false
    ) {
        val now = System.currentTimeMillis()
        if (isLive && endTimeMs > 0L && endTimeMs <= now) {
            cancel(context)
            return
        }

        val cleanTitle = oneLineTitle(title)
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val wasActive = prefs.getBoolean(KEY_ACTIVE, false)
        val prevEventId = prefs.getString(KEY_EVENT_ID, "") ?: ""
        val prevTitle = prefs.getString(KEY_TITLE, "") ?: ""
        val prevEndTimeMs = prefs.getLong(KEY_END_TIME_MS, 0L)
        val prevIsLive = prefs.getBoolean(KEY_IS_LIVE, true)
        val prevIsRegistered = prefs.getBoolean(KEY_IS_REGISTERED, false)
        val alertedEventId = prefs.getString(KEY_ALERTED_EVENT_ID, "") ?: ""

        // If the exact same event notification state is already visible in the tray,
        // do NOT re-post or re-notify on periodic polls / resume transitions.
        val isSameEvent = wasActive &&
            prevEventId == eventId &&
            prevTitle == cleanTitle &&
            prevIsLive == isLive &&
            prevIsRegistered == isRegistered &&
            abs(prevEndTimeMs - endTimeMs) < 15_000L
        if (isSameEvent && isNotificationCurrentlyVisible(context)) {
            return
        }

        // Only play sound/banner on the first presentation for a given eventId (or when going live).
        val shouldSilence = silent || (eventId.isNotEmpty() && alertedEventId == eventId && !(isLive && !prevIsLive))

        val editor = prefs.edit()
            .putBoolean(KEY_ACTIVE, true)
            .putString(KEY_EVENT_ID, eventId)
            .putString(KEY_TITLE, cleanTitle)
            .putLong(KEY_END_TIME_MS, endTimeMs)
            .putBoolean(KEY_IS_LIVE, isLive)
            .putBoolean(KEY_IS_REGISTERED, isRegistered)
        if (!shouldSilence && eventId.isNotEmpty()) {
            editor.putString(KEY_ALERTED_EVENT_ID, eventId)
        }
        editor.apply()

        Log.i("SpeedCollab", "show event=$eventId live=$isLive silent=$shouldSilence appVisible=$isAppVisible")
        var startedForeground = false
        try {
            SpeedCollabLiveForegroundService.start(
                context = context.applicationContext,
                eventId = eventId,
                title = cleanTitle,
                endTimeMs = endTimeMs,
                silent = shouldSilence,
                isLive = isLive,
                isRegistered = isRegistered
            )
            startedForeground = true
        } catch (_: Exception) {
            // Android 12+ may restrict background foreground-service starts when
            // triggered outside an exempted FCM high-priority or top-app window;
            // fall back safely to posting the custom ongoing notification directly.
        }

        if (!startedForeground) {
            val notification = buildNotification(
                context = context,
                eventId = eventId,
                title = cleanTitle,
                endTimeMs = endTimeMs,
                silent = shouldSilence,
                isLive = isLive,
                isRegistered = isRegistered
            )
            try {
                NotificationManagerCompat.from(context).notify(NOTIFICATION_ID, notification)
            } catch (_: SecurityException) {
                // POST_NOTIFICATIONS permission not granted on Android 13+
            }
        }
    }

    fun buildNotification(
        context: Context,
        eventId: String,
        title: String,
        endTimeMs: Long,
        silent: Boolean,
        useTimeoutAfter: Boolean = true,
        isLive: Boolean = true,
        isRegistered: Boolean = false
    ): Notification {
        val now = System.currentTimeMillis()
        val cleanTitle = oneLineTitle(title)
        ensureChannel(context)

        val deepLinkUri = if (eventId.isNotBlank()) {
            Uri.parse("peersunity://speed-collaboration?event_id=$eventId")
        } else {
            Uri.parse("peersunity://speed-collaboration")
        }

        val tapIntent = Intent(Intent.ACTION_VIEW, deepLinkUri, context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_NEW_TASK
        }
        val tapPendingIntent = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID,
            tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val deleteIntent = Intent(context, SpeedCollabStickyDismissReceiver::class.java).apply {
            action = ACTION_DISMISSED
        }
        val deletePendingIntent = PendingIntent.getBroadcast(
            context,
            NOTIFICATION_ID + 1,
            deleteIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val hasValidEnd = endTimeMs > now
        val remainingMs = if (hasValidEnd) {
            (endTimeMs - now).coerceIn(5_000L, 86_400_000L)
        } else {
            0L
        }

        val statusLabel = if (isLive) "LIVE NOW" else "TODAY"
        val countdownPrefix = if (isLive) " · Ends in " else " · Starts in "
        val ctaLabel = when {
            isLive -> "Join Now"
            isRegistered -> "Registered"
            else -> "Register"
        }

        fun buildView(layoutId: Int) = RemoteViews(context.packageName, layoutId).apply {
            setTextViewText(R.id.tv_status_label, statusLabel)
            setTextColor(
                R.id.tv_status_label,
                if (isLive) 0xFF10B981.toInt() else 0xFF1D4ED8.toInt()
            )
            setTextViewText(R.id.tv_event_title, cleanTitle)
            setTextViewText(R.id.btn_join_live, ctaLabel)
            if (isLive || !isRegistered) {
                setOnClickPendingIntent(R.id.btn_join_live, tapPendingIntent)
                setFloat(R.id.btn_join_live, "setAlpha", 1.0f)
            } else {
                setFloat(R.id.btn_join_live, "setAlpha", 0.50f)
            }
            if (hasValidEnd) {
                val baseElapsed = SystemClock.elapsedRealtime() + remainingMs
                setTextViewText(R.id.tv_ends_in_label, countdownPrefix)
                setViewVisibility(R.id.tv_ends_in_label, View.VISIBLE)
                setViewVisibility(R.id.tv_countdown, View.VISIBLE)
                setChronometer(R.id.tv_countdown, baseElapsed, "%s", true)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    setBoolean(R.id.tv_countdown, "setCountDown", true)
                }
            } else {
                setViewVisibility(R.id.tv_ends_in_label, View.GONE)
                setViewVisibility(R.id.tv_countdown, View.GONE)
            }
        }

        val targetChannelId = if (silent) SILENT_CHANNEL_ID else CHANNEL_ID
        val targetPriority = if (silent) {
            NotificationCompat.PRIORITY_DEFAULT
        } else {
            NotificationCompat.PRIORITY_HIGH
        }

        val contentTitle = if (isLive) "LIVE NOW · $cleanTitle" else "TODAY · $cleanTitle"
        val builder = NotificationCompat.Builder(context, targetChannelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(contentTitle)
            .setContentText(cleanTitle)
            .setColor(0xFF1D4ED8.toInt())
            .setPriority(targetPriority)
            .setCategory(NotificationCompat.CATEGORY_EVENT)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .setOngoing(true)
            .setAutoCancel(false)
            // Only a silent re-post may stay quiet. When this post must make a sound (the
            // "TODAY" notification turning into "LIVE NOW" under the same id), onlyAlertOnce
            // would swallow the sound and the heads-up because the notification already exists.
            .setOnlyAlertOnce(silent)
            .setSilent(silent)
            .setShowWhen(false)
            .setContentIntent(tapPendingIntent)
            .setDeleteIntent(deletePendingIntent)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setCustomContentView(buildView(R.layout.notification_speed_collab_live))
            .setCustomBigContentView(buildView(R.layout.notification_speed_collab_live_big))

        if (useTimeoutAfter && isLive && hasValidEnd) {
            builder.setTimeoutAfter(remainingMs)
        }

        val notification = builder.build()
        notification.flags = notification.flags or
            Notification.FLAG_ONGOING_EVENT or
            Notification.FLAG_NO_CLEAR
        return notification
    }

    /** Titles typed with a literal "\n" or real line breaks read as one line of text. */
    private fun oneLineTitle(raw: String): String =
        raw.replace("\\n", " ").replace(Regex("\\s+"), " ").trim().ifEmpty { "Speed Networking" }

    fun parseEndTimeMs(raw: String?): Long {
        val trimmed = raw?.trim() ?: return 0L
        if (trimmed.isEmpty()) return 0L

        trimmed.toLongOrNull()?.let { epoch ->
            return if (epoch > 100_000_000_000L) epoch else epoch * 1000L
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                return Instant.parse(trimmed).toEpochMilli()
            } catch (_: Exception) {
            }
        }

        val patterns = listOf(
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSS'Z'",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ssXXX",
            "yyyy-MM-dd HH:mm:ss"
        )
        for (pattern in patterns) {
            try {
                val sdf = SimpleDateFormat(pattern, Locale.US).apply {
                    if (pattern.endsWith("'Z'") || !pattern.contains("X")) {
                        timeZone = TimeZone.getTimeZone("UTC")
                    }
                }
                val parsed = sdf.parse(trimmed)
                if (parsed != null) return parsed.time
            } catch (_: Exception) {
            }
        }
        return 0L
    }

    fun repostIfStillLive(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val isActive = prefs.getBoolean(KEY_ACTIVE, false)
        if (!isActive) return

        val now = System.currentTimeMillis()
        val endTimeMs = prefs.getLong(KEY_END_TIME_MS, 0L)
        // Keep the real state when re-pinning: for an upcoming ("TODAY") event,
        // endTimeMs is the START time, so it must not be treated as expired
        // and must not be re-posted as LIVE.
        val isLive = prefs.getBoolean(KEY_IS_LIVE, true)
        val isRegistered = prefs.getBoolean(KEY_IS_REGISTERED, false)
        if (isLive && endTimeMs > 0L && now >= endTimeMs) {
            cancel(context)
            return
        }

        val lastRepostMs = prefs.getLong(KEY_LAST_REPOST_MS, 0L)
        if (now - lastRepostMs < 150L) return
        prefs.edit().putLong(KEY_LAST_REPOST_MS, now).apply()

        val eventId = prefs.getString(KEY_EVENT_ID, "") ?: ""
        val title = prefs.getString(KEY_TITLE, "Speed Networking") ?: "Speed Networking"

        // Re-pin via ForegroundService so FLAG_FOREGROUND_SERVICE | FLAG_ONGOING_EVENT |
        // FLAG_NO_CLEAR are restored immediately even after repeated swipes on Android 14+.
        show(
            context = context,
            eventId = eventId,
            title = title,
            endTimeMs = endTimeMs,
            silent = true,
            isLive = isLive,
            isRegistered = isRegistered
        )
    }

    /**
     * Handles an "ended" push. Only removes the pinned notification when it belongs to that
     * event, so the end of another event can never take down the one that is still live.
     * A push without an event id (older backend) still removes it, as before.
     */
    fun cancelIfEvent(context: Context, endedEventId: String) {
        val activeId = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_EVENT_ID, "") ?: ""
        if (endedEventId.isEmpty() || activeId.isEmpty() || endedEventId == activeId) {
            cancel(context)
        }
    }

    fun cancel(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_ACTIVE, false)
            .remove(KEY_EVENT_ID)
            .remove(KEY_TITLE)
            .remove(KEY_END_TIME_MS)
            .remove(KEY_ALERTED_EVENT_ID)
            .remove(KEY_LAST_REPOST_MS)
            .apply()

        SpeedCollabStartAlarm.cancel(context.applicationContext)
        SpeedCollabLiveForegroundService.stop(context.applicationContext)

        try {
            NotificationManagerCompat.from(context).cancel(NOTIFICATION_ID)
        } catch (_: Exception) {
        }
    }

    private fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return

        if (manager.getNotificationChannel("peers_speed_collab_live_channel") != null) {
            manager.deleteNotificationChannel("peers_speed_collab_live_channel")
        }

        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = CHANNEL_DESC
                enableVibration(true)
                setShowBadge(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                val soundResId = context.resources.getIdentifier(
                    "speed_networking_started",
                    "raw",
                    context.packageName
                )
                if (soundResId != 0) {
                    val soundUri =
                        Uri.parse("android.resource://${context.packageName}/$soundResId")
                    val attrs = AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .build()
                    setSound(soundUri, attrs)
                }
            }
            manager.createNotificationChannel(channel)
        }

        if (manager.getNotificationChannel(SILENT_CHANNEL_ID) == null) {
            val silentChannel = NotificationChannel(
                SILENT_CHANNEL_ID,
                SILENT_CHANNEL_NAME,
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = CHANNEL_DESC
                enableVibration(false)
                setSound(null, null)
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(silentChannel)
        }
    }
}
