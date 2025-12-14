import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/screen/feed_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/models/connection_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:lottie/lottie.dart';
import 'dart:convert';

class MyConnectionsScreen extends StatefulWidget {
  const MyConnectionsScreen({super.key});

  @override
  State<MyConnectionsScreen> createState() => _MyConnectionsScreenState();
}

class _MyConnectionsScreenState extends State<MyConnectionsScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 3;
  DateTime? _lastBackPressTime;
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  // Data from API
  final List<ConnectionModel> _connections = [];
  final List<ConnectionRequestModel> _requests = [];
  final List<SentRequestModel> _sentRequests = [];
  final List<RecommendationModel> _recommendations = [];
  bool _isLoading = true;
  bool _isLoadingConnections = false;
  bool _isLoadingRequests = false;
  bool _isLoadingSent = false;
  bool _isLoadingDiscover = false;
  String? _errorMessage;
  final ApiService _apiService = ApiService();
  
  // Default user image path - replace with your default user image
  static const String defaultUserImage = 'assets/unity.png';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadTabData(_tabController.index);
      }
    });
    // Load connections initially
    _loadConnections();
  }
  
  void _loadTabData(int tabIndex) {
    switch (tabIndex) {
      case 0: // Connections
        if (_connections.isEmpty && !_isLoadingConnections) {
          _loadConnections();
        }
        break;
      case 1: // Requests
        if (_requests.isEmpty && !_isLoadingRequests) {
          _loadRequests();
        }
        break;
      case 2: // Sent
        if (_sentRequests.isEmpty && !_isLoadingSent) {
          _loadSentRequests();
        }
        break;
      case 3: // Discover
        if (_recommendations.isEmpty && !_isLoadingDiscover) {
          _loadRecommendations();
        }
        break;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadConnections(),
      _loadRequests(),
      _loadSentRequests(),
      _loadRecommendations(),
    ]);
  }

  Future<void> _loadConnections() async {
    setState(() {
      _isLoadingConnections = true;
    });

    try {
      final response = await _apiService.get(
        '/members',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _connections.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final connection = _mapToConnectionModel(item);
            if (connection != null) {
              _connections.add(connection);
            }
          }
        }

        setState(() {
          _isLoadingConnections = false;
        });
      } else {
        setState(() {
          _isLoadingConnections = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingConnections = false;
        });
      }
    }
  }

  Future<void> _loadRequests() async {
    setState(() {
      _isLoadingRequests = true;
    });

    try {
      // Try to fetch connection requests - adjust endpoint as needed
      final response = await _apiService.get(
        '/connections/requests',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _requests.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final request = _mapToConnectionRequestModel(item);
            if (request != null) {
              _requests.add(request);
            }
          }
        }
      }
      setState(() {
        _isLoadingRequests = false;
      });
    } catch (e) {
      // If endpoint doesn't exist, requests will remain empty
      if (mounted) {
        setState(() {
          _isLoadingRequests = false;
        });
      }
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
        List<dynamic> items = _extractItems(data);

        _sentRequests.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final sentRequest = _mapToSentRequestModel(item);
            if (sentRequest != null) {
              _sentRequests.add(sentRequest);
            }
          }
        }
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

  Future<void> _loadRecommendations() async {
    setState(() {
      _isLoadingDiscover = true;
    });

    try {
      // Try to fetch recommendations - adjust endpoint as needed
      final response = await _apiService.get(
        '/connections/recommendations',
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List<dynamic> items = _extractItems(data);

        _recommendations.clear();
        for (var item in items) {
          if (item is Map<String, dynamic>) {
            final recommendation = _mapToRecommendationModel(item);
            if (recommendation != null) {
              _recommendations.add(recommendation);
            }
          }
        }
      }
      setState(() {
        _isLoadingDiscover = false;
      });
    } catch (e) {
      // If endpoint doesn't exist, use members as recommendations
      try {
        final response = await _apiService.get('/members', requiresAuth: true);
        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = jsonDecode(response.body);
          List<dynamic> items = _extractItems(data);
          
          _recommendations.clear();
          for (var item in items) {
            if (item is Map<String, dynamic>) {
              final recommendation = _mapToRecommendationModel(item);
              if (recommendation != null) {
                _recommendations.add(recommendation);
              }
            }
          }
        }
      } catch (e) {
        // Ignore
      }
      
      if (mounted) {
        setState(() {
          _isLoadingDiscover = false;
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
      String displayName = item['display_name']?.toString() ?? 
                          '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'.trim();
      if (displayName.isEmpty) {
        displayName = 'Unknown User';
      }
      final profilePhotoUrl = item['profile_photo_url']?.toString();
      final avatar = (profilePhotoUrl != null && profilePhotoUrl.isNotEmpty && profilePhotoUrl.startsWith('http'))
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

  ConnectionRequestModel? _mapToConnectionRequestModel(Map<String, dynamic> item) {
    try {
      final id = item['id']?.toString() ?? '';
      final user = item['user'] ?? item['from_user'] ?? item;
      String displayName = user['display_name']?.toString() ?? 
                          '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
      if (displayName.isEmpty) {
        displayName = 'Unknown User';
      }
      final profilePhotoUrl = user['profile_photo_url']?.toString();
      final avatar = (profilePhotoUrl != null && profilePhotoUrl.isNotEmpty && profilePhotoUrl.startsWith('http'))
          ? profilePhotoUrl
          : defaultUserImage;
      final message = item['message']?.toString() ?? 'Would like to connect with you!';
      final timestamp = item['created_at'] != null
          ? DateTime.tryParse(item['created_at'].toString()) ?? DateTime.now()
          : DateTime.now();

      return ConnectionRequestModel(
        id: id,
        name: displayName,
        avatar: avatar,
        message: message,
        timestamp: timestamp,
      );
    } catch (e) {
      return null;
    }
  }

  SentRequestModel? _mapToSentRequestModel(Map<String, dynamic> item) {
    try {
      final id = item['id']?.toString() ?? '';
      final user = item['user'] ?? item['to_user'] ?? item;
      String displayName = user['display_name']?.toString() ?? 
                          '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
      if (displayName.isEmpty) {
        displayName = 'Unknown User';
      }
      final profilePhotoUrl = user['profile_photo_url']?.toString();
      final avatar = (profilePhotoUrl != null && profilePhotoUrl.isNotEmpty && profilePhotoUrl.startsWith('http'))
          ? profilePhotoUrl
          : defaultUserImage;
      final status = item['status']?.toString() ?? 'Pending';
      final timestamp = item['created_at'] != null
          ? DateTime.tryParse(item['created_at'].toString()) ?? DateTime.now()
          : DateTime.now();

      return SentRequestModel(
        id: id,
        name: displayName,
        avatar: avatar,
        status: status,
        timestamp: timestamp,
      );
    } catch (e) {
      return null;
    }
  }

  RecommendationModel? _mapToRecommendationModel(Map<String, dynamic> item) {
    try {
      final id = item['id']?.toString() ?? '';
      String displayName = item['display_name']?.toString() ?? 
                          '${item['first_name'] ?? ''} ${item['last_name'] ?? ''}'.trim();
      if (displayName.isEmpty) {
        displayName = 'Unknown User';
      }
      final profilePhotoUrl = item['profile_photo_url']?.toString();
      final avatar = (profilePhotoUrl != null && profilePhotoUrl.isNotEmpty && profilePhotoUrl.startsWith('http'))
          ? profilePhotoUrl
          : defaultUserImage;
      final reason = item['reason']?.toString() ?? 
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
      );
    } catch (e) {
      return null;
    }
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
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreatePostScreen()),
        );
        break;
      case 3:
        // Already on connections
        break;
      case 4:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
        break;
    }
  }

  Future<bool> _onWillPop() async {
    // Navigate to HomeScreen (index 0) and show warning
    setState(() {
      _currentIndex = 0;
    });
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
    
    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit'),
          duration: Duration(seconds: 2),
          backgroundColor: AppColor.buttonbackgroundcolor,
        ),
      );
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          final shouldPop = await _onWillPop();
          if (shouldPop && context.mounted) {
            SystemNavigator.pop();
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const FeedScreen()),
              );
            },
          ),
          title: const Text(
            'My Connections',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.search, color: Colors.black),
              onPressed: () {},
            ),
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.black),
              onPressed: () {
                _loadTabData(_tabController.index);
              },
            ),
            const SizedBox(width: 8),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(50),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: AppColor.buttonbackgroundcolor,
                unselectedLabelColor: Colors.grey.shade600,
                indicatorColor: AppColor.buttonbackgroundcolor,
                indicatorWeight: 3,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
                tabs: const [
                  Tab(text: 'Connections'),
                  Tab(text: 'Requests'),
                  Tab(text: 'Sent'),
                  Tab(text: 'Discover'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildConnectionsTab(),
            _buildRequestsTab(),
            _buildSentTab(),
            _buildDiscoverTab(),
          ],
        ),
        bottomNavigationBar: BottomNavBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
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
                  return Icon(Icons.error_outline, size: 64, color: Colors.red.shade300);
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.grey.shade600),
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
    
    return Column(
      children: [
        // Search bar
        Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.grey.shade200,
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
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search connections...',
              hintStyle: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: Colors.grey.shade600,
                size: 20,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
        ),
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
                        lottieUrl: 'https://lottie.host/embed/8c8b5c5e-3f4a-4e5f-9b2d-1a3c4d5e6f7a.json',
                        title: 'No connections yet',
                        message: 'Start connecting with people in your network',
                        animationType: 'people',
                      ),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadConnections,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _connections.length,
                    itemBuilder: (context, index) {
                      final connection = _connections[index];
                      return _buildConnectionItem(connection, index);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildConnectionItem(ConnectionModel connection, int index) {
    final isNetworkImage = connection.avatar.startsWith('http://') || 
        connection.avatar.startsWith('https://');
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
          onTap: () {},
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Avatar with border
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColor.buttonbackgroundcolor.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 30,
                    backgroundImage: isNetworkImage
                        ? NetworkImage(connection.avatar)
                        : AssetImage(connection.avatar) as ImageProvider,
                  ),
                ),
                const SizedBox(width: 16),
                // Name and Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        connection.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        connection.mutualConnections != null
                            ? '${connection.mutualConnections} mutual connections'
                            : connection.position != null
                                ? connection.company != null
                                    ? '${connection.position} at ${connection.company}'
                                    : connection.position!
                                : connection.description ?? '',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Message Button
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColor.buttonbackgroundcolor,
                        AppColor.buttonbackgroundcolor.withOpacity(0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColor.buttonbackgroundcolor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
                  return Icon(Icons.error_outline, size: 64, color: Colors.red.shade300);
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.grey.shade600),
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
    
    return _requests.isEmpty
        ? RefreshIndicator(
            onRefresh: _loadRequests,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: _buildEmptyState(
                  lottieUrl: 'https://lottie.host/embed/9d8c7b6a-4e5f-6a7b-8c9d-0e1f2a3b4c5d.json',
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
              padding: const EdgeInsets.all(16),
              itemCount: _requests.length,
              itemBuilder: (context, index) {
                final request = _requests[index];
                return _buildRequestCard(request, index);
              },
            ),
          );
  }

  Widget _buildRequestCard(ConnectionRequestModel request, int index) {
    final isNetworkImage = request.avatar.startsWith('http://') || 
        request.avatar.startsWith('https://');
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColor.buttonbackgroundcolor.withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 28,
                    backgroundImage: isNetworkImage
                        ? NetworkImage(request.avatar)
                        : AssetImage(request.avatar) as ImageProvider,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _getTimeAgo(request.timestamp),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                request.message,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.buttonbackgroundcolor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _requests.remove(request);
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Connection accepted!')),
                      );
                    },
                    child: const Text(
                      'Accept',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _requests.remove(request);
                      });
                    },
                    child: Text(
                      'Decline',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
                  return Icon(Icons.error_outline, size: 64, color: Colors.red.shade300);
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.grey.shade600),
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
    
    return _sentRequests.isEmpty
        ? RefreshIndicator(
            onRefresh: _loadSentRequests,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: _buildEmptyState(
                  lottieUrl: 'https://lottie.host/embed/7c6b5a4d-3e4f-5a6b-7c8d-9e0f1a2b3c4d.json',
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
              padding: const EdgeInsets.all(16),
              itemCount: _sentRequests.length,
              itemBuilder: (context, index) {
                final request = _sentRequests[index];
                return _buildSentRequestItem(request, index);
              },
            ),
          );
  }

  Widget _buildSentRequestItem(SentRequestModel request, int index) {
    final isNetworkImage = request.avatar.startsWith('http://') || 
        request.avatar.startsWith('https://');
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundImage: isNetworkImage
                      ? NetworkImage(request.avatar)
                      : AssetImage(request.avatar) as ImageProvider,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 12,
                                color: Colors.orange.shade700,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                request.status,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.orange.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _sentRequests.remove(request);
                  });
                },
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDiscoverTab() {
    final width = MediaQuery.of(context).size.width;
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    
    if (_isLoadingDiscover) {
      return _buildDiscoverShimmer(scaleFor);
    }

    if (_errorMessage != null && _recommendations.isEmpty) {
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
                  return Icon(Icons.error_outline, size: 64, color: Colors.red.shade300);
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadRecommendations,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColor.buttonbackgroundcolor,
                      AppColor.buttonbackgroundcolor.withOpacity(0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.explore,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Discover Connections',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'People you may know',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _recommendations.isEmpty
              ? RefreshIndicator(
                  onRefresh: _loadRecommendations,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: _buildEmptyState(
                        lottieUrl: 'https://lottie.host/embed/6b5a4c3d-2e3f-4a5b-6c7d-8e9f0a1b2c3d.json',
                        title: 'No recommendations',
                        message: 'Discover new connections to expand your network',
                        animationType: 'explore',
                      ),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadRecommendations,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _recommendations.length,
                    itemBuilder: (context, index) {
                      final recommendation = _recommendations[index];
                      return _buildRecommendationCard(recommendation, index);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildRecommendationCard(RecommendationModel recommendation, int index) {
    final isNetworkImage = recommendation.avatar.startsWith('http://') || 
        recommendation.avatar.startsWith('https://');
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColor.buttonbackgroundcolor.withOpacity(0.2),
                  width: 2,
                ),
              ),
              child: CircleAvatar(
                radius: 32,
                backgroundImage: isNetworkImage
                    ? NetworkImage(recommendation.avatar)
                    : AssetImage(recommendation.avatar) as ImageProvider,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recommendation.name,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 14,
                          color: Colors.blue.shade700,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            recommendation.reason,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.buttonbackgroundcolor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _recommendations.remove(recommendation);
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Connection request sent!')),
                    );
                  },
                  child: const Text(
                    'Connect',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                IconButton(
                  icon: Icon(
                    Icons.close,
                    color: Colors.grey.shade600,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _recommendations.remove(recommendation);
                    });
                  },
                ),
              ],
            ),
          ],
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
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
            child: Icon(
              icon,
              size: 120,
              color: color.withOpacity(0.3),
            ),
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

