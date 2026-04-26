package com.unity.unity

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Flutter → Android bridge (kept for backwards compatibility).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "peers_global_geeni/asap"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openASAP" -> {
                    // Disabled to satisfy Google Play 16 KB page-size requirement.
                    // (Zoho ASAP SDK currently bundles native libraries that fail the check.)
                    result.error(
                        "ASAP_DISABLED",
                        "Help widget is temporarily disabled in this build.",
                        null,
                    )
                }
                else -> result.notImplemented()
            }
        }
    }
}
