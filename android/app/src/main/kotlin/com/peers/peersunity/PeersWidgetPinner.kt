package com.peers.peersunity

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.os.Build

/**
 * Asks the phone to add one of the Peers widgets to the home screen. The phone
 * shows its own "Add to home screen" box, and the member chooses the spot.
 */
object PeersWidgetPinner {

    private fun providerFor(widget: String): Class<*>? = when (widget) {
        "scan_card" -> PeersScanCardWidgetProvider::class.java
        "record_meeting" -> PeersRecordMeetingWidgetProvider::class.java
        "todo" -> PeersTodoWidgetProvider::class.java
        "near_me" -> PeersNearMeWidgetProvider::class.java
        else -> null
    }

    /** True when the launcher lets an app add a widget by itself (Android 8 and up). */
    fun canPin(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return AppWidgetManager.getInstance(context).isRequestPinAppWidgetSupported
    }

    /** True when the phone accepted the request and is showing its box. */
    fun pin(context: Context, widget: String): Boolean {
        val provider = providerFor(widget) ?: return false
        if (!canPin(context)) return false
        return AppWidgetManager.getInstance(context)
            .requestPinAppWidget(ComponentName(context, provider), null, null)
    }
}
