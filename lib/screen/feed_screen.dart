import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/circle_details_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/models/circle_model.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  // This screen represents the "Circles" quick-access entry from Home,
  // not the bottom‑nav "My Circles" tab, so keep Home selected.
  int   _currentIndex = 0;
  DateTime? _lastBackPressTime;
  final TextEditingController _searchController = TextEditingController();
  final List<CircleModel> _circles = [];
  final CircleService _circleService = CircleService();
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
    setState(() {
      _isLoading = true;
    });

    try {
      final circles = await _circleService.fetchFeaturedCircles();
      if (!mounted) return;
      setState(() {
        _circles
          ..clear()
          ..addAll(circles);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _circles.clear();
        _isLoading = false;
      });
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
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
        );
        break;
      case 2:
        // Open unified activities bottom sheet from center (+) button
        showActivitiesBottomSheet(context);
        break;
      case 3:
        // Bottom‑nav "My Circles" should go to MyActivity, same as other screens.
        if (AccessControlService.isFreePeer) {
          showDialog(
            context: context,
            builder: (dialogContext) {
              return AlertDialog(
                title: const Text('Premium feature'),
                content: const Text(
                  'This feature is available for premium members only.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('OK'),
                  ),
                ],
              );
            },
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const MyActivityScreen(),
            ),
          );
        }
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
    // From the Circles screen, always go back to the Home screen
    // instead of closing the app directly.
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    }

    // We handled navigation manually, so prevent the default pop.
    return false;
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

    // Filter circles based on search query
    final query = _searchController.text.trim().toLowerCase();
    final List<CircleModel> filteredCircles = query.isEmpty
        ? _circles
        : _circles
            .where((c) =>
                c.name.toLowerCase().contains(query) ||
                c.tagline.toLowerCase().contains(query))
            .toList();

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
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.black, size: 20),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
            },
          ),
          title: Text(
            'Circles',
            style: AppTypography.appBarTitle.bold
                .withColor(Colors.black),
          ),
          centerTitle: true,
        ),
        body: _isLoading
            ? _buildShimmerLoader(
                scaleFor,
                horizontalPadding,
                verticalPadding,
              )
            : CustomScrollView(
                slivers: [
                  // Search + count in one sliver
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        scaleFor(12),
                        horizontalPadding,
                        scaleFor(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Search circles',
                                hintStyle: AppTypography.bodyMedium
                                    .withColor(Colors.grey.shade500),
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  size: scaleFor(20),
                                  color: Colors.grey.shade500,
                                ),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.close, size: 20),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {});
                                        },
                                      )
                                    : null,
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: scaleFor(14),
                                  vertical: scaleFor(12),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade200,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade200,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: scaleFor(10)),
                          Text(
                            filteredCircles.isEmpty
                                ? '0'
                                : '${filteredCircles.length}',
                            style: AppTypography.title.bold
                                .withColor(Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Vertical list of premium horizontal-style cards
                  if (filteredCircles.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: horizontalPadding),
                          child: Text(
                            'No circles match your search.\nTry a different keyword.',
                            textAlign: TextAlign.center,
                            style: AppTypography.body.medium
                                .withColor(Colors.grey.shade600),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        scaleFor(8),
                        horizontalPadding,
                        horizontalPadding + scaleFor(24),
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final circle = filteredCircles[index];
                            return Padding(
                              padding: EdgeInsets.only(bottom: scaleFor(16)),
                              child: _buildCircleCard(
                                circle,
                                scaleFor,
                                index,
                              ),
                            );
                          },
                          childCount: filteredCircles.length,
                        ),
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

  /// Premium horizontal card style (inspired by payment card layout):
  /// uses lighter brand blues for an eye‑friendly, modern look.
  Widget _buildCircleCard(CircleModel circle, double Function(double) scaleFor, int index) {
    final bannerColor = _getBannerColor(circle.bannerColor);
    final icon = _getIcon(circle.icon);
    // Use lighter brand colors, darker towards the bottom‑right so the card edge stays visible.
    final Color cardStart = AppColor.primaryUltraLight;
    final Color cardEnd = AppColor.primaryLight;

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
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: scaleFor(150),
          padding: EdgeInsets.symmetric(
            horizontal: scaleFor(20),
            vertical: scaleFor(18),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [cardStart, cardEnd],
            ),
            border: Border.all(color: AppColor.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColor.shadowLight,
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: AppColor.shadowLight,
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top row: icon left, members pill right
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Circle icon (like payment card branding)
                  Container(
                    padding: EdgeInsets.all(scaleFor(6)),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: AppColor.shadowLight,
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      color: AppColor.primary,
                      size: scaleFor(22),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: scaleFor(10),
                      vertical: scaleFor(6),
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${circle.memberCount} members',
                      style: AppTypography.caption
                          .copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                    ),
                  ),
                ],
              ),
              // Center: circle name (like card number – prominent)
              Text(
                circle.name,
                style: AppTypography.headingMedium.copyWith(
                  color: AppColor.headingtext,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  height: 1.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              // Bottom row: LOCATION only (avoid duplicating members count)
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'LOCATION',
                          style: AppTypography.captionSmall.copyWith(
                            color: AppColor.textSecondary,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: scaleFor(2)),
                        Text(
                          circle.tagline.isEmpty ? '—' : circle.tagline,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.textPrimary,
                            fontWeight: FontWeight.w600,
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
      ),
    );
  }

  Widget _buildShimmerLoader(
    double Function(double) scaleFor,
    double horizontalPadding,
    double verticalPadding,
  ) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              scaleFor(12),
              horizontalPadding,
              scaleFor(8),
            ),
            child: ShimmerContainer(
              width: double.infinity,
              height: scaleFor(48),
              borderRadius: 14,
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            scaleFor(8),
            horizontalPadding,
            horizontalPadding + scaleFor(24),
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => Padding(
                padding: EdgeInsets.only(bottom: scaleFor(16)),
                child: _buildCircleCardShimmer(scaleFor),
              ),
              childCount: 4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCircleCardShimmer(double Function(double) scaleFor) {
    return Container(
      height: scaleFor(160),
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(20),
        vertical: scaleFor(18),
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: AppColor.primaryUltraLight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerContainer(
                width: scaleFor(28),
                height: scaleFor(28),
                borderRadius: 8,
              ),
              ShimmerContainer(
                width: scaleFor(80),
                height: scaleFor(24),
                borderRadius: 12,
              ),
            ],
          ),
          ShimmerContainer(
            width: scaleFor(180),
            height: scaleFor(22),
            borderRadius: 6,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerContainer(
                width: scaleFor(100),
                height: scaleFor(32),
                borderRadius: 6,
              ),
              ShimmerContainer(
                width: scaleFor(40),
                height: scaleFor(20),
                borderRadius: 6,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
