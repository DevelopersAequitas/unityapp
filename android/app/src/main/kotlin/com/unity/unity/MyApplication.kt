package com.unity.unity

import android.app.Application
import com.zoho.desk.asap.ZDPortalHome
import com.zoho.desk.asap.api.ZohoDeskPortalSDK

class MyApplication : Application() {
    companion object {
        private const val ORG_ID = "60038755039"
        private const val APP_ID =
            "edbsn4e3e91b7832e3c5ed567ee846dcce59bad9c8ed53fc6c01822649ed3a9f5c983"
    }

    override fun onCreate() {
        super.onCreate()

        // Zoho Desk ASAP initialization
        ZohoDeskPortalSDK.getInstance(this).initDesk(
            ORG_ID.toLong(),
            APP_ID,
            ZohoDeskPortalSDK.DataCenter.IN,
        )

        // Pre-warm the Help Center / ASAP Home UI.
        ZDPortalHome.init()
    }
}

