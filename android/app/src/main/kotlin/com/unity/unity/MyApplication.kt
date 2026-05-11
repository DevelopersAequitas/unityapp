package com.unity.unity

import android.app.Application
import android.graphics.Color
import com.zoho.desk.asap.api.ZohoDeskPortalSDK
import com.zoho.desk.asap.common.ZDPortalConfiguration
import com.zoho.desk.asap.common.utils.ZDPThemeType
import com.zoho.desk.asap.configuration.zohodesk_portal_configuration.ZohodeskPortalConfigurationPlugin
import com.zoho.desk.asap.configuration.zohodesk_portal_configuration.ZDPTheme

class MyApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        
        val sdkInstance = ZohoDeskPortalSDK.getInstance(applicationContext)
        sdkInstance.initDesk(60038755039L, "edbsn4e3e91b7832e3c5ed567ee846dcce59bad9c8ed53fc6c01822649ed3a9f5c983", ZohoDeskPortalSDK.DataCenter.IN)

        // Custom theme configuration via Plugin Bridge
        val theme = ZDPTheme.Builder(true) // true for Light theme
            .setColorPrimary(Color.parseColor("#0047AB")) // AppColor.primary
            .setColorAccent(Color.parseColor("#0047AB"))
            .setColorPrimaryDark(Color.parseColor("#003380")) // AppColor.primaryDark
            .setWindowBackground(Color.parseColor("#FFFFFF"))
            .setTextColorPrimary(Color.parseColor("#1F2937")) // AppColor.textPrimary
            .setTextColorSecondary(Color.parseColor("#6B7280")) // AppColor.textSecondary
            .build()
        ZohodeskPortalConfigurationPlugin.setThemeBuilder(theme)
    }
}
