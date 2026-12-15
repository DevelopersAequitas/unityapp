import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../profile/domain/entities/profile_entity.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../domain/entities/timeline_item_entity.dart';

enum GenieCelebrationType { birthday, anniversary, welcome }

class GenieCelebrationInfo {
  final GenieCelebrationType type;
  final String? targetUserId;
  final String targetName;

  const GenieCelebrationInfo({
    required this.type,
    required this.targetUserId,
    required this.targetName,
  });

  bool get isBirthday => type == GenieCelebrationType.birthday;
  bool get isAnniversary => type == GenieCelebrationType.anniversary;
  bool get isWelcome => type == GenieCelebrationType.welcome;
  bool get hasTargetUserId =>
      targetUserId != null && targetUserId!.trim().isNotEmpty;

  String get emoji => isBirthday ? '🎂' : (isWelcome ? '🎊' : '🎉');
  String get occasionLabel =>
      isBirthday ? 'Birthday' : (isWelcome ? 'Welcome' : 'Anniversary');

  /// Comment text with clickable structured mention `@[Name](userId)`
  /// so `MentionTextView` renders it as a clickable peer mention.
  String buildCommentContent() {
    final mentionToken = hasTargetUserId
        ? '@[$targetName](${targetUserId!.trim()})'
        : targetName;
    if (isBirthday) {
      return '🎂 Happy Birthday, $mentionToken! Wishing you a wonderful year ahead filled with happiness, good health, and continued success! 🎉✨';
    }
    if (isWelcome) {
      return '🎊 Welcome to Peers Global, $mentionToken! We are glad you are here. Looking forward to connecting, collaborating, and growing together! 🎉✨';
    }
    return '🎉 Happy Anniversary, $mentionToken! Wishing you many more years of happiness, growth, and great milestones ahead! ✨';
  }

  /// Structured mentions payload sent alongside the comment.
  List<Map<String, dynamic>> buildCommentMentions() {
    if (!hasTargetUserId) return const [];
    return [
      {
        'id': targetUserId!.trim(),
        'name': targetName,
      },
    ];
  }

  /// Direct chat message text sent to the celebrant via the existing chat flow.
  String buildDirectMessageContent() {
    if (isBirthday) {
      return '🎂 Happy Birthday, $targetName! Wishing you a fantastic year ahead filled with joy, good health, and great success! 🎉✨';
    }
    if (isWelcome) {
      return '🎊 Welcome to Peers Global, $targetName! We are glad you are here. Looking forward to connecting, collaborating, and growing together! 🎉✨';
    }
    return '🎉 Happy Anniversary, $targetName! Wishing you continued happiness, growth, and many more wonderful milestones ahead! ✨';
  }
}

/// Detects Peers Global Genie birthday & anniversary creative posts and
/// tracks which posts the current user has already auto-wished.
class GenieCelebrationHelper {
  GenieCelebrationHelper._();

  static const String _wishedPostsCacheKeyPrefix = 'genie_wished_post_ids';
  static final Map<String, Set<String>> _wishedPostIdsByCacheKey =
      <String, Set<String>>{};
  static final Set<String> _hydratedCacheKeys = <String>{};
  static final Set<GenieCelebrationType> _dismissedDatePromptsThisSession =
      <GenieCelebrationType>{};

  static final RegExp _structuredMentionRegex = RegExp(
    r'@\[([^\]]+)\]\(([^)]+)\)|@\{([^:]+):([^}]+)\}|@\[([^:]+):([^\]]+)\]',
  );

  static final RegExp _birthdayNameRegex = RegExp(
    r'happy\s+birthday[,\s]+([A-Za-z][A-Za-z\s.\x27-]{1,45}?)(?:[!.,\n]|$)',
    caseSensitive: false,
  );

  static final RegExp _anniversaryNameRegex = RegExp(
    r'happy\s+(?:work\s+|wedding\s+|business\s+)?anniversary[,\s]+([A-Za-z][A-Za-z\s.\x27-]{1,45}?)(?:[!.,\n]|$)',
    caseSensitive: false,
  );

  static final RegExp _welcomeNameRegex = RegExp(
    r'(?:welcome(?:\s+to\s+peers\s*global)?[,\s]+|warm\s+welcome\s+to\s+)([A-Za-z][A-Za-z\s.\x27-]{1,45}?)(?:[!.,\n]|$)',
    caseSensitive: false,
  );

  static String _cacheKeyForUser(String? userId) {
    final trimmed = userId?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return '${_wishedPostsCacheKeyPrefix}_$trimmed';
    }
    return _wishedPostsCacheKeyPrefix;
  }

  static bool hasDismissedDatePrompt(GenieCelebrationType type) =>
      _dismissedDatePromptsThisSession.contains(type);

  static void markDatePromptDismissed(GenieCelebrationType type) {
    _dismissedDatePromptsThisSession.add(type);
  }

  /// Returns true if the current user has not added a valid date for [type]
  /// (`dob` for birthday, `anniversaryDate` for anniversary).
  static bool isCelebrationDateMissing(
    ProfileEntity profile,
    GenieCelebrationType type,
  ) {
    final raw = type == GenieCelebrationType.birthday
        ? profile.dob
        : profile.anniversaryDate;
    if (raw == null) return true;
    final trimmed = raw.trim();
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty ||
        lower == 'null' ||
        lower == 'n/a' ||
        lower == 'none' ||
        lower == '-' ||
        lower.startsWith('0000-00-00')) {
      return true;
    }
    return AppDateFormatter.parseFlexible(trimmed) == null;
  }

  /// Determines which missing celebration date should be prompted for after
  /// wishing on a [postType] creative:
  /// 1. Prefer the matching date for [postType] if it is missing and not
  ///    dismissed this session.
  /// 2. Otherwise check the other celebration date (e.g., if Birthday is filled
  ///    but Anniversary is missing, still prompt to add Anniversary, and vice
  ///    versa).
  /// Returns `null` if both dates are filled (or dismissed this session).
  static GenieCelebrationType? resolveMissingPromptType(
    ProfileEntity profile,
    GenieCelebrationType postType,
  ) {
    if (postType == GenieCelebrationType.welcome) return null;
    final otherType = postType == GenieCelebrationType.birthday
        ? GenieCelebrationType.anniversary
        : GenieCelebrationType.birthday;

    if (isCelebrationDateMissing(profile, postType) &&
        !hasDismissedDatePrompt(postType)) {
      return postType;
    }

    if (isCelebrationDateMissing(profile, otherType) &&
        !hasDismissedDatePrompt(otherType)) {
      return otherType;
    }

    return null;
  }

  static void _readFromOpenBox(Box box, String cacheKey) {
    final set = _wishedPostIdsByCacheKey.putIfAbsent(
      cacheKey,
      () => <String>{},
    );
    final raw = box.get(cacheKey);
    if (raw is List) {
      set.addAll(raw.map((e) => e.toString()));
    }
    // Also read legacy unscoped key so posts wished before per-user scoping
    // stay marked as wished after restart.
    if (cacheKey != _wishedPostsCacheKeyPrefix) {
      final legacy = box.get(_wishedPostsCacheKeyPrefix);
      if (legacy is List) {
        set.addAll(legacy.map((e) => e.toString()));
      }
    }
    _hydratedCacheKeys.add(cacheKey);
  }

  static void _tryHydrateSync(String cacheKey) {
    if (_hydratedCacheKeys.contains(cacheKey)) return;
    try {
      if (Hive.isBoxOpen(AppCacheBoxes.appCacheBox)) {
        _readFromOpenBox(Hive.box(AppCacheBoxes.appCacheBox), cacheKey);
      }
    } catch (_) {}
  }

  static Future<void> ensureHydratedAsync({String? userId}) async {
    final cacheKey = _cacheKeyForUser(userId);
    if (_hydratedCacheKeys.contains(cacheKey)) return;
    try {
      final box = Hive.isBoxOpen(AppCacheBoxes.appCacheBox)
          ? Hive.box(AppCacheBoxes.appCacheBox)
          : await Hive.openBox(AppCacheBoxes.appCacheBox);
      _readFromOpenBox(box, cacheKey);
    } catch (_) {}
  }

  static bool hasWishedPost(String postId, {String? userId}) {
    final cacheKey = _cacheKeyForUser(userId);
    _tryHydrateSync(cacheKey);
    if (_wishedPostIdsByCacheKey[cacheKey]?.contains(postId) == true) {
      return true;
    }
    if (cacheKey != _wishedPostsCacheKeyPrefix) {
      _tryHydrateSync(_wishedPostsCacheKeyPrefix);
      if (_wishedPostIdsByCacheKey[_wishedPostsCacheKeyPrefix]?.contains(
            postId,
          ) ==
          true) {
        return true;
      }
    }
    return false;
  }

  static Future<bool> hasWishedPostAsync(
    String postId, {
    String? userId,
  }) async {
    await ensureHydratedAsync(userId: userId);
    return hasWishedPost(postId, userId: userId);
  }

  static Future<void> markPostWished(String postId, {String? userId}) async {
    final cacheKey = _cacheKeyForUser(userId);
    await ensureHydratedAsync(userId: userId);
    final set = _wishedPostIdsByCacheKey.putIfAbsent(
      cacheKey,
      () => <String>{},
    );
    set.add(postId);
    try {
      final box = Hive.isBoxOpen(AppCacheBoxes.appCacheBox)
          ? Hive.box(AppCacheBoxes.appCacheBox)
          : await Hive.openBox(AppCacheBoxes.appCacheBox);
      // Keep the most recent 200 wished post IDs to keep local cache compact.
      final list = set.toList();
      final trimmed = list.length > 200 ? list.sublist(list.length - 200) : list;
      await box.put(cacheKey, trimmed);
    } catch (_) {}
  }

  static String? getCurrentUserId(BuildContext context) {
    try {
      final profileId = context.read<ProfileBloc>().state.profile?.id.trim();
      if (profileId != null && profileId.isNotEmpty) return profileId;
    } catch (_) {}

    try {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated &&
          authState.user.id.trim().isNotEmpty) {
        return authState.user.id.trim();
      }
      if (authState is AuthVerifySuccess &&
          authState.user.id.trim().isNotEmpty) {
        return authState.user.id.trim();
      }
    } catch (_) {}

    return null;
  }

  static bool _isPeersGlobalGeniePost(TimelineItemEntity item) {
    final authorName = (item.author?.displayName ?? '').trim().toLowerCase();
    final company = (item.author?.companyName ?? '').trim().toLowerCase();
    final designation = (item.author?.designation ?? '').trim().toLowerCase();
    final postType = (item.postType ?? '').trim().toLowerCase();
    final lowerTags = item.tags.map((t) => t.trim().toLowerCase()).toSet();

    if (authorName.contains('peers global genie') ||
        authorName.contains('peersglobal genie') ||
        authorName == 'pg genie' ||
        company.contains('peers global genie') ||
        designation.contains('peers global genie')) {
      return true;
    }

    if (postType == 'birthday' ||
        postType == 'anniversary' ||
        postType == 'welcome' ||
        postType == 'genie_birthday' ||
        postType == 'genie_anniversary' ||
        postType == 'genie_welcome' ||
        postType == 'welcome_peer' ||
        postType == 'celebration') {
      return true;
    }

    if (lowerTags.contains('genie_birthday') ||
        lowerTags.contains('genie_anniversary') ||
        lowerTags.contains('genie_welcome') ||
        lowerTags.contains('welcome_peer') ||
        lowerTags.contains('genie_celebration')) {
      return true;
    }

    return false;
  }

  static GenieCelebrationType? _detectCelebrationType(TimelineItemEntity item) {
    final postType = (item.postType ?? '').trim().toLowerCase();
    final lowerTags = item.tags.map((t) => t.trim().toLowerCase()).toSet();
    final lowerText = item.contentText.toLowerCase();

    if (postType.contains('birthday') ||
        lowerTags.contains('birthday') ||
        lowerTags.contains('genie_birthday') ||
        lowerText.contains('happy birthday') ||
        RegExp(r'\bturning\s+\d+\s+today\b').hasMatch(lowerText) ||
        lowerText.contains('birthday')) {
      return GenieCelebrationType.birthday;
    }

    if (postType.contains('anniversary') ||
        lowerTags.contains('anniversary') ||
        lowerTags.contains('work_anniversary') ||
        lowerTags.contains('genie_anniversary') ||
        lowerText.contains('happy anniversary') ||
        lowerText.contains('work anniversary') ||
        lowerText.contains('wedding anniversary') ||
        lowerText.contains('anniversary')) {
      return GenieCelebrationType.anniversary;
    }

    if (postType.contains('welcome') ||
        lowerTags.contains('welcome') ||
        lowerTags.contains('genie_welcome') ||
        lowerTags.contains('welcome_peer') ||
        lowerText.contains('welcome to peers global') ||
        lowerText.contains('welcome to peersglobal') ||
        lowerText.contains('warm welcome') ||
        lowerText.contains('welcome our newest') ||
        lowerText.contains('welcome')) {
      return GenieCelebrationType.welcome;
    }

    return null;
  }

  static const Duration wishVisibilityWindow = Duration(hours: 48);

  /// Returns `true` when [item.createdAt] parses to a valid timestamp whose age
  /// does not exceed 48 hours.
  static bool isWithinWishWindow(TimelineItemEntity item, {DateTime? now}) {
    final raw = item.createdAt.trim();
    if (raw.isEmpty) return false;
    final parsed =
        DateTime.tryParse(raw) ?? AppDateFormatter.parseFlexible(raw);
    if (parsed == null) return false;
    final age = (now ?? DateTime.now()).toUtc().difference(parsed.toUtc());
    return age <= wishVisibilityWindow;
  }

  /// Returns [GenieCelebrationInfo] if [item] is a Peers Global Genie birthday
  /// or anniversary creative post within the 48-hour wish window; otherwise
  /// returns `null`.
  static GenieCelebrationInfo? detect(TimelineItemEntity item) {
    if (!_isPeersGlobalGeniePost(item)) return null;
    if (!isWithinWishWindow(item)) return null;

    final type = _detectCelebrationType(item);
    if (type == null) return null;

    // 1. Primary source: structured mentions array on the post
    if (item.mentions.isNotEmpty) {
      final first = item.mentions.first;
      final name = first.name.trim();
      final cleanId = first.id.replaceAll('id:', '').trim();
      if (name.isNotEmpty) {
        return GenieCelebrationInfo(
          type: type,
          targetUserId: cleanId.isNotEmpty ? cleanId : null,
          targetName: name,
        );
      }
    }

    // 2. Fallback: inline structured mention inside contentText
    final mentionMatch = _structuredMentionRegex.firstMatch(item.contentText);
    if (mentionMatch != null) {
      String? parsedName;
      String? parsedId;
      if (mentionMatch.group(1) != null && mentionMatch.group(2) != null) {
        parsedName = mentionMatch.group(1)?.trim();
        parsedId = mentionMatch.group(2)?.replaceAll('id:', '').trim();
      } else if (mentionMatch.group(3) != null &&
          mentionMatch.group(4) != null) {
        parsedId = mentionMatch.group(3)?.replaceAll('id:', '').trim();
        parsedName = mentionMatch.group(4)?.trim();
      } else if (mentionMatch.group(5) != null &&
          mentionMatch.group(6) != null) {
        parsedId = mentionMatch.group(5)?.replaceAll('id:', '').trim();
        parsedName = mentionMatch.group(6)?.trim();
      }
      if (parsedName != null && parsedName.isNotEmpty) {
        return GenieCelebrationInfo(
          type: type,
          targetUserId: (parsedId != null && parsedId.isNotEmpty)
              ? parsedId
              : null,
          targetName: parsedName,
        );
      }
    }

    // 3. Fallback: extract celebrant name from greeting text
    final regex = type == GenieCelebrationType.birthday
        ? _birthdayNameRegex
        : (type == GenieCelebrationType.welcome
            ? _welcomeNameRegex
            : _anniversaryNameRegex);
    final nameMatch = regex.firstMatch(item.contentText);
    final extractedName = nameMatch?.group(1)?.trim();
    if (extractedName != null && extractedName.isNotEmpty) {
      return GenieCelebrationInfo(
        type: type,
        targetUserId: null,
        targetName: extractedName,
      );
    }

    return GenieCelebrationInfo(
      type: type,
      targetUserId: null,
      targetName: 'Peer',
    );
  }

  /// Checks if [targetUserId] belongs to the currently logged-in user so we
  /// don't show a self-wish button on the user's own celebration post.
  static bool isCurrentUser(BuildContext context, String? targetUserId) {
    final target = targetUserId?.trim();
    if (target == null || target.isEmpty) return false;
    final currentId = getCurrentUserId(context);
    return currentId != null && currentId == target;
  }
}
