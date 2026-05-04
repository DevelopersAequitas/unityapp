import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/features/home/presentation/screens/home_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/widgets/rank_badge_widget.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/screen/members_list_screen.dart';
import 'package:unity/screen/member_profile_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/models/chat_models.dart';
import 'package:lottie/lottie.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/widgets/full_screen_image_viewer.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/screen/feed_screen.dart';
import 'dart:convert';

class MyConnectionsScreen extends StatefulWidget {
  final int? initialTabIndex;

  /// When true, show only the Connections list (used for My Peers tab).
  /// When false or null, show full tabs: Discover, Sent, Requests, Connections.
  final bool showOnlyConnections;

  /// Bottom navigation bar index to highlight (0=Home, 1=My Peers, etc.)
  /// When null, defaults to 1 (My Peers). Set to 0 when opened from Members menu.
  final int? bottomNavIndex;

  final bool isNestedTab;

  const MyConnectionsScreen({
    super.key,
    this.initialTabIndex,
    this.showOnlyConnections = false,
    this.bottomNavIndex,
    this.isNestedTab = false,
  });

  @override
  State<MyConnectionsScreen> createState() => _MyConnectionsScreenState();
}

class _MyConnectionsScreenState extends State<MyConnectionsScreen>
    with SingleTickerProviderStateMixin {
  late int _currentIndex;
  DateTime? _lastBackPressTime;
  late TabController _tabController;

  // Data from API
  final List<ConnectionModel> _connections = [];
  final List<ConnectionRequestModel> _requests = [];
  final Map<String, String> _requestRequesterIds =
      {}; // Map request ID to requester ID
  final List<SentRequestModel> _sentRequests = [];
  final List<MemberListItem> _allMembers = []; // For search
  final bool _isLoading = true;
  bool _isLoadingConnections = false;
  bool _isLoadingRequests = false;
  bool _isLoadingSent = false;
  bool _isLoadingSearch = false;

  // Pagination variables
  int _discoverPage = 1;
  bool _hasMoreDiscover = true;
  bool _isLoadingMoreDiscover = false;
  int _connectionsPage = 1;
  bool _hasMoreConnections = true;
  bool _isLoadingMoreConnections = false;
  final ScrollController _discoverScrollController = ScrollController();
  final ScrollController _connectionsScrollController = ScrollController();

  final TextEditingController _universalSearchController =
      TextEditingController();
  bool _isSearching = false;
  String? _errorMessage;
  String? _currentUserId;
  bool _showingRequestsPage = false;

  /// User IDs with whom a chat conversation has already started (has messages)
  final Set<String> _connectionIdsWithStartedChat = {};
  final ApiService _apiService = ApiService();
  final ConnectionService _connectionService = ConnectionService();
  final ProfileService _profileService = ProfileService();
  final PeerService _peerService = PeerService();
  final Set<String> _blockedUserIds = {};
  final ChatService _chatService = ChatService();

  // Track unique IDs to avoid duplicates and optimize performance
  final Set<String> _connectionIdsSet = {};
  final Set<String> _discoverIdsSet = {};
  final Set<String> _sentRequestMemberIds = {};

  // Default user image path - used when no avatar is available
  static const String defaultUserImage = 'assets/peersuser.png';

  @override
  void initState() {
    super.initState();
    _discoverScrollController.addListener(_onDiscoverScroll);
    _connectionsScrollController.addListener(_onConnectionsScroll);
    // Set bottom nav index: use provided value, or default to 1 (My Peers) if null
    _currentIndex = widget.bottomNavIndex ?? 1;

    // For free_peer users, restrict to Connections tab only (follow / view).
    final bool isFreePeer = AccessControlService.isFreePeer;

    if (widget.showOnlyConnections && !isFreePeer) {
      // My Peers mode: show Discover and Connections tabs
      int initialIndex = widget.initialTabIndex ?? 0;
      if (initialIndex == 3) {
        initialIndex = 1;
      } else if (initialIndex == 2) {
        initialIndex = 0;
        _showingRequestsPage = true;
      } else {
        initialIndex = 0;
      }
      initialIndex = initialIndex.clamp(0, 1);

      _tabController = TabController(
        length: 2,
        vsync: this,
        initialIndex: initialIndex,
      );

      _tabController.addListener(() {
        if (mounted && !_tabController.indexIsChanging) {
          _loadTabData(_tabController.index);
          _onSearchChanged();
          setState(() {}); // Rebuild only when settled
        }
      });

      // Load data for the initial tab
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadTabData(initialIndex);
        }
      });

      // Also load requests tab data initially to ensure it's ready
      _loadRequests();
    } else {
      // Members / full mode: show Discover and Connections tabs
      int initialIndex = widget.initialTabIndex ?? 0;
      if (initialIndex == 3) {
        initialIndex = 1;
      } else if (initialIndex == 2) {
        initialIndex = 0;
        _showingRequestsPage = true;
      } else {
        initialIndex = 0;
      }
      initialIndex = initialIndex.clamp(0, 1);

      _tabController = TabController(
        length: 2,
        vsync: this,
        initialIndex: initialIndex,
      );

      _tabController.addListener(() {
        if (mounted && !_tabController.indexIsChanging) {
          _loadTabData(_tabController.index);
          _onSearchChanged();
          setState(() {}); // Rebuild only when settled
        }
      });

      // Load data for the initial tab
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadTabData(initialIndex);
        }
      });

      // Also load requests tab data initially to ensure it's ready
      _loadRequests();
    }

    // Setup search controller listener
    _universalSearchController.addListener(_onSearchChanged);

    // Load blocked users to filter lists
    _loadBlockedUserIds();
  }

  void _onSearchChanged() {
    setState(() {});
  }

  @override
  void didUpdateWidget(MyConnectionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTabIndex != null &&
        widget.initialTabIndex != oldWidget.initialTabIndex) {
      final newIndex = widget.initialTabIndex!.clamp(
        0,
        _tabController.length - 1,
      );
      if (_tabController.index != newIndex) {
        _tabController.animateTo(newIndex);
        _loadTabData(newIndex);
      }
    }

    if (widget.bottomNavIndex != oldWidget.bottomNavIndex) {
      if (widget.bottomNavIndex != null) {
        _currentIndex = widget.bottomNavIndex!;
      }
    }
  }

  void _loadTabData(int tabIndex) {
    switch (tabIndex) {
      case 0: // Discover
        // Load sent requests to show status in discover tab
        if (_sentRequests.isEmpty && !_isLoadingSent) {
          _loadSentRequests();
        }
        if (_allMembers.isEmpty && !_isLoadingSearch) {
          _loadAllMembersForSearch();
        } else if (!_isLoadingSearch) {
          // If members are already loaded, ensure current user is excluded
          _ensureCurrentUserNotInList();
        }
        // Load requests for the entry point
        _loadRequests();
        break;
      case 1: // Connections
        if (_connections.isEmpty && !_isLoadingConnections) {
          _loadConnections();
        }
        break;
    }
  }

  @override
  void dispose() {
    _discoverScrollController.dispose();
    _connectionsScrollController.dispose();
    _tabController.dispose();
    _universalSearchController.dispose();
    super.dispose();
  }

  void _onDiscoverScroll() {
    if (_discoverScrollController.position.pixels >=
        _discoverScrollController.position.maxScrollExtent * 0.8) {
      if (!_isLoadingSearch && !_isLoadingMoreDiscover && _hasMoreDiscover) {
        _loadMoreDiscover();
      }
    }
  }

  void _onConnectionsScroll() {
    if (_connectionsScrollController.position.pixels >=
        _connectionsScrollController.position.maxScrollExtent * 0.8) {
      if (!_isLoadingConnections &&
          !_isLoadingMoreConnections &&
          _hasMoreConnections) {
        _loadMoreConnections();
      }
    }
  }

  Future<void> _loadBlockedUserIds() async {
    try {
      final blocked = await _peerService.getBlockedPeers();
      if (mounted) {
        setState(() {
          _blockedUserIds.clear();
          for (var item in blocked) {
            if (item['id'] != null) {
              _blockedUserIds.add(item['id'].toString());
            }
          }
        });

        // After loading blocked IDs, if we already have members or connections, filter them
        if (_allMembers.isNotEmpty || _connections.isNotEmpty) {
          setState(() {
            _allMembers.removeWhere((m) => _blockedUserIds.contains(m.id));
            _connections.removeWhere((c) => _blockedUserIds.contains(c.id));
          });
        }
      }
    } catch (_) {}
  }

  /// Get current user ID from auth/me endpoint
  Future<String?> _getCurrentUserId() async {
    try {
      final response = await _apiService.get('/auth/me', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final userData = data['data'] ?? data;
        return userData['id']?.toString();
      }
    } catch (e) {
      print('Error getting current user ID: $e');
    }
    return null;
  }

  /// Ensure current user is NOT in the members list
  Future<void> _ensureCurrentUserNotInList() async {
    _currentUserId ??= await _getCurrentUserId();

    // Remove current user from the list if it exists
    if (_currentUserId != null && mounted) {
      final initialLength = _allMembers.length;
      _allMembers.removeWhere((member) => member.id == _currentUserId);
      final finalLength = _allMembers.length;

      if (initialLength > finalLength) {
        setState(() {
          // Trigger rebuild after removing current user
        });
        print('Removed current user from discover list');
      }
    }
  }

  /// Get current user profile and convert to MemberListItem
  Future<MemberListItem?> _getCurrentUserAsMember() async {
    try {
      // Get current user ID first
      _currentUserId ??= await _getCurrentUserId();

      if (_currentUserId == null) {
        print('Warning: Could not get current user ID');
        // Try to get from auth/me endpoint as fallback
        try {
          final response = await _apiService.get(
            '/auth/me',
            requiresAuth: true,
          );
          if (response.statusCode == 200 || response.statusCode == 201) {
            final data = jsonDecode(response.body);
            final userData = data['data'] ?? data;
            _currentUserId = userData['id']?.toString();
            print('Got current user ID from /auth/me: $_currentUserId');
          }
        } catch (e) {
          print('Error getting user ID from /auth/me: $e');
        }
      }

      if (_currentUserId == null) {
        print('Error: Could not get current user ID from any source');
        return null;
      }

      Map<String, dynamic>? profileData;

      // Try to get profile data from profile service
      try {
        final profileResult = await _profileService.getProfile();
        if (profileResult['success'] == true && profileResult['data'] != null) {
          final rawData = profileResult['data'];
          if (rawData is Map<String, dynamic>) {
            if (rawData.containsKey('data') && rawData['data'] is Map) {
              profileData = rawData['data'] as Map<String, dynamic>;
            } else {
              profileData = rawData;
            }
          }
          print('Got profile data from profile service');
        }
      } catch (e) {
        print('Error getting profile from profile service: $e');
      }

      // Fallback: Try to get from /auth/me endpoint
      if (profileData == null) {
        try {
          final response = await _apiService.get(
            '/auth/me',
            requiresAuth: true,
          );
          if (response.statusCode == 200 || response.statusCode == 201) {
            final data = jsonDecode(response.body);
            profileData =
                data['data'] as Map<String, dynamic>? ??
                data as Map<String, dynamic>?;
            print('Got profile data from /auth/me endpoint');
          }
        } catch (e) {
          print('Error getting profile from /auth/me: $e');
        }
      }

      if (profileData == null) {
        print(
          'Warning: Could not get profile data, creating basic member item',
        );
        // Create a basic member item with just the ID
        return MemberListItem(
          id: _currentUserId!,
          displayName: 'You',
          companyName: null,
          city: null,
          profilePhotoUrl: null,
        );
      }

      // Extract profile photo URL
      String? profilePhotoUrl;
      if (profileData['profile_photo_url'] != null) {
        profilePhotoUrl = profileData['profile_photo_url'].toString();
      } else if (profileData['profile_photo'] != null) {
        if (profileData['profile_photo'] is Map) {
          profilePhotoUrl = profileData['profile_photo']['url']?.toString();
        } else {
          profilePhotoUrl = profileData['profile_photo'].toString();
        }
      }

      // Extract city
      String? cityName;
      if (profileData['city'] != null) {
        if (profileData['city'] is Map) {
          cityName = profileData['city']['name']?.toString();
        } else {
          cityName = profileData['city'].toString();
        }
      }

      // Create display name
      String displayName = profileData['display_name']?.toString() ?? '';
      if (displayName.isEmpty) {
        final firstName = profileData['first_name']?.toString() ?? '';
        final lastName = profileData['last_name']?.toString() ?? '';
        displayName = '$firstName $lastName'.trim();
      }
      if (displayName.isEmpty) {
        displayName = 'You';
      }

      final member = MemberListItem(
        id: _currentUserId!,
        displayName: displayName,
        companyName: profileData['company_name']?.toString(),
        city: cityName,
        profilePhotoUrl: profilePhotoUrl,
        medalRank:
            profileData['medal_rank']?.toString() ??
            profileData['rank']?.toString() ??
            profileData['medalRank']?.toString(),
      );

      print('Successfully created current user member: ${member.displayName}');
      return member;
    } catch (e) {
      print('Error getting current user profile: $e');
      // Return a basic member item as last resort
      if (_currentUserId != null) {
        return MemberListItem(
          id: _currentUserId!,
          displayName: 'You',
          companyName: null,
          city: null,
          profilePhotoUrl: null,
        );
      }
    }
    return null;
  }

  Future<void> _loadAllMembersForSearch() async {
    setState(() {
      _isLoadingSearch = true;
      _discoverPage = 1;
      _hasMoreDiscover = true;
    });

    // Get current user ID to filter it out
    _currentUserId ??= await _getCurrentUserId();

    List<MemberListItem> members = [];
    // Track IDs of users that are already connected with the current user
    final Set<String> connectedIds = {};

    // Load first page of members from API (20 members at a time)
    try {
      members = await _connectionService.getAllMembers(page: 1, limit: 20);
      print('Successfully loaded ${members.length} members from API - page 1');

      // Cache the first page
      await _cacheDiscoverMembers(members, page: 1);
    } catch (e) {
      print('Error loading members from API: $e');
      // Try to load from cache on error
      members = await _loadCachedDiscoverMembers(page: 1) ?? [];
    }

    // Load existing connections so we can hide them from Discover
    try {
      final connections = await _connectionService.getMyConnections();
      for (var member in connections) {
        final id = member.id.toString().trim();
        if (id.isNotEmpty) {
          connectedIds.add(id);
        }
      }
      print(
        'Loaded ${connectedIds.length} existing connections for discover filtering',
      );
    } catch (e) {
      print('Error loading connections for discover filtering: $e');
    }

    if (!mounted) return;

    setState(() {
      _allMembers.clear();
      _discoverIdsSet.clear();

      // Filter out current user and blocked users from the list - STRICT filtering
      if (_currentUserId != null || _blockedUserIds.isNotEmpty) {
        final beforeCount = members.length;
        members = members.where((member) {
          final memberId = member.id.toString().trim();
          final currentId = _currentUserId?.toString().trim();
          final isCurrentUser = memberId == currentId;
          final isAlreadyConnected =
              memberId.isNotEmpty && connectedIds.contains(memberId);
          final isBlocked = _blockedUserIds.contains(memberId);
          final isDuplicate = _discoverIdsSet.contains(memberId);

          // Exclude if it's a duplicate or already in connected list
          if (!isCurrentUser &&
              !isAlreadyConnected &&
              !isBlocked &&
              !isDuplicate &&
              memberId.isNotEmpty) {
            _discoverIdsSet.add(memberId);
            return true;
          }
          return false;
        }).toList();
        final afterCount = members.length;
      }

      // Add members from API (excluding current user and blocked users)
      _allMembers.addAll(members);
      print(
        'Added ${_allMembers.length} members to discover list (current user and blocked should be excluded)',
      );

      // Determine if there are more members to load (if we got 20, there might be more)
      _hasMoreDiscover = members.length == 20;

      _isLoadingSearch = false;
    });
  }

  /// Cache discover members for a specific page
  Future<void> _cacheDiscoverMembers(
    List<MemberListItem> members, {
    required int page,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = members
          .map(
            (m) => {
              'id': m.id,
              'display_name': m.displayName,
              'company_name': m.companyName,
              'city': m.city,
              'profile_photo_url': m.profilePhotoUrl,
            },
          )
          .toList();
      await prefs.setString(
        'cached_discover_members_page_$page',
        jsonEncode(json),
      );
      print('Cached ${members.length} discover members - page $page');
    } catch (e) {
      print('Error caching discover members: $e');
    }
  }

  /// Load discover members from cache
  Future<List<MemberListItem>?> _loadCachedDiscoverMembers({
    required int page,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('cached_discover_members_page_$page');
      if (cached == null) return null;

      final List<dynamic> json = jsonDecode(cached);
      return json.map((item) {
        return MemberListItem(
          id: item['id'] ?? '',
          displayName: item['display_name'] ?? 'Unknown',
          companyName: item['company_name'],
          city: item['city'],
          profilePhotoUrl: item['profile_photo_url'],
        );
      }).toList();
    } catch (e) {
      print('Error loading cached discover members: $e');
      return null;
    }
  }

  Future<void> _loadMoreDiscover() async {
    if (_isLoadingMoreDiscover || !_hasMoreDiscover) return;

    setState(() {
      _isLoadingMoreDiscover = true;
    });

    _discoverPage++;
    try {
      final members = await _connectionService.getAllMembers(
        page: _discoverPage,
        limit: 20, // Load 20 at a time
      );

      if (members.isEmpty) {
        _hasMoreDiscover = false;
      } else {
        // Cache this page
        await _cacheDiscoverMembers(members, page: _discoverPage);

        final connectedIds = _connections.map((c) => c.id).toSet();
        final newMembers = members.where((member) {
          final memberId = member.id.toString().trim();
          final currentId = _currentUserId?.toString().trim();
          final isCurrentUser = memberId == currentId;
          final isAlreadyConnected = connectedIds.contains(memberId);
          final isBlocked = _blockedUserIds.contains(memberId);
          final isDuplicate = _discoverIdsSet.contains(memberId);

          if (!isCurrentUser &&
              !isAlreadyConnected &&
              !isBlocked &&
              !isDuplicate &&
              memberId.isNotEmpty) {
            _discoverIdsSet.add(memberId);
            return true;
          }
          return false;
        }).toList();

        setState(() {
          _allMembers.addAll(newMembers);
          // If we got less than 20, we've reached the end
          _hasMoreDiscover = members.length == 20;
        });
      }
    } catch (e) {
      print('Error loading more discover members: $e');
      // Try to load from cache on error
      try {
        final cachedMembers = await _loadCachedDiscoverMembers(
          page: _discoverPage,
        );
        if (cachedMembers != null && cachedMembers.isNotEmpty) {
          print(
            'Loaded discover members page $_discoverPage from cache due to error',
          );
          final connectedIds = _connections.map((c) => c.id).toSet();
          final newMembers = cachedMembers.where((member) {
            final memberId = member.id.toString().trim();
            final currentId = _currentUserId?.toString().trim();
            final isCurrentUser = memberId == currentId;
            final isAlreadyConnected = connectedIds.contains(memberId);
            final isBlocked = _blockedUserIds.contains(memberId);
            return !isCurrentUser && !isAlreadyConnected && !isBlocked;
          }).toList();

          setState(() {
            _allMembers.addAll(newMembers);
          });
        } else {
          _hasMoreDiscover = false;
        }
      } catch (_) {
        _hasMoreDiscover = false;
      }
    }

    if (mounted) {
      setState(() {
        _isLoadingMoreDiscover = false;
      });
    }
  }

  Future<void> _loadMoreConnections() async {
    if (_isLoadingMoreConnections || !_hasMoreConnections) return;

    setState(() {
      _isLoadingMoreConnections = true;
    });

    _connectionsPage++;
    try {
      final members = await _connectionService.getMyConnections(
        page: _connectionsPage,
      );
      if (members.isEmpty) {
        _hasMoreConnections = false;
      } else {
        for (var member in members) {
          final memberId = member.id.toString().trim();
          if (memberId.isNotEmpty && member.displayName.isNotEmpty) {
            if (!_blockedUserIds.contains(memberId) &&
                !_connectionIdsSet.contains(memberId)) {
              _connectionIdsSet.add(memberId);
              final connection = ConnectionModel(
                id: memberId,
                name: member.displayName,
                avatar: member.profilePhotoUrl ?? defaultUserImage,
                company: member.companyName,
                description: member.city,
                medalRank: member.medalRank,
              );
              _connections.add(connection);
            }
          }
        }
        await _loadChatConversationStatus();

        setState(() {
          // Dynamic filtering handles the search
        });
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _isLoadingMoreConnections = false;
      });
    }
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadConnections(),
      _loadRequests(),
      _loadSentRequests(),
    ]);
  }

  Future<void> _loadConnections() async {
    setState(() {
      _isLoadingConnections = true;
      _errorMessage = null;
      _connectionsPage = 1;
      _hasMoreConnections = true;
    });

    try {
      final members = await _connectionService.getMyConnections();
      if (!mounted) return;

      _connections.clear();
      _connectionIdsSet.clear();

      if (members.isEmpty) {
        print('Info: No connections found for current user');
        setState(() {
          _isLoadingConnections = false;
        });
        return;
      }

      print('Info: Loaded ${members.length} connections');

      for (var member in members) {
        final memberId = member.id.toString().trim();
        // Validate member data before adding
        if (memberId.isNotEmpty && member.displayName.isNotEmpty) {
          if (!_blockedUserIds.contains(memberId) &&
              !_connectionIdsSet.contains(memberId)) {
            _connectionIdsSet.add(memberId);
            final connection = ConnectionModel(
              id: memberId,
              name: member.displayName,
              avatar: member.profilePhotoUrl ?? defaultUserImage,
              company: member.companyName,
              description: member.city,
              medalRank: member.medalRank,
            );
            _connections.add(connection);
          }
        } else {
          print(
            'Warning: Skipping invalid member data: id=${member.id}, displayName=${member.displayName}',
          );
        }
      }

      print('Info: Successfully processed ${_connections.length} connections');

      // Check which connections have started chat conversations
      await _loadChatConversationStatus(force: true);

      if (!mounted) return;
      setState(() {
        _isLoadingConnections = false;
        _errorMessage = null;
      });
    } catch (e) {
      print('Error loading connections: $e');
      if (mounted) {
        setState(() {
          _isLoadingConnections = false;
          _errorMessage =
              'Failed to load connections. Please check your connection and try again.';
        });
      }
    }
  }

  bool _hasLoadedChatStatus = false;

  /// Load which connections have started chat conversations (have at least one message)
  Future<void> _loadChatConversationStatus({bool force = false}) async {
    if (_hasLoadedChatStatus && !force) return;

    try {
      final chats = await _chatService.getChats();
      _connectionIdsWithStartedChat.clear();
      for (final chat in chats) {
        if (chat.lastMessage != null && chat.otherUser != null) {
          _connectionIdsWithStartedChat.add(chat.otherUser!.id);
        }
      }
      _hasLoadedChatStatus = true;
    } catch (_) {
      // Silently ignore - button will show "Message"
    }
  }

  Future<void> _loadRequests() async {
    print('Loading connection requests...');
    setState(() {
      _isLoadingRequests =
          _requests.isEmpty; // Only show loading if we have nothing cached
      _errorMessage = null;
    });

    // Try to load from cache first for instant results
    if (_requests.isEmpty) {
      await _loadCachedRequests();
    }

    try {
      print('Calling getConnectionRequests API...');
      final connectionRequests = await _connectionService
          .getConnectionRequests();
      print('API returned ${connectionRequests.length} requests');

      if (!mounted) return;

      _requests.clear();
      _requestRequesterIds.clear();

      for (var req in connectionRequests) {
        print(
          'Processing request: ${req.id}, requester: ${req.requester.displayName}',
        );
        // For received requests, requester is the person who sent the request
        // and addressee is the current user (who received it)
        final request = ConnectionRequestModel(
          id: req.id,
          name: req.requester.displayName,
          avatar: req.requester.profilePhotoUrl ?? defaultUserImage,
          message: 'Would like to connect with you!',
          timestamp: req.createdAt,
          medalRank: req.requester.medalRank,
        );
        _requests.add(request);
        _requestRequesterIds[req.id] = req.requester.id;
      }

      print(
        'Successfully loaded ${_requests.length} connection requests into UI',
      );

      setState(() {
        _isLoadingRequests = false;
        _errorMessage = null;
      });

      // Cache the loaded requests
      _cacheRequests(connectionRequests);

      // Keep bottom navigation badge synced when requests load
      context.read<HomeBloc>().add(const FetchHomeStats(silent: true));
    } catch (e, stackTrace) {
      print('Error loading connection requests: $e');
      print('Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          _isLoadingRequests = false;
          _errorMessage =
              'Failed to load connection requests. Please check your connection and try again.';
        });
        // Show error message to user
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_errorMessage!),
            backgroundColor: AppColor.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _cacheRequests(List<dynamic> connectionRequests) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<Map<String, dynamic>> jsonList = connectionRequests.map((req) {
        return {
          'id': req.id,
          'requester': {
            'id': req.requester.id,
            'display_name': req.requester.displayName,
            'profile_photo_url': req.requester.profilePhotoUrl,
            'medal_rank': req.requester.medalRank,
          },
          'created_at': req.createdAt.toIso8601String(),
        };
      }).toList();
      await prefs.setString('cached_connection_requests', jsonEncode(jsonList));
    } catch (e) {
      print('Error caching requests: $e');
    }
  }

  Future<void> _loadCachedRequests() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? cached = prefs.getString('cached_connection_requests');
      if (cached != null) {
        final List<dynamic> jsonList = jsonDecode(cached);
        if (!mounted) return;

        setState(() {
          _requests.clear();
          _requestRequesterIds.clear();
          for (var item in jsonList) {
            final request = ConnectionRequestModel(
              id: item['id'],
              name: item['requester']['display_name'],
              avatar:
                  item['requester']['profile_photo_url'] ?? defaultUserImage,
              message: 'Would like to connect with you!',
              timestamp: DateTime.parse(item['created_at']),
              medalRank: item['requester']['medal_rank'] ?? '',
            );
            _requests.add(request);
            _requestRequesterIds[item['id']] = item['requester']['id'];
          }
        });
      }
    } catch (e) {
      print('Error loading cached requests: $e');
    }
  }

  Future<void> _loadSentRequests() async {
    setState(() {
      _isLoadingSent = true;
    });

    try {
      // Try to fetch sent requests - adjust endpoint as needed
      final response = await _apiService.get(
        '/connections/sent',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = [];

        // Extract items from various response structures
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data')) {
            if (data['data'] is List) {
              items = data['data'] as List<dynamic>;
            } else if (data['data'] is Map &&
                data['data'].containsKey('items')) {
              items = data['data']['items'] as List<dynamic>;
            } else if (data['data'] is Map &&
                data['data'].containsKey('data')) {
              final nestedData = data['data']['data'];
              if (nestedData is List) {
                items = nestedData;
              }
            }
          } else if (data.containsKey('items')) {
            items = data['items'] as List<dynamic>;
          }
        } else if (data is List) {
          items = data;
        }

        _sentRequests.clear();
        _sentRequestMemberIds.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final sentRequest = _mapToSentRequestModel(item);
            if (sentRequest != null) {
              _sentRequests.add(sentRequest);
              _sentRequestMemberIds.add(sentRequest.memberId);
            }
          }
        }

        print('Loaded ${_sentRequests.length} sent requests');
      }
      setState(() {
        _isLoadingSent = false;
      });
    } catch (e) {
      // If endpoint doesn't exist, sent requests will remain empty
      if (mounted) {
        setState(() {
          _isLoadingSent = false;
        });
      }
    }
  }

  List<dynamic> _extractItems(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return dataMap['items'] as List<dynamic>;
        }
      } else if (data.containsKey('items') && data['items'] is List) {
        return data['items'] as List<dynamic>;
      }
    }
    return [];
  }

  ConnectionModel? _mapToConnectionModel(Map<String, dynamic> item) {
    try {
      final id = item['id']?.toString() ?? '';
      String displayName =
          item['display_name']?.toString() ??
          '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'.trim();
      if (displayName.isEmpty) {
        displayName = 'Unknown User';
      }
      final profilePhotoUrl = item['profile_photo_url']?.toString();
      final avatar =
          (profilePhotoUrl != null &&
              profilePhotoUrl.isNotEmpty &&
              profilePhotoUrl.startsWith('http'))
          ? profilePhotoUrl
          : defaultUserImage;

      return ConnectionModel(
        id: id,
        name: displayName,
        avatar: avatar,
        description: item['city']?.toString(),
      );
    } catch (e) {
      return null;
    }
  }

  ConnectionRequestModel? _mapToConnectionRequestModel(
    Map<String, dynamic> item,
  ) {
    try {
      final id = item['id']?.toString() ?? '';
      final user = item['user'] ?? item['from_user'] ?? item;
      String displayName =
          user['display_name']?.toString() ??
          '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
      if (displayName.isEmpty) {
        displayName = 'Unknown User';
      }
      final profilePhotoUrl = user['profile_photo_url']?.toString();
      final avatar =
          (profilePhotoUrl != null &&
              profilePhotoUrl.isNotEmpty &&
              profilePhotoUrl.startsWith('http'))
          ? profilePhotoUrl
          : defaultUserImage;
      final message =
          item['message']?.toString() ?? 'Would like to connect with you!';
      final timestamp = item['created_at'] != null
          ? DateTime.tryParse(item['created_at'].toString()) ?? DateTime.now()
          : DateTime.now();

      return ConnectionRequestModel(
        id: id,
        name: displayName,
        avatar: avatar,
        message: message,
        timestamp: timestamp,
        medalRank: item['requester'] != null
            ? (item['requester']['medal_rank']?.toString() ??
                  item['requester']['rank']?.toString() ??
                  item['requester']['medalRank']?.toString())
            : (item['medal_rank']?.toString() ??
                  item['rank']?.toString() ??
                  item['medalRank']?.toString()),
      );
    } catch (e) {
      return null;
    }
  }

  SentRequestModel? _mapToSentRequestModel(Map<String, dynamic> item) {
    try {
      final id = item['id']?.toString() ?? '';

      // Handle different response structures
      Map<String, dynamic>? userData;
      if (item.containsKey('addressee')) {
        // New API structure: addressee is the person who received the request
        userData = item['addressee'] as Map<String, dynamic>?;
      } else if (item.containsKey('to_user')) {
        userData = item['to_user'] as Map<String, dynamic>?;
      } else if (item.containsKey('user')) {
        userData = item['user'] as Map<String, dynamic>?;
      } else {
        userData = item;
      }

      if (userData == null) {
        print('Warning: Could not find user data in sent request item');
        return null;
      }

      String displayName =
          userData['display_name']?.toString() ??
          '${userData['first_name'] ?? ''} ${userData['last_name'] ?? ''}'
              .trim();
      if (displayName.isEmpty) {
        displayName = 'Unknown User';
      }
      final profilePhotoUrl = userData['profile_photo_url']?.toString();
      final avatar =
          (profilePhotoUrl != null &&
              profilePhotoUrl.isNotEmpty &&
              profilePhotoUrl.startsWith('http'))
          ? profilePhotoUrl
          : defaultUserImage;

      // Determine status based on is_approved
      String status = 'Pending';
      if (item['is_approved'] == true) {
        status = 'Accepted';
      } else if (item['is_approved'] == false && item['approved_at'] != null) {
        status = 'Declined';
      }

      // Handle both 'created_at' and 'requested_at' fields
      final timestamp = item['requested_at'] != null
          ? DateTime.tryParse(item['requested_at'].toString()) ?? DateTime.now()
          : item['created_at'] != null
          ? DateTime.tryParse(item['created_at'].toString()) ?? DateTime.now()
          : DateTime.now();

      // Get member ID from addressee (the person who received the request)
      final memberId = userData['id']?.toString() ?? '';

      // Get company name from addressee
      final companyName = userData['company_name']?.toString();

      return SentRequestModel(
        id: id,
        name: displayName,
        avatar: avatar,
        status: status,
        timestamp: timestamp,
        memberId: memberId,
        companyName: companyName,
        medalRank:
            userData['medal_rank']?.toString() ??
            userData['rank']?.toString() ??
            userData['medalRank']?.toString(),
      );
    } catch (e) {
      print('Error mapping sent request: $e');
      return null;
    }
  }

  RecommendationModel? _mapToRecommendationModel(Map<String, dynamic> item) {
    try {
      final id = item['id']?.toString() ?? '';
      String displayName =
          item['display_name']?.toString() ??
          '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'.trim();
      if (displayName.isEmpty) {
        displayName = 'Unknown User';
      }
      final profilePhotoUrl = item['profile_photo_url']?.toString();
      final avatar =
          (profilePhotoUrl != null &&
              profilePhotoUrl.isNotEmpty &&
              profilePhotoUrl.startsWith('http'))
          ? profilePhotoUrl
          : defaultUserImage;
      final reason =
          item['reason']?.toString() ??
          item['recommendation_reason']?.toString() ??
          'You may know this person';

      return RecommendationModel(
        id: id,
        name: displayName,
        avatar: avatar,
        reason: reason,
        mutualConnection: item['mutual_connection']?.toString(),
        company: item['company']?.toString() ?? item['city']?.toString(),
        event: item['event']?.toString(),
        medalRank:
            item['medal_rank']?.toString() ??
            item['rank']?.toString() ??
            item['medalRank']?.toString(),
      );
    } catch (e) {
      return null;
    }
  }

  void _onTabTapped(int index) {
    if (index == 2) {
      showActivitiesBottomSheet(context);
      return;
    }

    setState(() {
      _currentIndex = index;
    });

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => MainLayoutScreen(initialIndex: index),
      ),
      (route) => false,
    );
  }

  Future<bool> _onWillPop() async {
    // From the "My Connections" tab, always go back to the Home screen
    // instead of closing the app directly.
    if (context.mounted && !widget.isNestedTab) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const MainLayoutScreen(initialIndex: 0),
        ),
        (route) => false,
      );
    }

    // We handled the navigation ourselves (or handled by MainLayoutScreen), so do NOT pop this route natively if it's nested
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          // Delegate back-button handling to _onWillPop,
          // which will take the user to the Home screen.
          await _onWillPop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          title: _isSearching
              ? Container(
                  height: 42,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _universalSearchController,
                    autofocus: true,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColor.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search connections...',
                      hintStyle: AppTypography.bodyMedium.copyWith(
                        color: AppColor.textTertiary,
                      ),
                      prefixIcon: const Icon(
                        Iconsax.search_normal_1,
                        color: AppColor.textTertiary,
                        size: 18,
                      ),
                      suffixIcon: _universalSearchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Iconsax.close_circle,
                                color: AppColor.textTertiary,
                                size: 16,
                              ),
                              onPressed: () {
                                _universalSearchController.clear();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                )
              : Text(
                  widget.showOnlyConnections ? 'My Peers' : 'My Connections',
                  style: AppTypography.h3.copyWith(
                    color: AppColor.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
          canShowBack: false,
          actions: [
            IconButton(
              onPressed: () {
                setState(() {
                  _isSearching = !_isSearching;
                  if (!_isSearching) {
                    _universalSearchController.clear();
                  }
                });
              },
              icon: Icon(
                _isSearching ? Iconsax.close_circle : Iconsax.search_normal_1,
                color: _isSearching ? AppColor.error : AppColor.textPrimary,
                size: 24,
              ),
            ),
            const SizedBox(width: 8),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(70),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(color: Colors.white),
              child: Container(
                height: 54,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(27),
                ),
                child: AnimatedBuilder(
                  animation: _tabController.animation!,
                  builder: (context, child) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSegmentedTab(
                          0,
                          'Discover',
                          count: _requests.length,
                        ),
                        _buildSegmentedTab(1, 'Connections'),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [_buildDiscoverTab(), _buildConnectionsTab()],
        ),
        // bottomNavigationBar: widget.isNestedTab
        //     ? null
        //     : BottomNavBar(currentIndex: _currentIndex, onTap: _onTabTapped),
      ),
    );
  }

  Widget _buildSegmentedTab(int index, String label, {int? count}) {
    // Use animation value to determine selection for real-time fluidity during swipes
    final isSelected = _tabController.animation!.value.round() == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          _tabController.animateTo(index);
          setState(() {});
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: isSelected ? AppColor.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColor.primary.withOpacity(0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: AppTypography.label.copyWith(
                  color: isSelected ? Colors.white : const Color(0xFF64748B),
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              if (count != null && count > 0) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withOpacity(0.2)
                        : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF475569),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionsTab() {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

    if (_isLoadingConnections) {
      return _buildConnectionsShimmer(scaleFor);
    }

    if (_errorMessage != null && _connections.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 150,
              height: 150,
              child: Lottie.network(
                'https://lottie.host/embed/error.json',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red.shade300,
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadConnections,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final query = _universalSearchController.text.trim().toLowerCase();
    final filteredConnections = query.isEmpty
        ? _connections
        : _connections.where((connection) {
            final name = connection.name.toLowerCase();
            final company = (connection.company ?? '').toLowerCase();
            final description = (connection.description ?? '').toLowerCase();

            return name.contains(query) ||
                company.contains(query) ||
                description.contains(query);
          }).toList();

    if (filteredConnections.isEmpty && query.isNotEmpty) {
      return RefreshIndicator(
        onRefresh: _loadConnections,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text('No results found', style: AppTypography.h3),
                  const SizedBox(height: 8),
                  Text(
                    'Try different search terms',
                    style: AppTypography.bodySmall.copyWith(
                      color: Colors.grey.shade600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        // Connections list
        Expanded(
          child: _connections.isEmpty
              ? RefreshIndicator(
                  onRefresh: _loadConnections,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: _buildEmptyState(
                        lottieUrl:
                            'https://lottie.host/embed/8c8b5c5e-3f4a-4e5f-9b2d-1a3c4d5e6f7a.json',
                        title: 'No Connections Yet',
                        message: 'Start connecting with people in your network',
                        animationType: 'people',
                      ),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadConnections,
                  child: ListView.builder(
                    controller: _connectionsScrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 12, bottom: 12),
                    itemCount:
                        filteredConnections.length +
                        (_isLoadingMoreConnections ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == filteredConnections.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.0),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final connection = filteredConnections[index];
                      final isLastItem =
                          index == filteredConnections.length - 1;
                      return _buildConnectionItem(
                        connection,
                        index,
                        isLastItem,
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildConnectionItem(
    ConnectionModel connection,
    int index,
    bool isLastItem,
  ) {
    final isNetworkImage =
        connection.avatar.startsWith('http://') ||
        connection.avatar.startsWith('https://');

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MemberProfileScreen(
                      memberId: connection.id,
                      onConnectionStatusChanged: () {
                        // Refresh sent requests and discover tab when connection status changes
                        _loadSentRequests();
                        _loadAllMembersForSearch();
                      },
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Avatar with attractive border - long press to open full screen, tap to open profile
                    GestureDetector(
                      onLongPress: () {
                        // Open full screen image viewer on long press
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FullScreenImageViewer(
                              imageUrl: connection.avatar,
                              heroTag: 'profile_${connection.id}',
                              isNetworkImage: isNetworkImage,
                            ),
                          ),
                        );
                      },
                      // Allow tap to propagate to parent InkWell to open profile
                      child: Hero(
                        tag: 'profile_${connection.id}',
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                AppColor.primary.withOpacity(0.3),
                                AppColor.primaryLight.withOpacity(0.2),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColor.primary.withOpacity(0.15),
                                blurRadius: 8,
                                spreadRadius: 0,
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(2),
                          child: AnimatedRankAvatar(
                            avatarUrl: connection.avatar,
                            userName: connection.name,
                            medalRank: connection.medalRank,
                            size:
                                AppAvatarSizes.getDiameter(
                                  AppAvatarSizes.large,
                                ) +
                                4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Name & info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  connection.name.toUpperCase(),
                                  style: AppTypography.titleSmall.bold
                                      .withColor(AppColor.textHeading)
                                      .copyWith(
                                        letterSpacing: 0.5,
                                        fontSize: 15,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              RankBadgeWidget(
                                rank: connection.medalRank,
                                size: 32,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (connection.company != null &&
                              connection.company!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.business_center_outlined,
                                  size: 13,
                                  color: AppColor.textSecondary.withOpacity(
                                    0.6,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    connection.company!,
                                    style: AppTypography.bodySmall.medium
                                        .withColor(AppColor.textSecondary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (connection.position != null &&
                              connection.position!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.category_outlined,
                                  size: 13,
                                  color: AppColor.textSecondary.withOpacity(
                                    0.6,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    connection.position!,
                                    style: AppTypography.bodySmall.withColor(
                                      AppColor.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ] else if (connection.description != null &&
                              connection.description!.isNotEmpty)
                            Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 13,
                                  color: AppColor.textTertiary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    connection.description!,
                                    style: AppTypography.labelMedium.withColor(
                                      AppColor.textTertiary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            )
                          else if (connection.mutualConnections != null)
                            Row(
                              children: [
                                Icon(
                                  Icons.people_rounded,
                                  size: 14,
                                  color: AppColor.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${connection.mutualConnections} mutual connections',
                                  style: AppTypography.labelMedium.medium
                                      .withColor(AppColor.primary),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Message button aligned to the right
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColor.primary, AppColor.primaryLight],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: AppColor.primary.withOpacity(0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () async {
                            try {
                              // Create or get chat with this connection's user
                              final Chat chat = await _chatService
                                  .createOrGetChatWithUser(connection.id);

                              if (!mounted) return;

                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => ChatScreen(chat: chat),
                                ),
                              );
                              // Refresh chat status when returning (conversation may have started)
                              if (mounted) {
                                await _loadChatConversationStatus();
                                if (mounted) setState(() {});
                              }
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text(
                                    'Unable to open chat. Please try again.',
                                  ),
                                  backgroundColor:
                                      AppColor.buttonbackgroundcolor,
                                ),
                              );
                            }
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.message_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _connectionIdsWithStartedChat.contains(
                                        connection.id,
                                      )
                                      ? 'Continue'
                                      : 'Message',
                                  style: AppTypography.caption.semiBold
                                      .withColor(Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Separate line between items
        if (!isLastItem)
          Divider(height: 1, thickness: 1, color: AppColor.borderLight),
      ],
    );
  }

  Future<void> _handleRemoveConnection(ConnectionModel connection) async {
    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColor.errorLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_remove_outlined,
                  color: AppColor.error,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              // Title
              Text(
                'Remove Connection',
                style: AppTypography.h3.copyWith(color: AppColor.textHeading),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              // Content
              Text(
                'Are you sure you want to remove ${connection.name} from your connections?',
                style: AppTypography.body.withColor(AppColor.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: AppColor.borderMedium,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.error,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Remove',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirm != true) return;

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColor.buttonbackgroundcolor,
                ),
                strokeWidth: 3,
              ),
              const SizedBox(height: 16),
              Text(
                'Processing...',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      // Delete the connection
      await _connectionService.deleteConnection(connection.id);

      if (!mounted) return;

      // Remove from connections list
      setState(() {
        _connections.removeWhere((c) => c.id == connection.id);
      });

      // Close loading dialog
      Navigator.of(context).pop();

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection with ${connection.name} has been removed'),
          backgroundColor: AppColor.success,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context).pop();

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to remove connection: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: AppColor.error,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildRequestsTab() {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

    if (_isLoadingRequests) {
      return _buildRequestsShimmer(scaleFor);
    }

    if (_errorMessage != null && _requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 150,
              height: 150,
              child: Lottie.network(
                'https://lottie.host/embed/error.json',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red.shade300,
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadRequests,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final query = _universalSearchController.text.trim().toLowerCase();
    final filteredRequests = query.isEmpty
        ? _requests
        : _requests.where((r) => r.name.toLowerCase().contains(query)).toList();

    if (filteredRequests.isEmpty && query.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('No results found', style: AppTypography.h3),
            const SizedBox(height: 8),
            Text(
              'Try different search terms',
              style: AppTypography.bodySmall.copyWith(
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return _requests.isEmpty
        ? RefreshIndicator(
            onRefresh: _loadRequests,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: _buildEmptyState(
                  lottieUrl:
                      'https://lottie.host/embed/9d8c7b6a-4e5f-6a7b-8c9d-0e1f2a3b4c5d.json',
                  title: 'No requests',
                  message: 'You don\'t have any pending connection requests',
                  animationType: 'inbox',
                ),
              ),
            ),
          )
        : RefreshIndicator(
            onRefresh: _loadRequests,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: filteredRequests.length,
              itemBuilder: (context, index) {
                final request = filteredRequests[index];
                final isLastItem = index == filteredRequests.length - 1;
                return _buildRequestCard(request, index, isLastItem);
              },
            ),
          );
  }

  Widget _buildRequestCard(
    ConnectionRequestModel request,
    int index,
    bool isLastItem,
  ) {
    final isNetworkImage =
        request.avatar.startsWith('http://') ||
        request.avatar.startsWith('https://');

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Avatar
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.primary.withOpacity(0.15),
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColor.primary.withOpacity(0.1),
                          blurRadius: 8,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: AnimatedRankAvatar(
                      avatarUrl: request.avatar,
                      userName: request.name,
                      size: 55,
                      showRank: false,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name + time
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                request.name,
                                style: AppTypography.listTitle.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColor.textHeading,
                                  fontSize: 15,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            RankBadgeWidget(rank: request.medalRank),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Iconsax.clock,
                              size: 12,
                              color: AppColor.textTertiary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _getTimeAgo(request.timestamp),
                              style: AppTypography.caption.withColor(
                                AppColor.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Actions
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Decline Button
                      IconButton(
                        onPressed: () async {
                          final requesterId = _requestRequesterIds[request.id];
                          if (requesterId != null) {
                            try {
                              await _connectionService.deleteConnection(
                                requesterId,
                              );
                              if (mounted) {
                                setState(() {
                                  _requests.remove(request);
                                  _requestRequesterIds.remove(request.id);
                                });
                                context.read<HomeBloc>().add(
                                  const FetchHomeStats(silent: true),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Request declined'),
                                    backgroundColor: AppColor.warning,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      e.toString().replaceAll(
                                        'Exception: ',
                                        '',
                                      ),
                                    ),
                                    backgroundColor: AppColor.error,
                                  ),
                                );
                              }
                            }
                          }
                        },
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            // color: AppColor.error.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Iconsax.close_circle,
                            color: AppColor.error,
                            size: 32,
                          ),
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      // const SizedBox(width: 8),
                      // Accept Button
                      IconButton(
                        onPressed: () async {
                          await AccessControlService.refreshFromServerIfPossible();
                          if (AccessControlService.isFreePeer) {
                            showSubscriptionBottomSheet(context);
                            return;
                          }
                          final requesterId = _requestRequesterIds[request.id];
                          if (requesterId != null) {
                            try {
                              await _connectionService.acceptConnectionRequest(
                                requesterId,
                              );
                              if (mounted) {
                                CoinNotificationDialog.playSoundOnly();
                                setState(() {
                                  _requests.remove(request);
                                  _requestRequesterIds.remove(request.id);
                                });
                                context.read<HomeBloc>().add(
                                  const FetchHomeStats(silent: true),
                                );
                                _loadConnections();
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      e.toString().replaceAll(
                                        'Exception: ',
                                        '',
                                      ),
                                    ),
                                    backgroundColor: AppColor.error,
                                  ),
                                );
                              }
                            }
                          }
                        },
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            // color: AppColor.success.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Iconsax.tick_circle,
                            color: AppColor.buttonbackgroundcolor,
                            size: 32,
                          ),
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        if (!isLastItem)
          Divider(height: 1, thickness: 1, color: AppColor.borderLight),
      ],
    );
  }

  Future<void> _handleCancelSentRequest(SentRequestModel request) async {
    // Only allow cancelling pending requests; ignore others defensively.
    if (request.status != 'Pending') {
      return;
    }

    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColor.primaryUltraLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cancel_outlined,
                  color: AppColor.buttonbackgroundcolor,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              // Title
              Text(
                'Cancel Request',
                style: AppTypography.h3.copyWith(color: AppColor.textHeading),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              // Content
              Text(
                'Are you sure you want to cancel the connection request to ${request.name}?',
                style: AppTypography.body.withColor(AppColor.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: AppColor.borderMedium,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'No',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.buttonbackgroundcolor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Yes, Cancel',
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirm != true) return;

    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.3),
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColor.buttonbackgroundcolor,
                ),
                strokeWidth: 3,
              ),
              const SizedBox(height: 16),
              Text(
                'Processing...',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      // Cancel the connection request using the same member-based endpoint as send
      await _connectionService.cancelConnectionRequestByMemberId(
        request.memberId,
      );

      // After a successful cancel, refresh all related tabs so
      // Discover, Sent, Requests, and Connections are in sync.
      await _loadData();

      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context).pop();

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to cancel request: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: AppColor.error,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  String _getTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }

  Widget _buildSentTab() {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

    if (_isLoadingSent) {
      return _buildSentShimmer(scaleFor);
    }

    if (_errorMessage != null && _sentRequests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 150,
              height: 150,
              child: Lottie.network(
                'https://lottie.host/embed/error.json',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red.shade300,
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadSentRequests,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final query = _universalSearchController.text.trim().toLowerCase();
    final filteredSent = query.isEmpty
        ? _sentRequests
        : _sentRequests
              .where((r) => r.name.toLowerCase().contains(query))
              .toList();

    if (filteredSent.isEmpty && query.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('No results found', style: AppTypography.h3),
            const SizedBox(height: 8),
            Text(
              'Try different search terms',
              style: AppTypography.bodySmall.copyWith(
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return _sentRequests.isEmpty
        ? RefreshIndicator(
            onRefresh: _loadSentRequests,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: _buildEmptyState(
                  lottieUrl:
                      'https://lottie.host/embed/7c6b5a4d-3e4f-5a6b-7c8d-9e0f1a2b3c4d.json',
                  title: 'No sent requests',
                  message: 'You haven\'t sent any connection requests yet',
                  animationType: 'send',
                ),
              ),
            ),
          )
        : RefreshIndicator(
            onRefresh: _loadSentRequests,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: filteredSent.length,
              itemBuilder: (context, index) {
                final request = filteredSent[index];
                final isLastItem = index == filteredSent.length - 1;
                return _buildSentRequestItem(request, index, isLastItem);
              },
            ),
          );
  }

  Widget _buildSentRequestItem(
    SentRequestModel request,
    int index,
    bool isLastItem,
  ) {
    final isNetworkImage =
        request.avatar.startsWith('http://') ||
        request.avatar.startsWith('https://');

    final statusColor = request.status == 'Pending'
        ? AppColor.warning
        : request.status == 'Accepted'
        ? AppColor.success
        : AppColor.error;

    return Column(
      children: [
        Container(
          color: Colors.white,
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: statusColor.withOpacity(0.2),
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withOpacity(0.1),
                          blurRadius: 8,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: AnimatedRankAvatar(
                      avatarUrl: request.avatar,
                      userName: request.name,
                      size: AppAvatarSizes.getDiameter(AppAvatarSizes.large),
                      showRank: false,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                request.name,
                                style: AppTypography.listTitle.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColor.textHeading,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            RankBadgeWidget(rank: request.medalRank),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Company name
                        if (request.companyName != null &&
                            request.companyName!.isNotEmpty)
                          Row(
                            children: [
                              Icon(
                                Icons.business_center_outlined,
                                size: 14,
                                color: AppColor.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  request.companyName!,
                                  style: AppTypography.listSubtitle.copyWith(
                                    color: AppColor.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 8),
                        // Status badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: statusColor.withOpacity(0.2),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                request.status == 'Pending'
                                    ? Icons.access_time
                                    : request.status == 'Accepted'
                                    ? Icons.check_circle
                                    : Icons.cancel,
                                size: 14,
                                color: statusColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                request.status,
                                style: AppTypography.caption.semiBold.withColor(
                                  statusColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Cancel button - only show for pending requests
                  if (request.status == 'Pending')
                    Container(
                      decoration: BoxDecoration(
                        color: AppColor.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColor.error.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _handleCancelSentRequest(request),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Text(
                              'Cancel',
                              style: AppTypography.buttonSmall.copyWith(
                                color: AppColor.error,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // View Profile button for accepted/declined requests
                  if (request.status != 'Pending')
                    Container(
                      decoration: BoxDecoration(
                        color: AppColor.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColor.primary.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MemberProfileScreen(
                                  memberId: request.memberId,
                                  onConnectionStatusChanged: () {
                                    // Refresh sent requests and discover tab
                                    _loadSentRequests();
                                    _loadAllMembersForSearch();
                                  },
                                ),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Text(
                              'View',
                              style: AppTypography.buttonSmall.copyWith(
                                color: AppColor.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (!isLastItem)
          Divider(height: 1, thickness: 1, color: AppColor.borderLight),
      ],
    );
  }

  Widget _buildDiscoverTab() {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

    if (_showingRequestsPage) {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios, size: 20),
                  onPressed: () {
                    setState(() {
                      _showingRequestsPage = false;
                    });
                  },
                ),
                Text(
                  'Connection Requests',
                  style: AppTypography.title.bold.withColor(
                    AppColor.textHeading,
                  ),
                ),
                const Spacer(),
                if (_requests.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      // color: AppColor.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_requests.length}',
                      style: AppTypography.caption.bold.withColor(
                        AppColor.error,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          Expanded(child: _buildRequestsTab()),
        ],
      );
    }

    // Load members when tab is opened
    if (!_isLoadingSearch) {
      if (_allMembers.isEmpty) {
        _loadAllMembersForSearch();
      } else {
        // Ensure current user is NOT in the list
        _ensureCurrentUserNotInList();
      }
    }

    final query = _universalSearchController.text.trim().toLowerCase();
    final filteredMembers = query.isEmpty
        ? _allMembers
        : _allMembers.where((MemberListItem member) {
            // Double check: exclude current user
            if (_currentUserId != null && member.id == _currentUserId) {
              return false;
            }

            final displayName = member.displayName.toLowerCase();
            final companyName = member.companyName?.toLowerCase() ?? '';
            final city = member.city?.toLowerCase() ?? '';

            return displayName.contains(query) ||
                companyName.contains(query) ||
                city.contains(query);
          }).toList();

    return Column(
      children: [
        // Requests Entry Section - only show if there are requests and not searching
        if (_requests.isNotEmpty && query.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: InkWell(
              onTap: () {
                setState(() {
                  _showingRequestsPage = true;
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColor.primary.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColor.primary.withOpacity(0.1),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColor.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Iconsax.user_add,
                        color: AppColor.primary,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Connection Requests',
                        style: AppTypography.label.withColor(
                          AppColor.textHeading,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.error,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${_requests.length}',
                        style: AppTypography.caption.bold.withColor(
                          Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 12,
                      color: AppColor.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Search results or all members list
        Expanded(
          child: _isLoadingSearch
              ? _buildSearchShimmer(scaleFor)
              : Builder(
                  builder: (context) {
                    final isEmpty = filteredMembers.isEmpty;

                    if (isEmpty) {
                      if (query.isNotEmpty) {
                        // No search results
                        return RefreshIndicator(
                          onRefresh: _loadAllMembersForSearch,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: MediaQuery.of(context).size.height * 0.6,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.search_off,
                                      size: 80,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No results found',
                                      style: AppTypography.h3,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Try different search terms',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: Colors.grey.shade600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      } else {
                        // No members loaded
                        return RefreshIndicator(
                          onRefresh: _loadAllMembersForSearch,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: MediaQuery.of(context).size.height * 0.5,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.explore,
                                      size: 80,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No members found',
                                      style: AppTypography.h3,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Pull down to refresh',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: Colors.grey.shade600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      onPressed: _loadAllMembersForSearch,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            AppColor.buttonbackgroundcolor,
                                      ),
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                    }

                    // Show members list
                    return RefreshIndicator(
                      onRefresh: _loadAllMembersForSearch,
                      child: ListView.builder(
                        controller: _discoverScrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 12, bottom: 12),
                        itemCount:
                            filteredMembers.length +
                            (_isLoadingMoreDiscover ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == filteredMembers.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16.0),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final member = filteredMembers[index];
                          final isLastItem =
                              index == filteredMembers.length - 1;
                          return _buildSearchMemberCard(member, isLastItem);
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSearchShimmer(double Function(double) scaleFor) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Container(
          margin: EdgeInsets.only(bottom: scaleFor(12)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaleFor(20)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(scaleFor(16)),
            child: Row(
              children: [
                ShimmerContainer(
                  width: scaleFor(60),
                  height: scaleFor(60),
                  borderRadius: scaleFor(30),
                ),
                SizedBox(width: scaleFor(16)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerContainer(
                        width: double.infinity,
                        height: scaleFor(18),
                        borderRadius: scaleFor(9),
                      ),
                      SizedBox(height: scaleFor(8)),
                      ShimmerContainer(
                        width: scaleFor(200),
                        height: scaleFor(13),
                        borderRadius: scaleFor(6.5),
                      ),
                      SizedBox(height: scaleFor(4)),
                      ShimmerContainer(
                        width: scaleFor(150),
                        height: scaleFor(13),
                        borderRadius: scaleFor(6.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchMemberCard(MemberListItem member, bool isLastItem) {
    final isNetworkImage =
        member.profilePhotoUrl != null &&
        (member.profilePhotoUrl!.startsWith('http://') ||
            member.profilePhotoUrl!.startsWith('https://'));

    // Check if request is already sent to this member using optimized Set lookup
    final hasSentRequest = _sentRequestMemberIds.contains(member.id);

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MemberProfileScreen(
                      memberId: member.id,
                      onConnectionStatusChanged: () {
                        // Refresh sent requests and discover tab when connection status changes
                        _loadSentRequests();
                        _loadAllMembersForSearch();
                      },
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Profile Picture with attractive border
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppColor.primary.withOpacity(0.3),
                            AppColor.primaryLight.withOpacity(0.2),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColor.primary.withOpacity(0.15),
                            blurRadius: 8,
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(2),
                      child: CircleAvatar(
                        radius: AppAvatarSizes.large,
                        backgroundColor: Colors.white,
                        child: AnimatedRankAvatar(
                          avatarUrl: member.profilePhotoUrl ?? defaultUserImage,
                          userName: member.displayName,
                          size: AppAvatarSizes.getDiameter(
                            AppAvatarSizes.large - 2,
                          ),
                          showRank: false,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Name and Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  member.displayName.toUpperCase(),
                                  style: AppTypography.titleSmall.bold
                                      .withColor(AppColor.textHeading)
                                      .copyWith(
                                        letterSpacing: 0.5,
                                        fontSize: 15,
                                      ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              RankBadgeWidget(rank: member.medalRank),
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (member.companyName != null &&
                              member.companyName!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.business_center_outlined,
                                  size: 13,
                                  color: AppColor.textSecondary.withOpacity(
                                    0.6,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    member.companyName!,
                                    style: AppTypography.bodySmall.medium
                                        .withColor(AppColor.textSecondary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (member.city != null &&
                              member.city!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 13,
                                  color: AppColor.textSecondary.withOpacity(
                                    0.6,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    member.city!,
                                    style: AppTypography.bodySmall.withColor(
                                      AppColor.textSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Right side: Connect / Pending button
                    if (!hasSentRequest)
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColor.primary, AppColor.primaryLight],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: AppColor.primary.withOpacity(0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                              spreadRadius: 0,
                            ),
                          ],
                        ),
                        child: SizedBox(
                          width: 88,
                          height: 32,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => MemberProfileScreen(
                                      memberId: member.id,
                                      onConnectionStatusChanged: () {
                                        _loadSentRequests();
                                        _loadAllMembersForSearch();
                                      },
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.person_add_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Connect',
                                    style: AppTypography.caption.semiBold
                                        .withColor(Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 88,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColor.primaryUltraLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColor.primary.withOpacity(0.25),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 14,
                              color: AppColor.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Sent',
                              style: AppTypography.caption.semiBold.withColor(
                                AppColor.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Separate line between items
        if (!isLastItem)
          Divider(height: 1, thickness: 1, color: AppColor.borderLight),
      ],
    );
  }

  Widget _buildRecommendationCard(
    RecommendationModel recommendation,
    int index,
  ) {
    final isNetworkImage =
        recommendation.avatar.startsWith('http://') ||
        recommendation.avatar.startsWith('https://');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MemberProfileScreen(
                  memberId: recommendation.id,
                  onConnectionStatusChanged: () {
                    // Refresh sent requests and discover tab when connection status changes
                    _loadSentRequests();
                    _loadAllMembersForSearch();
                  },
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Profile Picture
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColor.buttonbackgroundcolor.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: AnimatedRankAvatar(
                    avatarUrl: recommendation.avatar,
                    userName: recommendation.name,
                    size: AppAvatarSizes.getDiameter(AppAvatarSizes.large),
                  ),
                ),
                const SizedBox(width: 16),
                // Name and Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recommendation.name.toUpperCase(),
                        style: AppTypography.listTitle.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          fontSize: 14,
                          color: AppColor.textHeading,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (recommendation.company != null &&
                          recommendation.company!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.business_center_outlined,
                              size: 12,
                              color: AppColor.textSecondary.withOpacity(0.6),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                recommendation.company!,
                                style: AppTypography.bodySmall.medium.withColor(
                                  AppColor.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (recommendation.mutualConnection != null &&
                          recommendation.mutualConnection!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.people_outline_rounded,
                              size: 12,
                              color: AppColor.textSecondary.withOpacity(0.6),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                recommendation.mutualConnection!,
                                style: AppTypography.bodySmall.withColor(
                                  AppColor.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required String lottieUrl,
    required String title,
    required String message,
    required String animationType,
  }) {
    // Use appropriate Lottie animation based on type
    String animationAsset = '';
    try {
      // Try to use local Lottie files if available, otherwise use network
      switch (animationType) {
        case 'people':
          animationAsset = 'assets/animations/empty_people.json';
          break;
        case 'inbox':
          animationAsset = 'assets/animations/empty_inbox.json';
          break;
        case 'send':
          animationAsset = 'assets/animations/empty_send.json';
          break;
        case 'explore':
          animationAsset = 'assets/animations/empty_explore.json';
          break;
        default:
          animationAsset = 'assets/animations/empty_general.json';
      }
    } catch (e) {
      animationAsset = '';
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Try local asset first, then network
          SizedBox(
            width: 200,
            height: 200,
            child: animationAsset.isNotEmpty
                ? Lottie.asset(
                    animationAsset,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildFallbackAnimation(animationType);
                    },
                  )
                : Lottie.network(
                    lottieUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildFallbackAnimation(animationType);
                    },
                    frameRate: FrameRate(60),
                  ),
          ),
          const SizedBox(height: 24),
          Text(title, style: AppTypography.h3),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackAnimation(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'people':
        icon = Icons.people_outline;
        color = AppColor.buttonbackgroundcolor;
        break;
      case 'inbox':
        icon = Icons.inbox_outlined;
        color = Colors.orange;
        break;
      case 'send':
        icon = Icons.send_outlined;
        color = Colors.blue;
        break;
      case 'explore':
        icon = Icons.explore_outlined;
        color = Colors.purple;
        break;
      default:
        icon = Icons.info_outline;
        color = Colors.grey;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.5 + (value * 0.5),
          child: Opacity(
            opacity: value,
            child: Icon(icon, size: 120, color: color.withOpacity(0.3)),
          ),
        );
      },
    );
  }

  // Shimmer builders
  Widget _buildConnectionsShimmer(double Function(double) scaleFor) {
    return Column(
      children: [
        // Search bar shimmer
        Container(
          margin: EdgeInsets.all(scaleFor(16)),
          child: ShimmerContainer(
            width: double.infinity,
            height: scaleFor(48),
            borderRadius: scaleFor(16),
          ),
        ),
        // Connections list shimmer
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
            itemCount: 6,
            itemBuilder: (context, index) {
              return _buildConnectionItemShimmer(scaleFor);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildConnectionItemShimmer(double Function(double) scaleFor) {
    return Container(
      margin: EdgeInsets.only(bottom: scaleFor(12)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaleFor(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(scaleFor(16)),
        child: Row(
          children: [
            // Avatar shimmer
            ShimmerContainer(
              width: scaleFor(60),
              height: scaleFor(60),
              borderRadius: scaleFor(30),
            ),
            SizedBox(width: scaleFor(16)),
            // Name and info shimmer
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerContainer(
                    width: double.infinity,
                    height: scaleFor(18),
                    borderRadius: scaleFor(9),
                  ),
                  SizedBox(height: scaleFor(8)),
                  ShimmerContainer(
                    width: scaleFor(200),
                    height: scaleFor(13),
                    borderRadius: scaleFor(6.5),
                  ),
                ],
              ),
            ),
            SizedBox(width: scaleFor(8)),
            // Message button shimmer
            ShimmerContainer(
              width: scaleFor(44),
              height: scaleFor(44),
              borderRadius: scaleFor(12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsShimmer(double Function(double) scaleFor) {
    return ListView.builder(
      padding: EdgeInsets.all(scaleFor(16)),
      itemCount: 3,
      itemBuilder: (context, index) {
        return _buildRequestCardShimmer(scaleFor);
      },
    );
  }

  Widget _buildRequestCardShimmer(double Function(double) scaleFor) {
    return Container(
      margin: EdgeInsets.only(bottom: scaleFor(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaleFor(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(scaleFor(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ShimmerContainer(
                  width: scaleFor(56),
                  height: scaleFor(56),
                  borderRadius: scaleFor(28),
                ),
                SizedBox(width: scaleFor(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerContainer(
                        width: scaleFor(150),
                        height: scaleFor(18),
                        borderRadius: scaleFor(9),
                      ),
                      SizedBox(height: scaleFor(8)),
                      ShimmerContainer(
                        width: scaleFor(100),
                        height: scaleFor(12),
                        borderRadius: scaleFor(6),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: scaleFor(16)),
            // Message box shimmer
            ShimmerContainer(
              width: double.infinity,
              height: scaleFor(60),
              borderRadius: scaleFor(12),
            ),
            SizedBox(height: scaleFor(20)),
            // Buttons shimmer
            Row(
              children: [
                Expanded(
                  child: ShimmerContainer(
                    width: double.infinity,
                    height: scaleFor(48),
                    borderRadius: scaleFor(12),
                  ),
                ),
                SizedBox(width: scaleFor(12)),
                Expanded(
                  child: ShimmerContainer(
                    width: double.infinity,
                    height: scaleFor(48),
                    borderRadius: scaleFor(12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSentShimmer(double Function(double) scaleFor) {
    return ListView.builder(
      padding: EdgeInsets.all(scaleFor(16)),
      itemCount: 3,
      itemBuilder: (context, index) {
        return _buildSentRequestItemShimmer(scaleFor);
      },
    );
  }

  Widget _buildSentRequestItemShimmer(double Function(double) scaleFor) {
    return Container(
      margin: EdgeInsets.only(bottom: scaleFor(12)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaleFor(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(scaleFor(16)),
        child: Row(
          children: [
            ShimmerContainer(
              width: scaleFor(56),
              height: scaleFor(56),
              borderRadius: scaleFor(28),
            ),
            SizedBox(width: scaleFor(16)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerContainer(
                    width: scaleFor(150),
                    height: scaleFor(18),
                    borderRadius: scaleFor(9),
                  ),
                  SizedBox(height: scaleFor(8)),
                  ShimmerContainer(
                    width: scaleFor(80),
                    height: scaleFor(24),
                    borderRadius: scaleFor(12),
                  ),
                ],
              ),
            ),
            SizedBox(width: scaleFor(8)),
            ShimmerContainer(
              width: scaleFor(80),
              height: scaleFor(36),
              borderRadius: scaleFor(12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscoverShimmer(double Function(double) scaleFor) {
    return Column(
      children: [
        // Header shimmer
        Container(
          padding: EdgeInsets.all(scaleFor(20)),
          child: Row(
            children: [
              ShimmerContainer(
                width: scaleFor(48),
                height: scaleFor(48),
                borderRadius: scaleFor(12),
              ),
              SizedBox(width: scaleFor(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerContainer(
                      width: scaleFor(200),
                      height: scaleFor(22),
                      borderRadius: scaleFor(11),
                    ),
                    SizedBox(height: scaleFor(8)),
                    ShimmerContainer(
                      width: scaleFor(150),
                      height: scaleFor(14),
                      borderRadius: scaleFor(7),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Recommendations list shimmer
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
            itemCount: 4,
            itemBuilder: (context, index) {
              return _buildRecommendationCardShimmer(scaleFor);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendationCardShimmer(double Function(double) scaleFor) {
    return Container(
      margin: EdgeInsets.only(bottom: scaleFor(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaleFor(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(scaleFor(20)),
        child: Row(
          children: [
            ShimmerContainer(
              width: scaleFor(64),
              height: scaleFor(64),
              borderRadius: scaleFor(32),
            ),
            SizedBox(width: scaleFor(16)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerContainer(
                    width: scaleFor(150),
                    height: scaleFor(18),
                    borderRadius: scaleFor(9),
                  ),
                  SizedBox(height: scaleFor(12)),
                  ShimmerContainer(
                    width: scaleFor(200),
                    height: scaleFor(28),
                    borderRadius: scaleFor(14),
                  ),
                ],
              ),
            ),
            SizedBox(width: scaleFor(12)),
            Column(
              children: [
                ShimmerContainer(
                  width: scaleFor(80),
                  height: scaleFor(36),
                  borderRadius: scaleFor(12),
                ),
                SizedBox(height: scaleFor(8)),
                ShimmerContainer(
                  width: scaleFor(24),
                  height: scaleFor(24),
                  borderRadius: scaleFor(12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
