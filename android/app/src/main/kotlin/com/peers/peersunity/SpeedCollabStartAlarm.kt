package com.peers.peersunity

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * Backup that does not need the server: at the event start time the phone itself wakes the
 * app and shows the LIVE NOW notification with its sound, even if the app was swiped away.
 * The Flutter app arms it whenever it learns about a coming event (and disarms it when the
 * event is gone), so it only helps users who opened the app before the event.
 *
 * Android removes alarms when the phone restarts or the app is updated; the boot receiver below
 * arms the saved alarm again. A Force stop still removes it until the app is opened once.
 */
object SpeedCollabStartAlarm {
    private const val PREFS_NAME = "speed_collab_start_alarm_prefs"
    private const val KEY_START_MS = "start_ms"
    private const val ACTION_START = "com.peers.peersunity.ACTION_SPEED_COLLAB_START_ALARM"
    private const val REQUEST_CODE = 904203
    const val EXTRA_EVENT_ID = "event_id"
    const val EXTRA_TITLE = "title"
    const val EXTRA_END_TIME_MS = "end_time_ms"

    private fun pendingIntent(context: Context, extras: Intent?, flags: Int): PendingIntent? {
        val intent = Intent(context, SpeedCollabStartAlarmReceiver::class.java).apply {
            action = ACTION_START
            if (extras != null) putExtras(extras)
        }
        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            intent,
            flags or PendingIntent.FLAG_IMMUTABLE
        )
    }

    fun schedule(context: Context, eventId: String, title: String, startMs: Long, endTimeMs: Long) {
        if (startMs <= System.currentTimeMillis()) return
        // Remember it: Android drops every alarm when the phone restarts or the app is updated.
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
            .putString(EXTRA_EVENT_ID, eventId)
            .putString(EXTRA_TITLE, title)
            .putLong(KEY_START_MS, startMs)
            .putLong(EXTRA_END_TIME_MS, endTimeMs)
            .apply()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val extras = Intent()
            .putExtra(EXTRA_EVENT_ID, eventId)
            .putExtra(EXTRA_TITLE, title)
            .putExtra(EXTRA_END_TIME_MS, endTimeMs)
        val pending = pendingIntent(context, extras, PendingIntent.FLAG_UPDATE_CURRENT) ?: return

        // Exact alarms need a special permission the user may not have given (Android 12+).
        Log.i("SpeedCollab", "start alarm armed event=$eventId at=$startMs")
        val canBeExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager.canScheduleExactAlarms()
        try {
            if (canBeExact) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, startMs, pending)
                return
            }
        } catch (_: SecurityException) {
            // Permission was taken away a moment ago: use the inexact alarm below.
        }
        // No exact-alarm permission. Some Android versions still allow an "alarm clock" alarm
        // (exact, small alarm icon in the status bar); others refuse it too (this Samsung A528B on
        // Android 14 does). Last resort: an inexact alarm, which can be a few minutes late.
        try {
            val openApp = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val showIntent = PendingIntent.getActivity(
                context,
                REQUEST_CODE,
                openApp ?: Intent(),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(startMs, showIntent), pending)
            return
        } catch (_: SecurityException) {
            // fall through
        }
        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, startMs, pending)
    }

    /** Arms the saved alarm again after a restart or an app update. */
    fun rearm(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val startMs = prefs.getLong(KEY_START_MS, 0L)
        if (startMs <= System.currentTimeMillis()) return
        schedule(
            context,
            prefs.getString(EXTRA_EVENT_ID, "") ?: "",
            prefs.getString(EXTRA_TITLE, "Speed Networking") ?: "Speed Networking",
            startMs,
            prefs.getLong(EXTRA_END_TIME_MS, 0L)
        )
    }

    fun cancel(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit().clear().apply()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pending = pendingIntent(context, null, PendingIntent.FLAG_NO_CREATE) ?: return
        alarmManager.cancel(pending)
        pending.cancel()
    }
}

class SpeedCollabStartAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val extras = intent?.extras ?: return
        Log.i("SpeedCollab", "start alarm fired event=${extras.getString(SpeedCollabStartAlarm.EXTRA_EVENT_ID)}")
        SpeedCollabStickyHelper.show(
            context = context.applicationContext,
            eventId = extras.getString(SpeedCollabStartAlarm.EXTRA_EVENT_ID) ?: "",
            title = extras.getString(SpeedCollabStartAlarm.EXTRA_TITLE) ?: "Speed Networking",
            endTimeMs = extras.getLong(SpeedCollabStartAlarm.EXTRA_END_TIME_MS, 0L),
            silent = SpeedCollabStickyHelper.isAppVisible,
            isLive = true,
            isRegistered = false
        )
    }
}

class SpeedCollabStartAlarmBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        SpeedCollabStartAlarm.rearm(context.applicationContext)
    }
}
