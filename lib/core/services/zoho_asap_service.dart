import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zohodesk_portal_configuration/data/configuration_model.dart';
import 'package:zohodesk_portal_configuration/zohodesk_portal_configuration.dart';
import 'package:zohodesk_portal_configuration/data/zdp_configuration.dart';

class ZohoAsapService {
  static const MethodChannel _channel = MethodChannel('com.unity.unity/zoho_asap');

  static Future<void> initialize() async {
    try {
      // Set Theme
      await ZohodeskPortalConfiguration.setTheme(ZDPTheme.light);

      // Set SDK Configuration
      final configuration = ZDPConfiguration();
      configuration.isSideMenuEnabled = true;
      configuration.isKBEnabled = true;
      configuration.isCommunityEnabled = true;
      configuration.isSubmitTicketEnabled = true;
      configuration.isMyTicketsEnabled = true;
      configuration.isGlobalSearchEnabled = true;
      configuration.isPoweredByFooterEnabled = false; // Clean brand look
      configuration.isLangChooserEnabled = false;

      await ZohodeskPortalConfiguration.setConfiguration(configuration);
    } catch (e) {
      debugPrint("Failed to initialize Zoho configuration: $e");
    }
  }

  static Future<void> showHome() async {
    try {
      await _channel.invokeMethod('showHome');
    } on PlatformException catch (e) {
      debugPrint("Failed to launch Zoho ASAP: '${e.message}'.");
    }
  }
}
