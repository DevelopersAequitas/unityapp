package com.unity.unity

import android.app.Application
import com.zoho.desk.asap.api.ZohoDeskPortalSDK

class MyApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        
        val sdkInstance = ZohoDeskPortalSDK.getInstance(applicationContext)
        sdkInstance.initDesk(60038755039L, "edbsn4e3e91b7832e3c5ed567ee846dcce59bad9c8ed53fc6c01822649ed3a9f5c983", ZohoDeskPortalSDK.DataCenter.IN)
    }
}

