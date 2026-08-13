import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/core/constants/app_environment.dart';

class AppSharingUtils {
  static Future<void> rateApp(BuildContext context) async {
    String url = '';
    if (Platform.isAndroid) {
      url = AppEnvironment.playStoreUrl;
    } else if (Platform.isIOS) {
      url = 'https://apps.apple.com/app/id1234567890';
    }

    if (url.isNotEmpty) {
      final uri = Uri.parse(url);
      try {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      } catch (_) {}
    }
  }

  static Future<void> shareApp() async {
    final communityName = AppEnvironment.product == Product.fampreneur
        ? 'Fempreneur'
        : (AppEnvironment.product == Product.greenpreneur ? 'Greenpreneur' : 'Peers Global');
    final baseMessage =
        'Hey,\nHow are you doing?\nI am Entrepreneur at $communityName, a trusted entrepreneur community focused on growth, collaboration, and long-term relationships.\n\nI felt this platform could add value to your journey, so sharing this with you.\nJust explore and see if it resonates.';
    String shareText = '$baseMessage\n\n';
    if (Platform.isAndroid) {
      shareText += AppEnvironment.playStoreUrl;
    } else if (Platform.isIOS) {
      shareText += 'https://apps.apple.com/us/app/peers-global-unity/id6739198477';
    }
    await SharePlus.instance.share(
      ShareParams(text: shareText),
    );
  }
}
