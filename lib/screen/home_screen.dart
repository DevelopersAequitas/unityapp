import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/bloc/post_feed/post_feed_state.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/features/notifications/presentation/screens/notification_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/services/coin_service.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/post_card.dart';
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
// import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/screen/timeline_feed_screen.dart';
import 'package:unity/screen/events_list_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/screen/circle_group_chat_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'dart:convert';
import 'package:share_plus/share_plus.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:unity/services/api_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/screen/chat_list_screen.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/circle_chat_service.dart';
import 'package:unity/models/circle_chat_models.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/p2p_meeting_service.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/screen/life_impact_history_screen.dart';
import 'package:unity/services/impact_service.dart';
import 'package:unity/screen/report_post_dialog_home.dart';
import 'package:unity/widgets/rank_badge_widget.dart';

class _ProfileCompletionAvatar extends StatelessWidget {
  final String avatarUrl;
  final String userName;
  final int completionPercentage;
  final double size;
  final double avatarRadius;

  const _ProfileCompletionAvatar({
    required this.avatarUrl,
    required this.userName,
    required this.completionPercentage,
    this.size = 38,
    this.avatarRadius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = completionPercentage.clamp(0, 100);
    final progress = clamped / 100.0;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress,
            strokeWidth: 3,
            backgroundColor: Colors.grey.shade300,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColor.primary),
            strokeCap: StrokeCap.round,
          ),
          AnimatedRankAvatar(
            avatarUrl: avatarUrl,
            userName: userName,
            size: avatarRadius * 2,
            showRank: false,
          ),
        ],
      ),
    );
  }
}

/// HomeScreen - Protected screen that requires authentication
///
/// This screen is wrapped with AuthGuard to ensure only logged-in users can access it.
/// If user is not logged in, they will be redirected to LoginScreen.
class HomeScreen extends StatefulWidget {
  final bool isNestedTab;
  const HomeScreen({super.key, this.isNestedTab = false});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  DateTime? _lastBackPressTime;
  int _currentIndex = 0;
  final ScrollController _scrollController = ScrollController();
  UserProfile? _profile;
  bool _isLoadingProfile = true;
  final ProfileService _profileService = ProfileService();
  final ApiService _apiService = ApiService();
  final ImpactService _impactService = ImpactService();
  final ConnectionService _connectionService = ConnectionService();
  final ChatService _chatService = ChatService();
  final CircleChatService _circleChatService = CircleChatService();
  final CircleService _circleService = CircleService();
  final P2PMeetingService _meetingService = P2PMeetingService();

  /// Periodic timer to keep badges (connections + chat unread) in sync
  /// without requiring manual refresh or navigation.
  Timer? _badgesTimer;
  Timer? _impactTimer;

  /// Pending connection requests count (who can connect with you)
  int _connectionRequestsCount = 0;

  /// Pending meeting requests count
  int _meetingRequestsCount = 0;

  /// Total unread general notifications count
  int _unreadNotificationsCount = 0;
  String? _latestNotificationIdFetched;

  /// Total unread messages across all chats (Private + Circle)
  int _chatUnreadCount = 0;

  /// Track last seen message IDs to show notifications for new ones
  final Set<String> _notifiedMessageIds = {};

  /// Total Impact (from GET /life-impact/history)
  int _totalImpactCount = 0;
  bool _loadingTotalImpact =
      false; // used only for first load / explicit refresh
  bool _impactPollInFlight = false; // prevents overlapping silent refreshes
  int _impactLoadGeneration =
      0; // ignore stale responses if a newer load started

  /// Fetch report reasons from API: GET /posts/report-reasons
  Future<List<Map<String, dynamic>>> _fetchReportReasons() async {
    try {
      final response = await _apiService.get(
        '/posts/report-reasons',
        requiresAuth: true,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final root = data is Map<String, dynamic>
            ? (data['data'] ?? data)
            : data;
        final items =
            (root is Map<String, dynamic> ? root['items'] : null)
                as List<dynamic>? ??
            [];
        final list = items.whereType<Map<String, dynamic>>().toList(
          growable: true,
        );
        list.sort((a, b) {
          final orderA = a['sort_order'] as int? ?? 0;
          final orderB = b['sort_order'] as int? ?? 0;
          return orderA.compareTo(orderB);
        });
        return list;
      } else {
        throw Exception(_apiService.extractErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Failed to load report reasons');
    }
  }

  @override
  void initState() {
    super.initState();
    // Add observer to listen to app lifecycle changes
    WidgetsBinding.instance.addObserver(this);

    // Load cached membership_status (if any) so access control works ASAP.
    AccessControlService.loadFromStorage();

    _loadProfileData();
    // Fetch coins using BLoC
    context.read<CoinBloc>().add(const FetchCoinsEvent());
    // Fetch posts using BLoC (records/feed)
    context.read<PostFeedBloc>().add(const FetchPostsEvent());
    // Load connection requests count (who can connect with you)
    _loadConnectionRequestsCount();
    // Load meeting requests count (pending P2P meetings)
    _loadMeetingRequestsCount();
    // Load chat unread count (conversation status)
    _loadChatUnreadCount();
    // Load total impact count for app bar
    _loadTotalImpactCount();
    // Load general notifications unread state
    _loadNotificationCount();

    _startImpactAutoRefresh();

    // Keep badges up to date automatically while the user is on HomeScreen,
    // so they do not need to manually refresh or leave/return to see updates.
    _badgesTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      // Avoid calling setState after dispose
      if (!mounted) return;
      _loadConnectionRequestsCount();
      _loadMeetingRequestsCount();
      _loadChatUnreadCount();
      _loadNotificationCount();
    });

    // Setup scroll listener for pagination
    _scrollController.addListener(_onScroll);
  }

  /// Load pending connection requests count - people who want to connect with you
  Future<void> _loadConnectionRequestsCount() async {
    try {
      final requests = await _connectionService.getConnectionRequests();
      if (mounted) {
        setState(() {
          _connectionRequestsCount = requests.length;
        });
        // Sync badge with the bottom navigation bar
        final layoutState = context
            .findAncestorStateOfType<MainLayoutScreenState>();
        layoutState?.refreshRequestsCount();
      }
    } catch (_) {
      // Silently ignore - badge will show 0
    }
  }

  /// Load pending meeting requests count
  Future<void> _loadMeetingRequestsCount() async {
    try {
      final count = await _meetingService.getPendingMeetingCount();
      if (mounted) {
        setState(() {
          _meetingRequestsCount = count;
        });
      }
    } catch (_) {
      // Silently ignore - badge will show 0
    }
  }

  /// Load total unread messages across all chats (Private + Circle)
  Future<void> _loadChatUnreadCount() async {
    try {
      int totalUnreadMessages = 0;

      // 1) Private Chats
      final chats = await _chatService.getChats();
      for (final chat in chats) {
        if (chat.unreadCount > 0) {
          totalUnreadMessages += chat.unreadCount;
        }
      }

      // 2) Circle Chats
      final circles = await _circleService.fetchMyCircles();
      for (final circle in circles) {
        if (circle.unreadCount > 0) {
          totalUnreadMessages += circle.unreadCount;
        }
      }

      if (mounted) {
        setState(() {
          _chatUnreadCount = totalUnreadMessages < 0 ? 0 : totalUnreadMessages;
        });
      }
    } catch (_) {
      // Silently ignore - badge will show current count
    }
  }

  /// Show an in-app notification for a new message (WhatsApp style)
  void _showNewMessageNotification({
    required String title,
    required String body,
    required String messageId,
    String? circleId,
    String? avatarUrl,
    bool isCircle = false,
    CircleModel? circle,
  }) {
    if (_notifiedMessageIds.contains(messageId)) return;
    _notifiedMessageIds.add(messageId);

    late OverlayEntry entry;

    // Play sound (using existing dialog helper)
    CoinNotificationDialog.playSoundOnly();

    entry = OverlayEntry(
      builder: (context) {
        final mediaQuery = MediaQuery.of(context);
        final topPadding = mediaQuery.padding.top + 8;

        return Positioned(
          top: topPadding,
          left: 8,
          right: 8,
          child: Material(
            color: Colors.transparent,
            child: Dismissible(
              key: UniqueKey(),
              direction: DismissDirection.horizontal,
              onDismissed: (_) {
                if (entry.mounted) entry.remove();
              },
              child: GestureDetector(
                onTap: () {
                  if (entry.mounted) entry.remove();
                  if (isCircle && circle != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            CircleGroupChatScreen(circle: circle),
                      ),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ChatListScreen(),
                      ),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF075E54), // WhatsApp-style green
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      AnimatedRankAvatar(
                        avatarUrl: avatarUrl ?? '',
                        userName: title,
                        size: 48,
                        showRank: false,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isCircle ? 'New circle message' : 'New message',
                              style: AppTypography.captionSmall.withColor(
                                Colors.white70,
                              ),
                            ),
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMedium.semiBold
                                  .withColor(Colors.white),
                            ),
                            Text(
                              body,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall.withColor(
                                Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.chat_bubble_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    Overlay.of(context).insert(entry);

    // Auto-dismiss
    Future.delayed(const Duration(milliseconds: 3200), () {
      if (entry.mounted) entry.remove();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    _badgesTimer?.cancel();
    _impactTimer?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      // Load more when user scrolls to 80% of the list
      final state = context.read<PostFeedBloc>().state;
      if (state is PostFeedLoaded && state.hasMore && !state.isLoadingMore) {
        context.read<PostFeedBloc>().add(const LoadMorePostsEvent());
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Reload posts and badges when app comes back to foreground
    if (state == AppLifecycleState.resumed) {
      context.read<PostFeedBloc>().add(const RefreshPostsEvent());
      _loadConnectionRequestsCount();
      _loadChatUnreadCount();
      _loadTotalImpactCount();
      // Notifications badge count removed per UI requirement.
    }
  }

  void _startImpactAutoRefresh() {
    _impactTimer?.cancel();
    // Refresh occasionally; UI updates only when value changes.
    _impactTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      _loadTotalImpactCount(silent: true);
    });
  }

  /// Load total number of non-meeting notifications to track unread state
  Future<void> _loadNotificationCount() async {
    try {
      final response = await _apiService.get(
        '/notifications',
        requiresAuth: true,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        dynamic data = decoded;
        if (decoded is Map<String, dynamic>) {
          data = decoded['data'] ?? decoded;
        }

        List<Map<String, dynamic>> items = const [];
        if (data is Map<String, dynamic> && data['items'] is List) {
          items = (data['items'] as List)
              .whereType<Map<String, dynamic>>()
              .toList();
        } else if (data is List) {
          items = data.whereType<Map<String, dynamic>>().toList();
        }

        if (items.isNotEmpty) {
          _latestNotificationIdFetched = items.first['id'].toString();
        }

        String? lastSeenId =
            await SettingsPreferencesService.getLastSeenNotificationId();
        int unreadCount = 0;

        if (lastSeenId == null) {
          unreadCount = items.length; // Default to all unread if never seen
        } else {
          for (var item in items) {
            if (item['id'].toString() == lastSeenId) break;
            unreadCount++;
          }
        }

        if (mounted) {
          setState(() {
            _unreadNotificationsCount = unreadCount;
          });
        }
      }
    } catch (_) {
      // Silently ignore
    }
  }

  // Notification badge logic helpers

  /// JSON objects from [jsonDecode] are not always typed as [Map<String, dynamic>].
  Map<String, dynamic>? _jsonObjectToStringKeyMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((dynamic k, dynamic v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  int? _readIntLoose(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  /// Finds the first [total_life_impacted] int anywhere in the JSON tree (API
  /// shape varies; avoids missing [data.total_life_impacted] due to typing).
  int? _deepReadTotalLifeImpacted(dynamic decoded) {
    int? walk(dynamic node) {
      final m = _jsonObjectToStringKeyMap(node);
      if (m == null) return null;
      if (m.containsKey('total_life_impacted')) {
        final n = _readIntLoose(m['total_life_impacted']);
        if (n != null) return n;
      }
      for (final v in m.values) {
        if (v is Map) {
          final n = walk(v);
          if (n != null) return n;
        } else if (v is List) {
          for (final e in v) {
            final n = walk(e);
            if (n != null) return n;
          }
        }
      }
      return null;
    }

    return walk(decoded);
  }

  /// Sums [impact_value] on objects under [items] lists (fallback when no total key).
  int _sumImpactValuesUnderItemsTrees(dynamic decoded) {
    var sum = 0;
    void walk(dynamic node) {
      final m = _jsonObjectToStringKeyMap(node);
      if (m != null) {
        if (m.containsKey('impact_value')) {
          sum += _readIntLoose(m['impact_value']) ?? 0;
        }
        for (final v in m.values) {
          if (v is Map || v is List) walk(v);
        }
      } else if (node is List) {
        for (final e in node) {
          walk(e);
        }
      }
    }

    walk(decoded);
    return sum;
  }

  /// Parses GET `/life-impact/history` JSON.
  (int total, bool hadExplicitTotal) _parseTotalLifeImpactedFromHistory(
    dynamic decoded,
  ) {
    final fromKey = _deepReadTotalLifeImpacted(decoded);
    if (fromKey != null) return (fromKey, true);
    final sum = _sumImpactValuesUnderItemsTrees(decoded);
    return (sum, false);
  }

  Future<void> _loadTotalImpactCount({bool silent = false}) async {
    if (silent) {
      if (_impactPollInFlight) return;
      _impactPollInFlight = true;
    } else {
      setState(() => _loadingTotalImpact = true);
    }
    final int generation = ++_impactLoadGeneration;
    try {
      final response = await _apiService.get(
        '/life-impact/history',
        requiresAuth: true,
      );
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_apiService.extractErrorMessage(response));
      }

      final rawUtf8 = utf8
          .decode(response.bodyBytes, allowMalformed: true)
          .trimLeft();
      final rawJson = rawUtf8.startsWith('\uFEFF')
          ? rawUtf8.substring(1)
          : rawUtf8;
      final decoded = jsonDecode(rawJson);

      var parsed = _parseTotalLifeImpactedFromHistory(decoded);
      var total = parsed.$1;
      final hadExplicitTotal = parsed.$2;

      if (!hadExplicitTotal && total == 0) {
        try {
          final my = await _impactService.fetchMyImpacts(page: 1);
          if (!mounted || generation != _impactLoadGeneration) return;
          final altRaw = my['total_life_impacted'];
          final alt = (altRaw is num)
              ? altRaw.toInt()
              : int.tryParse(altRaw?.toString() ?? '') ?? 0;
          total = alt;
        } catch (_) {
          // Keep history-derived 0
        }
      }

      if (!mounted || generation != _impactLoadGeneration) return;
      if (silent) {
        if (total != _totalImpactCount) {
          setState(() => _totalImpactCount = total);
        }
      } else {
        setState(() {
          _totalImpactCount = total;
          _loadingTotalImpact = false;
        });
      }
    } catch (_) {
      if (!mounted || generation != _impactLoadGeneration) return;
      if (!silent) setState(() => _loadingTotalImpact = false);
    } finally {
      if (silent) {
        _impactPollInFlight = false;
      }
    }
  }

  Widget _buildTotalImpactAction() {
    // AppBar actions can easily overflow on smaller phones because we also show
    // Coins + (optional) connection badge + bell + chat + avatar.
    final w = MediaQuery.sizeOf(context).width;
    final countText = _loadingTotalImpact ? '—' : _totalImpactCount.toString();

    final compact = w < 380;

    return Tooltip(
      message: 'Life impact',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const LifeImpactHistoryScreen(),
              ),
            ).then((_) => _loadTotalImpactCount(silent: true));
          },
          child: Container(
            padding: EdgeInsets.only(
              left: compact ? 8 : 9,
              right: compact ? 4 : 5,
              top: compact ? 7 : 8,
              bottom: compact ? 7 : 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColor.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Iconsax.people,
                  size: 18,
                  color: AppColor.headingtext,
                ),
                SizedBox(width: compact ? 6 : 8),
                Text(
                  countText,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.headingtext,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _loadProfileData() async {
    setState(() {
      _isLoadingProfile = true;
    });

    try {
      final result = await _profileService.getProfile();

      if (mounted) {
        if (result['success'] == true) {
          final data = result['data'];

          // Extract profile data from API response
          Map<String, dynamic> profileData;
          if (data is Map<String, dynamic>) {
            if (data.containsKey('data') && data['data'] is Map) {
              profileData = data['data'] as Map<String, dynamic>;
            } else {
              profileData = data;
            }
          } else {
            profileData = {};
          }

          // Persist membership_status for access control
          await AccessControlService.initFromProfile(profileData);

          final String? about = (() {
            final raw =
                (profileData['about']?.toString() ??
                        profileData['short_bio']?.toString() ??
                        profileData['bio']?.toString() ??
                        '')
                    .trim();
            return raw.isNotEmpty ? raw : null;
          })();

          final String? gender = (() {
            final raw = profileData['gender']?.toString().trim() ?? '';
            return raw.isNotEmpty ? raw : null;
          })();

          final DateTime? dob = (() {
            final raw = profileData['dob']?.toString().trim();
            if (raw == null || raw.isEmpty) return null;
            return DateTime.tryParse(raw);
          })();

          final int? experienceYears = (() {
            final dynamic raw = profileData['experience_years'];
            if (raw is int) return raw;
            final str = raw?.toString();
            return (str != null && str.trim().isNotEmpty)
                ? int.tryParse(str.trim())
                : null;
          })();

          final String? experienceSummary = (() {
            final raw = (profileData['experience_summary']?.toString() ?? '')
                .trim();
            return raw.isNotEmpty ? raw : null;
          })();

          List<String> parseStringList(dynamic value) {
            if (value is List) {
              return value
                  .map((e) => e?.toString().trim() ?? '')
                  .where((e) => e.isNotEmpty)
                  .toList();
            }
            if (value is String) {
              return value
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
            }
            return const [];
          }

          final skills = parseStringList(profileData['skills']);
          final interests = parseStringList(profileData['interests']);

          // Create UserProfile from API data
          setState(() {
            _profile = UserProfile(
              id: profileData['id']?.toString() ?? '1',
              fullName:
                  profileData['display_name']?.toString() ??
                  (profileData['first_name'] != null ||
                          profileData['last_name'] != null
                      ? '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'
                            .trim()
                      : 'User'),
              username: profileData['username']?.toString() ?? '@user',
              bio:
                  profileData['short_bio']?.toString() ??
                  profileData['bio']?.toString() ??
                  profileData['about']?.toString() ??
                  '',
              avatar: _extractProfilePhotoUrl(profileData),
              location: profileData['location']?.toString(),
              website: profileData['website']?.toString(),
              posts: profileData['posts'] is int
                  ? profileData['posts']
                  : (int.tryParse(profileData['posts']?.toString() ?? '0') ??
                        0),
              connections: profileData['connections'] is int
                  ? profileData['connections']
                  : (int.tryParse(
                          profileData['connections']?.toString() ?? '0',
                        ) ??
                        0),
              badges: profileData['badges'] is int
                  ? profileData['badges']
                  : (int.tryParse(profileData['badges']?.toString() ?? '0') ??
                        0),
              isOwnProfile: true,
              firstName: profileData['first_name']?.toString(),
              lastName: profileData['last_name']?.toString(),
              companyName: profileData['company_name']?.toString(),
              designation: profileData['designation']?.toString(),
              about: about,
              gender: gender,
              dob: dob,
              experienceYears: experienceYears,
              experienceSummary: experienceSummary,
              skills: skills,
              interests: interests,
              medalRank:
                  profileData['medal_rank']?.toString() ??
                  profileData['rank']?.toString() ??
                  profileData['medalRank']?.toString(),
            );
            _isLoadingProfile = false;
          });

          // Profile data is already enriched by ProfileService
        } else {
          // If API call fails, use default profile
          setState(() {
            _profile = UserProfile(
              id: '1',
              fullName: 'User',
              username: '@user',
              bio: '',
              avatar: 'assets/peersuser.png',
              location: null,
              website: null,
              posts: 0,
              connections: 0,
              badges: 0,
              isOwnProfile: true,
            );
            _isLoadingProfile = false;
          });
        }
      }
    } catch (e) {
      // On error, use default profile
      if (mounted) {
        setState(() {
          _profile = UserProfile(
            id: '1',
            fullName: 'User',
            username: '@user',
            bio: '',
            avatar: 'assets/peersuser.png',
            location: null,
            website: null,
            posts: 0,
            connections: 0,
            badges: 0,
            isOwnProfile: true,
          );
          _isLoadingProfile = false;
        });
      }
    }
  }

  // Rank and member details are now handled within ProfileService.getProfile()

  /// Extract profile photo URL from API response
  String _extractProfilePhotoUrl(Map<String, dynamic> profileData) {
    // Try to get URL from nested profile_photo object
    if (profileData['profile_photo'] is Map<String, dynamic>) {
      final profilePhoto = profileData['profile_photo'] as Map<String, dynamic>;
      final url = profilePhoto['url']?.toString();
      if (url != null && url.isNotEmpty && url.startsWith('http')) {
        return url;
      }
    }

    // Try direct URL fields
    final url =
        profileData['profile_photo_url']?.toString() ??
        profileData['avatar_url']?.toString() ??
        profileData['avatar']?.toString();
    if (url != null && url.isNotEmpty && url.startsWith('http')) {
      return url;
    }

    // Default fallback
    return 'assets/peersuser.png';
  }

  Future<void> _handleLike(PostModel post) async {
    // Dispatch ToggleLikeEvent to BLoC for optimistic update
    context.read<PostFeedBloc>().add(
      ToggleLikeEvent(postId: post.id, isLiked: post.isLiked),
    );
  }

  Future<void> _handleComment(PostModel post) async {
    final updatedPost = await showModalBottomSheet<PostModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentBottomSheet(post: post),
    );

    // Immediately update the post with new comment count
    if (updatedPost != null && updatedPost.comments != post.comments) {
      // Refresh posts to get updated comment count and any new comments
      context.read<PostFeedBloc>().add(const RefreshPostsEvent());
    }
  }

  /// Returns a non-zero Rect for iOS share sheet origin (required on iPad/iPhone).
  Rect? _sharePositionOrigin() {
    if (!Platform.isIOS || !mounted) return null;
    final size = MediaQuery.sizeOf(context);
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 100,
      height: 100,
    );
  }

  Future<void> _handleShare(PostModel post) async {
    try {
      final sharePositionOrigin = _sharePositionOrigin();

      // Build share text using post content and optional link
      final buffer = StringBuffer();

      if (post.content.isNotEmpty) {
        buffer.writeln(post.content);
        buffer.writeln();
      }

      // If the post has a link preview, prefer sharing that URL
      if (post.linkPreview != null && post.linkPreview!.url.isNotEmpty) {
        buffer.writeln(post.linkPreview!.url);
      }

      final shareText = buffer.toString().trim().isNotEmpty
          ? buffer.toString().trim()
          : 'Check out this post from ${post.userName}';

      // If post has an image, share both text and image
      if (post.imageUrl != null && post.imageUrl!.isNotEmpty) {
        final imageUrl = post.imageUrl!;

        // Check if it's a network image
        if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
          // Download and share image with text
          try {
            final response = await http.get(Uri.parse(imageUrl));
            if (response.statusCode == 200) {
              final bytes = response.bodyBytes;
              final tempDir = await getTemporaryDirectory();
              final file = File(
                '${tempDir.path}/share_image_${DateTime.now().millisecondsSinceEpoch}.jpg',
              );
              await file.writeAsBytes(bytes);

              await Share.shareXFiles(
                [XFile(file.path)],
                text: shareText,
                subject: 'Post from ${post.userName}',
                sharePositionOrigin: sharePositionOrigin,
              );

              // Clean up temporary file after a delay
              Future.delayed(const Duration(seconds: 5), () {
                try {
                  if (file.existsSync()) {
                    file.deleteSync();
                  }
                } catch (e) {
                  // Ignore cleanup errors
                }
              });

              return;
            }
          } catch (e) {
            // If image download fails, fall back to text-only share
            print('Error downloading image for share: $e');
          }
        }
      }

      // Fallback to text-only share
      await Share.share(
        shareText,
        subject: 'Post from ${post.userName}',
        sharePositionOrigin: sharePositionOrigin,
      );
    } catch (e) {
      // Handle any errors gracefully
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error sharing post: $e')));
      }
    }
  }

  void _handleReport(PostModel post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ReportPostDialogHomeScreen(post: post, apiService: _apiService);
      },
    );
  }

  Future<void> _handleBlock(PostModel post) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block User'),
        content: Text(
          'Are you sure you want to block ${post.userName}? All their posts will be removed from your feed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColor.error),
            child: const Text('Block'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (mounted) {
        context.read<PostFeedBloc>().add(BlockUserEvent(userId: post.userId));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User blocked successfully')),
        );
      }
    }
  }

  Future<bool> _onWillPop() async {
    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Press Back Again To Exit'),
            duration: Duration(seconds: 2),
            backgroundColor: AppColor.buttonbackgroundcolor,
          ),
        );
        return false;
      }
    }
    return true;
  }

  Future<void> _rateApp() async {
    try {
      String url;
      if (Platform.isAndroid) {
        url =
            'https://play.google.com/store/apps/details?id=com.peers.peersunity';
      } else if (Platform.isIOS) {
        // Note: Replace with actual App Store ID when app is published
        url = 'https://apps.apple.com/app/id1234567890';
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rating not available on this platform'),
          ),
        );
        return;
      }

      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open app store')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _shareApp() async {
    try {
      const appName = 'Peers Global Unity';

      const baseMessage = '''Hey,
How are you doing?
I am Entrepreneur at Peers Global, a trusted entrepreneur community focused on growth, collaboration, and long-term relationships.

I felt this platform could add value to your journey, so sharing this with you.
Just explore and see if it resonates.''';

      String shareText = '$baseMessage\n\n';

      if (Platform.isAndroid) {
        shareText +=
            'https://play.google.com/store/apps/details?id=com.peers.peersunity';
      } else if (Platform.isIOS) {
        // Note: Replace with actual App Store URL when app is published
        shareText += 'https://apps.apple.com/app/id1234567890';
      }

      await Share.share(
        shareText,
        subject: appName,
        sharePositionOrigin: _sharePositionOrigin(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error sharing app: $e')));
      }
    }
  }

  Widget _buildShareOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: AppColor.buttonbackgroundcolor),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onTabTapped(int index) {
    // Close drawer if it's open before navigation
    try {
      final scaffold = Scaffold.of(context);
      if (scaffold.isDrawerOpen) {
        scaffold.closeDrawer();
        // Wait a frame for drawer to close before navigating
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _performNavigation(index);
          }
        });
        return;
      }
    } catch (e) {
      // If context is not available, proceed with navigation
    }

    _performNavigation(index);
  }

  void _performNavigation(int index) {
    if (index == 2) {
      // Open unified activities bottom sheet from center (+) button
      showActivitiesBottomSheet(context);
      return;
    }

    setState(() {
      _currentIndex = index;
    });

    if (index == 0) {
      // If already on home, scroll feed to top.
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    } else {
      if (!widget.isNestedTab) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => MainLayoutScreen(initialIndex: index),
          ),
          (route) => false,
        );
      } else {
        // If we are nested, find the MainLayoutScreen State and change the tab.
        context.findAncestorStateOfType<MainLayoutScreenState>()?.changeTab(
          index,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Don't refresh recommendations on every build
    // Only refresh when app reopens (handled in didChangeAppLifecycleState)

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (didPop) return;
        // If another screen (e.g. Lives Impacted) was pushed on top, pop it
        // instead of running the home "exit app" flow.
        final nav = Navigator.of(context);
        if (nav.canPop()) {
          nav.pop();
          return;
        }
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          SystemNavigator.pop();
        }
      },
      child: BlocListener<CoinBloc, CoinState>(
        listener: (context, state) async {
          // Show notification when coins increase
          if (state is CoinLoaded &&
              state.hasIncreased &&
              state.increaseAmount != null) {
            // Get the latest transaction to determine activity type
            String message = 'Peers Global Coins';

            // Try to fetch coin history to get latest activity type
            try {
              final coinService = CoinService();
              final result = await coinService.fetchCoinHistory();
              if (result['success'] == true && result['data'] != null) {
                final data = result['data'] as Map<String, dynamic>;
                final items = data['items'] as List<dynamic>? ?? [];
                if (items.isNotEmpty) {
                  final latestItem = items.first as Map<String, dynamic>;
                  final activityType =
                      latestItem['activity_type']?.toString().toLowerCase() ??
                      '';
                  final reasonLabel =
                      latestItem['reason_label']?.toString().toLowerCase() ??
                      '';
                  final activityTitle =
                      latestItem['activity_title']?.toString().toLowerCase() ??
                      '';
                  final combined = '$activityType $reasonLabel $activityTitle';

                  if (combined.contains('business') &&
                      combined.contains('deal')) {
                    message = 'Peers Global Coins for Business Deal';
                  } else if (combined.contains('p2p') ||
                      combined.contains('meeting')) {
                    message = 'Peers Global Coins for P2P Meeting';
                  } else if (combined.contains('referral')) {
                    message = 'Peers Global Coins for Referral Passed';
                  } else if (combined.contains('testimonial')) {
                    message = 'Peers Global Coins for Testimonial';
                  } else if (combined.contains('requirement')) {
                    message = 'Peers Global Coins for Requirement';
                  }
                }
              }
            } catch (e) {
              // Use default message if fetch fails
            }

            final isRequirement = message.toLowerCase().contains('requirement');
            final isTimeline = message.toLowerCase().contains('timeline');
            if (isRequirement &&
                !(await SettingsPreferencesService.getRequirementAlerts()))
              return;
            if (isTimeline &&
                !(await SettingsPreferencesService.getTimelineAlerts()))
              return;

            if (context.mounted) {
              CoinNotificationDialog.show(
                context,
                coinsEarned: state.increaseAmount!,
                message: message,
              );
            }
          }
        },
        child: Scaffold(
          extendBody: true,
          backgroundColor: Colors.white,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(kToolbarHeight + 20),
            child: SafeArea(
              child: Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AppBar(
                    primary: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    // backgroundColor: const Color.fromARGB(255, 251, 251, 251),
                    leading: Builder(
                      builder: (context) => Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Iconsax.menu_1,
                              color: AppColor.headingtext,
                            ),
                            onPressed: () => context
                                .findAncestorStateOfType<
                                  MainLayoutScreenState
                                >()
                                ?.openDrawer(),
                          ),
                          // Meeting badge on drawer icon
                          if (_meetingRequestsCount > 0)
                            Positioned(
                              right: 10,
                              top: 4,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  _meetingRequestsCount > 99
                                      ? '99+'
                                      : _meetingRequestsCount.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // title: const SizedBox.shrink(),
                    actions: [
                      Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.center,
                          child: _buildTotalImpactAction(),
                        ),
                      ),
                      // Coins Button
                      BlocBuilder<CoinBloc, CoinState>(
                        builder: (context, coinState) {
                          final w = MediaQuery.sizeOf(context).width;
                          final compact = w < 380;
                          final ultraCompact = w < 370;
                          // Get coins balance from state
                          int coinsBalance = 0;
                          if (coinState is CoinLoaded) {
                            coinsBalance = coinState.coinsBalance;
                          }

                          // Format number with commas
                          String formattedCoins;
                          if (coinsBalance >= 1000) {
                            if (coinsBalance >= 1000000) {
                              formattedCoins =
                                  '${(coinsBalance / 1000000).toStringAsFixed(1)}M';
                            } else {
                              formattedCoins =
                                  '${(coinsBalance / 1000).toStringAsFixed(1)}K';
                            }
                          } else {
                            formattedCoins = coinsBalance.toString();
                          }

                          return Container(
                            margin: const EdgeInsets.only(right: 0),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () async {
                                  // For free_peer users, block opening the Coins screen and show subscription sheet.
                                  await AccessControlService.refreshFromServerIfPossible();
                                  if (AccessControlService.isFreePeer) {
                                    showSubscriptionBottomSheet(context);
                                    return;
                                  }

                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const CoinsScreen(),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    ultraCompact ? 3 : (compact ? 4 : 5),
                                    ultraCompact ? 5 : (compact ? 6 : 8),
                                    ultraCompact ? 5 : (compact ? 6 : 8),
                                    ultraCompact ? 5 : (compact ? 6 : 8),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: ultraCompact
                                            ? 24
                                            : (compact ? 28 : 32),
                                        height: ultraCompact
                                            ? 24
                                            : (compact ? 28 : 32),
                                        child: Image.asset(
                                          'assets/coin.png',
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                      SizedBox(
                                        // width: ultraCompact ? 2 : (compact ? 2 : 2),
                                      ),
                                      Text(
                                        formattedCoins,
                                        style: AppTypography.bodyLarge.copyWith(
                                          color: AppColor.headingtext,
                                          fontWeight: FontWeight.w600,
                                          fontSize: ultraCompact ? 13 : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      // Connection requests badge - who can connect with you
                      // if (_connectionRequestsCount > 0)
                      //   Stack(
                      //     clipBehavior: Clip.none,
                      //     children: [
                      //       // IconButton(
                      //       //   icon: const Icon(
                      //       //     Icons.people_outline,
                      //       //     color: AppColor.headingtext,
                      //       //   ),
                      //       //   onPressed: () {
                      //       //     // For free_peer users, block opening full connection requests and show subscription sheet.
                      //       //     if (AccessControlService.isFreePeer) {
                      //       //       showSubscriptionBottomSheet(context);
                      //       //       return;
                      //       //     }

                      //       //     final layoutState = context
                      //       //         .findAncestorStateOfType<MainLayoutScreenState>();
                      //       //     if (layoutState != null) {
                      //       //       layoutState.changeTab(
                      //       //         1,
                      //       //         connectionsTab: 2,
                      //       //         connectionsShowOnly: false,
                      //       //       );
                      //       //     } else {
                      //       //       Navigator.push(
                      //       //         context,
                      //       //         MaterialPageRoute(
                      //       //           builder: (context) => const MyConnectionsScreen(
                      //       //             showOnlyConnections: false,
                      //       //             initialTabIndex: 2, // Requests tab
                      //       //             bottomNavIndex: 1,
                      //       //             isNestedTab: true,
                      //       //           ),
                      //       //         ),
                      //       //       ).then((_) {
                      //       //         _loadConnectionRequestsCount();
                      //       //         final layoutState = context
                      //       //             .findAncestorStateOfType<
                      //       //               MainLayoutScreenState
                      //       //             >();
                      //       //         layoutState?.refreshRequestsCount();
                      //       //       });
                      //       //     }
                      //       //   },
                      //       // ),
                      //       Positioned(
                      //         right: 4,
                      //         top: 4,
                      //         child: Container(
                      //           padding: const EdgeInsets.all(4),
                      //           decoration: const BoxDecoration(
                      //             color: Colors.red,
                      //             shape: BoxShape.circle,
                      //           ),
                      //           constraints: const BoxConstraints(
                      //             minWidth: 18,
                      //             minHeight: 18,
                      //           ),
                      //           child: Text(
                      //             _connectionRequestsCount > 99
                      //                 ? '99+'
                      //                 : _connectionRequestsCount.toString(),
                      //             style: AppTypography.captionSmall
                      //                 .withColor(Colors.white)
                      //                 .semiBold,
                      //             textAlign: TextAlign.center,
                      //           ),
                      //         ),
                      //       ),
                      //     ],
                      //   ),
                      // Notification bell (before chat icon)
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            tooltip: 'Notifications',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            icon: const Icon(
                              Iconsax.notification,
                              color: AppColor.headingtext,
                            ),
                            onPressed: () async {
                              // Update UI immediately so badge vanishes right away
                              if (_latestNotificationIdFetched != null) {
                                await SettingsPreferencesService.setLastSeenNotificationId(
                                  _latestNotificationIdFetched!,
                                );
                              }

                              if (mounted) {
                                setState(() {
                                  _unreadNotificationsCount = 0;
                                });
                              }

                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const NotificationScreen(),
                                ),
                              );

                              // Refresh after returning
                              _loadNotificationCount();
                            },
                          ),
                          // Unified notification badge (General)
                          // Valid unread notifications derived directly from the API backend count.
                          if (_unreadNotificationsCount > 0)
                            Positioned(
                              right: 4,
                              top: 4,
                              child: Container(
                                alignment: Alignment.center,
                                padding: EdgeInsets.zero,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  _unreadNotificationsCount > 99
                                      ? '99+'
                                      : _unreadNotificationsCount.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    height: 1.1,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                      // Messages icon with unread badge
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            icon: const Icon(
                              Iconsax.message,
                              color: AppColor.headingtext,
                            ),
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ChatListScreen(),
                                ),
                              );
                              _loadChatUnreadCount();
                            },
                          ),
                          if (_chatUnreadCount > 0)
                            Positioned(
                              right: 4,
                              top: 4,
                              child: Container(
                                alignment: Alignment.center,
                                padding: EdgeInsets.zero,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  _chatUnreadCount > 99
                                      ? '99+'
                                      : _chatUnreadCount.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    height: 1.1,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                      // Profile avatar (image) - after chat icon
                      Padding(
                        padding: EdgeInsets.only(right: 10),
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ProfileScreen(isOwnProfile: true),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: _ProfileCompletionAvatar(
                            avatarUrl: (_profile?.avatar ?? ''),
                            userName: _profile?.fullName ?? 'User',
                            completionPercentage:
                                _profile?.completionPercentage ?? 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: _buildHomeBody(),
          bottomNavigationBar: widget.isNestedTab
              ? null
              : BottomNavBar(
                  currentIndex: _currentIndex,
                  onTap: _onTabTapped,
                  requestsCount: _connectionRequestsCount,
                  meetingRequestsCount: _meetingRequestsCount,
                ),
        ),
      ),
    );
  }

  Widget _buildHomeBody() {
    return BlocConsumer<PostFeedBloc, PostFeedState>(
      listener: (context, state) {
        if (state is PostFeedError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
      },
      builder: (context, state) {
        if (state is PostFeedLoading) {
          return _buildShimmerLoader();
        } else if (state is PostFeedLoaded) {
          if (state.posts.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async {
                context.read<PostFeedBloc>().add(const RefreshPostsEvent());
              },
              child: ListView(
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: Center(
                      child: Text(
                        'No Posts Yet.',
                        style: AppTypography.bodyLarge.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<PostFeedBloc>().add(const RefreshPostsEvent());
            },
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: state.posts.length + 1 + (state.isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                // "What's on your mind?" card as the first item
                if (index == 0) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [_buildWhatsOnYourMindCard()],
                  );
                }

                final bool hasLoadingMore = state.isLoadingMore;
                final int lastIndex =
                    state.posts.length + (hasLoadingMore ? 1 : 0);

                if (hasLoadingMore && index == lastIndex) {
                  // Loading indicator for pagination
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final post = state.posts[index - 1];
                return PostCard(
                  post: post,
                  onLike: () => _handleLike(post),
                  onComment: () => _handleComment(post),
                  onShare: () => _handleShare(post),
                  onReport: () => _handleReport(post),
                  onDelete: () {
                    context.read<PostFeedBloc>().add(
                      DeletePostEvent(postId: post.id),
                    );
                  },
                  onBlock: () => _handleBlock(post),
                  currentUserId: _profile?.id,
                );
              },
            ),
          );
        } else if (state is PostFeedError) {
          return RefreshIndicator(
            onRefresh: () async {
              context.read<PostFeedBloc>().add(const FetchPostsEvent());
            },
            child: ListView(
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          state.message,
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.grey,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            context.read<PostFeedBloc>().add(
                              const FetchPostsEvent(),
                            );
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return _buildShimmerLoader();
      },
    );
  }

  // Top quick-access menu removed; Circles lives in the Circles tab screen now.

  Widget _buildInitialAvatar() {
    final initial = (_profile?.fullName?.isNotEmpty == true) 
        ? _profile!.fullName![0].toUpperCase() 
        : '?';
    return Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(
        color: AppColor.buttonbackgroundcolor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  /// "What's on your mind?" pill below the top menu
  Widget _buildWhatsOnYourMindCard() {
    final avatar = _profile?.avatar ?? 'assets/peersuser.png';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColor.borderLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreatePostScreen()),
          );
        },
        child: Row(
          children: [
            // User avatar
            (avatar.isNotEmpty && avatar.startsWith('http'))
                ? ClipOval(
                    child: Image.network(
                      avatar,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildInitialAvatar();
                      },
                    ),
                  )
                : _buildInitialAvatar(),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColor.backgroundLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColor.borderLight, width: 1),
                ),
                child: Text(
                  "What's on your mind?",
                  style: AppTypography.bodyMedium.withColor(
                    AppColor.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColor.backgroundLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColor.borderLight, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: AppColor.buttonbackgroundcolor),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppTypography.labelSmall.semiBold.withColor(
                AppColor.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLoader() {
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 80),
          children: [
            // Top circular avatars section
            _buildTopAvatarsShimmer(),
            const SizedBox(height: 24),
            // First content block
            _buildContentBlockShimmer(),
            const SizedBox(height: 24),
            // Second content block
            _buildContentBlockShimmer(),
          ],
        ),
      ],
    );
  }

  Widget _buildTopAvatarsShimmer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(5, (index) {
          return ShimmerContainer(width: 64, height: 64, borderRadius: 32);
        }),
      ),
    );
  }

  Widget _buildContentBlockShimmer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Large rounded content block
          ShimmerContainer(
            width: double.infinity,
            height: 220,
            borderRadius: 16,
          ),
          const SizedBox(height: 16),
          // First text line
          ShimmerContainer(width: double.infinity, height: 14, borderRadius: 7),
          const SizedBox(height: 12),
          // Second text line
          ShimmerContainer(width: 220, height: 14, borderRadius: 7),
        ],
      ),
    );
  }

  Widget _buildGreetingBanner() {
    final userName =
        _profile?.fullName ??
        (_profile?.firstName != null && _profile?.lastName != null
            ? '${_profile!.firstName} ${_profile!.lastName}'
            : 'User');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Hi $userName !',
            style: AppTypography.headingMedium.semiBold.withColor(
              AppColor.textHeading,
            ),
          ),
          RankBadgeWidget(rank: _profile?.medalRank, size: 32),
        ],
      ),
    );
  }

  Widget _buildSubscriptionBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColor.primaryUltraLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.primary.withOpacity(0.2), width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Renew Zoobiz subscription to access all premium features',
              style: AppTypography.body.medium.withColor(AppColor.textPrimary),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: AppColor.buttonbackgroundcolor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'RENEW',
              style: AppTypography.caption.semiBold.withColor(Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureIcons() {
    final cardWidth = (MediaQuery.of(context).size.width - 56) / 4;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildFeatureIcon(
            icon: Icons.people_outline,
            label: 'Members',
            size: cardWidth,
            onTap: () {
              final layoutState = context
                  .findAncestorStateOfType<MainLayoutScreenState>();
              if (layoutState != null) {
                // Switch to "My Peers" tab (index 1) and specifically to "Discover" or "Members" (tab 0)
                layoutState.changeTab(
                  1,
                  connectionsTab: 0,
                  connectionsShowOnly: false,
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MyConnectionsScreen(
                      initialTabIndex: 0,
                      bottomNavIndex: 0,
                      isNestedTab: true,
                    ),
                  ),
                );
              }
            },
          ),
          _buildFeatureIcon(
            icon: Icons.location_on_outlined,
            label: 'Geo Tags',
            size: cardWidth,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Geo Tags feature coming soon!')),
              );
            },
          ),
          _buildFeatureIcon(
            icon: Icons.description_outlined,
            label: 'Seasonal Greetings',
            size: cardWidth,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Seasonal Greetings feature coming soon!'),
                ),
              );
            },
          ),
          _buildFeatureIcon(
            icon: Icons.credit_card_outlined,
            label: 'V Card',
            size: cardWidth,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('V Card feature coming soon!')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureIcon({
    required IconData icon,
    required String label,
    required double size,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColor.backgroundLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColor.borderLight, width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: AppColor.buttonbackgroundcolor),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.medium.withColor(
                AppColor.textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripFactorySlide({
    required String title,
    required String line1,
    required String highlight,
    required String feature1,
    required String feature2,
    required String cta,
  }) {
    return Container(
      // Smaller horizontal margin so the banner visually appears wider
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColor.buttonbackgroundcolor, AppColor.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative background circle
          Positioned(
            right: -30,
            top: -20,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.10),
              ),
            ),
          ),
          // Content
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // App Logo/Title + small badge
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.groups_2_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.cardTitle.bold.withColor(
                        Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'LIVE',
                      style: AppTypography.captionSmall.semiBold
                          .withColor(Colors.white)
                          .withLetterSpacing(0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Main Text
              Text(
                line1,
                style: AppTypography.bodyMedium.semiBold
                    .withColor(Colors.white70)
                    .withLetterSpacing(0.7),
              ),
              const SizedBox(height: 2),
              Text(
                highlight,
                style: AppTypography.title.bold
                    .withColor(Colors.yellow.shade300)
                    .withLetterSpacing(0.8),
              ),
              const SizedBox(height: 8),

              // Features as modern chips
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildTripFeature(Icons.handshake_outlined, feature1),
                  _buildTripFeature(Icons.calendar_today_outlined, feature2),
                ],
              ),

              const SizedBox(height: 8),

              // CTA Button
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.explore_rounded,
                        color: AppColor.buttonbackgroundcolor,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        cta,
                        style: AppTypography.bodyMedium.bold
                            .withColor(AppColor.buttonbackgroundcolor)
                            .withLetterSpacing(0.3),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColor.buttonbackgroundcolor,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAdPageIndicator({
    required int itemCount,
    required int currentIndex,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.05),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: List.generate(itemCount, (index) {
          final isActive = index == currentIndex;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: isActive ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              gradient: isActive
                  ? LinearGradient(
                      colors: [
                        AppColor.buttonbackgroundcolor,
                        AppColor.secondary,
                      ],
                    )
                  : null,
              color: isActive ? null : AppColor.borderLight,
              borderRadius: BorderRadius.circular(999),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTripFeature(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppTypography.labelSmall.medium.withColor(Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationCards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColor.buttonbackgroundcolor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColor.borderLight,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColor.borderLight,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Navigation Cards Grid - Reduced height
          SizedBox(
            height: 180,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildNavCard(
                          icon: Icons.timeline_outlined,
                          label: 'Timeline',
                          hasNotification: true,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const TimelineFeedScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildNavCard(
                          icon: Icons.add_circle_outline,
                          label: 'Add Requirement',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const MyRequirementsScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildNavCard(
                          icon: Icons.event_outlined,
                          label: 'Events',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const EventsListScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildNavCard(
                          icon: Icons.photo_library_outlined,
                          label: 'Gallery',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const EventGalleryScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavCard({
    required IconData icon,
    required String label,
    bool hasNotification = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColor.borderLight, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 24,
                        color: AppColor.buttonbackgroundcolor,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSmall.semiBold.withColor(
                      AppColor.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (hasNotification)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColor.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendedMeetUps() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColor.primaryUltraLight, Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recommended Meet-Ups',
                      style: AppTypography.title.bold.withColor(
                        AppColor.textHeading,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'People you should connect with',
                      style: AppTypography.caption.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: AppColor.buttonbackgroundcolor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Smart',
                        style: AppTypography.labelSmall.semiBold.withColor(
                          AppColor.buttonbackgroundcolor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Business Section
          _buildMeetUpSection(title: 'Business', isBusiness: true),

          const SizedBox(height: 20),

          // Interest Section
          _buildMeetUpSection(title: 'Interest', isBusiness: false),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildMeetUpSection({
    required String title,
    required bool isBusiness,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Title + pill
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Text(
                title,
                style: AppTypography.cardTitle.bold.withColor(
                  AppColor.textHeading,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isBusiness ? 'Business Matches' : 'By Interests',
                  style: AppTypography.captionSmall.withColor(
                    AppColor.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Profile Cards - Simple horizontal row (no scrolling)
        _buildMeetUpList(isBusiness: isBusiness),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildMeetUpList({required bool isBusiness}) {
    // Use empty list since recommendations are no longer used
    final profiles = <Map<String, String>>[];

    // Filter to only show profiles with available profile images
    final profilesWithImages = profiles.where((profile) {
      final avatar = profile['avatar'] ?? '';
      return avatar.isNotEmpty &&
          (avatar.startsWith('http://') || avatar.startsWith('https://'));
    }).toList();

    // If no profiles with images, return empty container
    if (profilesWithImages.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: profilesWithImages.map((profile) {
          return Expanded(
            child: GestureDetector(
              onTap: () {
                final memberId = profile['id'] ?? '';
                if (memberId.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ProfileScreen(isOwnProfile: false, userId: memberId),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'View ${profile['firstName']} ${profile['lastName']}\'s profile',
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                }
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.buttonbackgroundcolor,
                        width: 2.5,
                      ),
                      color: Colors.white,
                    ),
                    child: profile['avatar']!.isNotEmpty
                        ? ClipOval(
                            child: Image.network(
                              profile['avatar']!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                  child: Icon(
                                    Icons.person_outline,
                                    size: 32,
                                    color: AppColor.textSecondary,
                                  ),
                                );
                              },
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        value:
                                            loadingProgress
                                                    .expectedTotalBytes !=
                                                null
                                            ? loadingProgress
                                                      .cumulativeBytesLoaded /
                                                  loadingProgress
                                                      .expectedTotalBytes!
                                            : null,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              AppColor.buttonbackgroundcolor,
                                            ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          )
                        : Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                            child: Icon(
                              Icons.person_outline,
                              size: 32,
                              color: AppColor.textSecondary,
                            ),
                          ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    profile['firstName']!,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.medium.withColor(
                      AppColor.textPrimary,
                    ),
                  ),
                  Text(
                    profile['lastName']!,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.medium.withColor(
                      AppColor.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
