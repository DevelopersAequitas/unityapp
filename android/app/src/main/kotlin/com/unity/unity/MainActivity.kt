package com.unity.unity

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.zoho.salesiqembed.ZohoSalesIQ

class MainActivity : FlutterActivity() {

    private val CHANNEL = "peers_global_geeni/salesiq"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openSalesIQ" -> {
                    try {
                        ZohoSalesIQ.Chat.show()
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("SALESIQ_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
