import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/circle_details_screen.dart';
import 'package:unity/models/circle_model.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  int _currentIndex = 1;
  DateTime? _lastBackPressTime;
  final TextEditingController _searchController = TextEditingController();
  final List<CircleModel> _circles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCircles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCircles() async {
    // Simulate loading with shimmer effect
    setState(() {
      _isLoading = true;
    });

    // Simulate API call delay
    await Future.delayed(const Duration(seconds: 2));

    setState(() {
      _circles.addAll([
        CircleModel(
          id: '1',
          name: 'Design Enthusiasts',
          tagline: 'For creative minds',
          bannerColor: 'purple',
          icon: 'design',
          memberCount: 12,
          activityFrequency: '2/month',
          description: 'A community for design lovers',
          activities: [],
          members: [],
          leaders: [],
        ),
        CircleModel(
          id: '2',
          name: 'Project Phoenix',
          tagline: 'Rising from the ashes',
          bannerColor: 'orange',
          icon: 'flame',
          memberCount: 5,
          activityFrequency: '1/month',
          description: 'Building something new',
          activities: [],
          members: [],
          leaders: [],
        ),
        CircleModel(
          id: '3',
          name: 'Weekend Warriors',
          tagline: 'Adventure awaits',
          bannerColor: 'green',
          icon: 'nature',
          memberCount: 23,
          activityFrequency: '4/month',
          description: 'Outdoor activities and adventures',
          activities: [],
          members: [],
          leaders: [],
        ),
        CircleModel(
          id: '4',
          name: 'Side-Project Hustlers',
          tagline: 'Building on the side',
          bannerColor: 'dark',
          icon: 'project',
          memberCount: 15,
          activityFrequency: '3/month',
          description: 'For side project enthusiasts',
          activities: [],
          members: [],
          leaders: [],
        ),
        CircleModel(
          id: '5',
          name: 'Book Lovers Unite',
          tagline: 'A place for passionate readers to connect',
          bannerColor: 'purple',
          icon: 'book',
          memberCount: 124,
          activityFrequency: '2/month',
          description:
              'This is a vibrant community for passionate readers to connect, share insights, and discuss literature from all genres.',
          activities: [],
          members: [],
          leaders: [],
        ),
      ]);
      _isLoading = false;
    });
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
        // Already on feed
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreatePostScreen()),
        );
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

  Color _getBannerColor(String color) {
    switch (color) {
      case 'purple':
        return AppColor.buttonbackgroundcolor;
      case 'orange':
        return Colors.orange;
      case 'green':
        return Colors.green;
      case 'dark':
        return Colors.grey.shade800;
      default:
        return AppColor.buttonbackgroundcolor;
    }
  }

  IconData _getIcon(String icon) {
    switch (icon) {
      case 'design':
        return Icons.palette;
      case 'flame':
        return Icons.local_fire_department;
      case 'nature':
        return Icons.eco;
      case 'project':
        return Icons.work;
      case 'book':
        return Icons.book;
      default:
        return Icons.circle;
    }
  }

  Future<bool> _onWillPop() async {
    // Navigate to HomeScreen (index 0) and show warning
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
          content: Text('Please press back again to exit'),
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
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;

    // Responsive scaling
    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double horizontalPadding = scaleFor(16);
    final double verticalPadding = scaleFor(16);
    final double titleFontSize = scaleFor(20);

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
            onPressed: () async {
              final shouldPop = await _onWillPop();
              if (shouldPop && context.mounted) {
                SystemNavigator.pop();
              }
            },
          ),
          title: Text(
            'My Circles',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: titleFontSize,
            ),
          ),
          centerTitle: false,
        ),
        body: _isLoading
            ? _buildShimmerLoader(scaleFor, horizontalPadding, verticalPadding)
            : Column(
                children: [
                  // Header Section with Search Bar
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      verticalPadding,
                      horizontalPadding,
                      scaleFor(12),
                    ),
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
                    child: Column(
                      children: [
                        // Search Bar
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.grey.shade200,
                              width: 1,
                            ),
                          ),
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Search circles...',
                              hintStyle: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: scaleFor(14),
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: Colors.grey.shade600,
                                size: scaleFor(20),
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: scaleFor(16),
                                vertical: scaleFor(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: scaleFor(8)),

                  // Circles Grid
                  Expanded(
                    child: GridView.builder(
                      padding: EdgeInsets.all(horizontalPadding),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 1,
                        childAspectRatio: 2.2,
                        crossAxisSpacing: scaleFor(16),
                        mainAxisSpacing: scaleFor(16),
                      ),
                      itemCount: _circles.length,
                      itemBuilder: (context, index) {
                        final circle = _circles[index];
                        return _buildCircleCard(circle, scaleFor, index);
                      },
                    ),
                  ),
                ],
              ),
        bottomNavigationBar: BottomNavBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
        ),
      ),
    );
  }

  Widget _buildCircleCard(CircleModel circle, double Function(double) scaleFor, int index) {
    final bannerColor = _getBannerColor(circle.bannerColor);
    final icon = _getIcon(circle.icon);
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CircleDetailsScreen(circle: circle),
            ),
          );
        },
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                bannerColor.withOpacity(0.15),
                bannerColor.withOpacity(0.05),
                Colors.white,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Stack(
            children: [
              // Background Pattern
              Positioned(
                top: -30,
                right: -30,
                child: Container(
                  width: scaleFor(120),
                  height: scaleFor(120),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bannerColor.withOpacity(0.1),
                  ),
                ),
              ),
              // Content
              Padding(
                padding: EdgeInsets.all(scaleFor(20)),
                child: Row(
                  children: [
                    // Icon Container
                    Container(
                      width: scaleFor(70),
                      height: scaleFor(70),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            bannerColor,
                            bannerColor.withOpacity(0.7),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: bannerColor.withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: scaleFor(32),
                      ),
                    ),
                    SizedBox(width: scaleFor(16)),
                    // Text Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Circle Name
                          Text(
                            circle.name,
                            style: TextStyle(
                              fontSize: scaleFor(18),
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade900,
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: scaleFor(6)),
                          // Tagline
                          if (circle.tagline.isNotEmpty)
                            Text(
                              circle.tagline,
                              style: TextStyle(
                                fontSize: scaleFor(13),
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          SizedBox(height: scaleFor(12)),
                          // Stats Row
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: scaleFor(10),
                                  vertical: scaleFor(6),
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.8),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.people,
                                      size: scaleFor(14),
                                      color: bannerColor,
                                    ),
                                    SizedBox(width: scaleFor(4)),
                                    Text(
                                      '${circle.memberCount}',
                                      style: TextStyle(
                                        fontSize: scaleFor(12),
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: scaleFor(8)),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: scaleFor(10),
                                  vertical: scaleFor(6),
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.8),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.event,
                                      size: scaleFor(14),
                                      color: bannerColor,
                                    ),
                                    SizedBox(width: scaleFor(4)),
                                    Text(
                                      circle.activityFrequency,
                                      style: TextStyle(
                                        fontSize: scaleFor(12),
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey.shade800,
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
                    SizedBox(width: scaleFor(8)),
                    // Arrow Icon
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: scaleFor(18),
                      color: Colors.grey.shade400,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerLoader(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
  ) {
    return Column(
      children: [
        // Search Bar Shimmer
        Container(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            verticalPadding,
            horizontalPadding,
            scaleFor(12),
          ),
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
          child: ShimmerContainer(
            width: double.infinity,
            height: scaleFor(48),
            borderRadius: scaleFor(16),
          ),
        ),
        SizedBox(height: scaleFor(8)),
        // Circles Grid Shimmer
        Expanded(
          child: GridView.builder(
            padding: EdgeInsets.all(horizontalPadding),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 1,
              childAspectRatio: 2.2,
              crossAxisSpacing: scaleFor(16),
              mainAxisSpacing: scaleFor(16),
            ),
            itemCount: 5,
            itemBuilder: (context, index) {
              return _buildCircleCardShimmer(scaleFor);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCircleCardShimmer(double Function(double) scaleFor) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(scaleFor(24)),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(scaleFor(20)),
        child: Row(
          children: [
            // Icon Container Shimmer
            ShimmerContainer(
              width: scaleFor(70),
              height: scaleFor(70),
              borderRadius: scaleFor(18),
            ),
            SizedBox(width: scaleFor(16)),
            // Text Content Shimmer
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Circle Name Shimmer
                  ShimmerContainer(
                    width: double.infinity,
                    height: scaleFor(18),
                    borderRadius: scaleFor(9),
                  ),
                  SizedBox(height: scaleFor(6)),
                  // Tagline Shimmer
                  ShimmerContainer(
                    width: scaleFor(200),
                    height: scaleFor(13),
                    borderRadius: scaleFor(6.5),
                  ),
                  SizedBox(height: scaleFor(12)),
                  // Stats Row Shimmer
                  Row(
                    children: [
                      ShimmerContainer(
                        width: scaleFor(60),
                        height: scaleFor(28),
                        borderRadius: scaleFor(10),
                      ),
                      SizedBox(width: scaleFor(8)),
                      ShimmerContainer(
                        width: scaleFor(70),
                        height: scaleFor(28),
                        borderRadius: scaleFor(10),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(width: scaleFor(8)),
            // Arrow Icon Shimmer
            ShimmerContainer(
              width: scaleFor(18),
              height: scaleFor(18),
              borderRadius: scaleFor(9),
            ),
          ],
        ),
      ),
    );
  }
}
