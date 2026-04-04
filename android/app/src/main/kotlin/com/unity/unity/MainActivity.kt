package com.unity.unity

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.zoho.desk.asap.ZDPortalHome

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Optional: expose a Flutter → Android trigger to open ASAP widget.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "peers_global_geeni/asap"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openASAP" -> {
                    try {
                        ZDPortalHome.show(this)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("ASAP_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
