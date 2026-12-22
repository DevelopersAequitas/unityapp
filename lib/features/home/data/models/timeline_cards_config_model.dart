import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';

/// Configuration flags for the 5 interactive timeline cards.
/// Configuration flags for the interactive timeline cards.
/// Driven dynamically by Admin Panel toggles from the backend.
class TimelineCardsConfig {
  // Legacy / foundational cards
  final bool profileCompletionEnabled;
  final bool youCanHelpEnabled;
  final bool eventsSpotlightEnabled;

  /// Referral widget for an open seat in a circle the member already joined.
  final bool circleVacancyEnabled;

  /// Join widget for a matching profile category in an unjoined circle.
  final bool circleJoinOpportunityEnabled;
  final bool suggestedPeersEnabled;

  // 17 Timeline Widget Designs
  final bool featuredPeerBusinessEnabled;
  final bool welcomeNewestPeersEnabled;
  final bool sameBusinessAnotherCityEnabled;
  final bool peerEarnedTitleEnabled;
  final bool beFirstToReplyEnabled;
  final bool quickPulsePollEnabled;
  final bool circlePhotoWallEnabled;
  final bool nextImpactTitleEnabled;
  final bool businessAnniversaryEnabled;
  final bool recordIntroVideoEnabled;
  final bool meetPeerOnVideoEnabled;
  final bool meetAreaLeadersEnabled;
  final bool messageFromFounderEnabled;
  final bool vyapaarJagatStoryEnabled;
  final bool impactTournamentEnabled;
  final bool peersStoreShowcaseEnabled;
  final bool inviteJoinedEnabled;
  final bool leadershipOpportunitiesEnabled;
  final bool awardOpportunitiesEnabled;
  final bool peersTalkEnabled;

  const TimelineCardsConfig({
    this.profileCompletionEnabled = true,
    this.youCanHelpEnabled = true,
    this.eventsSpotlightEnabled = true,
    this.circleVacancyEnabled = true,
    this.circleJoinOpportunityEnabled = false,
    this.suggestedPeersEnabled = true,
    // 17 Widgets defaults
    this.featuredPeerBusinessEnabled = false,
    this.welcomeNewestPeersEnabled = true,
    this.sameBusinessAnotherCityEnabled = false,
    this.peerEarnedTitleEnabled = false,
    this.beFirstToReplyEnabled = true,
    this.quickPulsePollEnabled = false,
    this.circlePhotoWallEnabled = false,
    this.nextImpactTitleEnabled = false,
    this.businessAnniversaryEnabled = false,
    this.recordIntroVideoEnabled = true,
    this.meetPeerOnVideoEnabled = false,
    this.meetAreaLeadersEnabled = false,
    this.messageFromFounderEnabled = false,
    this.vyapaarJagatStoryEnabled = false,
    this.impactTournamentEnabled = false,
    this.peersStoreShowcaseEnabled = false,
    this.inviteJoinedEnabled = false,
    this.leadershipOpportunitiesEnabled = false,
    this.awardOpportunitiesEnabled = false,
    this.peersTalkEnabled = true,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineCardsConfig &&
          runtimeType == other.runtimeType &&
          profileCompletionEnabled == other.profileCompletionEnabled &&
          youCanHelpEnabled == other.youCanHelpEnabled &&
          eventsSpotlightEnabled == other.eventsSpotlightEnabled &&
          circleVacancyEnabled == other.circleVacancyEnabled &&
          circleJoinOpportunityEnabled == other.circleJoinOpportunityEnabled &&
          suggestedPeersEnabled == other.suggestedPeersEnabled &&
          featuredPeerBusinessEnabled == other.featuredPeerBusinessEnabled &&
          welcomeNewestPeersEnabled == other.welcomeNewestPeersEnabled &&
          sameBusinessAnotherCityEnabled ==
              other.sameBusinessAnotherCityEnabled &&
          peerEarnedTitleEnabled == other.peerEarnedTitleEnabled &&
          beFirstToReplyEnabled == other.beFirstToReplyEnabled &&
          quickPulsePollEnabled == other.quickPulsePollEnabled &&
          circlePhotoWallEnabled == other.circlePhotoWallEnabled &&
          nextImpactTitleEnabled == other.nextImpactTitleEnabled &&
          businessAnniversaryEnabled == other.businessAnniversaryEnabled &&
          recordIntroVideoEnabled == other.recordIntroVideoEnabled &&
          meetPeerOnVideoEnabled == other.meetPeerOnVideoEnabled &&
          meetAreaLeadersEnabled == other.meetAreaLeadersEnabled &&
          messageFromFounderEnabled == other.messageFromFounderEnabled &&
          vyapaarJagatStoryEnabled == other.vyapaarJagatStoryEnabled &&
          impactTournamentEnabled == other.impactTournamentEnabled &&
          peersStoreShowcaseEnabled == other.peersStoreShowcaseEnabled &&
          inviteJoinedEnabled == other.inviteJoinedEnabled &&
          leadershipOpportunitiesEnabled ==
              other.leadershipOpportunitiesEnabled &&
          awardOpportunitiesEnabled == other.awardOpportunitiesEnabled &&
          peersTalkEnabled == other.peersTalkEnabled;

  @override
  int get hashCode => Object.hashAll([
    profileCompletionEnabled,
    youCanHelpEnabled,
    eventsSpotlightEnabled,
    circleVacancyEnabled,
    circleJoinOpportunityEnabled,
    suggestedPeersEnabled,
    featuredPeerBusinessEnabled,
    welcomeNewestPeersEnabled,
    sameBusinessAnotherCityEnabled,
    peerEarnedTitleEnabled,
    beFirstToReplyEnabled,
    quickPulsePollEnabled,
    circlePhotoWallEnabled,
    nextImpactTitleEnabled,
    businessAnniversaryEnabled,
    recordIntroVideoEnabled,
    meetPeerOnVideoEnabled,
    meetAreaLeadersEnabled,
    messageFromFounderEnabled,
    vyapaarJagatStoryEnabled,
    impactTournamentEnabled,
    peersStoreShowcaseEnabled,
    inviteJoinedEnabled,
    leadershipOpportunitiesEnabled,
    awardOpportunitiesEnabled,
  ]);

  /// Robust JSON parser that handles:
  /// - Direct Maps
  /// - Unified Admin Panel 'features' dictionary
  /// - 'timeline_cards' & 'timeline_card_configs' dictionaries
  /// - Array responses from SQL (`data: [{...}]`)
  /// - Key-Value row arrays (`data: [{key: 'profile_completion', value: 0}]`)
  /// - Boolean, number (0/1), and string values ('true', 'false', '0', '1', 'disabled', 'off')
  factory TimelineCardsConfig.fromJson(dynamic rawJson) {
    if (rawJson == null) return const TimelineCardsConfig();

    final Map<String, dynamic> merged = {};

    void absorbMap(dynamic source) {
      if (source is Map) {
        for (final entry in source.entries) {
          final k = entry.key.toString().trim();
          merged[k] = entry.value;
        }
      } else if (source is List) {
        for (final item in source) {
          if (item is Map) {
            if ((item.containsKey('key') ||
                    item.containsKey('setting_key') ||
                    item.containsKey('name')) &&
                (item.containsKey('value') ||
                    item.containsKey('setting_value') ||
                    item.containsKey('enabled'))) {
              final k = (item['key'] ?? item['setting_key'] ?? item['name'])
                  .toString()
                  .trim();
              final v =
                  item['value'] ?? item['setting_value'] ?? item['enabled'];
              merged[k] = v;
            } else {
              absorbMap(item);
            }
          }
        }
      }
    }

    absorbMap(rawJson);

    if (rawJson is Map && rawJson.containsKey('data')) {
      absorbMap(rawJson['data']);
    }

    final features = merged['features'];
    // Keep feature switches separate from timeline widget settings.
    for (final subKey in [
      'timeline_cards',
      'timeline_card_configs',
      'timelineCardConfigs',
      'timelineCards',
      'configs',
      'settings',
      'cards',
      'toggles',
    ]) {
      if (merged.containsKey(subKey)) {
        absorbMap(merged[subKey]);
      }
      if (rawJson is Map && rawJson.containsKey(subKey)) {
        absorbMap(rawJson[subKey]);
      }
      if (rawJson is Map &&
          rawJson['data'] is Map &&
          (rawJson['data'] as Map).containsKey(subKey)) {
        absorbMap((rawJson['data'] as Map)[subKey]);
      }
    }

    bool parseBool(dynamic val, bool fallback) {
      if (val == null) return fallback;
      if (val is bool) return val;
      if (val is num) return val != 0;
      final str = val.toString().toLowerCase().trim();
      if (str == 'true' ||
          str == '1' ||
          str == 'yes' ||
          str == 'on' ||
          str == 'enabled' ||
          str == 'active') {
        return true;
      }
      if (str == 'false' ||
          str == '0' ||
          str == 'no' ||
          str == 'off' ||
          str == 'disabled' ||
          str == 'inactive') {
        return false;
      }
      return fallback;
    }

    dynamic findVal(List<String> candidateKeys) {
      for (final k in candidateKeys) {
        if (merged.containsKey(k)) return merged[k];
      }
      for (final entry in merged.entries) {
        final cleanKey = entry.key
            .replaceAll('_', '')
            .replaceAll('-', '')
            .toLowerCase();
        for (final k in candidateKeys) {
          final target = k
              .replaceAll('_', '')
              .replaceAll('-', '')
              .toLowerCase();
          if (cleanKey == target) return entry.value;
        }
      }
      return null;
    }

    final profileVal = findVal([
      'profile_completion_enabled',
      'profileCompletionEnabled',
      'is_profile_completion_enabled',
      'isProfileCompletionEnabled',
      'enable_profile_completion',
      'enableProfileCompletion',
      'profile_completion',
      'profileCompletion',
      'profile_completeness',
      'profileCompleteness',
      'profile_completion_status',
      'profile_nudge_enabled',
      'profile_nudge',
      'profileNudge',
      'card_profile_completion',
      'profile_card',
    ]);

    final helpVal = findVal([
      'you_can_help_enabled',
      'youCanHelpEnabled',
      'is_you_can_help_enabled',
      'isYouCanHelpEnabled',
      'enable_you_can_help',
      'enableYouCanHelp',
      'you_can_help',
      'youCanHelp',
      'collab_asks_enabled',
      'collab_asks',
      'collaboration_ask',
      'ask_card',
      'ask_feed_card',
    ]);

    final eventVal = findVal([
      'events_spotlight_enabled',
      'eventsSpotlightEnabled',
      'is_events_spotlight_enabled',
      'isEventsSpotlightEnabled',
      'enable_events_spotlight',
      'enableEventsSpotlight',
      'events_spotlight',
      'eventsSpotlight',
      'event_spotlight_enabled',
      'event_spotlight',
      'events_card',
      'event_card',
    ]);

    final circleVal = findVal([
      'circle_vacancy_enabled',
      'circleVacancyEnabled',
      'is_circle_vacancy_enabled',
      'isCircleVacancyEnabled',
      'enable_circle_vacancy',
      'enableCircleVacancy',
      'circle_vacancy',
      'circleVacancy',
      'open_categories_enabled',
      'open_categories',
      'circle_categories_enabled',
      'circle_card',
    ]);
    final circleJoinOpportunityVal = findVal([
      'circle_join_opportunity_enabled',
      'circleJoinOpportunityEnabled',
      'is_circle_join_opportunity_enabled',
      'enable_circle_join_opportunity',
      'circle_join_match_enabled',
      'circleJoinMatchEnabled',
    ]);

    final peerVal = findVal([
      'suggested_peers_enabled',
      'suggestedPeersEnabled',
      'is_suggested_peers_enabled',
      'isSuggestedPeersEnabled',
      'enable_suggested_peers',
      'enableSuggestedPeers',
      'suggested_peers',
      'suggestedPeers',
      'matched_peers_enabled',
      'matched_peers',
      'peers_card',
      'match_suggestions',
    ]);

    // ── 17 Timeline Widgets Lookups ──────────────────────────────────────────
    final featVal = findVal([
      'featured_peer_business_enabled',
      'featuredPeerBusinessEnabled',
      'featured_business_enabled',
      'featured_business',
    ]);

    final welcomeVal = findVal([
      'welcome_newest_peers_enabled',
      'welcomeNewestPeersEnabled',
      'newest_peers_enabled',
      'welcome_peers',
    ]);

    final sameBizVal = findVal([
      'same_business_another_city_enabled',
      'sameBusinessAnotherCityEnabled',
      'cross_city_peers_enabled',
      'same_business_cross_city',
    ]);

    final titleEarnedVal = findVal([
      'peer_earned_title_enabled',
      'peerEarnedTitleEnabled',
      'milestone_celebration_enabled',
      'peer_title_earned',
    ]);

    final firstReplyVal = findVal([
      'be_first_to_reply_enabled',
      'beFirstToReplyEnabled',
      'unanswered_asks_enabled',
      'first_reply_card',
    ]);

    final pollVal = findVal([
      'quick_pulse_poll_enabled',
      'quickPulsePollEnabled',
      'pulse_poll_enabled',
      'timeline_poll',
    ]);

    final photoWallVal = findVal([
      'circle_photo_wall_enabled',
      'circlePhotoWallEnabled',
      'meeting_photos_enabled',
      'photo_wall',
    ]);

    final nextTitleVal = findVal([
      'next_impact_title_enabled',
      'nextImpactTitleEnabled',
      'impact_progress_ring_enabled',
      'impact_title_progress',
    ]);

    final annivVal = findVal([
      'business_anniversary_enabled',
      'businessAnniversaryEnabled',
      'anniversary_celebration_enabled',
      'company_anniversary',
    ]);

    final recVideoVal = findVal([
      'record_intro_video_enabled',
      'recordIntroVideoEnabled',
      'record_video_prompt_enabled',
      'intro_video_prompt',
    ]);

    final meetVideoVal = findVal([
      'meet_peer_on_video_enabled',
      'meetPeerOnVideoEnabled',
      'inline_shorts_enabled',
      'feed_video_player',
    ]);

    final areaLeadersVal = findVal([
      'meet_area_leaders_enabled',
      'meetAreaLeadersEnabled',
      'regional_leaders_enabled',
      'area_leaders_rail',
    ]);

    final founderMsgVal = findVal([
      'message_from_founder_enabled',
      'messageFromFounderEnabled',
      'founder_message_enabled',
      'ceo_monthly_message',
    ]);

    final vyapaarVal = findVal([
      'vyapaarjagat_story_enabled',
      'vyapaarJagatStoryEnabled',
      'pr_stories_enabled',
      'media_feature_card',
    ]);

    final tournamentVal = findVal([
      'impact_tournament_enabled',
      'impactTournamentEnabled',
      'tournament_leaderboard_enabled',
      'circle_tournament',
    ]);

    final storeVal = findVal([
      'peers_store_showcase_enabled',
      'peersStoreShowcaseEnabled',
      'store_showcase_enabled',
      'store_product_rail',
    ]);

    final inviteJoinedVal = findVal([
      'invite_joined_enabled',
      'inviteJoinedEnabled',
      'referral_joined_enabled',
      'invite_celebration',
    ]);
    final leadershipOppVal = features is Map
        ? features['leadership_opportunities_enabled']
        : null;
    final awardOppVal = features is Map
        ? features['award_opportunities_enabled']
        : null;

    return TimelineCardsConfig(
      profileCompletionEnabled: parseBool(profileVal, true),
      youCanHelpEnabled: parseBool(helpVal, true),
      eventsSpotlightEnabled: parseBool(eventVal, true),
      circleVacancyEnabled: parseBool(circleVal, true),
      circleJoinOpportunityEnabled: parseBool(
        circleJoinOpportunityVal,
        parseBool(circleVal, false),
      ),
      suggestedPeersEnabled: parseBool(peerVal, true),
      // 17 widgets
      featuredPeerBusinessEnabled: parseBool(featVal, false),
      welcomeNewestPeersEnabled: parseBool(welcomeVal, true),
      sameBusinessAnotherCityEnabled: parseBool(sameBizVal, false),
      peerEarnedTitleEnabled: parseBool(titleEarnedVal, false),
      beFirstToReplyEnabled: parseBool(firstReplyVal, true),
      quickPulsePollEnabled: parseBool(pollVal, false),
      circlePhotoWallEnabled: parseBool(photoWallVal, false),
      nextImpactTitleEnabled: parseBool(nextTitleVal, false),
      businessAnniversaryEnabled: parseBool(annivVal, false),
      recordIntroVideoEnabled: parseBool(recVideoVal, true),
      meetPeerOnVideoEnabled: parseBool(meetVideoVal, false),
      meetAreaLeadersEnabled: parseBool(areaLeadersVal, false),
      messageFromFounderEnabled: parseBool(founderMsgVal, false),
      vyapaarJagatStoryEnabled: parseBool(vyapaarVal, false),
      impactTournamentEnabled: parseBool(tournamentVal, false),
      peersStoreShowcaseEnabled: parseBool(storeVal, false),
      inviteJoinedEnabled: parseBool(inviteJoinedVal, false),
      leadershipOpportunitiesEnabled: parseBool(leadershipOppVal, false),
      awardOpportunitiesEnabled: parseBool(awardOppVal, false),
      peersTalkEnabled: parseBool(
        features is Map ? features['peers_talk_enabled'] : null,
        true,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'profile_completion_enabled': profileCompletionEnabled,
    'you_can_help_enabled': youCanHelpEnabled,
    'events_spotlight_enabled': eventsSpotlightEnabled,
    'circle_vacancy_enabled': circleVacancyEnabled,
    'circle_join_opportunity_enabled': circleJoinOpportunityEnabled,
    'suggested_peers_enabled': suggestedPeersEnabled,
    // 17 widgets
    'featured_peer_business_enabled': featuredPeerBusinessEnabled,
    'welcome_newest_peers_enabled': welcomeNewestPeersEnabled,
    'same_business_another_city_enabled': sameBusinessAnotherCityEnabled,
    'peer_earned_title_enabled': peerEarnedTitleEnabled,
    'be_first_to_reply_enabled': beFirstToReplyEnabled,
    'quick_pulse_poll_enabled': quickPulsePollEnabled,
    'circle_photo_wall_enabled': circlePhotoWallEnabled,
    'next_impact_title_enabled': nextImpactTitleEnabled,
    'business_anniversary_enabled': businessAnniversaryEnabled,
    'record_intro_video_enabled': recordIntroVideoEnabled,
    'meet_peer_on_video_enabled': meetPeerOnVideoEnabled,
    'meet_area_leaders_enabled': meetAreaLeadersEnabled,
    'message_from_founder_enabled': messageFromFounderEnabled,
    'vyapaarjagat_story_enabled': vyapaarJagatStoryEnabled,
    'impact_tournament_enabled': impactTournamentEnabled,
    'peers_store_showcase_enabled': peersStoreShowcaseEnabled,
    'invite_joined_enabled': inviteJoinedEnabled,
    'features': {
      'leadership_opportunities_enabled': leadershipOpportunitiesEnabled,
      'award_opportunities_enabled': awardOpportunitiesEnabled,
    },
  };
}

/// Service to fetch, cache, and reactively broadcast timeline cards toggles.
class TimelineCardsConfigService {
  TimelineCardsConfigService._() {
    _loadFromCache();
  }
  static final TimelineCardsConfigService instance =
      TimelineCardsConfigService._();

  // Ignore older cache entries written before the retained-widget defaults.
  static const String _cacheKey = 'cached_timeline_cards_config_v3';

  final ValueNotifier<TimelineCardsConfig> configNotifier =
      ValueNotifier<TimelineCardsConfig>(const TimelineCardsConfig());

  TimelineCardsConfig get currentConfig => configNotifier.value;
  bool _hasLoadedFromBackend = false;
  bool get hasLoadedFromBackend => _hasLoadedFromBackend;

  void _loadFromCache() {
    try {
      if (Hive.isBoxOpen(AppCacheBoxes.authBox)) {
        final box = Hive.box(AppCacheBoxes.authBox);
        final raw = box.get(_cacheKey);
        if (raw is Map) {
          configNotifier.value = TimelineCardsConfig.fromJson(
            Map<String, dynamic>.from(raw),
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _saveToCache(TimelineCardsConfig config) async {
    try {
      Box box;
      if (Hive.isBoxOpen(AppCacheBoxes.authBox)) {
        box = Hive.box(AppCacheBoxes.authBox);
      } else {
        box = await Hive.openBox(AppCacheBoxes.authBox);
      }
      await box.put(_cacheKey, config.toJson());
    } catch (_) {}
  }

  Future<TimelineCardsConfig>? _pending;

  Future<TimelineCardsConfig> fetchConfig({bool forceRefresh = false}) async {
    if (_pending != null) return _pending!;
    if (!forceRefresh && _hasLoadedFromBackend) return currentConfig;
    return _pending = _fetch().whenComplete(() => _pending = null);
  }

  Future<TimelineCardsConfig> _fetch() async {
    final dioClient = DioClient();
    final dio = dioClient.dio;

    final endpointsToTry = [
      '/app/config',
      ApiEndpoints.appConfig,
      ApiEndpoints.timelineCardsConfig,
    ];

    for (final endpoint in endpointsToTry) {
      try {
        debugPrint(
          '[TimelineCardsConfigService] Fetching toggles from: $endpoint',
        );
        final response = await dio
            .get(
              endpoint,
              queryParameters: {'product': 'peers'},
              options: Options(
                headers: {'Cache-Control': 'no-cache'},
                receiveTimeout: const Duration(seconds: 4),
                sendTimeout: const Duration(seconds: 4),
              ),
            )
            .timeout(const Duration(seconds: 4));

        if (response.statusCode == 200 && response.data != null) {
          final dynamic rawData = response.data;
          if (rawData is! Map || rawData['success'] == false) continue;
          final data = rawData['data'] ?? rawData;
          final standalone = endpoint == ApiEndpoints.timelineCardsConfig;
          if (!standalone && (data is! Map || data['features'] is! Map))
            continue;
          final newConfig = TimelineCardsConfig.fromJson({
            'features': standalone
                ? currentConfig.toJson()['features']
                : data['features'],
            'timeline_cards': standalone
                ? (data is Map ? data['timeline_cards'] ?? data : data)
                : data['timeline_cards'] ?? currentConfig.toJson(),
          });
          _hasLoadedFromBackend = !standalone;

          if (newConfig != configNotifier.value) {
            configNotifier.value = newConfig;
            debugPrint(
              '[TimelineCardsConfigService] ✅ Config changed! New toggles: '
              'profile=${newConfig.profileCompletionEnabled}, '
              'help=${newConfig.youCanHelpEnabled}, '
              'events=${newConfig.eventsSpotlightEnabled}, '
              'circle_referrals=${newConfig.circleVacancyEnabled}, '
              'circle_joins=${newConfig.circleJoinOpportunityEnabled}, '
              'peers=${newConfig.suggestedPeersEnabled}',
            );
          } else {
            debugPrint(
              '[TimelineCardsConfigService] Config matches current state: profile=${newConfig.profileCompletionEnabled}',
            );
          }

          _saveToCache(newConfig);
          return newConfig;
        }
      } catch (e) {
        debugPrint(
          '[TimelineCardsConfigService] Endpoint $endpoint skipped or failed: $e',
        );
      }
    }

    return currentConfig;
  }
}
