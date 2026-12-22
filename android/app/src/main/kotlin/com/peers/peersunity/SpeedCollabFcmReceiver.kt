package com.peers.peersunity

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Native FCM broadcast listener for Speed Networking live start/end pushes.
 *
 * Ensures that even when the app is terminated or in Doze/background, a
 * high-priority data-only FCM (`speed_collaboration_live` / `speed_collaboration_ended`)
 * immediately displays or dismisses the custom RemoteViews sticky notification
 * without waiting for the Flutter background isolate to boot.
 */
class SpeedCollabFcmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val extras = intent?.extras ?: return
        val type = (
            extras.getString("type")
                ?: extras.getString("notification_type")
                ?: extras.getString("event_type")
                ?: ""
            ).trim().lowercase()

        if (type.isEmpty()) return
        Log.i("SpeedCollab", "push received type=$type event=${extras.getString("event_id")} state=${extras.getString("state")}")

        if (LIVE_END_TYPES.contains(type)) {
            val endedEventId = (
                extras.getString("event_id")
                    ?: extras.getString("eventId")
                    ?: extras.getString("id")
                    ?: ""
                ).trim()
            SpeedCollabStickyHelper.cancelIfEvent(context.applicationContext, endedEventId)
            return
        }

        if (LIVE_START_TYPES.contains(type)) {
            val eventId = (
                extras.getString("event_id")
                    ?: extras.getString("eventId")
                    ?: extras.getString("id")
                    ?: ""
                ).trim()
            val title = (
                extras.getString("event_title")
                    ?: extras.getString("title")
                    ?: "Speed Networking"
                ).trim()
            val endTimeRaw = extras.getString("end_time")
                ?: extras.getString("scheduled_end_time")
                ?: extras.getString("endTime")
            val endTimeMs = SpeedCollabStickyHelper.parseEndTimeMs(endTimeRaw)
            val stateStr = (extras.getString("state") ?: "").trim().lowercase()
            val isLiveRaw = (extras.getString("is_live") ?: extras.getString("isLive") ?: "")
                .trim().lowercase()
            val isLive = when {
                stateStr == "upcoming" -> false
                isLiveRaw == "false" || isLiveRaw == "0" -> false
                else -> true
            }
            val isRegRaw = (extras.getString("is_registered") ?: extras.getString("isRegistered") ?: "")
                .trim().lowercase()
            val isRegistered = isRegRaw == "true" || isRegRaw == "1"

            // "TODAY" card pushed in the morning: also arm the phone's own alarm for the start time
            // (live_end_time = when the event finishes), in case the later LIVE push is lost.
            if (!isLive && endTimeMs > System.currentTimeMillis()) {
                val liveEndMs = SpeedCollabStickyHelper.parseEndTimeMs(extras.getString("live_end_time"))
                if (liveEndMs > endTimeMs) {
                    SpeedCollabStartAlarm.schedule(context.applicationContext, eventId, title, endTimeMs, liveEndMs)
                }
            }

            SpeedCollabStickyHelper.show(
                context = context.applicationContext,
                eventId = eventId,
                title = title,
                endTimeMs = endTimeMs,
                silent = SpeedCollabStickyHelper.isAppVisible || !isLive,
                isLive = isLive,
                isRegistered = isRegistered
            )
        }
    }

    companion object {
        private val LIVE_START_TYPES = setOf(
            "speed_collaboration_live",
            "speed_collab_live_start",
            "speed_networking_live",
            "speed_networking_live_start"
        )
        private val LIVE_END_TYPES = setOf(
            "speed_collaboration_ended",
            "speed_collab_live_end",
            "speed_networking_ended",
            "speed_networking_live_end"
        )
    }
}
