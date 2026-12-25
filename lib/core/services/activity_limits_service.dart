import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../constants/api_endpoints.dart';
import '../network/api_exception.dart';
import '../router/app_router.dart' show AppRoutes;
import 'deep_link_service.dart';

/// Upgrade copy sent by the backend. The app never hardcodes limit numbers or
/// upgrade messages; it only renders what the server returns.
class ActivityUpgradeInfo {
  final String title;
  final String message;
  final String cta;

  const ActivityUpgradeInfo({
    required this.title,
    required this.message,
    required this.cta,
  });

  static ActivityUpgradeInfo? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    final title = raw['title']?.toString() ?? '';
    final message = raw['message']?.toString() ?? '';
    if (title.isEmpty && message.isEmpty) return null;
    return ActivityUpgradeInfo(
      title: title,
      message: message,
      cta: raw['cta']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'message': message,
        'cta': cta,
      };
}

/// The free plan does not allow the action any more. [ActivityLimitsService] has
/// already opened the Membership screen, so screens only show [message].
class ActivityLimitException implements Exception {
  final String message;

  const ActivityLimitException(this.message);

  /// Throws when [body] is a limit error from the server.
  static void throwIfLimited(dynamic body) {
    if (body is! Map) return;
    if (body['error_code']?.toString().startsWith('ACTIVITY_') != true) return;
    throw ActivityLimitException(body['message']?.toString() ?? '');
  }

  @override
  String toString() => message;
}

/// Server state for one `activity_key` (`GET /me/activity-limits`).
class ActivityLimit {
  final String key;
  final String name;

  /// `limited`, `unlimited` or `premium_only`.
  final String mode;
  final bool allowed;
  final bool showCounter;
  final int? limit;
  final int? used;
  final int? remaining;
  final DateTime? resetsAt;
  final bool showNudge;
  final String? nudgeText;
  final ActivityUpgradeInfo? upgrade;

  const ActivityLimit({
    required this.key,
    required this.name,
    required this.mode,
    required this.allowed,
    required this.showCounter,
    this.limit,
    this.used,
    this.remaining,
    this.resetsAt,
    this.showNudge = false,
    this.nudgeText,
    this.upgrade,
  });

  bool get isPremiumOnly => mode == 'premium_only';

  factory ActivityLimit.fromJson(String key, Map<String, dynamic> json) {
    int? asInt(dynamic v) => v == null ? null : int.tryParse(v.toString());
    return ActivityLimit(
      key: key,
      name: json['name']?.toString() ?? key,
      mode: json['mode']?.toString() ?? 'unlimited',
      allowed: json['allowed'] != false,
      showCounter: json['show_counter'] == true,
      limit: asInt(json['limit']),
      used: asInt(json['used']),
      remaining: asInt(json['remaining']),
      resetsAt: DateTime.tryParse(json['resets_at']?.toString() ?? '')?.toLocal(),
      showNudge: json['show_nudge'] == true,
      nudgeText: json['nudge_text']?.toString(),
      upgrade: ActivityUpgradeInfo.tryParse(json['upgrade']),
    );
  }

  ActivityLimit copyWith({
    bool? allowed,
    int? limit,
    int? used,
    int? remaining,
    DateTime? resetsAt,
    bool? showNudge,
    String? nudgeText,
    ActivityUpgradeInfo? upgrade,
  }) {
    return ActivityLimit(
      key: key,
      name: name,
      mode: mode,
      allowed: allowed ?? this.allowed,
      showCounter: showCounter,
      limit: limit ?? this.limit,
      used: used ?? this.used,
      remaining: remaining ?? this.remaining,
      resetsAt: resetsAt ?? this.resetsAt,
      showNudge: showNudge ?? this.showNudge,
      nudgeText: nudgeText ?? this.nudgeText,
      upgrade: upgrade ?? this.upgrade,
    );
  }
}

/// Single source of truth for free-plan activity limits.
///
/// Refreshes `GET /me/activity-limits` on launch, login, app resume, after a
/// membership purchase, and whenever any API response carries a higher
/// `meta.config_version`. Keeps counters in sync from `meta.quota`, and opens
/// the Membership screen when the server answers 403
/// `ACTIVITY_LIMIT_REACHED` / `ACTIVITY_PREMIUM_ONLY`.
class ActivityLimitsService with WidgetsBindingObserver {
  ActivityLimitsService._();
  static final ActivityLimitsService instance = ActivityLimitsService._();

  Dio? _dio;
  bool _observing = false;
  Future<void>? _refreshing;
  bool _membershipOpen = false;
  int _configVersion = 0;

  /// Latest limits keyed by `activity_key`. Empty until the first refresh.
  final ValueNotifier<Map<String, ActivityLimit>> limits =
      ValueNotifier<Map<String, ActivityLimit>>(const {});

  Set<String> _freePeerTargets = const {};

  /// Whether admins let members choose free Peers in the list for [target],
  /// such as `referral`. Off until the server says otherwise.
  bool canChooseFreePeers(String target) => _freePeerTargets.contains(target);

  ActivityLimit? limitFor(String activityKey) => limits.value[activityKey];

  /// Call once at startup with the app's Dio instance.
  void initialize(Dio dio) {
    _dio = dio;
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    unawaited(refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  /// Forget everything (logout).
  void clear() {
    _configVersion = 0;
    _freePeerTargets = const {};
    limits.value = const {};
  }

  /// Callers that arrive while one is running wait for that one.
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    final dio = _dio;
    if (dio == null) return;
    try {
      final res = await dio.get(ApiEndpoints.activityLimits);
      final body = res.data;
      final data = body is Map ? body['data'] : null;
      if (data is! Map) return;

      _configVersion =
          int.tryParse(data['config_version']?.toString() ?? '') ??
              _configVersion;
      final targets = data['free_peer_targets'];
      if (targets is Map) {
        _freePeerTargets = {
          for (final entry in targets.entries)
            if (entry.value == true) entry.key.toString(),
        };
      }
      final raw = data['activities'];
      if (raw is Map) {
        final parsed = <String, ActivityLimit>{};
        raw.forEach((k, v) {
          if (v is Map) {
            parsed[k.toString()] = ActivityLimit.fromJson(
              k.toString(),
              Map<String, dynamic>.from(v),
            );
          }
        });
        limits.value = parsed;
      }
    } catch (e) {
      // Not signed in yet, or offline: keep the last known limits.
      debugPrint('[ActivityLimits] refresh note: $e');
    }
  }

  /// Reads `meta.config_version` and `meta.quota` from any successful response.
  void handleResponseBody(dynamic body) {
    if (body is! Map) return;
    final meta = body['meta'];
    if (meta is! Map) return;

    final serverVersion = int.tryParse(
      meta['config_version']?.toString() ?? '',
    );
    if (serverVersion != null && serverVersion > _configVersion) {
      unawaited(refresh());
    }

    final quota = meta['quota'];
    if (quota is Map) _applyQuota(Map<String, dynamic>.from(quota));
  }

  void _applyQuota(Map<String, dynamic> quota) {
    final key = quota['activity_key']?.toString();
    final current = key == null ? null : limits.value[key];
    if (key == null || current == null) return;

    int? asInt(dynamic v) => v == null ? null : int.tryParse(v.toString());
    final remaining = asInt(quota['remaining']);
    limits.value = {
      ...limits.value,
      key: current.copyWith(
        limit: asInt(quota['limit']),
        used: asInt(quota['used']),
        remaining: remaining,
        resetsAt: DateTime.tryParse(quota['resets_at']?.toString() ?? '')
            ?.toLocal(),
        showNudge: quota['show_nudge'] == true,
        nudgeText: quota['nudge_text']?.toString(),
        allowed: remaining == null ? current.allowed : remaining > 0,
      ),
    };
  }

  /// Handles a failed request. Only 403 limit / premium errors open the
  /// Membership screen; 429 (rate limit) and everything else are ignored here.
  void handleError(DioException error) {
    if (error.response?.statusCode != 403) return;
    handleBlockedBody(error.response?.data);
  }

  /// The same for clients that do not use Dio errors, such as Group Discussion.
  void handleBlockedBody(dynamic body) {
    if (body is! Map) return;

    final code = body['error_code']?.toString();
    if (code != 'ACTIVITY_LIMIT_REACHED' && code != 'ACTIVITY_PREMIUM_ONLY') {
      return;
    }

    final data = body['data'];
    final upgrade = data is Map ? ActivityUpgradeInfo.tryParse(data['upgrade']) : null;
    final key = data is Map ? data['activity_key']?.toString() : null;

    final current = key == null ? null : limits.value[key];
    if (current != null) {
      limits.value = {
        ...limits.value,
        key!: current.copyWith(allowed: false, upgrade: upgrade),
      };
    }

    _openMembership(upgrade);
  }

  /// True when the server still allows [activityKey]. Otherwise opens the
  /// Membership screen, so nobody fills in a form that cannot be sent.
  Future<bool> allowOrUpgrade(String activityKey) async {
    if (limitFor(activityKey)?.allowed != false) return true;
    // The limit may have reset, or the Peer may have upgraded, since then.
    await refresh();
    final limit = limitFor(activityKey);
    if (limit?.allowed != false) return true;
    await _openMembership(limit?.upgrade);
    // They may have upgraded just now, and then it simply goes on.
    await refresh();
    return limitFor(activityKey)?.allowed != false;
  }

  /// Whether the plan refused what caused [error]. Trying another address for
  /// the same thing would be wrong then.
  static bool isLimitError(Object error) {
    if (error is ActivityLimitException) return true;
    final body = switch (error) {
      DioException(:final response) => response?.data,
      ApiException(:final data) => data,
      _ => null,
    };
    return body is Map &&
        body['error_code']?.toString().startsWith('ACTIVITY_') == true;
  }

  /// For a form that only exists to do [activityKey]. When the plan does not
  /// allow it, shows the Membership screen and closes the form after it.
  /// Returns whether it looks blocked, so the form does not open pickers.
  bool guardForm(State form, String activityKey) {
    if (limitFor(activityKey)?.allowed != false) return false;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final isAllowed = await allowOrUpgrade(activityKey);
      if (!isAllowed && form.mounted) Navigator.of(form.context).pop();
    });
    return true;
  }

  Future<void> _openMembership(ActivityUpgradeInfo? upgrade) async {
    if (_membershipOpen) return;
    final nav = DeepLinkService.instance.navigatorKey.currentState;
    if (nav == null) return;

    _membershipOpen = true;
    try {
      await nav.pushNamed(
        AppRoutes.membershipPaywall,
        arguments: {if (upgrade != null) 'upgrade': upgrade.toMap()},
      );
    } finally {
      _membershipOpen = false;
    }
  }
}
