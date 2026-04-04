import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/latest_updates_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/services/api_service.dart';
import 'dart:convert';
import 'package:unity/screen/circular_detail_screen.dart';

class CircularsScreen extends StatefulWidget {
  const CircularsScreen({super.key});

  @override
  State<CircularsScreen> createState() => _CircularsScreenState();
}

class _CircularsScreenState extends State<CircularsScreen> {
  int _currentIndex = 3;
  final List<Map<String, dynamic>> _circulars = [];
  bool _isLoading = false;
  String? _error;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _fetchCirculars();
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
        // Already on Circulars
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
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isSmallPhone = screenWidth < 360;
    final isTablet = screenWidth >= 600 && screenWidth < 900;
    final isLargeScreen = screenWidth >= 900;

    double scaleFor(double base) {
      if (isSmallPhone) return base * 0.85;
      if (isLargeScreen) return base * 1.2;
      if (isTablet) return base * 1.1;
      return base;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: EdgeInsets.all(scaleFor(8)),
            decoration: BoxDecoration(
              color: AppColor.backgroundSecondary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColor.primary,
              size: scaleFor(18),
            ),
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Circulars',
          style: AppTypography.headingMedium.copyWith(
            color: AppColor.textHeading,
            fontSize: scaleFor(18),
            letterSpacing: -0.2,
          ),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: AppColor.divider.withOpacity(0.3),
          ),
        ),
      ),
      body: _buildBody(scaleFor),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }

  Widget _buildBody(double Function(double) scaleFor) {
    final itemCount = _circulars.length;

    if (_isLoading && itemCount == 0) {
      return _buildShimmerLoader(scaleFor);
    }

    if (_error != null && itemCount == 0) {
      return RefreshIndicator(
        onRefresh: () async {
          await _fetchCirculars();
        },
        color: AppColor.buttonbackgroundcolor,
        child: ListView(
          padding: EdgeInsets.all(scaleFor(24)),
          children: [
            SizedBox(height: scaleFor(80)),
            Container(
              padding: EdgeInsets.all(scaleFor(20)),
              decoration: BoxDecoration(
                color: AppColor.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: scaleFor(48),
                color: AppColor.error,
              ),
            ),
            SizedBox(height: scaleFor(24)),
            Text(
              'Unable to load circulars',
              textAlign: TextAlign.center,
              style: AppTypography.headingMedium,
            ),
            SizedBox(height: scaleFor(8)),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppTypography.body.withColor(AppColor.textSecondary),
            ),
            SizedBox(height: scaleFor(32)),
            Center(
              child: ElevatedButton(
                onPressed: _fetchCirculars,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.buttonPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(scaleFor(12)),
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: scaleFor(24),
                    vertical: scaleFor(12),
                  ),
                ),
                child: Text(
                  'Try Again',
                  style: AppTypography.button,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (itemCount == 0) {
      return _buildEmptyState(scaleFor);
    }

    return RefreshIndicator(
      onRefresh: () async {
        await _fetchCirculars();
      },
      color: AppColor.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              scaleFor(20),
              scaleFor(12),
              scaleFor(20),
              scaleFor(4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Latest announcements',
                  style: AppTypography.bodyMedium.withColor(
                    AppColor.textHeading,
                  ),
                ),
                SizedBox(height: scaleFor(4)),
                Text(
                  '$itemCount circular${itemCount == 1 ? '' : 's'} from your circles',
                  style: AppTypography.bodySmall.withColor(
                    AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(
                scaleFor(20),
                scaleFor(4),
                scaleFor(20),
                scaleFor(16),
              ),
              itemCount: itemCount,
              itemBuilder: (context, index) {
                final item = _circulars[index];
                return _buildCircularCard(item, scaleFor, index);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerLoader(double Function(double) scaleFor) {
    return ListView.builder(
      padding: EdgeInsets.all(scaleFor(16)),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Container(
          margin: EdgeInsets.only(bottom: scaleFor(12)),
          padding: EdgeInsets.all(scaleFor(16)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: scaleFor(40),
                height: scaleFor(40),
                decoration: BoxDecoration(
                  color: AppColor.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              SizedBox(width: scaleFor(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: scaleFor(140),
                      height: 10,
                      color: AppColor.backgroundLight,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      height: 8,
                      color: AppColor.backgroundLight,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(double Function(double) scaleFor) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(scaleFor(24)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(scaleFor(20)),
              decoration: BoxDecoration(
                color: AppColor.primaryUltraLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                size: scaleFor(40),
                color: AppColor.primary,
              ),
            ),
            SizedBox(height: scaleFor(16)),
            Text(
              'No circulars yet',
              style: AppTypography.headingMedium.copyWith(
                color: AppColor.textHeading,
                fontSize: scaleFor(18),
              ),
            ),
            SizedBox(height: scaleFor(8)),
            Text(
              'Important announcements and updates will appear here.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _fetchCirculars() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.get('/circulars', requiresAuth: true);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final success = body['success'] == true;
        if (!success) {
          setState(() {
            _isLoading = false;
            _error = body['message']?.toString() ?? 'Failed to load circulars.';
          });
          return;
        }

        final data = body['data'] as Map<String, dynamic>?;
        final items = data?['items'] as List<dynamic>? ?? [];

        setState(() {
          _circulars
            ..clear()
            ..addAll(
              items.whereType<Map<String, dynamic>>().map((e) => Map<String, dynamic>.from(e)),
            );
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _error = 'Server error (${response.statusCode}). Please try again.';
        });
      }
    } catch (_) {
      setState(() {
        _isLoading = false;
        _error = 'Something went wrong. Please check your connection.';
      });
    }
  }

  Widget _buildCircularCard(
    Map<String, dynamic> item,
    double Function(double) scaleFor,
    int index,
  ) {
    final title = (item['title'] ?? '').toString();
    final summary = (item['summary'] ?? '').toString();
    final category = (item['category'] ?? '').toString();
    final priority = (item['priority'] ?? '').toString();
    final id = (item['id'] ?? '').toString();
    final isUrgent = priority.toLowerCase() == 'important';

    return Container(
      margin: EdgeInsets.only(bottom: scaleFor(10)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            if (id.isEmpty) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CircularDetailScreen(circularId: id),
              ),
            );
          },
          child: Padding(
            padding: EdgeInsets.all(scaleFor(14)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: scaleFor(38),
                  height: scaleFor(38),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isUrgent
                          ? [
                              AppColor.error.withOpacity(0.12),
                              AppColor.error.withOpacity(0.04),
                            ]
                          : [
                              AppColor.primary.withOpacity(0.12),
                              AppColor.primary.withOpacity(0.04),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isUrgent
                        ? Icons.priority_high_rounded
                        : Icons.description_outlined,
                    color: isUrgent ? AppColor.error : AppColor.primary,
                    size: scaleFor(18),
                  ),
                ),
                SizedBox(width: scaleFor(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title.isEmpty ? 'Untitled circular' : title,
                              style: AppTypography.title.bold.copyWith(
                                color: AppColor.textHeading,
                                fontSize: scaleFor(15),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isUrgent)
                            _buildMiniTag('URGENT', AppColor.error, scaleFor),
                        ],
                      ),
                      SizedBox(height: scaleFor(4)),
                      Text(
                        summary.isEmpty ? 'No summary provided.' : summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                          fontSize: scaleFor(12),
                        ),
                      ),
                      SizedBox(height: scaleFor(10)),
                      Row(
                        children: [
                          _buildTag(
                            Icons.folder_open_rounded,
                            category.isEmpty ? 'General' : category,
                            scaleFor,
                          ),
                          SizedBox(width: scaleFor(8)),
                          _buildTag(
                            Icons.access_time_rounded,
                            'Latest',
                            scaleFor,
                          ),
                          const Spacer(),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: scaleFor(16),
                            color: AppColor.textTertiary,
                          ),
                        ],
                      ),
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

  Widget _buildMiniTag(String label, Color color, double Function(double) scaleFor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: scaleFor(8),
        ),
      ),
    );
  }

  Widget _buildTag(IconData icon, String label, double Function(double) scaleFor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: scaleFor(12), color: AppColor.textTertiary),
        SizedBox(width: scaleFor(4)),
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(fontSize: scaleFor(11)),
        ),
      ],
    );
  }
}





