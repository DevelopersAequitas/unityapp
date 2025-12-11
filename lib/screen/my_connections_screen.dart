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

  // Sample data
  final List<ConnectionModel> _connections = [];
  final List<ConnectionRequestModel> _requests = [];
  final List<SentRequestModel> _sentRequests = [];
  final List<RecommendationModel> _recommendations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    // Simulate loading delay
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;
    
    setState(() {
      _isLoading = false;
    });
    
    // Sample connections
    _connections.addAll([
      ConnectionModel(
        id: '1',
        name: 'Aria Montgomery',
        avatar: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400&h=400&fit=crop',
        mutualConnections: 5,
      ),
      ConnectionModel(
        id: '2',
        name: 'Spencer Hastings',
        avatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&h=400&fit=crop',
        position: 'Product Manager',
        company: 'Innovate Corp',
      ),
      ConnectionModel(
        id: '3',
        name: 'Hanna Marin',
        avatar: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=400&h=400&fit=crop',
        mutualConnections: 3,
      ),
      ConnectionModel(
        id: '4',
        name: 'Emily Fields',
        avatar: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&h=400&fit=crop',
        position: 'Graphic Designer',
      ),
      ConnectionModel(
        id: '5',
        name: 'Caleb Rivers',
        avatar: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400&h=400&fit=crop',
        position: 'Cybersecurity Specialist',
      ),
      ConnectionModel(
        id: '6',
        name: 'Mona Vanderwaal',
        avatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&h=400&fit=crop',
        mutualConnections: 1,
      ),
    ]);

    // Sample requests
    _requests.addAll([
      ConnectionRequestModel(
        id: '1',
        name: 'Aria Montgomery',
        avatar: 'https://images.unsplash.com/photo-1487412720507-e7ab37603c6f?w=400&h=400&fit=crop',
        message:
            'Hey! We met at the design conference last week. Would love to connect!',
        timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      ConnectionRequestModel(
        id: '2',
        name: 'Spencer Hastings',
        avatar: 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400&h=400&fit=crop',
        message:
            'HI! I saw your profile and was impressed with your work on the...',
        timestamp: DateTime.now().subtract(const Duration(days: 1)),
      ),
      ConnectionRequestModel(
        id: '3',
        name: 'Caleb Rivers',
        avatar: 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400&h=400&fit=crop',
        message: 'Looking forward to collaborating.',
        timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      ),
    ]);

    // Sample sent requests
    _sentRequests.addAll([
      SentRequestModel(
        id: '1',
        name: 'Aria Sharma',
        avatar: 'https://images.unsplash.com/photo-1544725176-7c40e5a71c5e?w=400&h=400&fit=crop',
        status: 'Pending',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
      ),
      SentRequestModel(
        id: '2',
        name: 'James O\'Connor',
        avatar: 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400&h=400&fit=crop',
        status: 'Pending',
        timestamp: DateTime.now().subtract(const Duration(days: 1)),
      ),
      SentRequestModel(
        id: '3',
        name: 'Priya Singh',
        avatar: 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=400&h=400&fit=crop',
        status: 'Pending',
        timestamp: DateTime.now().subtract(const Duration(hours: 12)),
      ),
    ]);

    // Sample recommendations
    _recommendations.addAll([
      RecommendationModel(
        id: '1',
        name: 'Jane Doe',
        avatar: 'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=400&h=400&fit=crop',
        reason: 'Shares your interest in UI/UX Design',
      ),
      RecommendationModel(
        id: '2',
        name: 'John Smith',
        avatar: 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=400&h=400&fit=crop',
        reason: 'Mutual connection: Alex Ray',
        mutualConnection: 'Alex Ray',
      ),
      RecommendationModel(
        id: '3',
        name: 'Sam Jones',
        avatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&h=400&fit=crop',
        reason: 'Works at Innovate Inc.',
        company: 'Innovate Inc.',
      ),
      RecommendationModel(
        id: '4',
        name: 'Priya Singh',
        avatar: 'https://images.unsplash.com/photo-1531123897727-8f129e1688ce?w=400&h=400&fit=crop',
        reason: 'Attended Design Conf 2023 with you',
        event: 'Design Conf 2023',
      ),
    ]);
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
    
    if (_isLoading) {
      return _buildConnectionsShimmer(scaleFor);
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
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _connections.length,
            itemBuilder: (context, index) {
              final connection = _connections[index];
              return _buildConnectionItem(connection, index);
            },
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
    
    if (_isLoading) {
      return _buildRequestsShimmer(scaleFor);
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _requests.length,
      itemBuilder: (context, index) {
        final request = _requests[index];
        return _buildRequestCard(request, index);
      },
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
    
    if (_isLoading) {
      return _buildSentShimmer(scaleFor);
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _sentRequests.length,
      itemBuilder: (context, index) {
        final request = _sentRequests[index];
        return _buildSentRequestItem(request, index);
      },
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
    
    if (_isLoading) {
      return _buildDiscoverShimmer(scaleFor);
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
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _recommendations.length,
            itemBuilder: (context, index) {
              final recommendation = _recommendations[index];
              return _buildRecommendationCard(recommendation, index);
            },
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

