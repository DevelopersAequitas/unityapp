import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/core/constants/app_environment.dart';

class AppConfigService extends ChangeNotifier with WidgetsBindingObserver {
  AppConfigService._();
  static final AppConfigService instance = AppConfigService._();

  final ApiService _apiService = ApiService();
  
  // Storage keys (Scoped to each product to guarantee zero cross-flavor cache pollution)
  static String get _configKey => 'app_config_data_${AppEnvironment.product.name}_v2';

  // Config cache in memory
  Map<String, dynamic> _configData = {};

  Timer? _pollingTimer;

  int _configVersion = 0;
  int get configVersion => _configVersion;

  /// Starts the background polling timer to silently fetch config every 5 minutes.
  void startBackgroundPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      fetchFromServer();
    });
    WidgetsBinding.instance.addObserver(this);
  }

  /// Stops the background polling timer.
  void stopBackgroundPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint('[AppConfig] App resumed, fetching configuration from server...');
      fetchFromServer();
    }
  }

  /// Forces a global repaint of all RenderObjects. 
  /// This ensures that const widgets using DynamicColor instantly redraw 
  /// when the color configuration updates.
  void _forceGlobalRepaint() {
    try {
      if (WidgetsBinding.instance.rootElement != null) {
        void markNeedsPaintRecursive(RenderObject object) {
          object.markNeedsPaint();
          object.visitChildren(markNeedsPaintRecursive);
        }
        final root = WidgetsBinding.instance.rootElement!.renderObject;
        if (root != null) {
          markNeedsPaintRecursive(root);
        }
      }
    } catch (e) {
      debugPrint('[AppConfig] Error forcing repaint: $e');
    }
  }

  static final Map<String, String> _defaultLabelsFampreneur = {
    'app_name': 'Fempreneur',
    'peer': 'Fempreneur Member',
    'peers': 'Fempreneur Network',
    'my_peers': 'My Network',
    'peer_request': 'Connection Request',
    'community': 'Fempreneur Forum',
    'circle': 'Circle',
    'circles': 'Circles',
    'event': 'Event',
    'events': 'Events',
    'coin': 'Fempreneur Coin',
    'coins': 'Fempreneur Coins',
    'impact': 'Impact',
    'lives_impacted': 'Impact Score',
    'coins_earned': 'Fempreneur Coins',
    'referral': 'Referral',
    'referrals': 'Referrals',
    'business_deal': 'Fempreneur Deal',
    'p2p_meeting': 'Peer Meeting',
    'testimonial': 'Testimonial',
    'requirement': 'Need',
    'post_an_ask': 'Post a Need',
    'collaboration': 'Collaboration',
    'visitor': 'Guest',
    'register_visitor': 'Guest Pass',
    'circular': 'Announcement',
    'circulars': 'Announcements',
    'highlights': 'Highlights',
    'chat': 'Messages',
    'badge': 'Fempreneur Badge',
    'leaderboard': 'Fempreneur Leaderboard',
    'welcome_title': 'Welcome to the Fempreneur Ecosystem',
    'welcome_subtitle': 'Empowering women entrepreneurs in business and life',
    'register_button': 'Join Now',
    'login_button': 'Login',
    'join_now': 'Join Now',
    'share_message': 'I am part of Fempreneur, empowering women entrepreneurs in business and life. Join now!',
    'activities_section_title': 'FEMPRENEUR ACTIONS',
    'impact_section_title': 'IMPACT DASHBOARD',
    'tier_free': 'Free Member',
    'tier_basic': 'Fempreneur Member',
    'tier_premium': 'Premium Fempreneur Member',
    'tier_investor': 'Fempreneur Investor',
    'follow_us': 'Follow Us On',
    'follow_us_on': 'Follow Us On',
    'my_peers_tab': 'My Network',
    'my_circle_tab': 'My Circle',
    'home_tab': 'Feed',
    'post_prompt': 'Share an update...',
    'add_impact': 'Add Impact',
    'activities': 'Activities',
    'peers_impacted': 'Peers Impacted',
    'total_peers_impacted': 'Total Peers Impacted',
    'could_not_load_impacts': 'Could Not Load Impacts',
    'impact_details': 'Impact Details',
    'connections_section_title': 'FEM CONNECTIONS',
    'my_connections': 'My Connections',
    'circle_directory': 'Fem-Circle Directory',
    'district_directory': 'District Directory',
    'explore_circles': 'Explore Circles',
    'tap_to_join_circle': 'Tap to join a circle',
    'district': 'District',
    'search_peers_near_you': 'Search peers near you',
    'no_city_added': 'No City Added',
    'please_add_city_prompt': 'Please add your city to search and explore peers in your district directory.',
    'add_city': 'Add City',
  };

  // Default config values as fallbacks (Greenpreneur Spec)
  static final Map<String, String> _defaultLabelsGreenpreneur = {
    'app_name': 'Greenpreneur',
    'peer': 'Green Member',
    'peers': 'Green Network',
    'peer_request': 'Connection Request',
    'community': 'Green Forum',
    'circle': 'Eco-Circle',
    'circles': 'Eco-Circles',
    'event': 'Eco Event',
    'events': 'Eco Events',
    'coin': 'Green Coin',
    'coins': 'Green Coins',
    'impact': 'Green Impact',
    'lives_impacted': 'Impact Score',
    'coins_earned': 'Green Coins',
    'referral': 'Green Referral',
    'referrals': 'Green Referrals',
    'business_deal': 'Green Deal',
    'p2p_meeting': 'Peer Meeting',
    'testimonial': 'Testimonial',
    'requirement': 'Need',
    'post_an_ask': 'Post a Need',
    'collaboration': 'Collaboration',
    'visitor': 'Guest',
    'register_visitor': 'Guest Pass',
    'circular': 'Announcement',
    'circulars': 'Announcements',
    'highlights': 'Highlights',
    'chat': 'Messages',
    'badge': 'Green Badge',
    'leaderboard': 'Green Leaderboard',
    'welcome_title': 'Welcome to the Greenpreneur Ecosystem',
    'welcome_subtitle': "Join India's growing green entrepreneurship network",
    'join_now': 'Register Now',
    'share_message': "I am part of Greenpreneur, India's green entrepreneurship network...",
    'activities_section_title': 'GREEN ACTIONS',
    'impact_section_title': 'GREEN IMPACT DASHBOARD',
    'tier_free': 'Free Member',
    'tier_basic': 'Green Member',
    'tier_premium': 'Premium Green Member',
    'tier_investor': 'Green Investor',
    'follow_us': 'Follow Us On',
    'my_peers_tab': 'My Network',
    'my_circle_tab': 'Eco-Circle',
    'home_tab': 'Feed',
    'post_prompt': 'Share a green update...',
    'add_impact': 'Add Impact',
    'activities': 'Activities',
    'peers_impacted': 'Peers Impacted',
    'total_peers_impacted': 'Total Peers Impacted',
    'could_not_load_impacts': 'Could Not Load Impacts',
    'impact_details': 'Impact Details',
    'capture_a_meaningful_impact_you_created': 'Capture a meaningful impact you created',
    'date': 'Date',
    'select_date': 'Select Date',
    'impacted_peer': 'Impacted Peer',
    'loading_members': 'Loading members...',
    'type_to_search_member': 'Type to search peer...',
    'life_impact_action': 'Life Impact Action',
    'loading_actions': 'Loading actions...',
    'select_action': 'Select Action',
    'story_to_share': 'Story to Share (Optional)',
    'additional_remarks': 'Additional Remarks (Optional)',
    'submit_impact': 'Submit Impact',
    'please_select_date': 'Please select a date',
    'please_select_action': 'Please select an action',
    'please_select_impacted_peer': 'Please select an impacted peer',
    'impact_submitted_successfully': 'Impact submitted successfully',
    'retry': 'Retry',
    'no_impacts_yet': 'No Impacts Submitted Yet',
    'submit_an_impact_from_the_activities_tab': 'Submit an impact from the Activities tab to see it here.',
    'connections_section_title': 'GREEN CONNECTIONS',
    'my_connections': 'My Connections',
    'circle_directory': 'Eco-Circle Directory',
    'district_directory': 'District Directory',
    'explore_circles': 'Explore Eco-Circles',
    'tap_to_join_circle': 'Tap to join a circle',
    'district': 'District',
    'search_peers_near_you': 'Search peers near you',
    'no_city_added': 'No City Added',
    'please_add_city_prompt': 'Please add your city to search and explore peers in your district directory.',
    'add_city': 'Add City',
  };

  // Default config values as fallbacks (Peers Spec)
  static final Map<String, String> _defaultLabelsPeers = {
    'app_name': 'Peers Global Unity',
    'peer': 'Peer',
    'peers': 'Peers',
    'peer_request': 'Peer Request',
    'community': 'Community',
    'circle': 'Circle',
    'circles': 'Circles',
    'event': 'Event',
    'events': 'Events',
    'coin': 'Coin',
    'coins': 'Coins',
    'impact': 'Impact',
    'lives_impacted': 'Lives Impacted',
    'coins_earned': 'Coins Earned',
    'referral': 'Referral',
    'referrals': 'Referrals',
    'business_deal': 'Business Deal',
    'p2p_meeting': 'P2P Meeting',
    'testimonial': 'Testimonial',
    'requirement': 'Requirement',
    'post_an_ask': 'Post an Ask',
    'collaboration': 'Collaboration',
    'visitor': 'Visitor',
    'register_visitor': 'Register Visitor',
    'circular': 'Circular',
    'circulars': 'Circulars',
    'highlights': 'Highlights',
    'chat': 'Chat',
    'badge': 'Badge',
    'leaderboard': 'Leaderboard',
    'welcome_title': 'Welcome to Peers Global',
    'welcome_subtitle': "World's First Community of Collaboration",
    'join_now': 'Join Now',
    'share_message': 'Hey,\nHow are you doing?\nI am Entrepreneur at Peers Global...',
    'activities_section_title': 'ACTIVITIES',
    'impact_section_title': 'IMPACT SCORE',
    'tier_free': 'Free Member',
    'tier_basic': 'Unity Peer',
    'tier_premium': 'Chartered Peer',
    'tier_investor': 'Charter Investor',
    'follow_us': 'Follow Us On',
    'my_peers_tab': 'My Peers',
    'peers_tab': 'My Peers',
    'my_peers': 'My Peers',
    'my_circle_tab': 'My Circles',
    'circles_tab': 'My Circles',
    'my_circles': 'My Circles',
    'home_tab': 'Feed',
    'post_prompt': 'Write post content here...',
    'add_impact': 'Add Impact',
    'activities': 'Activities',
    'peers_impacted': 'Peers Impacted',
    'total_peers_impacted': 'Total Peers Impacted',
    'could_not_load_impacts': 'Could Not Load Impacts',
    'impact_details': 'Impact Details',
    'capture_a_meaningful_impact_you_created': 'Capture a meaningful impact you created',
    'date': 'Date',
    'select_date': 'Select Date',
    'impacted_peer': 'Impacted Peer',
    'loading_members': 'Loading members...',
    'type_to_search_member': 'Type to search peer...',
    'life_impact_action': 'Life Impact Action',
    'loading_actions': 'Loading actions...',
    'select_action': 'Select Action',
    'story_to_share': 'Story to Share (Optional)',
    'additional_remarks': 'Additional Remarks (Optional)',
    'submit_impact': 'Submit Impact',
    'please_select_date': 'Please select a date',
    'please_select_action': 'Please select an action',
    'please_select_impacted_peer': 'Please select an impacted peer',
    'impact_submitted_successfully': 'Impact submitted successfully',
    'retry': 'Retry',
    'no_impacts_yet': 'No Impacts Submitted Yet',
    'submit_an_impact_from_the_activities_tab': 'Submit an impact from the Activities tab to see it here.',
    'connections_section_title': 'MY CONNECTIONS',
    'my_connections': 'My Connections',
    'circle_directory': 'Circle Directory',
    'district_directory': 'District Directory',
    'explore_circles': 'Explore Circles',
    'tap_to_join_circle': 'Tap to join a circle',
    'district': 'District',
    'search_peers_near_you': 'Search peers near you',
    'no_city_added': 'No City Added',
    'please_add_city_prompt': 'Please add your city to search and explore peers in your district directory.',
    'add_city': 'Add City',
  };

  static final Map<String, bool> _defaultFeaturesPeers = {
    'events': true,
    'referrals': true,
    'business_deals': true,
    'p2p_meetings': true,
    'testimonials': true,
    'requirements': true,
    'collaborations': true,
    'collaboration_ask': true,
    'visitor_registration': true,
    'add_impact': true,
    'claim_coins': true,
    'coins_wallet': true,
    'leaderboard': true,
    'impact_score': true,
    'badges': true,
    'gratitude_score': false,
    'circles': true,
    'chat_messaging': true,
    'geo_nearby': true,
    'circulars': true,
    'gallery': true,
    'videos': true,
    'meeting_schedule': true,
    'invoices': true,
    'blocked_users': true,
    'welcome_creative': true,
    'feedback': true,
    'qr_scan': true,
    'community_feed': true,
    'leadership_form': true,
    'recommend_peer': true,
  };

  static final Map<String, bool> _defaultFeaturesGreenpreneur = {
    'events': true,
    'referrals': true,
    'business_deals': true,
    'p2p_meetings': true,
    'testimonials': true,
    'requirements': true,
    'collaborations': true,
    'collaboration_ask': true,
    'visitor_registration': true,
    'add_impact': true,
    'claim_coins': true,
    'coins_wallet': true,
    'leaderboard': true,
    'impact_score': true,
    'badges': true,
    'gratitude_score': false,
    'circles': true,
    'chat_messaging': true,
    'geo_nearby': false,
    'circulars': true,
    'gallery': true,
    'videos': true,
    'meeting_schedule': true,
    'invoices': true,
    'blocked_users': true,
    'welcome_creative': true,
    'feedback': true,
    'qr_scan': true,
    'community_feed': true,
    'leadership_form': true,
    'recommend_peer': true,
  };

  static final Map<String, bool> _defaultFeatures = _defaultFeaturesPeers;

  static final Map<String, bool> _defaultFeaturesFampreneur = {
    'events': true,
    'referrals': true,
    'business_deals': true,
    'p2p_meetings': true,
    'testimonials': true,
    'requirements': true,
    'collaborations': true,
    'collaboration_ask': true,
    'visitor_registration': true,
    'add_impact': true,
    'claim_coins': true,
    'coins_wallet': true,
    'leaderboard': true,
    'impact_score': true,
    'badges': true,
    'gratitude_score': false,
    'circles': true,
    'chat_messaging': true,
    'geo_nearby': false,
    'circulars': true,
    'gallery': true,
    'videos': true,
    'meeting_schedule': true,
    'invoices': true,
    'blocked_users': true,
    'welcome_creative': true,
    'feedback': true,
    'qr_scan': true,
    'community_feed': true,
    'leadership_form': true,
    'recommend_peer': true,
    'peers': true,
    'invite_friends': false,
    'last_month_activity': false,
    'introduced_peers': false,
    'birthday_anniversary': false,
    'business_profile': false,
    'collab_preferences': false,
    'all_activities': false,
    'user_posts': false,
    'subscriptions': false,
    'menu': true,
    'help_support': true,
    'rate_app': true,
    'share_app': true,
    'settings': true,
    'logout': true,
    'share_profile': true,
    'qr_code_modal': true,
    'intro_videos': false,
    'bookmarks': false,
    'circle_directory': true,
    'district_directory': true,
    'notifications': true,
    'coins_badge': false,
    'leadership_certificate': false,
    'entrepreneur_certificate': true,
  };

  static final Map<String, dynamic> _defaultAppInfoFampreneur = {
    'app_name': 'Fempreneur',
    'primary_color': '#9c44a2',
    'primary_dark_color': '#a955b4',
    'primary_light_color': '#b866be',
    'primary_ultra_light_color': '#E8F5E9',
    'secondary_color': '#0F172A',
    'secondary_light_color': '#475569',
    'background_color': '#F5F7FA',
    'background_light_color': '#F8F9FA',
    'background_secondary_color': '#F5F7FA',
    'background_dark_color': '#F0F2F5',
    'card_background_color': '#FFFFFF',
    'card_border_color': '#E5E7EB',
    'text_primary_color': '#466186',
    'text_secondary_color': '#6B7280',
    'splash_bg_color': '#F3E5F5',
    'playstore_url': 'https://play.google.com/store/apps/details?id=com.fempreneur.fempreneur',
    'appstore_url': 'https://apps.apple.com/app/id1234567890',
  };

  static final Map<String, dynamic> _defaultAppInfoGreenpreneur = {
    'app_name': 'Greenpreneur',
    'primary_color': '#0f8307',
    'primary_dark_color': '#1b5e20',
    'primary_light_color': '#81C784',
    'primary_ultra_light_color': '#e8f5e9',
    'secondary_color': '#0F172A', 
    'secondary_light_color': '#475569',
    'background_color': '#f5f7fa',
    'background_light_color': '#F8F9FA',
    'background_secondary_color': '#F5F7FA',
    'background_dark_color': '#F0F2F5',
    'card_background_color': '#FFFFFF',
    'card_border_color': '#E5E7EB',
    'text_primary_color': '#1F2937',
    'text_secondary_color': '#6b7280',
    'splash_bg_color': '#FFFFFF',
    'playstore_url': 'https://play.google.com/store/apps/details?id=com.unity.greenpreneur',
    'appstore_url': 'https://apps.apple.com/app/id1234567890',
  };

  static final Map<String, dynamic> _defaultAppInfoPeers = {
    'app_name': 'Peers Global Unity',
    'primary_color': '#0047AB',
    'primary_dark_color': '#003380',
    'primary_light_color': '#1E6BC7',
    'primary_ultra_light_color': '#E6F0FA',
    'secondary_color': '#1E293B',
    'secondary_light_color': '#475569',
    'background_color': '#FFFFFF',
    'background_light_color': '#F8F9FA',
    'background_secondary_color': '#F5F7FA',
    'background_dark_color': '#F0F2F5',
    'card_background_color': '#FFFFFF',
    'card_border_color': '#E5E7EB',
    'text_primary_color': '#1F2937',
    'text_secondary_color': '#6B7280',
    'splash_bg_color': '#EAF1FB',
    'playstore_url': 'https://play.google.com/store/apps/details?id=com.peers.peersunity',
    'appstore_url': 'https://apps.apple.com/us/app/peers-global-unity/id6739198477',
  };

  /// Checks if the configuration data matches the current product flavor to avoid cross-contamination.
  bool _isValidConfigForProduct(Map<String, dynamic> data) {
    if (data.isEmpty) return false;

    // Extract candidate indicators from incoming data
    final appInfo = data['app_info'] ?? data['branding'];
    final labels = data['labels'];
    final colors = data['colors'];

    String? appName;
    if (appInfo is Map && appInfo['app_name'] != null) {
      appName = appInfo['app_name'].toString().toLowerCase();
    } else if (labels is Map && labels['app_name'] != null) {
      appName = labels['app_name'].toString().toLowerCase();
    }

    String? primaryColor;
    if (colors is Map && colors['primary_color'] != null) {
      primaryColor = colors['primary_color'].toString().toLowerCase();
    } else if (appInfo is Map && appInfo['primary_color'] != null) {
      primaryColor = appInfo['primary_color'].toString().toLowerCase();
    }

    String? peerLabel;
    if (labels is Map && labels['peer'] != null) {
      peerLabel = labels['peer'].toString().toLowerCase();
    }

    String? circleLabel;
    if (labels is Map && labels['circle'] != null) {
      circleLabel = labels['circle'].toString().toLowerCase();
    }

    switch (AppEnvironment.product) {
      case Product.peers:
        if (appName != null && (appName.contains('greenpreneur') || appName.contains('fempreneur') || appName.contains('fampreneur'))) {
          debugPrint('[AppConfig] Rejected because appName "$appName" is not peers');
          return false;
        }
        if (peerLabel != null && (peerLabel.contains('green') || peerLabel.contains('fem'))) {
          debugPrint('[AppConfig] Rejected because peerLabel "$peerLabel" is not peers');
          return false;
        }
        if (circleLabel != null && (circleLabel.contains('eco') || circleLabel.contains('fem'))) {
          debugPrint('[AppConfig] Rejected because circleLabel "$circleLabel" is not peers');
          return false;
        }
        if (primaryColor != null && (primaryColor.contains('0f8307') || primaryColor.contains('6a1b9a') || primaryColor.contains('9c44a2'))) {
          debugPrint('[AppConfig] Rejected because primaryColor "$primaryColor" is for another flavor');
          return false;
        }
        return true;

      case Product.greenpreneur:
        if (appName != null && (appName.contains('peers') || appName.contains('fempreneur') || appName.contains('fampreneur'))) {
          return false;
        }
        if (peerLabel != null && (peerLabel == 'peer' || peerLabel.contains('fem'))) {
          return false;
        }
        if (circleLabel != null && (circleLabel == 'circle' || circleLabel.contains('fem'))) {
          return false;
        }
        if (primaryColor != null && (primaryColor.contains('0047ab') || primaryColor.contains('6a1b9a') || primaryColor.contains('9c44a2'))) {
          return false;
        }
        return true;

      case Product.fampreneur:
        if (appName != null && (appName.contains('peers') || appName.contains('greenpreneur'))) {
          return false;
        }
        if (peerLabel != null && (peerLabel.contains('green') || peerLabel.contains('peers global'))) {
          return false;
        }
        if (circleLabel != null && (circleLabel.contains('eco') || circleLabel.contains('green'))) {
          return false;
        }
        if (primaryColor != null && (primaryColor.contains('0047ab') || primaryColor.contains('0f8307'))) {
          return false;
        }
        return true;
    }
  }

  /// Loads configuration from local persistent storage (cache)
  Future<void> loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Clean up legacy non-product-scoped dirty cache if present
      if (prefs.containsKey('app_config_data_v2')) {
        await prefs.remove('app_config_data_v2');
      }

      final jsonStr = prefs.getString(_configKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
        if (_isValidConfigForProduct(decoded)) {
          _configData = decoded;
          _configVersion++;
          notifyListeners();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _forceGlobalRepaint();
          });
          debugPrint('[AppConfig] Loaded configuration from cache for product: ${AppEnvironment.product.name}');
        } else {
          // Clear dirty cache mismatch
          await prefs.remove(_configKey);
          debugPrint('[AppConfig] Removed mismatched configuration from cache for product: ${AppEnvironment.product.name}');
        }
      } else {
        debugPrint('[AppConfig] No cached configuration found for product: ${AppEnvironment.product.name}, using local defaults');
      }
    } catch (e) {
      debugPrint('[AppConfig] Error loading from storage: $e');
    }
  }

  /// Fetches new configuration from the server and updates cache.
  /// Does not throw/fail app startup if the server is unreachable.
  Future<void> fetchFromServer() async {
    try {
      final endpoint = '${ApiEndpoints.appConfig}?product=${AppEnvironment.product.name}';
      debugPrint('[AppConfig] Fetching config from server: $endpoint');
      final response = await _apiService.get(
        endpoint,
        requiresAuth: false, // Bootstrapper can be fetched before login
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = utf8.decode(response.bodyBytes);
        final decoded = jsonDecode(body);
        
        if (decoded is Map<String, dynamic>) {
          Map<String, dynamic> data;
          if (decoded['data'] is Map<String, dynamic>) {
            final subData = decoded['data'] as Map<String, dynamic>;
            if (subData['data'] is Map<String, dynamic>) {
              data = subData['data'] as Map<String, dynamic>;
            } else if (subData['config'] is Map<String, dynamic>) {
              data = subData['config'] as Map<String, dynamic>;
            } else {
              data = subData;
            }
          } else if (decoded['config'] is Map<String, dynamic>) {
            data = decoded['config'] as Map<String, dynamic>;
          } else {
            data = decoded;
          }

          if (data.isNotEmpty) {
            if (!_isValidConfigForProduct(data)) {
              debugPrint('[AppConfig] Server config rejected: does not match active product (${AppEnvironment.product.name})');
              return;
            }
            _configData = data;
            
            // Save to local cache
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_configKey, jsonEncode(_configData));
            _configVersion++;
            notifyListeners();
            _forceGlobalRepaint();
            debugPrint('[AppConfig] Configuration successfully updated from server and cached (version: $_configVersion)');
            return;
          }
        }
      }
      debugPrint('[AppConfig] Server returned non-200 or invalid format: ${response.statusCode}');
    } catch (e) {
      // Gracefully catch network / API errors so app doesn't crash
      debugPrint('[AppConfig] Gracefully caught server fetch error: $e');
    }
  }

  /// Translates a label key. Falls back to default value or standard local default label map.
  String translate(String key, [String? fallback]) {
    // 1. Try server config labels
    final serverLabels = _configData['labels'];
    if (serverLabels is Map) {
      String? foundVal;
      if (serverLabels.containsKey(key)) {
        foundVal = serverLabels[key]?.toString();
      }

      // Check standard aliases/stripped keys if not found
      if (foundVal == null || foundVal.isEmpty) {
        String altKey = key;
        if (key.endsWith('_tab')) {
          altKey = key.substring(0, key.length - 4);
        }
        if (serverLabels.containsKey(altKey)) {
          foundVal = serverLabels[altKey]?.toString();
        }
      }

      // Check common alias mappings for bottom navigation tabs
      if (foundVal == null || foundVal.isEmpty) {
        if (key == 'peers_tab' || key == 'my_peers_tab') {
          if (AppEnvironment.product == Product.peers) {
            foundVal = 'My Peers';
          } else if (serverLabels.containsKey('my_peers')) {
            foundVal = serverLabels['my_peers']?.toString();
          } else if (serverLabels.containsKey('peers')) {
            foundVal = serverLabels['peers']?.toString();
          }
        } else if (key == 'circles_tab' || key == 'my_circle_tab' || key == 'my_circles_tab') {
          if (AppEnvironment.product == Product.peers) {
            foundVal = 'My Circles';
          } else if (serverLabels.containsKey('my_circles')) {
            foundVal = serverLabels['my_circles']?.toString();
          } else if (serverLabels.containsKey('circles')) {
            foundVal = serverLabels['circles']?.toString();
          } else if (serverLabels.containsKey('circle')) {
            foundVal = serverLabels['circle']?.toString();
          }
        } else if (key == 'home_tab') {
          if (serverLabels.containsKey('feed')) {
            foundVal = serverLabels['feed']?.toString();
          }
        } else if (key == 'impact_tab' || key == 'impact' || key == 'impact_score' || key == 'green_impact_tab') {
          if (serverLabels.containsKey('lives_impacted')) {
            foundVal = serverLabels['lives_impacted']?.toString();
          } else if (serverLabels.containsKey('impact')) {
            foundVal = serverLabels['impact']?.toString();
          } else if (serverLabels.containsKey('impact_score')) {
            foundVal = serverLabels['impact_score']?.toString();
          }
        }
      }

      // 1b. Check membership labels map
      if (foundVal == null || foundVal.isEmpty) {
        final memLabels = _configData['membership_labels'];
        if (memLabels is Map) {
          if (memLabels.containsKey(key)) {
            foundVal = memLabels[key]?.toString();
          } else if (key == 'tier_basic' && memLabels.containsKey('unity_peer')) {
            foundVal = memLabels['unity_peer']?.toString();
          } else if (key == 'tier_free' && memLabels.containsKey('free_peer')) {
            foundVal = memLabels['free_peer']?.toString();
          } else if (key == 'tier_premium' && memLabels.containsKey('chartered_peer')) {
            foundVal = memLabels['chartered_peer']?.toString();
          } else if (key == 'tier_investor' && memLabels.containsKey('charter_investor')) {
            foundVal = memLabels['charter_investor']?.toString();
          }
        }
      }

      // 1c. Check icons list for matching icon_name if label not in labels map
      if (foundVal == null || foundVal.isEmpty) {
        final iconConfig = getIconConfig('bottom_navigation', key) ??
            getIconConfig('bottom_navigation', 'bottom_nav_${key.replaceAll('_tab', '')}') ??
            getIconConfig('bottom_navigation', key.replaceAll('_tab', '')) ??
            getIconConfig('plus_menu', key) ??
            getIconConfig('plus_menu', 'plus_$key') ??
            getIconConfig('highlights_grid', key) ??
            getIconConfig('highlights_grid', 'highlights_$key') ??
            getIconConfig('impact_dashboard', key) ??
            getIconConfig('impact_dashboard', 'impact_$key') ??
            getIconConfig('drawer_menu', key) ??
            getIconConfig('drawer_menu', 'drawer_$key') ??
            getIconConfig('menu_screen', key) ??
            getIconConfig('menu_screen', 'menu_$key');
        if (iconConfig != null && iconConfig['icon_name'] != null) {
          foundVal = iconConfig['icon_name']?.toString();
        }
      }

      if (foundVal != null && foundVal.isNotEmpty) {
        // Enforce brand safety on server labels to avoid cross-tenant contamination
        final lower = foundVal.toLowerCase();
        if (AppEnvironment.product == Product.peers) {
          if (lower.contains('greenpreneur') || lower.contains('fempreneur')) {
            foundVal = null;
          }
        } else if (AppEnvironment.product == Product.greenpreneur) {
          if (lower.contains('fempreneur') || lower.contains('peers global') || lower.contains('peers unity')) {
            foundVal = null;
          }
        } else if (AppEnvironment.product == Product.fampreneur) {
          if (lower.contains('greenpreneur') || lower.contains('peers global') || lower.contains('peers unity')) {
            foundVal = null;
          }
        }
        if (foundVal != null && foundVal.isNotEmpty) {
          return foundVal;
        }
      }
    }

    // 2. Try default local translations map
    final localDefault = AppEnvironment.product == Product.fampreneur
        ? _defaultLabelsFampreneur[key]
        : (AppEnvironment.product == Product.greenpreneur
            ? _defaultLabelsGreenpreneur[key]
            : _defaultLabelsPeers[key]);
    if (localDefault != null && localDefault.isNotEmpty) {
      return localDefault;
    }

    // 3. Fall back to custom fallback or the key itself
    if (fallback != null && fallback != key) {
      return fallback;
    }
    return fallback ?? key;
  }

  /// Checks if a feature key is enabled. Falls back to local default features map.
  bool isFeatureEnabled(String featureKey) {
    if (AppEnvironment.product == Product.fampreneur &&
        (featureKey == 'business_profile' || featureKey == 'business_info')) {
      return true;
    }
    if (AppEnvironment.product == Product.peers &&
        (featureKey == 'geo_nearby' ||
            featureKey == 'near_me' ||
            featureKey == 'nearby' ||
            featureKey == 'geo_nearby_screen')) {
      final serverFeatures = _configData['features'];
      if (serverFeatures is Map && serverFeatures.containsKey('geo_nearby')) {
        final val = serverFeatures['geo_nearby'];
        if (val is bool) return val;
        if (val is String) return val.toLowerCase() == 'true' || val == '1';
        if (val is num) return val == 1;
      }
      return true;
    }
    final serverFeatures = _configData['features'];
    
    // Resolve alias mappings back-and-forth between local keys and proposed backend keys
    final Map<String, List<String>> aliases = {
      'geo_nearby': ['near_me', 'nearby', 'geo_nearby_screen'],
      'near_me': ['geo_nearby', 'nearby', 'geo_nearby_screen'],
      'nearby': ['geo_nearby', 'near_me', 'geo_nearby_screen'],
      'geo_nearby_screen': ['geo_nearby', 'near_me', 'nearby'],
      'community_feed': ['feed'],
      'feed': ['community_feed'],
      'impact_score': ['impact', 'lives_impact', 'lives_impacted', 'life_impact', 'add_impact'],
      'impact': ['impact_score', 'lives_impact', 'lives_impacted', 'life_impact'],
      'lives_impact': ['impact_score', 'impact', 'lives_impacted', 'life_impact'],
      'lives_impacted': ['impact_score', 'impact', 'lives_impact', 'life_impact'],
      'life_impact': ['impact_score', 'impact', 'lives_impact', 'lives_impacted'],
      'coins': ['coins_wallet', 'claim_coins', 'my_coins'],
      'coins_wallet': ['coins', 'claim_coins', 'my_coins'],
      'claim_coins': ['coins_wallet', 'coins', 'my_coins'],
      'my_coins': ['coins_wallet', 'coins', 'claim_coins'],
      'gratitude_score': ['gratitude_script'],
      'gratitude_script': ['gratitude_score'],
      'introduced_peers': ['top_community_builders'],
      'top_community_builders': ['introduced_peers'],
      'become_mentor': ['become_a_mentor'],
      'become_a_mentor': ['become_mentor'],
      'become_speaker': ['become_a_speaker'],
      'become_a_speaker': ['become_speaker'],
      'sme_story': ['vyapaar_jagat'],
      'vyapaar_jagat': ['sme_story'],
      'leadership_certificate': ['leadership_certification'],
      'leadership_certification': ['leadership_certificate'],
      'entrepreneur_certificate': ['entrepreneur_certification'],
      'entrepreneur_certification': ['entrepreneur_certificate'],
      'requirements': ['open_requirements'],
      'open_requirements': ['requirements'],
      'leadership_form': ['leadership_role'],
      'leadership_role': ['leadership_form'],
      'invite_friends': ['my_network_screen'],
      'my_network_screen': ['invite_friends'],
      'visitor_registration': ['register_visitor'],
      'register_visitor': ['visitor_registration'],
      'circulars': ['circular'],
      'circular': ['circulars'],
      'last_month_activity': ['monthly_summary'],
      'monthly_summary': ['last_month_activity'],
      'birthday_anniversary': ['birthdays'],
      'birthdays': ['birthday_anniversary'],
      'business_profile': ['business_info'],
      'business_info': ['business_profile'],
      'user_posts': ['posts'],
      'posts': ['user_posts'],
      'all_activities': ['activity_summary'],
      'activity_summary': ['all_activities'],
      'collab_preferences': ['collaboration_preferences'],
      'collaboration_preferences': ['collab_preferences'],
      'circle': ['circles'],
      'circles': ['circle'],
      'connections': ['my_connections'],
      'my_connections': ['connections'],
    };

    final List<String> keysToCheck = [featureKey];
    if (aliases.containsKey(featureKey)) {
      keysToCheck.addAll(aliases[featureKey]!);
    }

    for (final checkKey in keysToCheck) {
      // Case 0: Check icons list for explicitly inactive items (is_active: false)
      final icons = _configData['icons'];
      if (icons is Map) {
        for (final group in icons.values) {
          if (group is List) {
            for (final item in group) {
              if (item is Map) {
                final fKey = item['feature_key'] ?? item['menu_key'] ?? item['icon_key'] ?? '';
                if (fKey == checkKey) {
                  final isActive = item['is_active'] ?? item['is_enabled'] ?? item['active'];
                  if (isActive == false || isActive == 'false' || isActive == 0) {
                    return false;
                  }
                }
              }
            }
          }
        }
      }

      // Case 1: Map format
      if (serverFeatures is Map) {
        if (serverFeatures.containsKey(checkKey)) {
          final val = serverFeatures[checkKey];
          if (val is bool) return val;
          if (val is String) return val.toLowerCase() == 'true' || val == '1';
          if (val is num) return val == 1;
        }
      }

      // Case 1b: Check dashboard_widgets map
      final dashboardWidgets = _configData['dashboard_widgets'];
      if (dashboardWidgets is Map && dashboardWidgets.containsKey(checkKey)) {
        final val = dashboardWidgets[checkKey];
        if (val is bool) return val;
        if (val is String) return val.toLowerCase() == 'true' || val == '1';
        if (val is num) return val == 1;
      }
      
      // Case 2: List of maps format
      if (serverFeatures is List) {
        for (final item in serverFeatures) {
          if (item is Map) {
            final key = item['feature_key'] ?? item['key'] ?? '';
            if (key == checkKey) {
              final val = item['is_enabled'] ?? item['enabled'] ?? true;
              if (val is bool) return val;
              if (val is String) return val.toLowerCase() == 'true' || val == '1';
              if (val is num) return val == 1;
            }
          }
        }
      }
    }
    
    // Check fallback in defaults list
    for (final checkKey in keysToCheck) {
      if (AppEnvironment.product == Product.fampreneur &&
          _defaultFeaturesFampreneur.containsKey(checkKey)) {
        return _defaultFeaturesFampreneur[checkKey]!;
      }
      if (AppEnvironment.product == Product.greenpreneur &&
          _defaultFeaturesGreenpreneur.containsKey(checkKey)) {
        return _defaultFeaturesGreenpreneur[checkKey]!;
      }
      if (AppEnvironment.product == Product.peers &&
          _defaultFeaturesPeers.containsKey(checkKey)) {
        return _defaultFeaturesPeers[checkKey]!;
      }
      if (_defaultFeatures.containsKey(checkKey)) {
        return _defaultFeatures[checkKey]!;
      }
    }

    return true; // Default to true if not specified in default list
  }

  /// Returns branding configuration value (colors, urls, etc.)
  dynamic getAppInfo(String infoKey) {
    // Check the 'colors' block if the key is a color
    if (infoKey.endsWith('color') || infoKey.contains('color')) {
      final colorsData = _configData['colors'];
      if (colorsData is Map && colorsData.containsKey(infoKey)) {
        final val = colorsData[infoKey]?.toString();
        if (val != null && val.isNotEmpty) {
          final valLower = val.toLowerCase();
          if (AppEnvironment.product == Product.peers) {
            // Peers MUST use the exact brand primary blue (#0047AB) and dark neutrals
            if (infoKey == 'primary_color') {
              return '#0047AB';
            }
            if (infoKey == 'primary_dark_color') {
              return '#003380';
            }
            if (infoKey == 'primary_light_color') {
              return '#1E6BC7';
            }
            if (infoKey == 'primary_ultra_light_color') {
              return '#E6F0FA';
            }
            if (infoKey == 'secondary_color' && (valLower.contains('1d4ed8') || valLower.contains('0d3157') || valLower.contains('81c784'))) {
              return '#1E293B';
            }
            if (infoKey == 'text_primary_color' && (valLower.contains('338b0e') || valLower.contains('466186'))) {
              return '#1F2937';
            }
          } else if (AppEnvironment.product == Product.greenpreneur) {
            if (infoKey == 'primary_color' && (valLower.contains('0047ab') || valLower.contains('6a1b9a') || valLower.contains('2563eb'))) {
              return _defaultAppInfoGreenpreneur[infoKey];
            }
            if (infoKey == 'secondary_color' && (valLower.contains('81c784') || valLower.contains('1d4ed8'))) {
              return '#0F172A';
            }
            if (infoKey == 'text_primary_color' && (valLower.contains('338b0e') || valLower.contains('466186'))) {
              return '#1F2937';
            }
          } else if (AppEnvironment.product == Product.fampreneur) {
            if (infoKey == 'primary_color' && (valLower.contains('0047ab') || valLower.contains('0f8307') || valLower.contains('2563eb'))) {
              return _defaultAppInfoFampreneur[infoKey];
            }
          }
          if (infoKey == 'secondary_color' && (val == '#81C784' || val == '#1D4ED8' || val == '#0D3157')) {
            return '#1E293B';
          }
          return val;
        }
      }
    }

    final serverAppInfo = _configData['app_info'] ?? _configData['branding'];
    if (serverAppInfo is Map && serverAppInfo.containsKey(infoKey)) {
      final val = serverAppInfo[infoKey];
      if (val != null) {
        if (infoKey == 'app_name') {
          final valStr = val.toString();
          if (AppEnvironment.product == Product.peers && (valStr.contains('Greenpreneur') || valStr.contains('Fempreneur'))) {
            return _defaultAppInfoPeers['app_name'];
          }
          if (AppEnvironment.product == Product.greenpreneur && (valStr.contains('Peers') || valStr.contains('Fempreneur'))) {
            return _defaultAppInfoGreenpreneur['app_name'];
          }
          if (AppEnvironment.product == Product.fampreneur && (valStr.contains('Peers') || valStr.contains('Greenpreneur'))) {
            return _defaultAppInfoFampreneur['app_name'];
          }
        }
        if (AppEnvironment.product == Product.peers && infoKey == 'primary_color') {
          return '#0047AB';
        }
        if (infoKey == 'secondary_color' && (val == '#81C784' || val == '#1D4ED8' || val == '#0D3157')) {
          return '#1E293B';
        }
        return val;
      }
    }
    
    if (infoKey == 'website_url' || infoKey == 'website') {
      final links = _configData['social_links'];
      if (links is Map) {
        final web = links['website'] ?? links['website_url'];
        if (web != null && web.toString().isNotEmpty) {
          return web.toString();
        }
      }
    }

    if (AppEnvironment.product == Product.fampreneur) {
      return _defaultAppInfoFampreneur[infoKey];
    }
    final isGreen = AppEnvironment.product == Product.greenpreneur;
    return isGreen ? _defaultAppInfoGreenpreneur[infoKey] : _defaultAppInfoPeers[infoKey];
  }

  /// Returns navigation menu items for type: bottom_nav, drawer, plus_menu, impact_menu
  List<Map<String, dynamic>> getNavigationMenu(String menuType) {
    debugPrint('[AppConfig] getNavigationMenu requested for: $menuType');
    
    String resolvedKey = menuType;
    if (menuType == 'drawer') {
      resolvedKey = 'drawer_menu';
    } else if (menuType == 'bottom_nav') {
      resolvedKey = 'bottom_navigation';
    }

    // Special case: Drawer menu toggles are managed under icons.drawer_menu or top-level drawer_menu
    if (resolvedKey == 'drawer_menu') {
      final icons = _configData['icons'];
      if (icons is Map) {
        final list = icons['drawer_menu'];
        if (list is List && list.isNotEmpty) {
          debugPrint('[AppConfig] Found drawer menu in icons.drawer_menu, items: ${list.length}');
          return list.map((item) => Map<String, dynamic>.from(item)).toList();
        }
      }
      if (_configData['drawer_menu'] is List) {
        final list = _configData['drawer_menu'] as List;
        if (list.isNotEmpty) {
          debugPrint('[AppConfig] Found drawer menu in top-level drawer_menu, items: ${list.length}');
          return list.map((item) => Map<String, dynamic>.from(item)).toList();
        }
      }
    }

    // 1. Try navigation_menu first (admin panel / primary configuration format)
    final menu = _configData['navigation_menu'];
    if (menu is Map) {
      final list = menu[resolvedKey] ?? menu[menuType];
      if (list is List && list.isNotEmpty) {
        debugPrint('[AppConfig] Found menu in navigation_menu, items: ${list.length}');
        return list.map((item) => Map<String, dynamic>.from(item)).toList();
      }
    }

    // 2. Try icons mapping from backend config second (fallback configuration)
    final icons = _configData['icons'];
    if (icons is Map) {
      final list = icons[resolvedKey] ?? icons[menuType];
      if (list is List && list.isNotEmpty) {
        debugPrint('[AppConfig] Found menu in icons, items: ${list.length}');
        return list.map((item) => Map<String, dynamic>.from(item)).toList();
      }
    }
    
    debugPrint('[AppConfig] No menu config found in server data for $menuType, using fallback');
    // Fallbacks
    if (menuType == 'bottom_nav') {
      return [
        {"key": "home", "label": "Feed", "icon": "home", "route_name": "home", "feature_key": "community_feed", "order": 1},
        {"key": "my_peers", "label": "My Network", "icon": "people", "route_name": "my_peers", "feature_key": "peers", "order": 2},
        {"key": "circles", "label": "My Circle", "icon": "circle", "route_name": "circles", "feature_key": "circles", "order": 3},
        {"key": "highlights", "label": "Highlights", "icon": "magic_star", "route_name": "highlights", "feature_key": "highlights", "order": 4},
      ];
    }
    return [];
  }

  /// Checks if a dashboard widget is enabled
  bool isWidgetEnabled(String widgetKey) {
    // 1. Direct check in dashboard_widgets / widgets map
    final widgets = _configData['dashboard_widgets'] ?? _configData['widgets'];
    if (widgets is Map) {
      if (widgets.containsKey(widgetKey)) {
        final val = widgets[widgetKey];
        if (val is bool) return val;
        if (val is String) return val.toLowerCase() == 'true' || val == '1';
        if (val is num) return val == 1;
      }
      final widgetAliases = {
        'circle_directory': ['circle_directory', 'circles_directory', 'circle_widget', 'circles'],
        'district_directory': ['district_directory', 'districts_directory', 'district_widget', 'city_directory', 'district'],
        'connections_section': ['connections_section', 'connections', 'home_connections'],
      };
      if (widgetAliases.containsKey(widgetKey)) {
        for (final alt in widgetAliases[widgetKey]!) {
          if (widgets.containsKey(alt)) {
            final val = widgets[alt];
            if (val is bool) return val;
            if (val is String) return val.toLowerCase() == 'true' || val == '1';
            if (val is num) return val == 1;
          }
        }
      }
    }

    // 2. Direct check in features map ONLY for explicit widgetKey name
    final features = _configData['features'];
    if (features is Map && features.containsKey(widgetKey)) {
      final val = features[widgetKey];
      if (val is bool) return val;
      if (val is String) return val.toLowerCase() == 'true' || val == '1';
      if (val is num) return val == 1;
    }

    // 3. Top-level check in config data
    if (_configData.containsKey(widgetKey)) {
      final val = _configData[widgetKey];
      if (val is bool) return val;
      if (val is String) return val.toLowerCase() == 'true' || val == '1';
      if (val is num) return val == 1;
    }

    return true; // Default to true
  }

  /// Translates a membership label
  String getMembershipLabel(String key, String fallback) {
    final memLabels = _configData['membership_labels'];
    if (memLabels is Map && memLabels.containsKey(key)) {
      final val = memLabels[key];
      if (val != null && val.toString().isNotEmpty) {
        return val.toString();
      }
    }
    return fallback;
  }

  /// Returns social links
  String getSocialLink(String platform, String fallback) {
    final links = _configData['social_links'];
    if (links is Map && links.containsKey(platform)) {
      final val = links[platform];
      if (val != null && val.toString().isNotEmpty) {
        return val.toString();
      }
    }
    return fallback;
  }

  /// Returns the icon configuration map for a given group and key
  Map<String, dynamic>? getIconConfig(String group, String key) {
    final icons = _configData['icons'];
    if (icons is Map && icons.containsKey(group)) {
      final list = icons[group];
      if (list is List) {
        for (final item in list) {
          if (item is Map) {
            final iconKey = item['icon_key'] ?? '';
            final menuKey = item['menu_key'] ?? '';
            if (iconKey == key || menuKey == key) {
              return Map<String, dynamic>.from(item);
            }
          }
        }
      }
    }
    return null;
  }
}
