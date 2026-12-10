import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../cache/app_cache_keys.dart';
import '../constants/api_endpoints.dart';
import '../network/dio_client.dart';

/// Standard placement keys controlled dynamically by the backend Admin Panel.
class LivingPlacementKey {
  LivingPlacementKey._();

  static const String speedNetworkingWaitingFacts =
      'speed_networking_waiting_facts';
  static const String homeDailyBrief = 'home_daily_brief';
  static const String nearMeNudge = 'near_me_nudge';
  static const String profileNudge = 'profile_nudge';
  static const String feedLoadingMessages = 'feed_loading_messages';
  static const String postCallFollowup = 'post_call_followup';
  static const String emptyStateMessages = 'empty_state_messages';
  static const String celebrationPrompts = 'celebration_prompts';
  static const String livePresencePulses = 'live_presence_pulses';
}

class LivingPromptItem {
  final String id;
  final String text;
  final String? subtitle;
  final String? ctaLabel;
  final String? ctaRoute;
  final String? icon;
  final String? badge;
  final int priority;
  final bool isActive;

  const LivingPromptItem({
    required this.id,
    required this.text,
    this.subtitle,
    this.ctaLabel,
    this.ctaRoute,
    this.icon,
    this.badge,
    this.priority = 0,
    this.isActive = true,
  });

  factory LivingPromptItem.fromJson(Map<String, dynamic> json) {
    return LivingPromptItem(
      id: (json['id'] ?? json['key'] ?? json['text'] ?? '').toString(),
      text: (json['text'] ?? json['title'] ?? json['message'] ?? '')
          .toString()
          .trim(),
      subtitle: json['subtitle']?.toString().trim(),
      ctaLabel: (json['cta_label'] ?? json['ctaLabel'])?.toString().trim(),
      ctaRoute: (json['cta_route'] ?? json['ctaRoute'])?.toString().trim(),
      icon: json['icon']?.toString().trim(),
      badge: json['badge']?.toString().trim(),
      priority: int.tryParse((json['priority'] ?? 0).toString()) ?? 0,
      isActive: json['is_active'] == null
          ? true
          : (json['is_active'] == true ||
                json['is_active'] == 1 ||
                json['is_active'] == '1' ||
                json['is_active'] == 'true'),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        if (subtitle != null) 'subtitle': subtitle,
        if (ctaLabel != null) 'cta_label': ctaLabel,
        if (ctaRoute != null) 'cta_route': ctaRoute,
        if (icon != null) 'icon': icon,
        if (badge != null) 'badge': badge,
        'priority': priority,
        'is_active': isActive,
      };

  /// Replaces `{{token}}` placeholders (e.g. `{{name}}`, `{{count}}`, `{{city}}`).
  String formatText(Map<String, String> tokens) {
    var result = text;
    tokens.forEach((key, value) {
      result = result.replaceAll('{{$key}}', value);
    });
    return result;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LivingPromptItem &&
          id == other.id &&
          text == other.text &&
          subtitle == other.subtitle &&
          ctaLabel == other.ctaLabel &&
          ctaRoute == other.ctaRoute &&
          icon == other.icon &&
          badge == other.badge &&
          priority == other.priority &&
          isActive == other.isActive;

  @override
  int get hashCode => Object.hash(
        id,
        text,
        subtitle,
        ctaLabel,
        ctaRoute,
        icon,
        badge,
        priority,
        isActive,
      );
}

class LivingPlacementConfig {
  final String key;
  final bool enabled;
  final int rotateIntervalSeconds;
  final bool animate;
  final List<LivingPromptItem> items;

  const LivingPlacementConfig({
    required this.key,
    this.enabled = true,
    this.rotateIntervalSeconds = 4,
    this.animate = true,
    this.items = const [],
  });

  List<LivingPromptItem> get activeItems {
    final list = items
        .where((item) => item.isActive && item.text.isNotEmpty)
        .toList()
      ..sort((a, b) => a.priority.compareTo(b.priority));
    return list;
  }

  factory LivingPlacementConfig.fromJson(
    String key,
    Map<String, dynamic> json,
  ) {
    final rawItems = json['items'];
    final parsedItems = <LivingPromptItem>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map) {
          final item = LivingPromptItem.fromJson(
            Map<String, dynamic>.from(entry),
          );
          if (item.text.isNotEmpty) parsedItems.add(item);
        }
      }
    }

    final interval = int.tryParse(
          (json['rotate_interval_seconds'] ??
                  json['rotateIntervalSeconds'] ??
                  4)
              .toString(),
        ) ??
        4;

    return LivingPlacementConfig(
      key: key,
      enabled: json['enabled'] == null
          ? (json['is_enabled'] != false)
          : (json['enabled'] == true ||
                json['enabled'] == 1 ||
                json['enabled'] == '1' ||
                json['enabled'] == 'true'),
      rotateIntervalSeconds: interval.clamp(2, 30),
      animate: json['animate'] == null
          ? true
          : (json['animate'] == true ||
                json['animate'] == 1 ||
                json['animate'] == 'true'),
      items: parsedItems,
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'enabled': enabled,
        'rotate_interval_seconds': rotateIntervalSeconds,
        'animate': animate,
        'items': items.map((e) => e.toJson()).toList(),
      };
}

class LivingAppConfig {
  final bool isEnabled;
  final Map<String, LivingPlacementConfig> placements;

  const LivingAppConfig({
    this.isEnabled = true,
    this.placements = const {},
  });

  /// Built-in defaults used before the backend responds; once the backend
  /// returns a placement, backend items and enabled flags take full control.
  static final LivingAppConfig defaults = LivingAppConfig(
    isEnabled: true,
    placements: {
      LivingPlacementKey.speedNetworkingWaitingFacts: LivingPlacementConfig(
        key: LivingPlacementKey.speedNetworkingWaitingFacts,
        enabled: true,
        rotateIntervalSeconds: 4,
        animate: true,
        items: const [
          LivingPromptItem(
            id: 'sn_1',
            badge: 'Instant Matching',
            icon: 'bolt',
            text:
                "You're automatically paired 1-on-1 with the next available peer.",
            priority: 1,
          ),
          LivingPromptItem(
            id: 'sn_2',
            badge: 'Focused Rounds',
            icon: 'timer',
            text:
                'Every round is timed so you can pitch fast and connect meaningfully.',
            priority: 2,
          ),
          LivingPromptItem(
            id: 'sn_3',
            badge: 'Extend When It Clicks',
            icon: 'add_circle',
            text:
                'Great conversation? Tap Extend to add extra time together.',
            priority: 3,
          ),
          LivingPromptItem(
            id: 'sn_4',
            badge: 'Switch Anytime',
            icon: 'skip_next',
            text: 'Tap Next Match anytime to move smoothly to a new peer.',
            priority: 4,
          ),
          LivingPromptItem(
            id: 'sn_5',
            badge: 'Connect & Follow',
            icon: 'person_add',
            text:
                'Send a Connect request or Follow peers right during or after your call.',
            priority: 5,
          ),
          LivingPromptItem(
            id: 'sn_6',
            badge: 'Schedule P2P',
            icon: 'calendar',
            text:
                'Turn a quick intro into a 1-on-1 P2P meeting with one tap.',
            priority: 6,
          ),
          LivingPromptItem(
            id: 'sn_7',
            badge: 'Quick Breaks',
            icon: 'coffee',
            text:
                'Enjoy a short breather between rounds before your next match.',
            priority: 7,
          ),
          LivingPromptItem(
            id: 'sn_8',
            badge: 'Multitask with PiP',
            icon: 'pip',
            text:
                'Minimize the screen — Picture-in-Picture keeps you in the queue.',
            priority: 8,
          ),
          LivingPromptItem(
            id: 'sn_9',
            badge: 'Safe Networking',
            icon: 'shield',
            text:
                'Stay in control — you can block or manage peers anytime.',
            priority: 9,
          ),
          LivingPromptItem(
            id: 'sn_10',
            badge: 'Summary & Creative',
            icon: 'sparkles',
            text:
                'Get a full networking summary and shareable creative when you finish.',
            priority: 10,
          ),
        ],
      ),
    },
  );

  LivingPlacementConfig? placementFor(String key) {
    if (!isEnabled) return null;
    final found = placements[key];
    if (found != null) {
      return found.enabled ? found : null;
    }
    return defaults.placements[key];
  }

  factory LivingAppConfig.fromJson(dynamic raw) {
    if (raw is! Map) return defaults;
    final root = Map<String, dynamic>.from(raw);
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : root;

    final masterEnabled = data['is_enabled'] == null
        ? (data['enabled'] != false)
        : (data['is_enabled'] == true ||
              data['is_enabled'] == 1 ||
              data['is_enabled'] == '1' ||
              data['is_enabled'] == 'true');

    final parsedPlacements = <String, LivingPlacementConfig>{};
    final rawPlacements = data['placements'];
    if (rawPlacements is Map) {
      rawPlacements.forEach((k, v) {
        if (v is Map) {
          final key = k.toString();
          parsedPlacements[key] = LivingPlacementConfig.fromJson(
            key,
            Map<String, dynamic>.from(v),
          );
        }
      });
    } else if (rawPlacements is List) {
      for (final entry in rawPlacements) {
        if (entry is Map) {
          final m = Map<String, dynamic>.from(entry);
          final key = (m['key'] ?? m['placement_key'] ?? '').toString().trim();
          if (key.isNotEmpty) {
            parsedPlacements[key] = LivingPlacementConfig.fromJson(key, m);
          }
        }
      }
    }

    return LivingAppConfig(
      isEnabled: masterEnabled,
      placements: parsedPlacements,
    );
  }

  Map<String, dynamic> toJson() => {
        'is_enabled': isEnabled,
        'placements': placements.map((k, v) => MapEntry(k, v.toJson())),
      };
}

/// Fetches, caches, and broadcasts dynamic "Living App" copy & feature toggles
/// per screen placement from `/app-config/living-prompts`.
class LivingAppConfigService {
  LivingAppConfigService._() {
    _loadFromCache();
  }

  static final LivingAppConfigService instance = LivingAppConfigService._();
  static const String _cacheKey = 'cached_living_app_config';

  final ValueNotifier<LivingAppConfig> configNotifier =
      ValueNotifier<LivingAppConfig>(LivingAppConfig.defaults);

  LivingAppConfig get currentConfig => configNotifier.value;
  bool _hasLoadedFromBackend = false;

  void _loadFromCache() {
    try {
      if (Hive.isBoxOpen(AppCacheBoxes.authBox)) {
        final raw = Hive.box(AppCacheBoxes.authBox).get(_cacheKey);
        if (raw is Map) {
          configNotifier.value = LivingAppConfig.fromJson(
            Map<String, dynamic>.from(raw),
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _saveToCache(LivingAppConfig config) async {
    try {
      final box = Hive.isBoxOpen(AppCacheBoxes.authBox)
          ? Hive.box(AppCacheBoxes.authBox)
          : await Hive.openBox(AppCacheBoxes.authBox);
      await box.put(_cacheKey, config.toJson());
    } catch (_) {}
  }

  Future<LivingAppConfig> fetchConfig({bool forceRefresh = false}) async {
    if (!forceRefresh && _hasLoadedFromBackend) {
      return currentConfig;
    }

    try {
      final response = await DioClient()
          .dio
          .get(
            ApiEndpoints.livingAppConfig,
            queryParameters: {'product': 'peers'},
            options: Options(
              receiveTimeout: const Duration(seconds: 4),
              sendTimeout: const Duration(seconds: 4),
            ),
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200 && response.data != null) {
        final parsed = LivingAppConfig.fromJson(response.data);
        _hasLoadedFromBackend = true;
        configNotifier.value = parsed;
        await _saveToCache(parsed);
        return parsed;
      }
    } catch (e) {
      debugPrint('[LivingAppConfigService] fetch note: $e');
    }

    return currentConfig;
  }
}
