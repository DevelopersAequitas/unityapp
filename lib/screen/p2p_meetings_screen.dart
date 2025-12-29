import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/models/p2p_meeting_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/peer_meeting_form_screen.dart';
import 'package:unity/screen/feed_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:lottie/lottie.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

class P2PMeetingsScreen extends StatefulWidget {
  const P2PMeetingsScreen({super.key});

  @override
  State<P2PMeetingsScreen> createState() => _P2PMeetingsScreenState();
}

class _P2PMeetingsScreenState extends State<P2PMeetingsScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 2;
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  // Data from API
  final List<P2PMeetingModel> _initiatedMeetings = [];
  final List<P2PMeetingModel> _peerInitiatedMeetings = [];
  bool _isLoadingInitiated = false;
  bool _isLoadingPeerInitiated = false;
  String? _errorMessage;
  final ApiService _apiService = ApiService();
  
  // Default user image path
  static const String defaultUserImage = 'assets/unity.png';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadTabData(_tabController.index);
      }
    });
    // Load initiated meetings initially
    _loadInitiatedMeetings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadTabData(int tabIndex) {
    switch (tabIndex) {
      case 0: // I Initiated
        if (_initiatedMeetings.isEmpty && !_isLoadingInitiated) {
          _loadInitiatedMeetings();
        }
        break;
      case 1: // Peer Initiated
        if (_peerInitiatedMeetings.isEmpty && !_isLoadingPeerInitiated) {
          _loadPeerInitiatedMeetings();
        }
        break;
    }
  }

  Future<void> _loadInitiatedMeetings() async {
    setState(() {
      _isLoadingInitiated = true;
      _errorMessage = null;
    });

    try {
      // Get current user ID to filter meetings initiated by current user
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingInitiated = false;
            _errorMessage = 'Please login again to continue';
          });
        }
        return;
      }

      // Fetch P2P meetings - assuming API returns all meetings and we filter by user_id
      final response = await _apiService.get(
        '/activities/p2p-meetings?filter=given',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _initiatedMeetings.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final meeting = _mapToInitiatedMeetingModel(item);
            if (meeting != null) {
              _initiatedMeetings.add(meeting);
            }
          }
        }

        // Sort by date (most recent first)
        _initiatedMeetings.sort((a, b) => b.meetingDate.compareTo(a.meetingDate));

        setState(() {
          _isLoadingInitiated = false;
        });
      } else {
        setState(() {
          _isLoadingInitiated = false;
          _errorMessage = 'Failed to load meetings';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingInitiated = false;
          _errorMessage = 'Error loading meetings: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _loadPeerInitiatedMeetings() async {
    setState(() {
      _isLoadingPeerInitiated = true;
      _errorMessage = null;
    });

    try {
      final authStorage = AuthStorage();
      final token = await authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoadingPeerInitiated = false;
            _errorMessage = 'Please login again to continue';
          });
        }
        return;
      }

      // Fetch P2P meetings where OTHER users have invited the current user
      // Endpoint returns meetings with the same JSON structure as filter=given:
      // - other_user_name
      // - other_user_profile_photo_url
      // Here, "other user" is the initiator (peer who invited me)
      final response = await _apiService.get(
        '/activities/p2p-meetings?filter=received',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _peerInitiatedMeetings.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            // For received meetings, the "other user" is the person who invited me
            final meeting = _mapToInitiatedMeetingModel(item);
            if (meeting != null) {
              // Mark these as not initiated by me for clarity
              _peerInitiatedMeetings.add(
                P2PMeetingModel(
                  id: meeting.id,
                  peerUserId: meeting.peerUserId,
                  peerUserName: meeting.peerUserName,
                  peerDisplayName: meeting.peerDisplayName,
                  peerAvatar: meeting.peerAvatar,
                  meetingDate: meeting.meetingDate,
                  meetingPlace: meeting.meetingPlace,
                  remarks: meeting.remarks,
                  createdAt: meeting.createdAt,
                  isInitiatedByMe: false,
                ),
              );
            }
          }
        }

        // Sort by date (most recent first)
        _peerInitiatedMeetings.sort((a, b) => b.meetingDate.compareTo(a.meetingDate));

        setState(() {
          _isLoadingPeerInitiated = false;
        });
      } else {
        setState(() {
          _isLoadingPeerInitiated = false;
          _errorMessage = 'Failed to load meetings';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingPeerInitiated = false;
          _errorMessage = 'Error loading meetings: ${e.toString()}';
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
      } else if (data.containsKey('data') && data['data'] is List) {
        return data['data'] as List<dynamic>;
      }
    } else if (data is List) {
      return data;
    }
    return [];
  }

  Future<String> _getCurrentUserId() async {
    try {
      // Try to get user ID from profile endpoint
      final response = await _apiService.get('/auth/me', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final userData = data['data'] ?? data;
        return userData['id']?.toString() ?? '';
      }
    } catch (e) {
      // If fails, return empty string
    }
    return '';
  }

  // Map meeting model for "I Initiated" tab using filter=given endpoint
  // Also used for "Peer Initiated" tab using filter=received endpoint
  P2PMeetingModel? _mapToInitiatedMeetingModel(Map<String, dynamic> item) {
    try {
      final id = item['id']?.toString() ?? '';
      final meetingDateStr = item['meeting_date']?.toString() ?? '';
      final createdAtStr = item['created_at']?.toString() ?? '';
      
      DateTime? meetingDate;
      try {
        meetingDate = DateTime.parse(meetingDateStr);
      } catch (e) {
        meetingDate = DateTime.now();
      }
      
      DateTime? createdAt;
      try {
        createdAt = DateTime.parse(createdAtStr);
      } catch (e) {
        createdAt = DateTime.now();
      }

      // Get peer user information from API response
      // For filter=given: other_user_name is the person I invited (peer_user_id)
      // For filter=received: other_user_name is the person who invited me (initiator_user_id)
      // API provides: other_user_name and other_user_profile_photo_url
      
      // Use peer_user_id for given, initiator_user_id for received
      final peerUserId = item['peer_user_id']?.toString() ?? 
                        item['initiator_user_id']?.toString() ?? '';
      
      // Extract name - other_user_name should be present in both endpoints
      String? peerDisplayName = item['other_user_name']?.toString();
      if (peerDisplayName != null) {
        peerDisplayName = peerDisplayName.trim();
        if (peerDisplayName.isEmpty) peerDisplayName = null;
      }
      
      // Extract profile photo URL
      String? peerAvatarUrl = item['other_user_profile_photo_url']?.toString();
      if (peerAvatarUrl != null) {
        peerAvatarUrl = peerAvatarUrl.trim();
        if (peerAvatarUrl.isEmpty) peerAvatarUrl = null;
      }
      
      // Use display name as user name if available
      final peerUserName = (peerDisplayName != null && peerDisplayName.isNotEmpty) 
          ? peerDisplayName 
          : 'Unknown';

      // Use profile photo URL if available and valid, otherwise use default
      String avatar = defaultUserImage;
      if (peerAvatarUrl != null && peerAvatarUrl.isNotEmpty && peerAvatarUrl.trim().isNotEmpty) {
        // Check if it's a valid URL (starts with http:// or https://)
        final trimmedUrl = peerAvatarUrl.trim();
        if (trimmedUrl.startsWith('http://') || trimmedUrl.startsWith('https://')) {
          avatar = trimmedUrl;
        }
      }

      return P2PMeetingModel(
        id: id,
        peerUserId: peerUserId,
        peerUserName: peerUserName,
        peerDisplayName: peerDisplayName,
        peerAvatar: avatar,
        meetingDate: meetingDate,
        meetingPlace: item['meeting_place']?.toString() ?? '',
        remarks: item['remarks']?.toString() ?? '',
        createdAt: createdAt,
        isInitiatedByMe: true, // All meetings from filter=given are initiated by current user
      );
    } catch (e) {
      return null;
    }
  }

  P2PMeetingModel? _mapToMeetingModel(Map<String, dynamic> item, String currentUserId) {
    try {
      final id = item['id']?.toString() ?? '';
      final meetingDateStr = item['meeting_date']?.toString() ?? '';
      final createdAtStr = item['created_at']?.toString() ?? '';
      
      DateTime? meetingDate;
      try {
        meetingDate = DateTime.parse(meetingDateStr);
      } catch (e) {
        meetingDate = DateTime.now();
      }
      
      DateTime? createdAt;
      try {
        createdAt = DateTime.parse(createdAtStr);
      } catch (e) {
        createdAt = DateTime.now();
      }

      // Get peer user information
      final peerUser = item['peer_user'] ?? item['user'] ?? {};
      String peerUserId = '';
      String peerUserName = 'Unknown';
      String? peerDisplayName;
      String? peerAvatar;

      if (peerUser is Map<String, dynamic>) {
        peerUserId = peerUser['id']?.toString() ?? '';
        peerUserName = peerUser['username']?.toString() ?? 'Unknown';
        peerDisplayName = peerUser['display_name']?.toString();
        peerAvatar = peerUser['profile_photo_url']?.toString() ?? 
                    peerUser['avatar']?.toString();
      } else {
        // Fallback: try direct fields
        peerUserId = item['peer_user_id']?.toString() ?? '';
      }

      // Determine if initiated by current user
      // Assuming the API includes user_id field for the initiator
      final initiatorUserId = item['user_id']?.toString() ?? 
                             item['created_by']?.toString() ?? '';
      final isInitiatedByMe = initiatorUserId == currentUserId;

      final avatar = (peerAvatar != null && peerAvatar.isNotEmpty && peerAvatar.startsWith('http'))
          ? peerAvatar
          : defaultUserImage;

      return P2PMeetingModel(
        id: id,
        peerUserId: peerUserId,
        peerUserName: peerUserName,
        peerDisplayName: peerDisplayName,
        peerAvatar: avatar,
        meetingDate: meetingDate,
        meetingPlace: item['meeting_place']?.toString() ?? '',
        remarks: item['remarks']?.toString() ?? '',
        createdAt: createdAt,
        isInitiatedByMe: isInitiatedByMe,
      );
    } catch (e) {
      return null;
    }
  }

  List<P2PMeetingModel> _getFilteredInitiatedMeetings() {
    if (_searchController.text.isEmpty) {
      return _initiatedMeetings;
    }
    final query = _searchController.text.toLowerCase();
    return _initiatedMeetings.where((meeting) {
      return meeting.displayName.toLowerCase().contains(query) ||
          meeting.meetingPlace.toLowerCase().contains(query) ||
          meeting.remarks.toLowerCase().contains(query);
    }).toList();
  }

  List<P2PMeetingModel> _getFilteredPeerInitiatedMeetings() {
    if (_searchController.text.isEmpty) {
      return _peerInitiatedMeetings;
    }
    final query = _searchController.text.toLowerCase();
    return _peerInitiatedMeetings.where((meeting) {
      return meeting.displayName.toLowerCase().contains(query) ||
          meeting.meetingPlace.toLowerCase().contains(query) ||
          meeting.remarks.toLowerCase().contains(query);
    }).toList();
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });

    switch (index) {
      case 0:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
        break;
      case 1:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const FeedScreen()),
        );
        break;
      case 2:
        // Already on meetings screen
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
        );
        break;
      case 4:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'P2P Meetings',
                style: TextStyle(
                  color: AppColor.headingtext,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'Manage your peer meetings',
                style: TextStyle(
                  color: AppColor.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                children: [
                  TabBar(
                    controller: _tabController,
                    indicatorColor: AppColor.buttonbackgroundcolor,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.label,
                    labelColor: AppColor.buttonbackgroundcolor,
                    unselectedLabelColor: AppColor.textSecondary,
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 0.3,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                    tabs: const [
                      Tab(text: 'I Initiated'),
                      Tab(text: 'Peer Initiated'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        floatingActionButton: Container(
          margin: const EdgeInsets.only(bottom: 16, right: 16),
          child: FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PeerMeetingFormScreen(),
                ),
              ).then((_) {
                // Refresh meetings after creating new one
                _loadInitiatedMeetings();
                _loadPeerInitiatedMeetings();
              });
            },
            backgroundColor: AppColor.buttonbackgroundcolor,
            elevation: 4,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text(
              'Add P2P Meeting',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildInitiatedTab(),
            _buildPeerInitiatedTab(),
          ],
        ),
        bottomNavigationBar: BottomNavBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
        ),

    );
  }

  Widget _buildInitiatedTab() {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

    if (_isLoadingInitiated) {
      return _buildShimmerLoading(scaleFor);
    }

    if (_errorMessage != null && _initiatedMeetings.isEmpty) {
      return _buildErrorState(_errorMessage!, _loadInitiatedMeetings);
    }

    return Column(
      children: [
        // Enhanced Search bar
        Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by name or location...',
              hintStyle: TextStyle(
                color: AppColor.textTertiary,
                fontSize: 15,
                fontWeight: FontWeight.w400,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColor.iconSecondary,
                size: 22,
              ),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _searchController,
                builder: (context, value, child) {
                  return value.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear,
                            color: AppColor.iconSecondary,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                            });
                          },
                        )
                      : const SizedBox.shrink();
                },
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            ),
            onChanged: (value) {
              setState(() {});
            },
          ),
        ),
        // Meetings list
        Expanded(
          child: Builder(
            builder: (context) {
              final filtered = _getFilteredInitiatedMeetings();
              if (filtered.isEmpty && _initiatedMeetings.isNotEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: AppColor.textTertiary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No meetings found',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColor.textHeading,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try adjusting your search',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (filtered.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _loadInitiatedMeetings,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: _buildEmptyState(
                        title: 'No meetings initiated yet',
                        message: 'Start a new P2P meeting with a peer',
                        icon: Icons.people_outline,
                      ),
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: _loadInitiatedMeetings,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final meeting = filtered[index];
                    return _buildMeetingCard(meeting, index, scaleFor);
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPeerInitiatedTab() {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);

    if (_isLoadingPeerInitiated) {
      return _buildShimmerLoading(scaleFor);
    }

    if (_errorMessage != null && _peerInitiatedMeetings.isEmpty) {
      return _buildErrorState(_errorMessage!, _loadPeerInitiatedMeetings);
    }

    return Column(
      children: [
        // Enhanced Search bar
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColor.borderLight,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search meetings...',
              hintStyle: TextStyle(
                color: AppColor.textTertiary,
                fontSize: 15,
                fontWeight: FontWeight.w400,
              ),
              prefixIcon: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColor.primaryUltraLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.search_rounded,
                  color: AppColor.buttonbackgroundcolor,
                  size: 20,
                ),
              ),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _searchController,
                builder: (context, value, child) {
                  return value.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear,
                            color: AppColor.iconSecondary,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                            });
                          },
                        )
                      : const SizedBox.shrink();
                },
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            ),
            onChanged: (value) {
              setState(() {});
            },
          ),
        ),
        // Meetings list
        Expanded(
          child: Builder(
            builder: (context) {
              final filtered = _getFilteredPeerInitiatedMeetings();
              if (filtered.isEmpty && _peerInitiatedMeetings.isNotEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: AppColor.textTertiary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No meetings found',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColor.textHeading,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try adjusting your search',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (filtered.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _loadPeerInitiatedMeetings,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: _buildEmptyState(
                        title: 'No peer-initiated meetings',
                        message: 'Meetings initiated by others will appear here',
                        icon: Icons.inbox_outlined,
                      ),
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: _loadPeerInitiatedMeetings,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final meeting = filtered[index];
                    return _buildMeetingCard(meeting, index, scaleFor);
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMeetingCard(P2PMeetingModel meeting, int index, double Function(double) scaleFor) {
    final avatar = meeting.peerAvatar ?? '';
    final isNetworkImage = avatar.isNotEmpty && 
                          (avatar.startsWith('http://') || avatar.startsWith('https://'));

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: Container(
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
              // Could navigate to meeting details in future
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row
                  Row(
                    children: [
                      // Avatar - Clickable
                      GestureDetector(
                        onTap: () {
                          if (isNetworkImage && avatar.isNotEmpty) {
                            _showFullScreenImage(context, avatar);
                          }
                        },
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColor.primaryUltraLight,
                          child: CircleAvatar(
                            radius: 25,
                            backgroundImage: isNetworkImage
                                ? NetworkImage(avatar)
                                : AssetImage(avatar) as ImageProvider,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Name and Date
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meeting.displayName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColor.textHeading,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.calendar_today, size: 14, color: AppColor.iconSecondary),
                                const SizedBox(width: 6),
                                Text(
                                  meeting.formattedDate,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColor.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Status Chip
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColor.buttonbackgroundcolor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.event_available, size: 14, color: AppColor.buttonbackgroundcolor),
                            const SizedBox(width: 4),
                            Text(
                              'Scheduled',
                              style: TextStyle(
                                color: AppColor.buttonbackgroundcolor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Divider
                  Divider(color: AppColor.divider, height: 1),
                  const SizedBox(height: 16),
                  // Location
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 18, color: AppColor.buttonbackgroundcolor),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          meeting.meetingPlace,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColor.textBody,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (meeting.remarks.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    // Remarks
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.comment_outlined, size: 18, color: AppColor.iconSecondary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            meeting.remarks,
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColor.textSecondary,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildShimmerLoading(double Function(double) scaleFor) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          height: 200,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: ShimmerWidget(
            child: Container(),
          ),
        );
      },
    );
  }

  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: AppColor.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.buttonbackgroundcolor,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String message,
    required IconData icon,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColor.primaryUltraLight,
            ),
            child: Icon(
              icon,
              size: 64,
              color: AppColor.buttonbackgroundcolor.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColor.textHeading,
            ),
          ),
          const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                fontSize: 14,
                color: AppColor.textSecondary,
              ),
            textAlign: TextAlign.center,
          ),
        ],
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
                        const Text(
                          'Failed to load image',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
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

