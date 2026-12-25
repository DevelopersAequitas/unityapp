package com.peers.peersunity

import android.app.PictureInPictureParams
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.os.Build
import android.util.Rational
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val REFERRER_CHANNEL = "com.peers.peersunity/install_referrer"
    private val STICKY_CHANNEL = "com.peers.peersunity/speed_collab_sticky_android"
    private val SHORTS_UPLOAD_CHANNEL = "com.peers.peersunity/shorts_upload_android"
    private val PIP_CHANNEL = "com.peers.peersunity/pip"
    private val WIDGETS_CHANNEL = "com.peers.peersunity/home_widgets"
    private var pipChannel: MethodChannel? = null
    private var isPipEnabled: Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PeersTalkService.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        ShareTarget.attach(flutterEngine.dartExecutor.binaryMessenger)
        ShareTarget.receive(this, intent)

        // Lets Home add a Peers widget to the home screen from inside the app.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGETS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canPin" -> result.success(PeersWidgetPinner.canPin(applicationContext))
                    "pin" -> result.success(
                        PeersWidgetPinner.pin(
                            applicationContext,
                            call.argument<String>("widget") ?: ""
                        )
                    )
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, REFERRER_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "getInstallReferrer") {
                    fetchInstallReferrer(result)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, STICKY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "show" -> {
                        val eventId = call.argument<String>("event_id") ?: ""
                        val title = call.argument<String>("title") ?: "Speed Networking"
                        val endTimeMs = (call.argument<Number>("end_time_ms")?.toLong()) ?: 0L
                        val silent = call.argument<Boolean>("silent") ?: false
                        val isLive = call.argument<Boolean>("is_live") ?: true
                        val isRegistered = call.argument<Boolean>("is_registered") ?: false
                        SpeedCollabStickyHelper.show(
                            context = applicationContext,
                            eventId = eventId,
                            title = title,
                            endTimeMs = endTimeMs,
                            silent = silent,
                            isLive = isLive,
                            isRegistered = isRegistered
                        )
                        result.success(true)
                    }
                    "cancel" -> {
                        SpeedCollabStickyHelper.cancel(applicationContext)
                        result.success(true)
                    }
                    "scheduleStart" -> {
                        SpeedCollabStartAlarm.schedule(
                            context = applicationContext,
                            eventId = call.argument<String>("event_id") ?: "",
                            title = call.argument<String>("title") ?: "Speed Networking",
                            startMs = call.argument<Number>("start_time_ms")?.toLong() ?: 0L,
                            endTimeMs = call.argument<Number>("end_time_ms")?.toLong() ?: 0L
                        )
                        result.success(true)
                    }
                    "cancelStart" -> {
                        SpeedCollabStartAlarm.cancel(applicationContext)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SHORTS_UPLOAD_CHANNEL)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "start" -> ShortsUploadForegroundService.start(applicationContext)
                        "progress" -> ShortsUploadForegroundService.updateProgress(
                            applicationContext,
                            call.argument<Number>("percentage")?.toInt() ?: 0,
                        )
                        "stop" -> ShortsUploadForegroundService.stop(applicationContext)
                        else -> {
                            result.notImplemented()
                            return@setMethodCallHandler
                        }
                    }
                    result.success(true)
                } catch (error: Exception) {
                    result.error("SHORTS_UPLOAD_SERVICE", error.message, null)
                }
            }

        val pip = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PIP_CHANNEL)
        pipChannel = pip
        pip.setMethodCallHandler { call, result ->
            when (call.method) {
                "enableAutoPip" -> {
                    isPipEnabled = true
                    updatePipParams(autoEnter = true)
                    result.success(true)
                }
                "disableAutoPip" -> {
                    isPipEnabled = false
                    updatePipParams(autoEnter = false)
                    result.success(true)
                }
                "enterPip" -> {
                    val entered = enterPipMode()
                    result.success(entered)
                }
                "isPipSupported" -> {
                    val supported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                    result.success(supported)
                }
                "isInPipMode" -> {
                    val inPip = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        isInPictureInPictureMode
                    } else {
                        false
                    }
                    result.success(inPip)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun buildPipParams(autoEnter: Boolean = false): PictureInPictureParams? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null
        val builder = PictureInPictureParams.Builder()
        builder.setAspectRatio(Rational(9, 16))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setAutoEnterEnabled(autoEnter && isPipEnabled)
            builder.setSeamlessResizeEnabled(true)
        }
        return builder.build()
    }

    private fun updatePipParams(autoEnter: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                val params = buildPipParams(autoEnter)
                if (params != null) {
                    setPictureInPictureParams(params)
                }
            } catch (_: Exception) {}
        }
    }

    private fun enterPipMode(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) {
            return try {
                val params = buildPipParams(autoEnter = false)
                if (params != null) {
                    enterPictureInPictureMode(params)
                } else {
                    false
                }
            } catch (_: Exception) {
                false
            }
        }
        return false
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        ShareTarget.receive(this, intent)
    }

    override fun onStart() {
        super.onStart()
        SpeedCollabStickyHelper.isAppVisible = true
    }

    override fun onStop() {
        SpeedCollabStickyHelper.isAppVisible = false
        super.onStop()
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (isPipEnabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            enterPipMode()
        }
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        pipChannel?.invokeMethod("onPipModeChanged", isInPictureInPictureMode)
    }

    private fun fetchInstallReferrer(result: MethodChannel.Result) {
        try {
            val referrerClient = InstallReferrerClient.newBuilder(this).build()
            referrerClient.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(responseCode: Int) {
                    when (responseCode) {
                        InstallReferrerClient.InstallReferrerResponse.OK -> {
                            try {
                                val response = referrerClient.installReferrer
                                val referrerUrl = response.installReferrer
                                referrerClient.endConnection()
                                result.success(referrerUrl)
                            } catch (e: Exception) {
                                try { referrerClient.endConnection() } catch (_: Exception) {}
                                result.success(null)
                            }
                        }
                        else -> {
                            try { referrerClient.endConnection() } catch (_: Exception) {}
                            result.success(null)
                        }
                    }
                }

                override fun onInstallReferrerServiceDisconnected() {
                    // Connection lost
                }
            })
        } catch (e: Exception) {
            result.success(null)
        }
    }
}

