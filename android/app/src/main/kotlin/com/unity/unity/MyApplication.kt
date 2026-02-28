package com.unity.unity

import android.app.Application
import com.zoho.commons.InitConfig
import com.zoho.livechat.android.MobilistenActivityLifecycleCallbacks
import com.zoho.livechat.android.listeners.InitListener
import com.zoho.salesiqembed.ZohoSalesIQ

class MyApplication : Application() {
    override fun onCreate() {
        // Recommended by Zoho: register lifecycle callbacks before super.onCreate
        MobilistenActivityLifecycleCallbacks.register(this)
        super.onCreate()

        // Configure optional settings (fonts, etc.) if needed.
        val initConfig = InitConfig()

        // Initialize Zoho SalesIQ (Mobilisten) SDK with your app key & access key.
        // This enables the SalesIQ chat + call functionality inside the app.
        ZohoSalesIQ.init(
            this,
            "1Grvu9stj%2FDbJKlQeoQd%2BadNxReQVnCItsGnyaTDKhTaftgtFeLmwGeO%2B4iSOXCVuyoWil5pxsFhEONbZK4sZ9iTb4PHhEU16bnwxphjaJM%3D_in",
            "7RlOny5EQoMU3ZKysgQkAazioR6HZp%2FroQnYJVr%2FiaD5w%2FcT9G2jtUQDZsyxTZ1w%2F7Dm%2FQltX4vYrP5mJLYecj24fRaWfsoivlLLRAHQKdr6Cx6ZxtK%2BiZ%2FZnnYa6fy7TU2E1DAw8I0SKrVvLWg05bZd%2BCAmtnmLE8IA0L0udBo%3D",
            initConfig,
            object : InitListener {
                override fun onInitSuccess() {
                    // Hide Zoho's default launcher; we use the custom Geeni button in Flutter.
                    ZohoSalesIQ.Launcher.show(
                        ZohoSalesIQ.Launcher.VisibilityMode.NEVER
                    )
                    // Show chat conversation UI with offline banner when operators are unavailable,
                    // instead of only the "operators unavailable" dialog and leave-a-message form.
                    try {
                        ZohoSalesIQ.Chat.showOfflineMessage(true)
                    } catch (_: Throwable) {
                        // Ignore if not available in this SDK version
                    }
                }

                override fun onInitError(errorCode: Int, errorMessage: String) {
                    // Initialization failed – you can log or handle this if needed.
                }
            }
        )
    }
}

