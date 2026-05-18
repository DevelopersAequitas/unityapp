package com.unity.unity

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.zoho.desk.asap.ZDPortalHome
import com.zoho.pagesense.android.PageSense

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.unity.unity/zoho_asap"
    private val PAGESENSE_CHANNEL = "com.unity.unity/zoho_pagesense"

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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PAGESENSE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "addUserInfo" -> {
                    val email = call.argument<String>("email")
                    val firstName = call.argument<String>("firstName")
                    val phone = call.argument<String>("phone")
                    
                    val userInfo = PageSense.UserInfoInstance
                    email?.let { userInfo?.setEmail(it) }
                    firstName?.let { userInfo?.setFirstname(it) }
                    phone?.let { userInfo?.setPhone(it) }
                    PageSense.addUserInfo()
                    result.success(null)
                }
                "addEvent" -> {
                    val eventName = call.argument<String>("eventName") ?: "Unknown_Event"
                    val attributes = call.argument<Map<String, Any>>("attributes") ?: java.util.HashMap()
                    
                    val eventAttributes = java.util.HashMap<String?, Any?>(attributes)
                    PageSense.addEvent(eventName, eventAttributes)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
