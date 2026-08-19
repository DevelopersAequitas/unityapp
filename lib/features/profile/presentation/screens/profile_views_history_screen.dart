import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/features/profile/data/models/profile_view_model.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/services/app_config_service.dart';



class ProfileViewsHistoryScreen extends StatefulWidget {
  const ProfileViewsHistoryScreen({super.key});

  @override
  State<ProfileViewsHistoryScreen> createState() =>
      _ProfileViewsHistoryScreenState();
}

class _ProfileViewsHistoryScreenState extends State<ProfileViewsHistoryScreen> {
  final ProfileService _profileService = ProfileService();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;
  int _totalViews = 0;
  List<ProfileViewItemModel> _views = [];
  String _searchQuery = '';
  String _selectedFilter = 'All'; // 'All', 'Today', 'This Week'

  @override
  void initState() {
    super.initState();
    _fetchProfileViews();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchProfileViews() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _profileService.getProfileViews();
      if (!mounted) return;

      if (response['success'] == true &&
          response['data'] is ProfileViewsResponseModel) {
        final data = response['data'] as ProfileViewsResponseModel;
        setState(() {
          _totalViews = data.totalViews;
          _views = data.views;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = response['message'] ?? 'Failed to load profile views';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  List<ProfileViewItemModel> get _filteredViews {
    final now = DateTime.now();
    return _views.where((item) {
      final viewer = item.viewer;
      final query = _searchQuery.trim().toLowerCase();

      // Search filter
      bool matchesSearch = query.isEmpty ||
          viewer.name.toLowerCase().contains(query) ||
          (viewer.companyName?.toLowerCase().contains(query) ?? false) ||
          (viewer.city?.toLowerCase().contains(query) ?? false) ||
          (viewer.industry?.toLowerCase().contains(query) ?? false) ||
          (viewer.designation?.toLowerCase().contains(query) ?? false);

      if (!matchesSearch) return false;

      // Time filter
      if (_selectedFilter == 'Today') {
        if (item.viewedAt == null) return false;
        final diff = now.difference(item.viewedAt!);
        return diff.inHours < 24;
      } else if (_selectedFilter == 'This Week') {
        if (item.viewedAt == null) return false;
        final diff = now.difference(item.viewedAt!);
        return diff.inDays < 7;
      }

      return true;
    }).toList();
  }

  String _formatTimeAgo(DateTime? dateTime) {
    if (dateTime == null) return '';
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 7) {
      return DateFormat('MMM d, yyyy').format(dateTime);
    } else if (difference.inDays >= 1) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours >= 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes >= 1) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _openChat(ProfileViewerModel viewer) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final chatService = ChatService();
      final chat = await chatService.createOrGetChatWithUser(viewer.id);
      if (!mounted) return;
      Navigator.pop(context); // Dismiss loader

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(chat: chat),
        ),
      );
    } catch (_) {
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundSecondary,
      appBar: const SharedAppBar(
        titleText: 'Who Viewed My Profile',
        isTransparent: true,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchProfileViews,
        color: AppColor.primary,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _fetchProfileViews,
      );
    }

    final filtered = _filteredViews;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _buildHeroHeaderCard(),
        const SizedBox(height: 14),
        _buildSearchBar(),
        const SizedBox(height: 12),
        _buildFilterChips(),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          _buildEmptyState()
        else
          ...filtered.map((item) => _buildViewerCard(item)),
      ],
    );
  }

  Widget _buildHeroHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF0F172A),
            AppColor.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Iconsax.eye,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '$_totalViews',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _totalViews == 1 ? 'TOTAL VIEW' : 'TOTAL VIEWS',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Peers who checked out your profile details',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) {
          setState(() {
            _searchQuery = val;
          });
        },
        decoration: InputDecoration(
          hintText: 'Search viewers by name, company, city...',
          hintStyle: TextStyle(
            color: AppColor.textTertiary,
            fontSize: 13.5,
          ),
          prefixIcon: Icon(
            Iconsax.search_normal_1,
            size: 18,
            color: AppColor.textSecondary,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = ['All', 'Today', 'This Week'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(
                filter,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColor.textHeading,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12.5,
                ),
              ),
              selected: isSelected,
              selectedColor: AppColor.primary,
              backgroundColor: Colors.white,
              elevation: 0,
              side: BorderSide(
                color: isSelected ? AppColor.primary : AppColor.borderLight,
              ),
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedFilter = filter;
                  });
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isSearching = _searchQuery.isNotEmpty || _selectedFilter != 'All';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSearching ? Iconsax.search_status : Iconsax.eye_slash,
              size: 44,
              color: AppColor.primary.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isSearching ? 'No Matching Profile Views' : 'No Profile Views Yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColor.textHeading,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSearching
                ? 'Try adjusting your search query or filter options.'
                : 'When other peers view your profile, they will show up here in real time with complete profile details.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColor.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewerCard(ProfileViewItemModel item) {
    final viewer = item.viewer;
    final timeStr = _formatTimeAgo(item.viewedAt);

    final String name = viewer.name.isNotEmpty ? viewer.name : 'Unity Member';
    final String avatarUrl = viewer.profileImageUrl ?? '';
    final String? companyName = viewer.companyName;
    final String? designation = viewer.designation;
    final String? category = viewer.category ?? viewer.industry;
    final String? city = viewer.city;
    final bool isVerified = viewer.isVerified;
    final int lifeImpacted = viewer.lifeImpactedCount;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _navigateToProfile(viewer.id),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row: Viewed Tag + Timestamp
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColor.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Iconsax.eye, size: 12, color: AppColor.primary),
                          const SizedBox(width: 4),
                          Text(
                            'Viewed Profile',
                            style: TextStyle(
                              color: AppColor.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (timeStr.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Iconsax.clock, size: 11, color: AppColor.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            timeStr,
                            style: TextStyle(
                              color: AppColor.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Main Details Section
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Profile Image (Avatar)
                    UserStatusAvatar(
                      userId: viewer.id,
                      avatarUrl: avatarUrl,
                      userName: name,
                      size: 52,
                      showRank: false,
                      showOnlineStatus: true,
                    ),
                    const SizedBox(width: 14),

                    // Info Column: 2. Name, 3. Impact, 4. City, 5. Business Name, 6. Category, 7. Designation
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 2. User Name + Verified Badge + 3. Impact Score
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                              if (isVerified) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(100),
                                    border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.verified, size: 10, color: Color(0xFF2563EB)),
                                      SizedBox(width: 3),
                                      Text(
                                        'VERIFIED',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF2563EB),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              if (AppConfigService.instance.isFeatureEnabled('impact_score') ||
                                  AppConfigService.instance.isFeatureEnabled('lives_impact')) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.person, size: 13, color: Color(0xFF6366F1)),
                                const SizedBox(width: 3),
                                Text(
                                  '$lifeImpacted',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF6366F1),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),

                          // 4. City
                          if (city != null && city.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(Iconsax.location, size: 11, color: Color(0xFF0F172A)),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    city.trim(),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF0F172A),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          // 5. Business Name
                          if (companyName != null && companyName.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              companyName.trim(),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF6366F1),
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],

                          // 6. Category (Level 4)
                          if (category != null && category.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              category.trim(),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF0F172A),
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],

                          // 7. Designation
                          if (designation != null && designation.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              designation.trim(),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColor.dividerLight),
                const SizedBox(height: 12),

                // Bottom Action Buttons: View Profile + Chat Message
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: ElevatedButton(
                          onPressed: () => _navigateToProfile(viewer.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColor.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'View Profile',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 38,
                      width: 44,
                      child: OutlinedButton(
                        onPressed: () => _openChat(viewer),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          side: const BorderSide(color: AppColor.borderLight),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Icon(
                          Iconsax.message_text,
                          size: 18,
                          color: AppColor.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  void _navigateToProfile(String viewerId) {
    if (viewerId.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MemberProfileScreen(memberId: viewerId),
        ),
      );
    }
  }
}
