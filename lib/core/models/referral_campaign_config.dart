import 'package:flutter/foundation.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/dio_client.dart';

class ReferralCampaignConfig {
  final bool showFloatingBadge;
  final bool autoOpenBadgeScreen;
  final int floatingBadgeDelaySeconds;
  final int autoOpenDelaySeconds;
  final String rewardTitle;
  final String rewardSubtitle;
  final String? rewardImageUrl;
  final bool showSendInviteButton;

  const ReferralCampaignConfig({
    this.showFloatingBadge = false,
    this.autoOpenBadgeScreen = false,
    this.floatingBadgeDelaySeconds = 10,
    this.autoOpenDelaySeconds = 30,
    this.rewardTitle = "Refer 10 Friends & Win The Book",
    this.rewardSubtitle =
        "Get 'The 5 Levels of Leadership' physical book for your next level of leadership!",
    this.rewardImageUrl,
    this.showSendInviteButton = true,
  });

  factory ReferralCampaignConfig.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = json;
    if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
      data = data['data'] as Map<String, dynamic>;
    }

    bool parseBool(dynamic val, bool fallback) {
      if (val == null) return fallback;
      if (val is bool) return val;
      final str = val.toString().toLowerCase().trim();
      if (str == 'true' || str == '1' || str == 'yes') return true;
      if (str == 'false' || str == '0' || str == 'no') return false;
      return fallback;
    }

    int parseInt(dynamic val, int fallback) {
      if (val == null) return fallback;
      if (val is num) return val.toInt();
      return int.tryParse(val.toString().trim()) ?? fallback;
    }

    final showBadgeVal = data['showFloatingBadge'] ??
        data['show_floating_badge'] ??
        data['showBadge'] ??
        data['show_badge'];
    final campaignEnabled = [json, data].every((source) =>
        ['success', 'isActive', 'is_active', 'active'].every((key) =>
            !source.containsKey(key) || parseBool(source[key], false)));

    final autoOpenVal = data['autoOpenBadgeScreen'] ??
        data['auto_open_badge_screen'] ??
        data['autoOpen'] ??
        data['auto_open'];

    final badgeDelayVal = data['floatingBadgeDelaySeconds'] ??
        data['floating_badge_delay_seconds'] ??
        data['floating_badge_delay'] ??
        data['floatingBadgeDelay'] ??
        data['badge_delay_seconds'] ??
        data['badge_delay'] ??
        data['badgeDelay'] ??
        data['delay_seconds'] ??
        data['delaySeconds'] ??
        data['delay'] ??
        data['time'] ??
        data['timer'] ??
        data['seconds'];

    final autoOpenDelayVal = data['autoOpenDelaySeconds'] ??
        data['auto_open_delay_seconds'] ??
        data['auto_open_delay'] ??
        data['autoOpenDelay'];

    final titleVal = data['rewardTitle'] ??
        data['reward_title'] ??
        data['title'];

    final subtitleVal = data['rewardSubtitle'] ??
        data['reward_subtitle'] ??
        data['subtitle'] ??
        data['description'];

    final imageVal = data['rewardImageUrl'] ??
        data['reward_image_url'] ??
        data['reward_image'] ??
        data['imageUrl'] ??
        data['image_url'] ??
        data['image'];

    final showSendInviteVal = data['showSendInviteButton'] ??
        data['show_send_invite_button'] ??
        data['showInviteButton'] ??
        data['show_invite_button'];

    final titleStr = titleVal?.toString().trim();
    final subtitleStr = subtitleVal?.toString().trim();
    final imageStr = imageVal?.toString().trim();

    return ReferralCampaignConfig(
      showFloatingBadge: campaignEnabled && parseBool(showBadgeVal, false),
      autoOpenBadgeScreen: campaignEnabled && parseBool(autoOpenVal, false),
      floatingBadgeDelaySeconds: parseInt(badgeDelayVal, 10),
      autoOpenDelaySeconds: parseInt(autoOpenDelayVal, 30),
      rewardTitle: (titleStr != null && titleStr.isNotEmpty)
          ? titleStr
          : "Refer 10 Friends & Win The Book",
      rewardSubtitle: (subtitleStr != null && subtitleStr.isNotEmpty)
          ? subtitleStr
          : "Get 'The 5 Levels of Leadership' physical book for your next level of leadership!",
      rewardImageUrl: (imageStr != null &&
              imageStr.isNotEmpty &&
              imageStr != 'null')
          ? imageStr
          : null,
      showSendInviteButton: parseBool(showSendInviteVal, true),
    );
  }

  Map<String, dynamic> toJson() => {
        'showFloatingBadge': showFloatingBadge,
        'autoOpenBadgeScreen': autoOpenBadgeScreen,
        'floatingBadgeDelaySeconds': floatingBadgeDelaySeconds,
        'autoOpenDelaySeconds': autoOpenDelaySeconds,
        'rewardTitle': rewardTitle,
        'rewardSubtitle': rewardSubtitle,
        'rewardImageUrl': rewardImageUrl,
        'showSendInviteButton': showSendInviteButton,
      };
}

class ReferralCampaignService {
  static ReferralCampaignConfig? _cachedConfig;

  static Future<ReferralCampaignConfig> fetchConfig({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedConfig != null) {
      return _cachedConfig!;
    }

    try {
      final dioClient = DioClient();
      debugPrint(
        '[ReferralCampaignService] Requesting: ${ApiEndpoints.referralCampaignConfig}',
      );
      final response = await dioClient.dio.get(
        ApiEndpoints.referralCampaignConfig,
      );
      debugPrint(
        '[ReferralCampaignService] Response status: ${response.statusCode}, data: ${response.data}',
      );

      if (response.statusCode == 200 && response.data != null) {
        dynamic rawData = response.data;
        if (rawData is Map<String, dynamic>) {
          final config = ReferralCampaignConfig.fromJson(rawData);
          _cachedConfig = config;
          debugPrint(
            '[ReferralCampaignService] Loaded config: showFloatingBadge=${config.showFloatingBadge}, floatingBadgeDelaySeconds=${config.floatingBadgeDelaySeconds}',
          );
          return config;
        }
      }
    } catch (e) {
      debugPrint('[ReferralCampaignService] Error loading campaign config from API: $e');
    }

    // A failed refresh must never revive an earlier promotion.
    _cachedConfig = null;
    return const ReferralCampaignConfig();
  }
}

/// Backward compatibility alias for existing callers
class DummyReferralCampaignService {
  static Future<ReferralCampaignConfig> fetchConfig({bool forceRefresh = false}) =>
      ReferralCampaignService.fetchConfig(forceRefresh: forceRefresh);
}
