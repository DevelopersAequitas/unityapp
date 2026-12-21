package com.peers.peersunity

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

/**
 * A home screen widget with one big tile that opens one screen of the app
 * through a peersunity:// link. The three widgets below only differ in the
 * link, the icon and the words.
 */
abstract class PeersSingleWidgetProvider(
    private val target: String,
    private val requestCode: Int,
    private val iconRes: Int,
    private val labelRes: Int,
    private val subtitleRes: Int
) : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_peers_single)
            views.setImageViewResource(R.id.widget_icon, iconRes)
            views.setTextViewText(R.id.widget_label, context.getString(labelRes))
            // Sent to this app's own package, so the dev and the live app never
            // open each other.
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse("peersunity://$target")).apply {
                setPackage(context.packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }
            views.setOnClickPendingIntent(
                R.id.widget_tile,
                PendingIntent.getActivity(
                    context,
                    requestCode,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

class PeersScanCardWidgetProvider : PeersSingleWidgetProvider(
    "scan_card", 11, R.drawable.ic_shortcut_scan_card, R.string.widget_scan_card,
    R.string.widget_scan_card_sub
)

class PeersRecordMeetingWidgetProvider : PeersSingleWidgetProvider(
    "record_meeting", 12, R.drawable.ic_shortcut_record_meeting, R.string.widget_record_meeting,
    R.string.widget_record_meeting_sub
)

class PeersTodoWidgetProvider : PeersSingleWidgetProvider(
    "todo", 13, R.drawable.ic_shortcut_todo, R.string.widget_todo,
    R.string.widget_todo_sub
)

class PeersNearMeWidgetProvider : PeersSingleWidgetProvider(
    "near_me", 14, R.drawable.ic_shortcut_near_me, R.string.widget_near_me,
    R.string.widget_near_me_sub
)
