import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/screen/circle_leadership_screen.dart';
import 'package:unity/screen/circle_members_screen.dart';
import 'package:unity/screen/circle_calendar_screen.dart';
import 'package:unity/screen/circle_gallery_screen.dart';
import 'package:unity/screen/join_circle_form_screen.dart';
import 'package:unity/screen/member_profile_screen.dart';
import 'package:unity/models/circle_model.dart';

class CircleDetailsScreen extends StatefulWidget {
  final CircleModel circle;

  const CircleDetailsScreen({super.key, required this.circle});

  @override
  State<CircleDetailsScreen> createState() => _CircleDetailsScreenState();
}

class _CircleDetailsScreenState extends State<CircleDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late CircleModel _circle;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _circle = widget.circle;
    _loadCircleData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadCircleData() {
    // Load circle activities
    _circle = CircleModel(
      id: _circle.id,
      name: _circle.name,
      tagline: _circle.tagline,
      bannerColor: _circle.bannerColor,
      icon: _circle.icon,
      memberCount: _circle.memberCount,
      activityFrequency: _circle.activityFrequency,
      description: _circle.description.isNotEmpty
          ? _circle.description
          : 'A vibrant community of book lovers who come together to share their passion for reading, discuss their favorite books, and discover new literary treasures. We organize monthly book club meetings, genre-focused discussions, and reading challenges.',
      activities: [
        CircleActivity(
          id: '1',
          date: DateTime(2024, 12, 15),
          title: 'Monthly Book Club Meet',
          description: 'Discussing \'The Midnight Library\'',
        ),
        CircleActivity(
          id: '2',
          date: DateTime(2025, 1, 10),
          title: 'Genre Focus: Sci-Fi Night',
          description: 'A deep dive into classic science fiction.',
        ),
      ],
      members: List.generate(
        5,
        (index) => CircleMember(
          id: 'member_$index',
          name: 'Member ${index + 1}',
          username: '@member${index + 1}',
          avatar: 'assets/unity.png',
        ),
      ),
      leaders: [
        CircleLeader(
          id: '1',
          name: 'Jordan Smith',
          username: '@jordan.smith',
          avatar: 'assets/unity.png',
          role: 'Circle Founder',
        ),
        CircleLeader(
          id: '2',
          name: 'Alex Johnson',
          username: '@alex.johnson',
          avatar: 'assets/unity.png',
          role: 'Lead Organizer',
        ),
        CircleLeader(
          id: '3',
          name: 'Maya Rodriguez',
          username: '@maya.rodriguez',
          avatar: 'assets/unity.png',
          role: 'Admin',
        ),
      ],
      isJoined: _circle.isJoined,
    );
  }

  Color _getBannerColor() {
    switch (_circle.bannerColor) {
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

  IconData _getIcon() {
    switch (_circle.icon) {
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

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double bannerHeight = scaleFor(150);
    final double iconSize = scaleFor(40);
    final double titleFontSize = scaleFor(24);
    final double subtitleFontSize = scaleFor(14);
    final double padding = scaleFor(16);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Circle Details',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          // Banner
          Container(
            height: bannerHeight,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _getBannerColor(),
                  _getBannerColor().withOpacity(0.7),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Container(
                width: scaleFor(80),
                height: scaleFor(80),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(scaleFor(16)),
                ),
                child: Icon(
                  _getIcon(),
                  color: Colors.white,
                  size: iconSize,
                ),
              ),
            ),
          ),

          // Circle Info
          Padding(
            padding: EdgeInsets.all(padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _circle.name,
                  style: TextStyle(
                    fontSize: titleFontSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: scaleFor(4)),
                Text(
                  _circle.tagline,
                  style: TextStyle(
                    fontSize: subtitleFontSize,
                    color: Colors.grey.shade600,
                  ),
                ),
                SizedBox(height: scaleFor(16)),
                Row(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.people, size: scaleFor(18), color: Colors.grey.shade600),
                        SizedBox(width: scaleFor(4)),
                        Text(
                          '${_circle.memberCount} Members',
                          style: TextStyle(
                            fontSize: subtitleFontSize,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(width: scaleFor(24)),
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: scaleFor(18), color: Colors.grey.shade600),
                        SizedBox(width: scaleFor(4)),
                        Text(
                          _circle.activityFrequency,
                          style: TextStyle(
                            fontSize: subtitleFontSize,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Tabs
          TabBar(
            controller: _tabController,
            labelColor: AppColor.buttonbackgroundcolor,
            unselectedLabelColor: Colors.grey.shade600,
            indicatorColor: AppColor.buttonbackgroundcolor,
            tabs: const [
              Tab(text: 'About'),
              Tab(text: 'Activities'),
              Tab(text: 'Members'),
            ],
          ),

          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAboutTab(scaleFor, padding),
                _buildActivitiesTab(scaleFor, padding),
                _buildMembersTab(),
              ],
            ),
          ),

          // Join Button
          if (!_circle.isJoined)
            Padding(
              padding: EdgeInsets.all(padding),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.buttonbackgroundcolor,
                    padding: EdgeInsets.symmetric(vertical: scaleFor(16)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => JoinCircleFormScreen(circle: _circle),
                      ),
                    );
                  },
                  child: Text(
                    '+ Join Circle',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: scaleFor(16),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAboutTab(double Function(double) scaleFor, double padding) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About this Circle',
            style: TextStyle(
              fontSize: scaleFor(18),
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: scaleFor(12)),
          Text(
            _circle.description,
            style: TextStyle(
              fontSize: scaleFor(14),
              color: Colors.grey.shade700,
              height: 1.5,
            ),
          ),
          SizedBox(height: scaleFor(24)),
          Text(
            'Upcoming Activities',
            style: TextStyle(
              fontSize: scaleFor(18),
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: scaleFor(12)),
          ..._circle.activities.map((activity) => _buildActivityCard(activity, scaleFor)),
          SizedBox(height: scaleFor(24)),
          // Quick Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildQuickActionButton(
                'Leadership',
                Icons.people_outline,
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CircleLeadershipScreen(circle: _circle),
                    ),
                  );
                },
                scaleFor,
              ),
              _buildQuickActionButton(
                'Calendar',
                Icons.calendar_today,
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CircleCalendarScreen(circle: _circle),
                    ),
                  );
                },
                scaleFor,
              ),
              _buildQuickActionButton(
                'Gallery',
                Icons.photo_library,
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CircleGalleryScreen(circle: _circle),
                    ),
                  );
                },
                scaleFor,
              ),
            ],
          ),
          SizedBox(height: scaleFor(24)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Members (${_circle.memberCount})',
                style: TextStyle(
                  fontSize: scaleFor(18),
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CircleMembersScreen(circle: _circle),
                    ),
                  );
                },
                child: const Text('See All'),
              ),
            ],
          ),
          SizedBox(height: scaleFor(12)),
          Stack(
            children: [
              Row(
                children: _circle.members.take(5).toList().asMap().entries.map((entry) {
                  final index = entry.key;
                  final member = entry.value;
                  return Transform.translate(
                    offset: Offset(index == 0 ? 0 : -12.0 * index, 0),
                    child: CircleAvatar(
                      radius: scaleFor(20),
                      backgroundImage: AssetImage(member.avatar),
                    ),
                  );
                }).toList(),
              ),
              if (_circle.memberCount > 5)
                Positioned(
                  left: scaleFor(100),
                  child: Container(
                    width: scaleFor(40),
                    height: scaleFor(40),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        '+${_circle.memberCount - 5}',
                        style: TextStyle(
                          fontSize: scaleFor(12),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActivitiesTab(double Function(double) scaleFor, double padding) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Activities',
            style: TextStyle(
              fontSize: scaleFor(18),
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: scaleFor(16)),
          ..._circle.activities.map((activity) => _buildActivityCard(activity, scaleFor)),
        ],
      ),
    );
  }

  Widget _buildActivityCard(CircleActivity activity, double Function(double) scaleFor) {
    final monthNames = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    return Card(
      margin: EdgeInsets.only(bottom: scaleFor(12)),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: EdgeInsets.all(scaleFor(16)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: scaleFor(60),
              padding: EdgeInsets.symmetric(vertical: scaleFor(8)),
              decoration: BoxDecoration(
                color: AppColor.buttonbackgroundcolor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Text(
                    monthNames[activity.date.month - 1],
                    style: TextStyle(
                      fontSize: scaleFor(12),
                      fontWeight: FontWeight.w600,
                      color: AppColor.buttonbackgroundcolor,
                    ),
                  ),
                  Text(
                    '${activity.date.day}',
                    style: TextStyle(
                      fontSize: scaleFor(20),
                      fontWeight: FontWeight.bold,
                      color: AppColor.buttonbackgroundcolor,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: scaleFor(16)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activity.title,
                    style: TextStyle(
                      fontSize: scaleFor(16),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: scaleFor(4)),
                  Text(
                    activity.description,
                    style: TextStyle(
                      fontSize: scaleFor(14),
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMembersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search members...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _circle.members.length,
            itemBuilder: (context, index) {
              final member = _circle.members[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: AssetImage(member.avatar),
                  ),
                  title: Text(member.name),
                  subtitle: Text(member.username),
                  trailing: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColor.backgroundLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.arrow_forward_ios,
                      size: 12,
                      color: AppColor.iconSecondary,
                    ),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MemberProfileScreen(memberId: member.id),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionButton(
    String label,
    IconData icon,
    VoidCallback onTap,
    double Function(double) scaleFor,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: scaleFor(12), vertical: scaleFor(12)),
        decoration: BoxDecoration(
          color: AppColor.buttonbackgroundcolor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColor.buttonbackgroundcolor, size: scaleFor(24)),
            SizedBox(height: scaleFor(4)),
            Text(
              label,
              style: TextStyle(
                fontSize: scaleFor(12),
                color: AppColor.buttonbackgroundcolor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

