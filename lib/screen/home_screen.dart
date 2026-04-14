
import 'package:flutter/material.dart';       
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/bloc/post_feed/post_feed_state.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/services/coin_service.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/post_card.dart';
import 'package:unity/widgets/comment_bottom_sheet.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/screen/login_screen.dart';
import 'package:unity/screen/timeline_feed_screen.dart';
import 'package:unity/screen/requirements_screen.dart';
import 'package:unity/screen/events_list_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/feed_screen.dart';
import 'package:unity/screen/p2p_meetings_screen.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/screen/member_profile_screen.dart';
import 'package:unity/screen/circulars_screen.dart';
import 'package:unity/screen/settings_screen.dart';
import 'package:unity/screen/ask_form_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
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
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/screen/life_impact_history_screen.dart';
import 'package:unity/screen/notifications_screen.dart';
import 'package:unity/services/impact_service.dart';

class _ProfileCompletionAvatar extends StatelessWidget {
  final String avatarUrl;
  final int completionPercentage;
  final double size;
  final double avatarRadius;

  const _ProfileCompletionAvatar({
    required this.avatarUrl,
    required this.completionPercentage,
    this.size = 44,
    this.avatarRadius = 16,
  });

  ImageProvider _resolveAvatarImageProvider() {
    final trimmed = avatarUrl.trim();
    if (trimmed.isEmpty) {
      return const AssetImage('assets/peersuser.png');
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return NetworkImage(trimmed);
    }
    if (trimmed.startsWith('assets/')) {
      return AssetImage(trimmed);
    }
    return const AssetImage('assets/peersuser.png');
  }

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
            strokeWidth: 4,
            backgroundColor: Colors.grey.shade300,
            valueColor:
                const AlwaysStoppedAnimation<Color>(AppColor.primary),
            strokeCap: StrokeCap.round,
          ),
          CircleAvatar(
            radius: avatarRadius,
            backgroundColor: Colors.grey.shade200,
            backgroundImage: _resolveAvatarImageProvider(),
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
  const HomeScreen({super.key});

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

  /// Periodic timer to keep badges (connections + chat unread) in sync
  /// without requiring manual refresh or navigation.
  Timer? _badgesTimer;
  Timer? _impactTimer;

  /// Pending connection requests count (who can connect with you)
  int _connectionRequestsCount = 0;
  /// Total unread messages across all chats
  int _chatUnreadCount = 0;
  // Notification badge count removed.

  /// Total Impact (from GET /life-impact/history)
  int _totalImpactCount = 0;
  bool _loadingTotalImpact = false; // used only for first load / explicit refresh
  bool _impactPollInFlight = false; // prevents overlapping silent refreshes
  int _impactLoadGeneration = 0; // ignore stale responses if a newer load started


  /// Fetch report reasons from API: GET /posts/report-reasons
  Future<List<Map<String, dynamic>>> _fetchReportReasons() async {
    try {
      final response =
          await _apiService.get('/posts/report-reasons', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final root = data is Map<String, dynamic> ? (data['data'] ?? data) : data;
        final items = (root is Map<String, dynamic> ? root['items'] : null)
                as List<dynamic>? ??
            [];
        final list = items.whereType<Map<String, dynamic>>().toList(growable: true);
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
    // Load chat unread count (conversation status)
    _loadChatUnreadCount();
    // Load total impact count for app bar
    _loadTotalImpactCount();
    // Notifications badge count removed per UI requirement.
    _startImpactAutoRefresh();

    // Keep badges up to date automatically while the user is on HomeScreen,
    // so they do not need to manually refresh or leave/return to see updates.
    _badgesTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      // Avoid calling setState after dispose
      if (!mounted) return;
      _loadConnectionRequestsCount();
      _loadChatUnreadCount();
      // Notifications badge count removed per UI requirement.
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
      }
    } catch (_) {
      // Silently ignore - badge will show 0
    }
  }

  /// Load total unread messages across all chats
  Future<void> _loadChatUnreadCount() async {
    try {
      // 1) Load all chats
      final chats = await _chatService.getChats();

      // 2) For each chat, load its messages and count ONLY messages that:
      //    - are not read (isRead == false)
      //    - are sent by the OTHER user (so we don't count your own messages)
      //
      // This ensures we never count "today's messages" or old messages,
      // only the ones that are truly unread for the current user.
      int totalUnreadMessages = 0;
      for (final chat in chats) {
        final otherId = chat.otherUser?.id;
        if (otherId == null || otherId.isEmpty) continue;

        final messages = await _chatService.getMessages(
          chat.id,
          page: 1,
          perPage: 100,
        );

        final unreadInThisChat = messages
            .where((m) => !m.isRead && m.senderId == otherId)
            .length;
        totalUnreadMessages += unreadInThisChat;
      }

      if (mounted) {
        setState(() {
          _chatUnreadCount =
              totalUnreadMessages < 0 ? 0 : totalUnreadMessages;
        });
      }
    } catch (_) {
      // Silently ignore - badge will show 0
    }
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

  // Notification badge count removed.

  /// JSON objects from [jsonDecode] are not always typed as [Map<String, dynamic>].
  Map<String, dynamic>? _jsonObjectToStringKeyMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map(
        (dynamic k, dynamic v) => MapEntry(k.toString(), v),
      );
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
        for (final e in node) walk(e);
      }
    }

    walk(decoded);
    return sum;
  }

  /// Parses GET `/life-impact/history` JSON.
  (int total, bool hadExplicitTotal) _parseTotalLifeImpactedFromHistory(
      dynamic decoded) {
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
      final response =
          await _apiService.get('/life-impact/history', requiresAuth: true);
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_apiService.extractErrorMessage(response));
      }

      final rawUtf8 =
          utf8.decode(response.bodyBytes, allowMalformed: true).trimLeft();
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
                  Icons.people_outline,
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
            final raw = (profileData['about']?.toString() ??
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
            final raw =
                (profileData['experience_summary']?.toString() ?? '').trim();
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
              fullName: profileData['display_name']?.toString() ?? 
                       (profileData['first_name'] != null || profileData['last_name'] != null
                           ? '${profileData['first_name'] ?? ''} ${profileData['last_name'] ?? ''}'.trim()
                           : 'User'),
              username: profileData['username']?.toString() ?? '@user',
              bio: profileData['short_bio']?.toString() ?? 
                   profileData['bio']?.toString() ?? 
                   profileData['about']?.toString() ?? 
                   '',
              avatar: _extractProfilePhotoUrl(profileData),
              location: profileData['location']?.toString(),
              website: profileData['website']?.toString(),
              posts: profileData['posts'] is int ? profileData['posts'] : 
                     (int.tryParse(profileData['posts']?.toString() ?? '0') ?? 0),
              connections: profileData['connections'] is int ? profileData['connections'] : 
                          (int.tryParse(profileData['connections']?.toString() ?? '0') ?? 0),
              badges: profileData['badges'] is int ? profileData['badges'] : 
                     (int.tryParse(profileData['badges']?.toString() ?? '0') ?? 0),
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
            );
            _isLoadingProfile = false;
          });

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
    final url = profileData['profile_photo_url']?.toString() ?? 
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
      ToggleLikeEvent(
        postId: post.id,
        isLiked: post.isLiked,
      ),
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
              final file = File('${tempDir.path}/share_image_${DateTime.now().millisecondsSinceEpoch}.jpg');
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing post: $e')),
        );
      }
    }
  }

  void _handleReport(PostModel post) {
    final TextEditingController detailsController = TextEditingController();
    int? selectedReasonId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _fetchReportReasons(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.all(24),
                child: const Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Unable to load report reasons.',
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColor.headingtext,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            }
            final reasons = snapshot.data!;
            return StatefulBuilder(
              builder: (context, setModalState) => Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 24,
                  bottom: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Report Post',
                          style: AppTypography.h2.copyWith(
                            color: AppColor.headingtext,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Why are you reporting this? Your feedback is important to us.',
                      style: AppTypography.bodySmall.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: reasons.map((reason) {
                            final id = reason['id'];
                            final title =
                                (reason['title'] ?? '').toString().trim();
                            if (id == null || title.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return RadioListTile<int>(
                              title: Text(title),
                              value: id as int,
                              groupValue: selectedReasonId,
                              onChanged: (value) {
                                setModalState(() {
                                  selectedReasonId = value;
                                });
                              },
                              activeColor: AppColor.buttonbackgroundcolor,
                              contentPadding: EdgeInsets.zero,
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: detailsController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Please Provide More Details...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                              color: AppColor.buttonbackgroundcolor),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          if (selectedReasonId == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please select a reason to continue.',
                                ),
                              ),
                            );
                            return;
                          }
                          try {
                            final response = await _apiService.post(
                              '/posts/${post.id}/report',
                              body: {'reason_id': selectedReasonId},
                              requiresAuth: true,
                            );
                            if (!mounted) return;
                            if (response.statusCode == 200 ||
                                response.statusCode == 201) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Report submitted. Thank you!',
                                  ),
                                ),
                              );
                            } else {
                              final message =
                                  _apiService.extractErrorMessage(response);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(message)),
                              );
                            }
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Failed to submit report. Please try again.',
                                ),
                              ),
                            );
                          }
                        },
                        child: Text(
                          'Submit Report',
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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
        url = 'https://play.google.com/store/apps/details?id=com.peers.peersunity';
      } else if (Platform.isIOS) {
        // Note: Replace with actual App Store ID when app is published
        url = 'https://apps.apple.com/app/id1234567890';
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rating not available on this platform')),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing app: $e')),
        );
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
    setState(() {
      _currentIndex = index;
    });

    switch (index) {
      case 0:
        // If already on home, scroll feed to top.
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          );
        }
        break;
      case 1:
        // My Peers tab: for free_peer users allow only follow-style connections,
        // but still navigate to connections list (MyConnectionsScreen enforces details).
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const MyConnectionsScreen(
              showOnlyConnections: true,
              bottomNavIndex: 1, // Highlight My Peers tab
            ),
          ),
        );
        break;
      case 2:
        // Open unified activities bottom sheet from center (+) button
        showActivitiesBottomSheet(context);
        break;
      case 3:
        // Always open Circles from the bottom-nav "My Circle" tab.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const FeedScreen()),
        );
        break;
      case 4:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const LatestUpdatesScreen(),
          ),
        );
        break;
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
          if (state is CoinLoaded && state.hasIncreased && state.increaseAmount != null) {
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
                  final activityType = latestItem['activity_type']?.toString().toLowerCase() ?? '';
                  final reasonLabel = latestItem['reason_label']?.toString().toLowerCase() ?? '';
                  final activityTitle = latestItem['activity_title']?.toString().toLowerCase() ?? '';
                  final combined = '$activityType $reasonLabel $activityTitle';

                  if (combined.contains('business') && combined.contains('deal')) {
                    message = 'Peers Global Coins for Business Deal';
                  } else if (combined.contains('p2p') || combined.contains('meeting')) {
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
            if (isRequirement && !(await SettingsPreferencesService.getRequirementAlerts())) return;
            if (isTimeline && !(await SettingsPreferencesService.getTimelineAlerts())) return;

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
          backgroundColor: Colors.white,
          drawer: _buildDrawer(),
          appBar: AppBar(
                  backgroundColor: Colors.blue.shade50,
                  elevation: 0,
                  actionsPadding: EdgeInsets.zero,
                  titleSpacing: 6,
                  toolbarHeight: 68,
                  leading: Builder(
                    builder: (context) => IconButton(
                      icon: const Icon(
                        Icons.menu,
                        color: AppColor.headingtext,
                      ),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    ),
                  ),
                  title: const SizedBox.shrink(),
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
                        if (ultraCompact && coinsBalance >= 1000) {
                          if (coinsBalance >= 1000000) {
                            formattedCoins =
                                '${(coinsBalance / 1000000).toStringAsFixed(1)}M';
                          } else {
                            formattedCoins =
                                '${(coinsBalance / 1000).toStringAsFixed(1)}K';
                          }
                        } else {
                          formattedCoins = coinsBalance.toString();
                          if (coinsBalance >= 1000) {
                            formattedCoins =
                                coinsBalance.toString().replaceAllMapped(
                              RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                              (Match m) => '${m[1]},',
                            );
                          }
                        }
                        
                        return Container(
                          margin: const EdgeInsets.only(right: 2),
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
                                      width: ultraCompact ? 24 : (compact ? 28 : 32),
                                      height: ultraCompact ? 24 : (compact ? 28 : 32),
                                      child: Image.asset(
                                        'assets/coin.png',
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                    SizedBox(width: ultraCompact ? 2 : (compact ? 3 : 4)),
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
                    if (_connectionRequestsCount > 0)
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.people_outline,
                              color: AppColor.headingtext,
                            ),
                            onPressed: () {
                              // For free_peer users, block opening full connection requests and show subscription sheet.
                              if (AccessControlService.isFreePeer) {
                                showSubscriptionBottomSheet(context);
                                return;
                              }

                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MyConnectionsScreen(
                                    showOnlyConnections: true,
                                    initialTabIndex: 2, // Requests tab
                                    bottomNavIndex: 1,
                                  ),
                                ),
                              ).then((_) {
                                _loadConnectionRequestsCount();
                              });
                            },
                          ),
                          Positioned(
                            right: 4,
                            top: 4,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 18,
                                minHeight: 18,
                              ),
                              child: Text(
                                _connectionRequestsCount > 99
                                    ? '99+'
                                    : _connectionRequestsCount.toString(),
                                style: AppTypography.captionSmall.withColor(Colors.white).semiBold,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                      ),
                    // Notification bell (before chat icon)
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          tooltip: 'Notifications',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 36, minHeight: 36),
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            color: AppColor.headingtext,
                          ),
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const NotificationsScreen(),
                              ),
                            );
                          },
                        ),
                        // Notification badge removed.
                      ],
                    ),
                    // Messages icon with unread badge
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          icon: const Icon(
                            Icons.message_outlined,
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
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 18,
                                minHeight: 18,
                              ),
                              child: Text(
                                _chatUnreadCount > 99
                                    ? '99+'
                                    : _chatUnreadCount.toString(),
                                style: AppTypography.captionSmall.withColor(Colors.white).semiBold,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                    // Profile avatar (image) - after chat icon
                    Padding(
                      padding: EdgeInsets.zero,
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
                          avatarUrl: (_profile?.avatar ?? 'assets/peersuser.png'),
                          completionPercentage:
                              _profile?.completionPercentage ?? 0,
                        ),
                      ),
                    ),
                  ],
                ),
          body: _buildHomeBody(),
        bottomNavigationBar: BottomNavBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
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
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
            ),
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
                    children: [
                      _buildWhatsOnYourMindCard(),
                    ],
                  );
                }

                final bool hasLoadingMore = state.isLoadingMore;
                final int lastIndex = state.posts.length + (hasLoadingMore ? 1 : 0);

                if (hasLoadingMore && index == lastIndex) {
                  // Loading indicator for pagination
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final post = state.posts[index - 1];
                return PostCard(
                  post: post,
                  onLike: () => _handleLike(post),
                  onComment: () => _handleComment(post),
                  onShare: () => _handleShare(post),
                  onReport: () => _handleReport(post),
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
                            context.read<PostFeedBloc>().add(const FetchPostsEvent());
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


  /// "What's on your mind?" pill below the top menu
  Widget _buildWhatsOnYourMindCard() {
    final avatar = _profile?.avatar ?? 'assets/peersuser.png';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColor.borderLight,
          width: 1,
        ),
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
            MaterialPageRoute(
              builder: (context) => const CreatePostScreen(),
            ),
          );
        },
        child: Row(
          children: [
            // User avatar
            ClipOval(
              child: avatar.startsWith('http')
                  ? Image.network(
                      avatar,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.asset(
                          'assets/peersuser.png',
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                        );
                      },
                    )
                  : Image.asset(
                      avatar,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColor.backgroundLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColor.borderLight,
                    width: 1,
                  ),
                ),
                child: Text(
                  "What's on your mind?",
                  style: AppTypography.bodyMedium.withColor(AppColor.textSecondary),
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
          border: Border.all(
            color: AppColor.borderLight,
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: AppColor.buttonbackgroundcolor,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppTypography.labelSmall.semiBold.withColor(AppColor.textPrimary),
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
          return ShimmerContainer(
            width: 64,
            height: 64,
            borderRadius: 32,
          );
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
          ShimmerContainer(
            width: double.infinity,
            height: 14,
            borderRadius: 7,
          ),
          const SizedBox(height: 12),
          // Second text line
          ShimmerContainer(
            width: 220,
            height: 14,
            borderRadius: 7,
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingBanner() {
    final userName = _profile?.fullName ?? 
                     (_profile?.firstName != null && _profile?.lastName != null
                        ? '${_profile!.firstName} ${_profile!.lastName}'
                        : 'User');
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      child: Text(
        'Hi $userName !',
        style: AppTypography.headingMedium.semiBold.withColor(AppColor.textHeading),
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
        border: Border.all(
          color: AppColor.primary.withOpacity(0.2),
          width: 1,
        ),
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
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MyConnectionsScreen(
                    initialTabIndex: 0,
                    bottomNavIndex: 0, // Keep Home tab active, don't switch to My Peers
                  ),
                ),
              );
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
                const SnackBar(content: Text('Seasonal Greetings feature coming soon!')),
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
          border: Border.all(
            color: AppColor.borderLight,
            width: 1,
          ),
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
              style: AppTypography.labelSmall.medium.withColor(AppColor.textPrimary),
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
          colors: [
            AppColor.buttonbackgroundcolor,
            AppColor.secondary,
          ],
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
                    child: const Icon(Icons.groups_2_rounded,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.cardTitle.bold.withColor(Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'LIVE',
                      style: AppTypography.captionSmall.semiBold.withColor(Colors.white).withLetterSpacing(0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Main Text
              Text(
                line1,
                style: AppTypography.bodyMedium.semiBold.withColor(Colors.white70).withLetterSpacing(0.7),
              ),
              const SizedBox(height: 2),
              Text(
                highlight,
                style: AppTypography.title.bold.withColor(Colors.yellow.shade300).withLetterSpacing(0.8),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.explore_rounded,
                          color: AppColor.buttonbackgroundcolor, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        cta,
                        style: AppTypography.bodyMedium.bold.withColor(AppColor.buttonbackgroundcolor).withLetterSpacing(0.3),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded,
                          color: AppColor.buttonbackgroundcolor, size: 18),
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
                                builder: (context) => const TimelineFeedScreen(),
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
                                builder: (context) => const RequirementsScreen(),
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
                                builder: (context) => const EventGalleryScreen(),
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
          border: Border.all(
            color: AppColor.borderLight,
            width: 1,
          ),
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
                    style: AppTypography.labelSmall.semiBold.withColor(AppColor.textPrimary),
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
                    border: Border.all(
                      color: Colors.white,
                      width: 1.5,
                    ),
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
          colors: [
            AppColor.primaryUltraLight,
            Colors.white,
          ],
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
                      style: AppTypography.title.bold.withColor(AppColor.textHeading),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'People you should connect with',
                      style: AppTypography.caption.withColor(AppColor.textSecondary),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome,
                          size: 14, color: AppColor.buttonbackgroundcolor),
                      const SizedBox(width: 4),
                      Text(
                        'Smart',
                        style: AppTypography.labelSmall.semiBold.withColor(AppColor.buttonbackgroundcolor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Business Section
          _buildMeetUpSection(
            title: 'Business',
            isBusiness: true,
          ),
          
          const SizedBox(height: 20),
          
          // Interest Section
          _buildMeetUpSection(
            title: 'Interest',
            isBusiness: false,
          ),
          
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
                style: AppTypography.cardTitle.bold.withColor(AppColor.textHeading),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isBusiness ? 'Business Matches' : 'By Interests',
                  style: AppTypography.captionSmall.withColor(AppColor.textSecondary),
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

    // Show loading state (always false since we're not loading)
    if (false) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(4, (index) {
            return Expanded(
              child: Column(
                children: [
                  ShimmerContainer(
                    width: 70,
                    height: 70,
                    borderRadius: 35,
                  ),
                  const SizedBox(height: 10),
                  ShimmerContainer(
                    width: 50,
                    height: 12,
                    borderRadius: 6,
                  ),
                  const SizedBox(height: 4),
                  ShimmerContainer(
                    width: 50,
                    height: 12,
                    borderRadius: 6,
                  ),
                ],
              ),
            );
          }),
        ),
      );
    }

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
                      builder: (context) => MemberProfileScreen(memberId: memberId),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          'View ${profile['firstName']} ${profile['lastName']}\'s profile'),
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
                                        value: loadingProgress.expectedTotalBytes != null
                                            ? loadingProgress.cumulativeBytesLoaded /
                                                loadingProgress.expectedTotalBytes!
                                            : null,
                                        valueColor: AlwaysStoppedAnimation<Color>(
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
                    style: AppTypography.caption.medium.withColor(AppColor.textPrimary),
                  ),
                  Text(
                    profile['lastName']!,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.medium.withColor(AppColor.textPrimary),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDrawer() {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenHeight < 700;
    
    // Smaller drawer width (max 240px or 65% on screens) for a very compact menu
    final drawerWidth = screenWidth > 350 ? 240.0 : screenWidth * 0.65;
    
    return Drawer(
      width: drawerWidth,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
          // Drawer Header - Responsive
          Container(
            decoration: BoxDecoration(
              color: AppColor.buttonbackgroundcolor,
            ),
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 8,
              left: 12,
              right: 12,
              bottom: 12,
            ),
            child: _isLoadingProfile
                ? SizedBox(
                    height: isSmallScreen ? 120 : 160,
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Profile Avatar - Clickable
                          GestureDetector(
                            onTap: () {
                              if (_profile!.avatar.startsWith('http')) {
                                _showFullScreenImage(context, _profile!.avatar);
                              }
                            },
                            child: _profile!.avatar.startsWith('http')
                                ? CircleAvatar(
                                    radius: AppAvatarSizes.large,
                                    backgroundImage: NetworkImage(_profile!.avatar) as ImageProvider,
                                    onBackgroundImageError: (exception, stackTrace) {
                                      // Handle image loading error - fallback to default icon
                                    },
                                    child: null,
                                  )
                                : CircleAvatar(
                                    radius: AppAvatarSizes.large,
                                    backgroundImage: _profile!.avatar.startsWith('assets/')
                                        ? AssetImage(_profile!.avatar)
                                        : null,
                                    child: (!_profile!.avatar.startsWith('assets/'))
                                        ? Icon(
                                            Icons.person,
                                            size: AppAvatarSizes.getDiameter(AppAvatarSizes.large),
                                            color: Colors.white70,
                                          )
                                        : null,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          // Name and Details - Flexible
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Full Name
                                Text(
                                  _profile!.fullName.isNotEmpty ? _profile!.fullName : 'User',
                                  style: AppTypography.bodyLarge.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                // Show designation and company
                                if ((_profile!.designation != null && _profile!.designation!.isNotEmpty) || 
                                    (_profile!.companyName != null && _profile!.companyName!.isNotEmpty))
                                  Flexible(
                                    child: Text(
                                      [
                                        if (_profile!.designation != null && _profile!.designation!.isNotEmpty) 
                                          _profile!.designation!,
                                        if (_profile!.companyName != null && _profile!.companyName!.isNotEmpty) 
                                          'at ${_profile!.companyName!}',
                                      ].join(' '),
                                      style: AppTypography.bodySmall.copyWith(
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  )
                                else
                                  Text(
                                    _profile!.username.isNotEmpty ? _profile!.username : '@user',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: Colors.white70,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          // Menu Items - Responsive
          const Divider(height: 1, thickness: 1),
          _buildDrawerMenuItem(
            icon: Icons.description_outlined,
            title: 'Circulars',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CircularsScreen()),
              );
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.photo_library_outlined,
            title: 'Gallery',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EventGalleryScreen(),
                ),
              );
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.play_circle_outline,
            title: 'Videos',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TimelineFeedScreen(
                    showOnlyVideos: true,
                    title: 'Videos',
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.star_outline,
            title: 'Rate App',
            onTap: () {
              Navigator.pop(context);
              _rateApp();
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.share_outlined,
            title: 'Share App',
            onTap: () {
              Navigator.pop(context);
              _shareApp();
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.settings_outlined,
            title: 'Settings',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
          ),
          const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16),
          _buildDrawerMenuItem(
            icon: Icons.feedback_outlined,
            title: 'Submit Feedback',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AskFormScreen(),
                ),
              ).then((_) {
                if (!mounted) return;
                try {
                  context.read<CoinBloc>().add(const RefreshCoinsEvent());
                } catch (_) {}
              });
            },
          ),
          const Divider(height: 1, thickness: 1),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.transparent,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  Navigator.pop(context);
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: Text(
                          'Logout',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColor.headingtext,
                          ),
                        ),
                        content: const Text(
                          'Are you sure you want to logout?',
                          style: TextStyle(color: Colors.black87),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.buttonbackgroundcolor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(context); // Close dialog
                              // Logout - clear auth state
                              context.read<AuthBloc>().add(const AuthLoggedOut());
                              // Navigate to login screen and clear navigation stack
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                                (route) => false,
                              );
                            },
                            child: Text(
                              'Logout',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColor.headingtext.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.logout,
                          color: AppColor.headingtext,
                          size: isSmallScreen ? 16 : 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Logout',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.headingtext,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: Colors.grey.shade400,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1),
          // Follow Us On Section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 12),
            child: Center(
              child: Text(
                'Follow Us On',
                style: AppTypography.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildSocialLogo(
                    imagePath: 'assets/linkdin.png',
                    url: 'https://www.linkedin.com/company/peersglobal',
                    isSmallScreen: isSmallScreen,
                  ),
                  const SizedBox(width: 16),
                  _buildSocialLogo(
                    imagePath: 'assets/instagram.png',
                    url: 'https://www.instagram.com/peersglobal/?hl=en',
                    isSmallScreen: isSmallScreen,
                  ),
                  const SizedBox(width: 16),
                  _buildSocialLogo(
                    imagePath: 'assets/facebook.png',
                    url: 'https://www.facebook.com/PeersGlobalCommunity/',
                    isSmallScreen: isSmallScreen,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
              ],
            ),
          ),
          // Website Link at bottom
          Container(
            padding: const EdgeInsets.only(bottom: 48),
            child: Center(
              child: InkWell(
                onTap: () async {
                  try {
                    const urlString = 'https://www.peersglobal.com';
                    final uri = Uri.parse(urlString);
                    
                    // Try to launch the URL with multiple fallback modes
                    try {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    } catch (launchError) {
                      try {
                        await launchUrl(uri, mode: LaunchMode.platformDefault);
                      } catch (e) {
                        try {
                          await launchUrl(uri, mode: LaunchMode.inAppWebView);
                        } catch (finalError) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not open link. Error: $finalError'),
                                duration: const Duration(seconds: 3),
                              ),
                            );
                          }
                        }
                      }
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error opening link: $e'),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                  }
                },
                child: Text(
                  'www.peersglobal.com',
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColor.buttonbackgroundcolor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Helper method to build responsive drawer menu items
  Widget _buildDrawerMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
    FontWeight? fontWeight,
  }) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 700;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.transparent,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: isSmallScreen ? 8 : 10,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: (iconColor ?? AppColor.headingtext).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor ?? AppColor.headingtext,
                    size: isSmallScreen ? 16 : 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.bodyMedium.copyWith(
                      color: textColor ?? AppColor.headingtext,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Helper method to build social media logo buttons
  Widget _buildSocialLogo({
    required String imagePath,
    required String url,
    bool isSmallScreen = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          try {
            String urlString = url.trim();
            
            // Ensure URL has a protocol
            if (!urlString.startsWith('http://') && !urlString.startsWith('https://')) {
              urlString = 'https://$urlString';
            }
            
            final uri = Uri.parse(urlString);
            
            // Validate URI
            if (!uri.hasScheme || (!uri.hasAuthority && uri.path.isEmpty)) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invalid URL format')),
                );
              }
              return;
            }
            
            // Try to launch the URL with multiple fallback modes
            try {
              // First try with external application mode (opens in browser)
              await launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
              );
            } catch (launchError) {
              // If external application fails, try with platform default mode
              try {
                await launchUrl(uri, mode: LaunchMode.platformDefault);
              } catch (e) {
                // If both modes fail, try inAppWebView as last resort
                try {
                  await launchUrl(uri, mode: LaunchMode.inAppWebView);
                } catch (finalError) {
                  // If all modes fail, show error
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Could not open link. Error: $finalError'),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                }
              }
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error opening link: $e'),
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.shade200,
              width: 1,
            ),
          ),
          child: Image.asset(
            imagePath,
            width: isSmallScreen ? 28 : 36,
            height: isSmallScreen ? 28 : 36,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Icon(
                Icons.link,
                size: isSmallScreen ? 24 : 32,
                color: Colors.grey.shade600,
              );
            },
          ),
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                          : null,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.broken_image_rounded,
                          size: 64,
                          color: Colors.white70,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Failed to load image',
                          style: AppTypography.bodyLarge.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
