package com.unity.unity

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.zoho.desk.asap.ZDPortalHome

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.unity.unity/zoho_asap"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "showHome") {
                println("DEBUG: showHome called from Flutter")
                ZDPortalHome.show(this)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }

    }
}
